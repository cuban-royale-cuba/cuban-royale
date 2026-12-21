/*
 * CUBAN ROYALE — servidor de salas en Cloudflare Workers + Durable Objects.
 *
 * Plan gratis, sin tarjeta: un Durable Object por sala (backend SQLite),
 * WebSockets con API de hibernación (ctx.acceptWebSocket) para cuidar la
 * cuota, y mensajes JSON cortos pensados para pocos datos móviles.
 *
 * Flujo:
 *   POST /api/rooms                 -> crea sala, devuelve código + token
 *   POST /api/rooms/:code/join      -> se une, devuelve token
 *   GET  /api/rooms/:code/ws?token= -> WebSocket de la partida
 *   GET  /health
 */

const ROOM_CAPACITY = 20;              // jugadores humanos (bots llenan en el cliente)
const RECONNECT_GRACE_MS = 60 * 1000;  // gracia para reconectar en partida
const ROOM_IDLE_MS = 30 * 60 * 1000;   // sala sin empezar y sin actividad: se limpia
const MAX_BODY_BYTES = 16 * 1024;
const MAX_MSG_BYTES = 16 * 1024;
const MAX_MSGS_PER_SEC = 40;           // por conexión (player_state va a ~10/s)
const MAX_STATE_PER_SEC = 15;
const MAX_SHOOTS_PER_SEC = 15;
const MODES = { solo: 1, duo: 2, squad: 4 };
// Dano por arma decidido en el servidor (ids del cliente + alias viejos).
const WEAPON_DAMAGE = {
  akm: 18, m4: 15, mp40: 11, pump: 34, double: 38, awm: 70, svd: 42,
  pistol: 20, machete: 30, grenade: 45,
  pistola: 12, escopeta: 34, subfusil: 11, francotirador: 55, default: 10,
};
// Anti-trampa basico: alcance y cadencia por arma segun weapons.gd del
// cliente. El servidor valida con las ultimas posiciones que el mismo
// recibio por player_state (no con datos que mande el tiro).
const WEAPON_RANGE = {
  akm: 95, m4: 90, mp40: 48, pump: 30, double: 26, awm: 220, svd: 160,
  pistol: 55, machete: 2.6, grenade: 40, wall: 0,
  pistola: 55, escopeta: 30, subfusil: 48, francotirador: 220, default: 60,
};
const WEAPON_RPM = {
  akm: 600, m4: 780, mp40: 920, pump: 72, double: 95, awm: 34, svd: 170,
  pistol: 320, machete: 105, grenade: 55, wall: 70,
  pistola: 320, escopeta: 72, subfusil: 920, francotirador: 34, default: 300,
};
const POS_FRESH_MS = 5000;      // posicion valida para validar un tiro
const MAX_SPEED = 12;           // m/s horizontal (el cliente corre a 6,4)
const CODE_ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // sin 0/O/1/I/L
const CODE_RE = /^[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{6}$/;

/* ---------------- utilidades ---------------- */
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
function randomHex(bytes) {
  const buf = new Uint8Array(bytes);
  crypto.getRandomValues(buf);
  return [...buf].map((b) => b.toString(16).padStart(2, '0')).join('');
}
function roomCode() {
  const buf = new Uint8Array(6);
  crypto.getRandomValues(buf);
  let code = '';
  for (let i = 0; i < 6; i++) code += CODE_ALPHABET[buf[i] % CODE_ALPHABET.length];
  return code;
}
async function hashToken(token) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(token));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  'Access-Control-Max-Age': '86400',
};
function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', ...CORS_HEADERS },
  });
}
function jsonError(message, status = 400) {
  return json({ type: 'error', message }, status);
}
async function readJsonBody(request) {
  const text = await request.text();
  if (text.length > MAX_BODY_BYTES) return null;
  if (!text) return {};
  try {
    const parsed = JSON.parse(text);
    return parsed && typeof parsed === 'object' ? parsed : null;
  } catch {
    return null;
  }
}

/* ---------------- Worker: rutas públicas ---------------- */
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }
    if (path === '/health' && request.method === 'GET') {
      return json({ ok: true, service: 'cuban-royale-rooms', time: Date.now(), paymentsConfigured: !!paymentAddress(env) });
    }
    const payRes = await paymentsRoute(request, env, path);
    if (payRes) return payRes;
    if (path === '/' && request.method === 'GET') {
      return json({
        ok: true,
        service: 'cuban-royale-rooms',
        endpoints: ['GET /health', 'POST /api/rooms', 'POST /api/rooms/:code/join', 'GET /api/rooms/:code/ws?token=...'],
      });
    }

    // Crear sala: genera código y reintenta si ese Durable Object ya existe.
    if (path === '/api/rooms' && request.method === 'POST') {
      const body = await readJsonBody(request);
      if (!body) return jsonError('JSON inválido o demasiado grande.');
      const name = cleanName(body.name);
      if (!name) return jsonError('Nombre inválido.');
      if (!MODES[body.mode]) return jsonError('Modo inválido: solo, duo o squad.');
      const map = cleanShort(body.map, 40) || 'malecon';
      for (let attempt = 0; attempt < 8; attempt++) {
        const code = roomCode();
        const stub = roomStub(env, code);
        const res = await stub.fetch('https://room.internal/create', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ code, name, mode: body.mode, map }),
        });
        if (res.status !== 409) return withCors(res);
      }
      return jsonError('No se pudo crear la sala, inténtalo otra vez.', 503);
    }

    const match = path.match(/^\/api\/rooms\/([^/]+)\/(join|ws)$/);
    if (match) {
      const code = decodeURIComponent(match[1]).trim().toUpperCase();
      if (!CODE_RE.test(code)) return jsonError('Código de sala inválido.', 400);
      const stub = roomStub(env, code);
      if (match[2] === 'join') {
        if (request.method !== 'POST') return jsonError('Método no permitido.', 405);
        const body = await readJsonBody(request);
        if (!body) return jsonError('JSON inválido o demasiado grande.');
        const res = await stub.fetch('https://room.internal/join', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            code,
            name: body.name,
            token: typeof body.token === 'string' ? body.token.slice(0, 128) : undefined,
          }),
        });
        return withCors(res);
      }
      // WebSocket: se pasa la petición tal cual al Durable Object de la sala.
      if (request.method !== 'GET') return jsonError('Método no permitido.', 405);
      return stub.fetch(new Request('https://room.internal/ws' + url.search, request));
    }

    return jsonError('Ruta no encontrada.', 404);
  },

  // Cron (cada minuto): revisa órdenes USDT pendientes contra la cadena BSC.
  async scheduled(event, env, ctx) {
    ctx.waitUntil(
      bankStub(env).fetch('https://bank.internal/internal/check-pending', { method: 'POST' })
        .catch(() => {})
    );
  },
};

function roomStub(env, code) {
  // locationHint 'enam' (este de Norteamérica): cerca de Cuba/Miami para
  // menos lag. Es una pista, no una garantía de ubicación.
  return env.ROOMS.get(env.ROOMS.idFromName(code), { locationHint: 'enam' });
}
async function withCors(res) {
  const headers = new Headers(res.headers);
  for (const [k, v] of Object.entries(CORS_HEADERS)) headers.set(k, v);
  return new Response(await res.text(), { status: res.status, headers });
}

/* ---------------- Durable Object: una sala ---------------- */
export class Room {
  constructor(ctx, env) {
    this.ctx = ctx;
    this.env = env;
    this.room = null;
    this.ctx.blockConcurrencyWhile(async () => {
      this.room = (await this.ctx.storage.get('room')) || null;
    });
  }

  async save() {
    if (this.room) await this.ctx.storage.put('room', this.room);
    await this.scheduleAlarm();
  }

  async scheduleAlarm() {
    if (!this.room) return;
    const deadlines = [];
    if (!this.room.started) deadlines.push(this.room.lastActivity + ROOM_IDLE_MS);
    for (const p of Object.values(this.room.players)) {
      if (!p.connected && p.disconnectedAt) deadlines.push(p.disconnectedAt + RECONNECT_GRACE_MS);
    }
    if (deadlines.length) {
      await this.ctx.storage.setAlarm(Math.max(Date.now() + 1000, Math.min(...deadlines)));
    } else {
      await this.ctx.storage.deleteAlarm().catch(() => {});
    }
  }

  publicPlayer(p) {
    return {
      id: p.id, name: p.name, ready: p.ready, host: p.id === this.room.hostId,
      team: p.team, connected: p.connected, hp: p.hp,
    };
  }
  playerList() {
    return Object.values(this.room.players).map((p) => this.publicPlayer(p));
  }
  roomState(youId) {
    return {
      type: 'room_state', code: this.room.code, mode: this.room.mode, map: this.room.map,
      hostId: this.room.hostId, started: this.room.started, seed: this.room.seed,
      you: youId || null, players: this.playerList(),
    };
  }

  assignTeam() {
    const size = MODES[this.room.mode];
    const counts = new Map();
    for (const p of Object.values(this.room.players)) {
      counts.set(p.team, (counts.get(p.team) || 0) + 1);
    }
    for (let t = 0; ; t++) if ((counts.get(t) || 0) < size) return t;
  }

  async addPlayer(name) {
    const token = randomHex(24);
    const player = {
      id: randomHex(6),
      tokenHash: await hashToken(token),
      name, ready: false, hp: 100, connected: false, disconnectedAt: null,
      team: this.assignTeam(), joinedAt: Date.now(),
    };
    this.room.players[player.id] = player;
    return { player, token };
  }

  async findByToken(token) {
    if (typeof token !== 'string' || !token) return null;
    const hash = await hashToken(token);
    return Object.values(this.room.players).find((p) => p.tokenHash === hash) || null;
  }

  send(ws, obj) {
    try { ws.send(JSON.stringify(obj)); } catch { /* socket ya cerrado */ }
  }
  broadcast(obj, exceptId) {
    const text = JSON.stringify(obj);
    for (const ws of this.ctx.getWebSockets()) {
      const att = ws.deserializeAttachment() || {};
      if (att.playerId && att.playerId !== exceptId) {
        try { ws.send(text); } catch { /* socket ya cerrado */ }
      }
    }
  }
  socketsOf(playerId) {
    return this.ctx.getWebSockets().filter(
      (ws) => (ws.deserializeAttachment() || {}).playerId === playerId
    );
  }

  // Quita un jugador, migra el anfitrión y limpia la sala si queda vacía.
  async removePlayer(playerId, notify) {
    if (!this.room || !this.room.players[playerId]) return;
    delete this.room.players[playerId];
    const remaining = Object.values(this.room.players);
    if (remaining.length === 0) {
      this.room = null;
      await this.ctx.storage.deleteAll();
      await this.ctx.storage.deleteAlarm().catch(() => {});
      return;
    }
    if (this.room.hostId === playerId) {
      const next = remaining.find((p) => p.connected) || remaining[0];
      this.room.hostId = next.id;
    }
    this.room.lastActivity = Date.now();
    await this.save();
    if (notify) {
      this.broadcast({ type: 'player_left', playerId, hostId: this.room.hostId });
    }
  }

  async fetch(request) {
    const url = new URL(request.url);

    if (url.pathname === '/create' && request.method === 'POST') {
      if (this.room) return jsonError('Esa sala ya existe.', 409);
      const body = await readJsonBody(request);
      if (!body || !CODE_RE.test(body.code || '')) return jsonError('Código inválido.');
      const name = cleanName(body.name);
      if (!name) return jsonError('Nombre inválido.');
      if (!MODES[body.mode]) return jsonError('Modo inválido: solo, duo o squad.');
      const now = Date.now();
      this.room = {
        code: body.code, mode: body.mode, map: cleanShort(body.map, 40) || 'malecon',
        hostId: null, started: false, seed: null,
        createdAt: now, lastActivity: now, players: {},
      };
      const { player, token } = await this.addPlayer(name);
      this.room.hostId = player.id;
      await this.save();
      return json({
        code: this.room.code, playerId: player.id, token, host: true,
        mode: this.room.mode, map: this.room.map, players: this.playerList(),
        wsPath: `/api/rooms/${this.room.code}/ws`,
      }, 201);
    }

    if (url.pathname === '/join' && request.method === 'POST') {
      if (!this.room) return jsonError('Sala no encontrada. Revisa el código.', 404);
      const body = await readJsonBody(request);
      if (!body) return jsonError('JSON inválido o demasiado grande.');

      // Reconexión con token (también sirve si la partida ya empezó).
      if (body.token) {
        const old = await this.findByToken(body.token);
        if (old) {
          if (!old.connected && old.disconnectedAt &&
              Date.now() - old.disconnectedAt > RECONNECT_GRACE_MS && this.room.started) {
            await this.removePlayer(old.id, true);
            return jsonError('Se acabó el tiempo para reconectar.', 410);
          }
          this.room.lastActivity = Date.now();
          await this.save();
          return json({
            code: this.room.code, playerId: old.id, token: body.token,
            host: old.id === this.room.hostId, mode: this.room.mode, map: this.room.map,
            started: this.room.started, seed: this.room.seed, players: this.playerList(),
            wsPath: `/api/rooms/${this.room.code}/ws`,
          });
        }
      }

      if (this.room.started) return jsonError('La partida ya empezó.', 409);
      const name = cleanName(body.name);
      if (!name) return jsonError('Nombre inválido.');
      if (Object.keys(this.room.players).length >= ROOM_CAPACITY) {
        return jsonError('Sala llena.', 409);
      }
      const { player, token } = await this.addPlayer(name);
      this.room.lastActivity = Date.now();
      await this.save();
      this.broadcast({ type: 'player_joined', player: this.publicPlayer(player) });
      return json({
        code: this.room.code, playerId: player.id, token, host: false,
        mode: this.room.mode, map: this.room.map, players: this.playerList(),
        wsPath: `/api/rooms/${this.room.code}/ws`,
      });
    }

    if (url.pathname === '/ws' && request.method === 'GET') {
      if ((request.headers.get('Upgrade') || '').toLowerCase() !== 'websocket') {
        return jsonError('Se esperaba un WebSocket.', 426);
      }
      if (!this.room) return jsonError('Sala no encontrada. Revisa el código.', 404);
      const player = await this.findByToken(url.searchParams.get('token') || '');
      if (!player) return jsonError('Token inválido.', 403);
      if (this.room.started && !player.connected && player.disconnectedAt &&
          Date.now() - player.disconnectedAt > RECONNECT_GRACE_MS) {
        await this.removePlayer(player.id, true);
        return jsonError('Se acabó el tiempo para reconectar.', 410);
      }

      const pair = new WebSocketPair();
      const [client, server] = Object.values(pair);
      // Hibernación: el objeto puede dormir entre mensajes sin cortar la
      // conexión, y eso cuida la cuota del plan gratis.
      this.ctx.acceptWebSocket(server);
      server.serializeAttachment({
        playerId: player.id, win: 0, count: 0,
        stateWin: 0, stateCount: 0, shootWin: 0, shootCount: 0,
      });

      // Si el mismo jugador tenía otro socket abierto, se cierra el viejo.
      for (const old of this.socketsOf(player.id)) {
        if (old !== server) { try { old.close(1000, 'reemplazado'); } catch {} }
      }

      player.connected = true;
      player.disconnectedAt = null;
      this.room.lastActivity = Date.now();
      await this.save();
      this.send(server, this.roomState(player.id));
      this.broadcast({ type: 'player_joined', player: this.publicPlayer(player) }, player.id);
      return new Response(null, { status: 101, webSocket: client });
    }

    return jsonError('Ruta no encontrada.', 404);
  }

  rateOk(att, winKey, countKey, max) {
    const now = Date.now();
    if (now - att[winKey] >= 1000) { att[winKey] = now; att[countKey] = 0; }
    att[countKey] += 1;
    return att[countKey] <= max;
  }

  async webSocketMessage(ws, message) {
    if (!this.room) return;
    const att = ws.deserializeAttachment() || {};
    const player = this.room.players[att.playerId];
    if (!player) { try { ws.close(1008, 'jugador no válido'); } catch {} return; }

    if (typeof message !== 'string' || message.length > MAX_MSG_BYTES) {
      this.send(ws, { type: 'error', message: 'Mensaje demasiado grande.' });
      return;
    }
    if (!this.rateOk(att, 'win', 'count', MAX_MSGS_PER_SEC)) {
      ws.serializeAttachment(att);
      if (att.count === MAX_MSGS_PER_SEC + 1) {
        this.send(ws, { type: 'error', message: 'Demasiados mensajes, baja el ritmo.' });
      }
      return;
    }

    let msg;
    try { msg = JSON.parse(message); } catch {
      ws.serializeAttachment(att);
      this.send(ws, { type: 'error', message: 'JSON inválido.' });
      return;
    }
    if (!msg || typeof msg.type !== 'string') {
      ws.serializeAttachment(att);
      this.send(ws, { type: 'error', message: 'Falta el tipo de mensaje.' });
      return;
    }
    this.room.lastActivity = Date.now(); // en memoria; se guarda con la próxima mutación

    switch (msg.type) {
      case 'ping':
        this.send(ws, { type: 'pong', t: isNum(msg.t) ? msg.t : null, serverTime: Date.now() });
        break;

      case 'set_ready': {
        player.ready = msg.ready === true;
        await this.save();
        this.broadcast({ type: 'player_ready', playerId: player.id, ready: player.ready });
        break;
      }

      case 'start_match': {
        if (this.room.hostId !== player.id) {
          this.send(ws, { type: 'error', message: 'Solo el anfitrión puede iniciar.' });
          break;
        }
        if (this.room.started) {
          this.send(ws, { type: 'error', message: 'La partida ya empezó.' });
          break;
        }
        this.room.started = true;
        const seedBuf = new Uint32Array(1);
        crypto.getRandomValues(seedBuf);
        this.room.seed = seedBuf[0];
        for (const p of Object.values(this.room.players)) {
          p.hp = 100; p.lastPos = null; p.lastShootAt = 0;
        }
        await this.save();
        this.broadcast({
          type: 'match_started', seed: this.room.seed, mode: this.room.mode,
          map: this.room.map, players: this.playerList(),
        });
        break;
      }

      case 'player_state': {
        if (!this.room.started) break; // estado solo en partida; se descarta en silencio
        if (!this.rateOk(att, 'stateWin', 'stateCount', MAX_STATE_PER_SEC)) break;
        if (!isNum(msg.x) || !isNum(msg.y) || !isNum(msg.z)) break;
        const px = clamp(msg.x, -1000, 1000);
        const py = clamp(msg.y, -100, 500);
        const pz = clamp(msg.z, -1000, 1000);
        // Anti-teletransporte: salto horizontal imposible = estado ignorado
        // (no se difunde ni actualiza la posicion de referencia). Tras 2 s
        // sin estado aceptado se acepta como nueva referencia para no
        // dejar a un jugador legitimo bloqueado por un pico de red.
        const nowState = Date.now();
        const prev = player.lastPos;
        if (prev && nowState - prev.t < 2000) {
          const dt = Math.max(0, (nowState - prev.t) / 1000);
          const salto = Math.hypot(px - prev.x, pz - prev.z);
          if (salto > MAX_SPEED * dt + 3) break;
        }
        player.lastPos = { x: px, y: py, z: pz, t: nowState };
        this.broadcast({
          type: 'player_state', playerId: player.id,
          x: px, y: py, z: pz,
          rot: isNum(msg.rot) ? clamp(msg.rot, -Math.PI * 2, Math.PI * 2) : 0,
          hp: player.hp, // la vida la manda el servidor, no el cliente
          weapon: cleanShort(msg.weapon, 32), action: cleanShort(msg.action, 32),
        }, player.id);
        break;
      }

      case 'shoot': {
        if (!this.room.started) {
          this.send(ws, { type: 'error', message: 'La partida no ha empezado.' });
          break;
        }
        if (!this.rateOk(att, 'shootWin', 'shootCount', MAX_SHOOTS_PER_SEC)) break;
        const target = this.room.players[msg.targetId];
        if (!target || target.id === player.id) {
          this.send(ws, { type: 'error', message: 'Objetivo inválido.' });
          break;
        }
        if (target.team === player.team && this.room.mode !== 'solo') {
          this.send(ws, { type: 'error', message: 'Es de tu equipo.' });
          break;
        }
        const weapon = cleanShort(msg.weapon, 32) || 'default';
        if (player.hp <= 0 || target.hp <= 0) {
          this.send(ws, { type: 'error', message: 'Ese jugador ya está fuera.' });
          break;
        }
        // Cadencia minima del arma (con margen por red): sin rafagas
        // imposibles. Cambiar de arma pide 350 ms de equipado, para que
        // alternar AWM/otra no salte la cadencia lenta del AWM.
        const nowShoot = Date.now();
        const minGap = player.lastShootWeapon && player.lastShootWeapon !== weapon
          ? 350
          : (60000 / (WEAPON_RPM[weapon] || WEAPON_RPM.default)) * 0.6;
        if (player.lastShootAt && nowShoot - player.lastShootAt < minGap) break;
        // Alcance segun las posiciones que el servidor recibio de ambos.
        // Margen: accesorio de alcance del cliente (x1,25) + latencia.
        const a = player.lastPos;
        const b = target.lastPos;
        if (!a || !b || nowShoot - a.t > POS_FRESH_MS || nowShoot - b.t > POS_FRESH_MS) {
          this.send(ws, { type: 'error', message: 'Sin posición reciente para validar el tiro.' });
          break;
        }
        const dist = Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z);
        const maxDist = (WEAPON_RANGE[weapon] ?? WEAPON_RANGE.default) * 1.3 + 2;
        if (dist > maxDist) {
          this.send(ws, { type: 'error', message: 'Fuera de alcance del arma.' });
          break;
        }
        player.lastShootAt = nowShoot;
        player.lastShootWeapon = weapon;
        const damage = WEAPON_DAMAGE[weapon] || WEAPON_DAMAGE.default;
        target.hp = Math.max(0, target.hp - damage);
        await this.save();
        this.broadcast({
          type: 'hit', shooterId: player.id, targetId: target.id,
          weapon, damage, hp: target.hp, dead: target.hp <= 0,
        });
        break;
      }

      default:
        this.send(ws, { type: 'error', message: 'Tipo de mensaje no conocido: ' + msg.type.slice(0, 40) });
    }
    ws.serializeAttachment(att);
  }

  async webSocketClose(ws) {
    await this.handleDisconnect(ws);
  }
  async webSocketError(ws) {
    await this.handleDisconnect(ws);
  }

  async handleDisconnect(ws) {
    if (!this.room) return;
    const att = ws.deserializeAttachment() || {};
    const player = this.room.players[att.playerId];
    if (!player) return;
    // Si el jugador ya reconectó con otro socket, este cierre no cuenta.
    const others = this.socketsOf(player.id).filter((s) => s !== ws);
    if (others.length > 0) return;

    if (!this.room.started) {
      await this.removePlayer(player.id, true);
      return;
    }
    // En partida: gracia de 60 s para reconectar con el mismo token.
    player.connected = false;
    player.disconnectedAt = Date.now();
    this.room.lastActivity = Date.now();
    await this.save();
    this.broadcast({ type: 'player_disconnected', playerId: player.id });
  }

  async alarm() {
    if (!this.room) return;
    const now = Date.now();

    // Sala sin empezar y abandonada: cerrar y borrar.
    if (!this.room.started && now - this.room.lastActivity > ROOM_IDLE_MS) {
      for (const ws of this.ctx.getWebSockets()) {
        try { ws.close(1001, 'sala cerrada por inactividad'); } catch {}
      }
      this.room = null;
      await this.ctx.storage.deleteAll();
      await this.ctx.storage.deleteAlarm().catch(() => {});
      return;
    }

    // Jugadores cuya gracia de reconexión venció.
    let changed = false;
    for (const p of Object.values(this.room.players)) {
      if (!p.connected && p.disconnectedAt && now - p.disconnectedAt > RECONNECT_GRACE_MS) {
        changed = true;
        await this.removePlayer(p.id, true);
        if (!this.room) return; // la sala quedó vacía y se limpió
      }
    }
    if (!changed) await this.scheduleAlarm();
  }
}

/* ---------------- Recargas USDT BEP20 automáticas ----------------
 * Cuentas + saldo de Coronas + órdenes en un Durable Object global (Bank,
 * SQLite). El vigilante lee Transfer del contrato USDT BEP20 vía RPC
 * público de BSC y acredita una sola vez por TXID+logIndex.
 * La dirección de cobro sale de env.USDT_BEP20_ADDRESS: sin ella no se
 * crean órdenes (nunca se inventa una dirección).
 */
const USDT_CONTRACT = '0x55d398326f99059ff775485246999027b3197955';
const TRANSFER_TOPIC = '0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef';
const DEFAULT_BSC_RPC = 'https://bsc-dataseed.binance.org/';
const ORDER_TTL_MS = 30 * 60 * 1000;
const ADDRESS_RE = /^0x[0-9a-fA-F]{40}$/;
const PACKAGES = [
  { id: 'coronas_100', crowns: 100, bonus: 0, priceUsdt: '0.99' },
  { id: 'coronas_310', crowns: 310, bonus: 30, priceUsdt: '2.99' },
  { id: 'coronas_520', crowns: 520, bonus: 80, priceUsdt: '4.99' },
  { id: 'coronas_1060', crowns: 1060, bonus: 200, priceUsdt: '9.99' },
  { id: 'coronas_2180', crowns: 2180, bonus: 500, priceUsdt: '19.99' },
  { id: 'coronas_5600', crowns: 5600, bonus: 1500, priceUsdt: '49.99' },
];

function paymentAddress(env) {
  const a = typeof env.USDT_BEP20_ADDRESS === 'string' ? env.USDT_BEP20_ADDRESS.trim() : '';
  return ADDRESS_RE.test(a) ? a.toLowerCase() : null;
}
function bankStub(env) {
  return env.BANK.get(env.BANK.idFromName('bank'), { locationHint: 'enam' });
}
async function bankFetch(env, path, init = {}) {
  const res = await bankStub(env).fetch('https://bank.internal' + path, init);
  return withCors(res);
}
// Rutas de cuentas/órdenes; devuelve null si la ruta no es de pagos.
async function paymentsRoute(request, env, path) {
  const auth = { Authorization: request.headers.get('Authorization') || '' };
  if (path === '/api/packages' && request.method === 'GET') {
    return json({
      packages: PACKAGES.map((p) => ({ ...p, totalCrowns: p.crowns + p.bonus, currency: 'USDT', network: 'BEP20' })),
      paymentsConfigured: !!paymentAddress(env),
    });
  }
  if (path === '/api/accounts' && request.method === 'POST') {
    const body = await readJsonBody(request);
    if (!body) return jsonError('JSON inválido o demasiado grande.');
    return bankFetch(env, '/accounts', {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ name: body.name }),
    });
  }
  if ((path === '/api/accounts/me' || path === '/api/accounts/me/balance') && request.method === 'GET') {
    return bankFetch(env, '/me', { headers: auth });
  }
  if (path === '/api/orders' && request.method === 'POST') {
    const body = await readJsonBody(request);
    if (!body) return jsonError('JSON inválido o demasiado grande.');
    return bankFetch(env, '/orders', {
      method: 'POST', headers: { 'Content-Type': 'application/json', ...auth },
      body: JSON.stringify({ packageId: body.packageId }),
    });
  }
  const m = path.match(/^\/api\/orders\/([A-Za-z0-9-]+)(\/check)?$/);
  if (m && ((request.method === 'GET' && !m[2]) || (request.method === 'POST' && m[2]))) {
    return bankFetch(env, '/orders/' + encodeURIComponent(m[1]) + (m[2] || ''), {
      method: request.method, headers: auth,
    });
  }
  return null;
}

export class Bank {
  constructor(ctx, env) {
    this.ctx = ctx;
    this.env = env;
    this.sql = ctx.storage.sql;
    this.sql.exec(`CREATE TABLE IF NOT EXISTS accounts(
      player_id TEXT PRIMARY KEY, token_hash TEXT UNIQUE NOT NULL,
      name TEXT NOT NULL, crowns INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL)`);
    this.sql.exec(`CREATE TABLE IF NOT EXISTS orders(
      id TEXT PRIMARY KEY, player_id TEXT NOT NULL, package_id TEXT NOT NULL,
      crowns INTEGER NOT NULL, amount_wei TEXT NOT NULL, amount_usdt TEXT NOT NULL,
      address TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'pending',
      created_at INTEGER NOT NULL, expires_at INTEGER NOT NULL,
      created_block INTEGER, tx_hash TEXT, log_index INTEGER, paid_at INTEGER)`);
    this.sql.exec(`CREATE TABLE IF NOT EXISTS credits(
      tx_key TEXT PRIMARY KEY, order_id TEXT NOT NULL, player_id TEXT NOT NULL,
      crowns INTEGER NOT NULL, created_at INTEGER NOT NULL)`);
    this.sql.exec(`CREATE TABLE IF NOT EXISTS meta(key TEXT PRIMARY KEY, value TEXT)`);
  }

  rpcUrl() { return this.env.BSC_RPC_URL || DEFAULT_BSC_RPC; }
  minConfirmations() {
    const n = parseInt(this.env.USDT_MIN_CONFIRMATIONS || '12', 10);
    return Number.isFinite(n) && n >= 1 ? Math.min(n, 100) : 12;
  }
  async rpc(method, params) {
    const res = await fetch(this.rpcUrl(), {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }),
    });
    if (!res.ok) throw new Error('RPC HTTP ' + res.status);
    const data = await res.json();
    if (data.error) throw new Error('RPC: ' + (data.error.message || 'error'));
    return data.result;
  }
  async headBlock() { return parseInt(await this.rpc('eth_blockNumber', []), 16); }

  async accountFromAuth(request) {
    const m = (request.headers.get('Authorization') || '').match(/^Bearer\s+(.+)$/i);
    if (!m) return null;
    const hash = await hashToken(m[1].trim());
    const rows = [...this.sql.exec('SELECT * FROM accounts WHERE token_hash = ?', hash)];
    return rows[0] || null;
  }
  publicAccount(a) {
    return { playerId: a.player_id, name: a.name, crowns: a.crowns, createdAt: a.created_at };
  }
  publicOrder(o) {
    return {
      orderId: o.id, playerId: o.player_id, packageId: o.package_id,
      crowns: o.crowns, amountUsdt: o.amount_usdt, currency: 'USDT', network: 'BEP20',
      address: o.address, status: o.status, createdAt: o.created_at,
      expiresAt: o.expires_at, txHash: o.tx_hash, paidAt: o.paid_at,
    };
  }
  expireOrders(now = Date.now()) {
    this.sql.exec("UPDATE orders SET status='expired' WHERE status='pending' AND expires_at <= ?", now);
  }

  async fetch(request) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (path === '/accounts' && request.method === 'POST') {
      const body = await readJsonBody(request);
      const name = body && cleanName(body.name);
      if (!name) return jsonError('Nombre inválido.');
      const token = randomHex(32);
      const tokenHash = await hashToken(token);
      for (let i = 0; i < 10; i++) {
        const playerId = 'CR-' + roomCode();
        try {
          this.sql.exec('INSERT INTO accounts(player_id, token_hash, name, crowns, created_at) VALUES(?,?,?,?,?)',
            playerId, tokenHash, name, 0, Date.now());
          const a = [...this.sql.exec('SELECT * FROM accounts WHERE player_id = ?', playerId)][0];
          return json({ ...this.publicAccount(a), token }, 201);
        } catch (e) { if (!/UNIQUE/i.test(e.message)) throw e; }
      }
      return jsonError('No se pudo crear la cuenta.', 503);
    }

    if (path === '/me' && request.method === 'GET') {
      const a = await this.accountFromAuth(request);
      if (!a) return jsonError('Token inválido.', 403);
      return json(this.publicAccount(a));
    }

    if (path === '/orders' && request.method === 'POST') {
      const a = await this.accountFromAuth(request);
      if (!a) return jsonError('Token inválido.', 403);
      const address = paymentAddress(this.env);
      if (!address) {
        return json({ type: 'error', code: 'payment_not_configured',
          message: 'Falta configurar la dirección de cobro USDT (USDT_BEP20_ADDRESS).' }, 503);
      }
      const body = await readJsonBody(request);
      const pkg = body && PACKAGES.find((p) => p.id === body.packageId);
      if (!pkg) return jsonError('Paquete inválido.');
      this.expireOrders();
      // Monto único entre órdenes pendientes: precio + sufijo de 0.0001..0.0099
      // (ej. 2.9917). Hasta 99 órdenes pendientes por paquete a la vez.
      const baseWei = BigInt(Math.round(parseFloat(pkg.priceUsdt) * 100)) * 10n ** 16n;
      const used = new Set([...this.sql.exec("SELECT amount_wei FROM orders WHERE status='pending'")]
        .map((r) => r.amount_wei));
      let amountWei = null;
      for (let i = 0; i < 200; i++) {
        const buf = new Uint16Array(1); crypto.getRandomValues(buf);
        const suffix = BigInt(1 + (buf[0] % 99));
        const candidate = baseWei + suffix * 10n ** 14n;
        if (!used.has(candidate.toString())) { amountWei = candidate; break; }
      }
      if (!amountWei) return jsonError('No se pudo generar un monto único.', 503);
      const whole = amountWei / 10n ** 18n;
      const frac = (amountWei % 10n ** 18n).toString().padStart(18, '0').replace(/0+$/, '');
      const amountUsdt = whole.toString() + (frac ? '.' + frac : '');
      let createdBlock = null;
      try { createdBlock = await this.headBlock(); } catch { /* el vigilante escanea desde meta */ }
      const now = Date.now();
      const id = 'ORD-' + randomHex(8).toUpperCase();
      this.sql.exec(`INSERT INTO orders(id, player_id, package_id, crowns, amount_wei, amount_usdt,
        address, status, created_at, expires_at, created_block) VALUES(?,?,?,?,?,?,?,?,?,?,?)`,
        id, a.player_id, pkg.id, pkg.crowns + pkg.bonus, amountWei.toString(), amountUsdt,
        address, 'pending', now, now + ORDER_TTL_MS, createdBlock);
      const o = [...this.sql.exec('SELECT * FROM orders WHERE id = ?', id)][0];
      return json(this.publicOrder(o), 201);
    }

    const m = path.match(/^\/orders\/([A-Za-z0-9-]+)(\/check)?$/);
    if (m) {
      const a = await this.accountFromAuth(request);
      if (!a) return jsonError('Token inválido.', 403);
      if (m[2] && request.method === 'POST') await this.checkPending().catch(() => {});
      this.expireOrders();
      const o = [...this.sql.exec('SELECT * FROM orders WHERE id = ?', m[1])][0];
      if (!o || o.player_id !== a.player_id) return jsonError('Orden no encontrada.', 404);
      const fresh = [...this.sql.exec('SELECT * FROM accounts WHERE player_id = ?', a.player_id)][0];
      return json({ ...this.publicOrder(o), crownsBalance: fresh.crowns });
    }

    if (path === '/internal/check-pending' && request.method === 'POST') {
      const result = await this.checkPending();
      return json({ ok: true, ...result });
    }
    return jsonError('Ruta no encontrada.', 404);
  }

  // Vigilante: escanea Transfer hacia la dirección de cobro y acredita.
  async checkPending() {
    this.expireOrders();
    const pending = [...this.sql.exec("SELECT * FROM orders WHERE status='pending' ORDER BY created_at")];
    if (!pending.length) return { pending: 0, credited: 0 };
    const address = paymentAddress(this.env);
    if (!address) return { pending: pending.length, credited: 0, error: 'payment_not_configured' };

    const head = await this.headBlock();
    const safeHead = head - this.minConfirmations() + 1;
    if (safeHead < 0) return { pending: pending.length, credited: 0 };
    const meta = [...this.sql.exec("SELECT value FROM meta WHERE key='last_scanned_block'")][0];
    let from = meta ? parseInt(meta.value, 10) + 1
      : Math.min(...pending.map((o) => o.created_block ?? safeHead));
    if (from > safeHead) return { pending: pending.length, credited: 0 };
    const to = Math.min(safeHead, from + 1999); // trozos de 2000 bloques (límites RPC)

    const logs = await this.rpc('eth_getLogs', [{
      address: USDT_CONTRACT,
      fromBlock: '0x' + from.toString(16),
      toBlock: '0x' + to.toString(16),
      topics: [TRANSFER_TOPIC, null, '0x' + '0'.repeat(24) + address.slice(2)],
    }]);

    let credited = 0;
    for (const log of logs || []) {
      if (log.removed) continue;
      const valueWei = BigInt(log.data).toString();
      const order = pending.find((o) => o.amount_wei === valueWei && o.address === address);
      if (!order) continue;
      const txKey = (log.transactionHash || '').toLowerCase() + ':' + parseInt(log.logIndex, 16);
      // Idempotente: credits.tx_key es PRIMARY KEY y todo va en una transacción.
      const did = this.ctx.storage.transactionSync(() => {
        const current = [...this.sql.exec('SELECT status FROM orders WHERE id = ?', order.id)][0];
        if (!current || current.status !== 'pending') return false;
        try {
          this.sql.exec('INSERT INTO credits(tx_key, order_id, player_id, crowns, created_at) VALUES(?,?,?,?,?)',
            txKey, order.id, order.player_id, order.crowns, Date.now());
        } catch (e) { if (/UNIQUE/i.test(e.message)) return false; throw e; }
        this.sql.exec("UPDATE orders SET status='paid', tx_hash=?, log_index=?, paid_at=? WHERE id=?",
          log.transactionHash, parseInt(log.logIndex, 16), Date.now(), order.id);
        this.sql.exec('UPDATE accounts SET crowns = crowns + ? WHERE player_id = ?',
          order.crowns, order.player_id);
        return true;
      });
      if (did) credited++;
    }
    this.sql.exec("INSERT INTO meta(key, value) VALUES('last_scanned_block', ?) ON CONFLICT(key) DO UPDATE SET value=excluded.value",
      String(to));
    return { pending: pending.length, credited, scannedFrom: from, scannedTo: to };
  }
}
