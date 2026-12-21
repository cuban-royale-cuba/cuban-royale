'use strict';
/*
 * CUBAN ROYALE — servidor online MVP (salas con código)
 * Solo librería estándar de Node.js: http + crypto. Sin dependencias.
 * WebSocket (RFC 6455) implementado a mano: handshake, frames de texto,
 * fragmentación, ping/pong de control y cierre.
 *
 * Pensado para pocos datos: mensajes JSON cortos, player_state se reenvía
 * tal cual a la sala y se descarta si el socket del receptor va atrasado.
 */
const http = require('http');
const crypto = require('crypto');

const MAX_PAYLOAD = 16 * 1024;        // bytes por mensaje
const MAX_MSGS_PER_SEC = 80;          // ritmo máximo por conexión
const MAX_SHOOTS_PER_SEC = 15;
const ROOM_CAPACITY = 20;             // jugadores humanos por partida (bots llenan en el cliente)
const RECONNECT_GRACE_MS = 60 * 1000; // gracia para reconectar en partida
const ROOM_IDLE_MS = 30 * 60 * 1000;  // sala sin empezar y sin actividad: se limpia
const MODES = { solo: 1, duo: 2, squad: 4 };
const WEAPON_DAMAGE = { pistola: 12, akm: 18, escopeta: 34, subfusil: 11, francotirador: 55, default: 10 };
const CODE_ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // sin 0/O/1/I/L

function roomCode() {
  let code = '';
  const bytes = crypto.randomBytes(6);
  for (let i = 0; i < 6; i++) code += CODE_ALPHABET[bytes[i] % CODE_ALPHABET.length];
  return code;
}
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
const isNum = (v) => typeof v === 'number' && Number.isFinite(v);
function cleanName(v) {
  if (typeof v !== 'string') return null;
  const name = v.trim().replace(/\s+/g, ' ').slice(0, 20);
  return name.length >= 1 ? name : null;
}
function cleanShort(v, max) {
  return typeof v === 'string' ? v.slice(0, max) : '';
}

/* ---------------- WebSocket mínimo (servidor) ---------------- */
function acceptKey(key) {
  return crypto.createHash('sha1')
    .update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11')
    .digest('base64');
}
function encodeFrame(opcode, payload) {
  const len = payload.length;
  let header;
  if (len < 126) {
    header = Buffer.from([0x80 | opcode, len]);
  } else if (len < 65536) {
    header = Buffer.alloc(4);
    header[0] = 0x80 | opcode; header[1] = 126; header.writeUInt16BE(len, 2);
  } else {
    header = Buffer.alloc(10);
    header[0] = 0x80 | opcode; header[1] = 127; header.writeBigUInt64BE(BigInt(len), 2);
  }
  return Buffer.concat([header, payload]);
}

class WSConnection {
  constructor(socket, onMessage, onClose) {
    this.socket = socket;
    this.onMessage = onMessage;
    this.onClose = onClose;
    this.buffer = Buffer.alloc(0);
    this.fragments = [];
    this.closed = false;
    this.msgTimes = [];
    this.shootTimes = [];
    socket.on('data', (chunk) => this.feed(chunk));
    // En sockets "upgrade" el cierre del cliente llega como 'end', no 'close'.
    socket.on('end', () => { this.finish(); socket.end(); });
    socket.on('close', () => this.finish());
    socket.on('error', () => this.finish());
    // Latido: detecta conexiones muertas (móvil que perdió señal sin cerrar).
    this.heartbeat = setInterval(() => this.raw(encodeFrame(0x9, Buffer.alloc(0))), 30 * 1000);
    if (this.heartbeat.unref) this.heartbeat.unref();
  }
  feed(chunk) {
    this.buffer = Buffer.concat([this.buffer, chunk]);
    for (;;) {
      const frame = this.parseFrame();
      if (!frame) return;
      if (frame.error) { this.close(frame.error); return; }
      this.handleFrame(frame);
      if (this.closed) return;
    }
  }
  parseFrame() {
    const buf = this.buffer;
    if (buf.length < 2) return null;
    const fin = (buf[0] & 0x80) !== 0;
    const opcode = buf[0] & 0x0f;
    const masked = (buf[1] & 0x80) !== 0;
    let len = buf[1] & 0x7f;
    let offset = 2;
    if (len === 126) {
      if (buf.length < offset + 2) return null;
      len = buf.readUInt16BE(offset); offset += 2;
    } else if (len === 127) {
      if (buf.length < offset + 8) return null;
      const big = buf.readBigUInt64BE(offset); offset += 8;
      if (big > BigInt(MAX_PAYLOAD)) return { error: 1009 };
      len = Number(big);
    }
    if (len > MAX_PAYLOAD) return { error: 1009 };
    if (!masked) return { error: 1002 }; // el cliente siempre debe enmascarar
    if (buf.length < offset + 4 + len) return null;
    const mask = buf.subarray(offset, offset + 4); offset += 4;
    const payload = Buffer.from(buf.subarray(offset, offset + len));
    for (let i = 0; i < payload.length; i++) payload[i] ^= mask[i & 3];
    this.buffer = buf.subarray(offset + len);
    return { fin, opcode, payload };
  }
  handleFrame({ fin, opcode, payload }) {
    if (opcode === 0x8) { this.close(1000); return; }                 // close
    if (opcode === 0x9) { this.raw(encodeFrame(0xA, payload)); return; } // ping -> pong
    if (opcode === 0xA) return;                                       // pong
    if (opcode === 0x1 || opcode === 0x0) {                           // texto / continuación
      this.fragments.push(payload);
      const total = this.fragments.reduce((n, f) => n + f.length, 0);
      if (total > MAX_PAYLOAD) { this.close(1009); return; }
      if (!fin) return;
      const text = Buffer.concat(this.fragments).toString('utf8');
      this.fragments = [];
      this.onMessage(text);
      return;
    }
    this.close(1003); // binario u otro opcode: no soportado
  }
  raw(buf) { if (!this.closed && this.socket.writable) this.socket.write(buf); }
  send(obj, droppable) {
    if (this.closed) return;
    // Pocos datos / conexión lenta: el estado viejo no sirve, se descarta.
    if (droppable && this.socket.writableLength > 256 * 1024) return;
    this.raw(encodeFrame(0x1, Buffer.from(JSON.stringify(obj), 'utf8')));
  }
  close(code) {
    if (this.closed) return;
    const payload = Buffer.alloc(2);
    payload.writeUInt16BE(code || 1000, 0);
    this.raw(encodeFrame(0x8, payload));
    this.socket.end();
    this.finish();
  }
  finish() {
    if (this.closed) return;
    this.closed = true;
    clearInterval(this.heartbeat);
    this.onClose();
  }
  rateOk(list, max) {
    const now = Date.now();
    while (list.length && now - list[0] > 1000) list.shift();
    if (list.length >= max) return false;
    list.push(now);
    return true;
  }
}

/* ---------------- Juego: salas ---------------- */
function createGameServer() {
  const rooms = new Map(); // code -> room
  const startedAt = Date.now();

  const publicPlayer = (p) => ({
    id: p.id, name: p.name, ready: p.ready, host: p.id === p.room.hostId,
    team: p.team, connected: p.connected, hp: p.hp,
  });
  const playerList = (room) => [...room.players.values()].map(publicPlayer);

  function broadcast(room, obj, exceptId, droppable) {
    for (const p of room.players.values()) {
      if (p.connected && p.id !== exceptId) p.conn.send(obj, droppable);
    }
  }
  function error(conn, message) { conn.send({ type: 'error', message }); }

  function assignTeam(room) {
    const size = MODES[room.mode];
    const counts = new Map();
    for (const p of room.players.values()) counts.set(p.team, (counts.get(p.team) || 0) + 1);
    for (let t = 0; ; t++) if ((counts.get(t) || 0) < size) return t;
  }

  function addPlayer(room, conn, name) {
    const player = {
      id: crypto.randomBytes(6).toString('hex'),
      token: crypto.randomBytes(12).toString('hex'),
      name, ready: false, hp: 100, connected: true,
      team: assignTeam(room), conn, room, graceTimer: null,
    };
    room.players.set(player.id, player);
    conn.player = player;
    return player;
  }

  function removePlayer(player, notify) {
    const room = player.room;
    if (player.graceTimer) clearTimeout(player.graceTimer);
    room.players.delete(player.id);
    if (room.players.size === 0) { rooms.delete(room.code); return; }
    if (room.hostId === player.id) {
      const next = [...room.players.values()].find((p) => p.connected) || [...room.players.values()][0];
      room.hostId = next.id;
    }
    if (notify) broadcast(room, { type: 'player_left', playerId: player.id, hostId: room.hostId });
  }

  function onDisconnect(conn) {
    const player = conn.player;
    if (!player) return;
    conn.player = null;
    const room = player.room;
    if (!room.players.has(player.id)) return;
    if (!room.started) { removePlayer(player, true); return; }
    // En partida: gracia para reconectar (conexión inestable).
    player.connected = false;
    broadcast(room, { type: 'player_disconnected', playerId: player.id });
    player.graceTimer = setTimeout(() => removePlayer(player, true), RECONNECT_GRACE_MS);
    if (player.graceTimer.unref) player.graceTimer.unref();
  }

  function handle(conn, text) {
    if (!conn.rateOk(conn.msgTimes, MAX_MSGS_PER_SEC)) {
      error(conn, 'Demasiados mensajes, baja el ritmo.');
      return;
    }
    let msg;
    try { msg = JSON.parse(text); } catch { error(conn, 'JSON inválido.'); return; }
    if (!msg || typeof msg.type !== 'string') { error(conn, 'Falta el tipo de mensaje.'); return; }
    const player = conn.player;
    const room = player ? player.room : null;
    if (room) room.lastActivity = Date.now();

    switch (msg.type) {
      case 'ping':
        conn.send({ type: 'pong', t: isNum(msg.t) ? msg.t : null, serverTime: Date.now() });
        return;

      case 'create_room': {
        if (player) return error(conn, 'Ya estás en una sala.');
        const name = cleanName(msg.name);
        if (!name) return error(conn, 'Nombre inválido.');
        if (!MODES[msg.mode]) return error(conn, 'Modo inválido: solo, duo o squad.');
        let code = roomCode();
        while (rooms.has(code)) code = roomCode();
        const newRoom = {
          code, mode: msg.mode, map: cleanShort(msg.map, 40) || 'malecon',
          players: new Map(), hostId: null, started: false, seed: null,
          createdAt: Date.now(), lastActivity: Date.now(),
        };
        rooms.set(code, newRoom);
        const p = addPlayer(newRoom, conn, name);
        newRoom.hostId = p.id;
        conn.send({
          type: 'room_created', code, playerId: p.id, token: p.token, host: true,
          mode: newRoom.mode, map: newRoom.map, players: playerList(newRoom),
        });
        return;
      }

      case 'join_room': {
        if (player) return error(conn, 'Ya estás en una sala.');
        const code = typeof msg.code === 'string' ? msg.code.trim().toUpperCase() : '';
        const target = rooms.get(code);
        if (!target) return error(conn, 'Sala no encontrada. Revisa el código.');
        // Reconexión con token dentro de la gracia.
        if (typeof msg.token === 'string') {
          const old = [...target.players.values()].find((p) => p.token === msg.token && !p.connected);
          if (old) {
            if (old.graceTimer) clearTimeout(old.graceTimer);
            old.connected = true; old.conn = conn; conn.player = old;
            conn.send({
              type: 'room_joined', code, playerId: old.id, token: old.token,
              host: old.id === target.hostId, mode: target.mode, map: target.map,
              started: target.started, seed: target.seed, players: playerList(target),
            });
            broadcast(target, { type: 'player_joined', player: publicPlayer(old) }, old.id);
            return;
          }
        }
        if (target.started) return error(conn, 'La partida ya empezó.');
        const name = cleanName(msg.name);
        if (!name) return error(conn, 'Nombre inválido.');
        if (target.players.size >= ROOM_CAPACITY) return error(conn, 'Sala llena.');
        const p = addPlayer(target, conn, name);
        conn.send({
          type: 'room_joined', code, playerId: p.id, token: p.token, host: false,
          mode: target.mode, map: target.map, players: playerList(target),
        });
        broadcast(target, { type: 'player_joined', player: publicPlayer(p) }, p.id);
        return;
      }

      case 'set_ready': {
        if (!player) return error(conn, 'No estás en una sala.');
        player.ready = msg.ready === true;
        broadcast(room, { type: 'player_ready', playerId: player.id, ready: player.ready });
        return;
      }

      case 'start_match': {
        if (!player) return error(conn, 'No estás en una sala.');
        if (room.hostId !== player.id) return error(conn, 'Solo el anfitrión puede iniciar.');
        if (room.started) return error(conn, 'La partida ya empezó.');
        room.started = true;
        room.seed = crypto.randomBytes(4).readUInt32BE(0);
        for (const p of room.players.values()) p.hp = 100;
        broadcast(room, {
          type: 'match_started', seed: room.seed, mode: room.mode,
          map: room.map, players: playerList(room),
        });
        return;
      }

      case 'player_state': {
        if (!player || !room.started) return; // estado solo en partida; se descarta en silencio
        if (!isNum(msg.x) || !isNum(msg.y) || !isNum(msg.z)) return;
        const state = {
          type: 'player_state', playerId: player.id,
          x: clamp(msg.x, -1000, 1000), y: clamp(msg.y, -100, 500), z: clamp(msg.z, -1000, 1000),
          rot: isNum(msg.rot) ? clamp(msg.rot, -Math.PI * 2, Math.PI * 2) : 0,
          hp: isNum(msg.hp) ? clamp(Math.round(msg.hp), 0, 200) : player.hp,
          weapon: cleanShort(msg.weapon, 32), action: cleanShort(msg.action, 32),
        };
        broadcast(room, state, player.id, true);
        return;
      }

      case 'shoot': {
        if (!player || !room.started) return error(conn, 'La partida no ha empezado.');
        if (!conn.rateOk(conn.shootTimes, MAX_SHOOTS_PER_SEC)) return;
        const target = room.players.get(msg.targetId);
        if (!target || target.id === player.id) return error(conn, 'Objetivo inválido.');
        if (target.team === player.team && room.mode !== 'solo') return error(conn, 'Es de tu equipo.');
        const weapon = cleanShort(msg.weapon, 32) || 'default';
        const damage = WEAPON_DAMAGE[weapon] || WEAPON_DAMAGE.default;
        target.hp = Math.max(0, target.hp - damage);
        broadcast(room, {
          type: 'hit', shooterId: player.id, targetId: target.id,
          weapon, damage, hp: target.hp, dead: target.hp <= 0,
        });
        return;
      }

      default:
        error(conn, 'Tipo de mensaje no conocido: ' + msg.type.slice(0, 40));
    }
  }

  const server = http.createServer((req, res) => {
    if (req.url === '/health') {
      let players = 0;
      for (const r of rooms.values()) players += r.players.size;
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({
        ok: true, service: 'cuban-royale-online', rooms: rooms.size,
        players, uptimeSec: Math.floor((Date.now() - startedAt) / 1000),
      }));
      return;
    }
    res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('CUBAN ROYALE online MVP. Salud: /health — Juego: WebSocket en esta misma dirección.\n');
  });

  server.on('upgrade', (req, socket) => {
    const key = req.headers['sec-websocket-key'];
    if (!key || (req.headers.upgrade || '').toLowerCase() !== 'websocket') {
      socket.destroy();
      return;
    }
    socket.write(
      'HTTP/1.1 101 Switching Protocols\r\n' +
      'Upgrade: websocket\r\nConnection: Upgrade\r\n' +
      'Sec-WebSocket-Accept: ' + acceptKey(key) + '\r\n\r\n'
    );
    socket.setNoDelay(true);
    const conn = new WSConnection(socket, (text) => handle(conn, text), () => onDisconnect(conn));
    conn.player = null;
  });

  // Limpieza: salas vacías o abandonadas sin empezar.
  const sweep = setInterval(() => {
    const now = Date.now();
    for (const room of [...rooms.values()]) {
      if (room.players.size === 0) rooms.delete(room.code);
      else if (!room.started && now - room.lastActivity > ROOM_IDLE_MS) {
        for (const p of room.players.values()) if (p.connected) p.conn.close(1001);
        rooms.delete(room.code);
      }
    }
  }, 60 * 1000);
  if (sweep.unref) sweep.unref();

  return { server, rooms };
}

if (require.main === module) {
  const port = Number(process.env.PORT) || 8080;
  const { server } = createGameServer();
  server.listen(port, () => console.log(`CUBAN ROYALE online MVP escuchando en :${port} (salud en /health)`));
}

module.exports = { createGameServer };
