'use strict';
/* Prueba con dos clientes WebSocket simulados (solo librería estándar).
 * Flujo: salud HTTP -> crear sala -> unirse con código -> listo ->
 * iniciar (solo anfitrión) -> player_state cruzado -> shoot/hit -> ping/pong.
 */
const http = require('http');
const net = require('net');
const crypto = require('crypto');
const assert = require('assert');
const { createGameServer } = require('./server');

class TestClient {
  constructor(port) {
    this.port = port;
    this.buffer = Buffer.alloc(0);
    this.waiters = [];
    this.inbox = [];
  }
  connect() {
    return new Promise((resolve, reject) => {
      const key = crypto.randomBytes(16).toString('base64');
      this.socket = net.connect(this.port, '127.0.0.1', () => {
        this.socket.write(
          'GET / HTTP/1.1\r\nHost: 127.0.0.1\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n' +
          'Sec-WebSocket-Key: ' + key + '\r\nSec-WebSocket-Version: 13\r\n\r\n'
        );
      });
      let handshaken = false;
      this.socket.on('data', (chunk) => {
        if (!handshaken) {
          const idx = chunk.indexOf('\r\n\r\n');
          const head = chunk.subarray(0, idx).toString();
          assert(head.includes('101'), 'handshake debe responder 101');
          handshaken = true;
          chunk = chunk.subarray(idx + 4);
          resolve();
          if (!chunk.length) return;
        }
        this.buffer = Buffer.concat([this.buffer, chunk]);
        this.drain();
      });
      this.socket.on('error', reject);
    });
  }
  drain() {
    for (;;) {
      const buf = this.buffer;
      if (buf.length < 2) return;
      let len = buf[1] & 0x7f;
      let offset = 2;
      if (len === 126) { if (buf.length < 4) return; len = buf.readUInt16BE(2); offset = 4; }
      else if (len === 127) { if (buf.length < 10) return; len = Number(buf.readBigUInt64BE(2)); offset = 10; }
      if (buf.length < offset + len) return;
      const payload = buf.subarray(offset, offset + len).toString('utf8');
      this.buffer = buf.subarray(offset + len);
      const msg = JSON.parse(payload);
      const i = this.waiters.findIndex((w) => w.type === msg.type);
      if (i >= 0) this.waiters.splice(i, 1)[0].resolve(msg);
      else this.inbox.push(msg);
    }
  }
  send(obj) {
    const payload = Buffer.from(JSON.stringify(obj), 'utf8');
    const mask = crypto.randomBytes(4);
    let header;
    if (payload.length < 126) header = Buffer.from([0x81, 0x80 | payload.length]);
    else { header = Buffer.alloc(4); header[0] = 0x81; header[1] = 0x80 | 126; header.writeUInt16BE(payload.length, 2); }
    const masked = Buffer.from(payload);
    for (let i = 0; i < masked.length; i++) masked[i] ^= mask[i & 3];
    this.socket.write(Buffer.concat([header, mask, masked]));
  }
  waitFor(type, timeoutMs = 3000) {
    const i = this.inbox.findIndex((m) => m.type === type);
    if (i >= 0) return Promise.resolve(this.inbox.splice(i, 1)[0]);
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error('timeout esperando ' + type)), timeoutMs);
      this.waiters.push({ type, resolve: (m) => { clearTimeout(timer); resolve(m); } });
    });
  }
  close() { if (this.socket) this.socket.destroy(); }
}

function getHealth(port) {
  return new Promise((resolve, reject) => {
    http.get({ host: '127.0.0.1', port, path: '/health' }, (res) => {
      let body = '';
      res.on('data', (c) => { body += c; });
      res.on('end', () => resolve({ status: res.statusCode, json: JSON.parse(body) }));
    }).on('error', reject);
  });
}

async function main() {
  const { server } = createGameServer();
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  const port = server.address().port;
  const a = new TestClient(port); // anfitrión
  const b = new TestClient(port); // invitado
  try {
    const health = await getHealth(port);
    assert.strictEqual(health.status, 200);
    assert.strictEqual(health.json.ok, true);
    console.log('OK  GET /health ->', JSON.stringify(health.json));

    await a.connect();
    await b.connect();
    console.log('OK  dos clientes conectados por WebSocket');

    a.send({ type: 'create_room', name: 'Jugador1', mode: 'squad', map: 'malecon' });
    const created = await a.waitFor('room_created');
    assert(/^[A-Z2-9]{6}$/.test(created.code), 'código de 6 caracteres legibles');
    assert.strictEqual(created.host, true);
    assert.strictEqual(created.mode, 'squad');
    assert.strictEqual(created.players.length, 1);
    console.log('OK  room_created código=' + created.code + ' host=true');

    b.send({ type: 'join_room', code: 'XXXXXX', name: 'Fantasma' });
    const err = await b.waitFor('error');
    console.log('OK  código malo rechazado ->', err.message);

    b.send({ type: 'join_room', code: created.code.toLowerCase(), name: 'Asere' });
    const joined = await b.waitFor('room_joined');
    assert.strictEqual(joined.host, false);
    assert.strictEqual(joined.players.length, 2);
    assert.strictEqual(joined.players[0].team, joined.players[1].team, 'misma escuadra');
    const joinedNotice = await a.waitFor('player_joined');
    assert.strictEqual(joinedNotice.player.name, 'Asere');
    console.log('OK  room_joined con código (minúsculas aceptadas) + player_joined al anfitrión');

    b.send({ type: 'set_ready', ready: true });
    const ready = await a.waitFor('player_ready');
    assert.strictEqual(ready.ready, true);
    assert.strictEqual(ready.playerId, joined.playerId);
    console.log('OK  player_ready difundido');

    b.send({ type: 'start_match' });
    const startErr = await b.waitFor('error');
    console.log('OK  invitado no puede iniciar ->', startErr.message);

    a.send({ type: 'start_match' });
    const startedA = await a.waitFor('match_started');
    const startedB = await b.waitFor('match_started');
    assert.strictEqual(typeof startedA.seed, 'number');
    assert.strictEqual(startedA.seed, startedB.seed, 'misma semilla para todos');
    assert.strictEqual(startedA.players.length, 2);
    console.log('OK  match_started seed=' + startedA.seed + ' igual para ambos');

    a.send({ type: 'player_state', x: 10.5, y: 1, z: -3, rot: 1.57, hp: 100, weapon: 'akm', action: 'corriendo' });
    const stateAtB = await b.waitFor('player_state');
    assert.strictEqual(stateAtB.playerId, created.playerId);
    assert.strictEqual(stateAtB.x, 10.5);
    assert.strictEqual(stateAtB.weapon, 'akm');
    b.send({ type: 'player_state', x: 12, y: 1, z: -2, rot: -1.2, hp: 100, weapon: 'escopeta', action: 'apuntando' });
    const stateAtA = await a.waitFor('player_state');
    assert.strictEqual(stateAtA.playerId, joined.playerId);
    console.log('OK  player_state cruzado en ambos sentidos');

    // Fuego amigo bloqueado en escuadra; daño válido en solo se prueba con objetivo de otro equipo:
    a.send({ type: 'shoot', targetId: joined.playerId, weapon: 'akm' });
    const ff = await a.waitFor('error');
    console.log('OK  fuego amigo bloqueado ->', ff.message);

    const t0 = Date.now();
    a.send({ type: 'ping', t: t0 });
    const pong = await a.waitFor('pong');
    assert.strictEqual(pong.t, t0);
    console.log('OK  ping/pong, RTT local ~' + (Date.now() - t0) + ' ms');

    b.close();
    const disc = await a.waitFor('player_disconnected');
    assert.strictEqual(disc.playerId, joined.playerId);
    console.log('OK  desconexión en partida avisa y deja gracia de reconexión');

    const b2 = new TestClient(port);
    await b2.connect();
    b2.send({ type: 'join_room', code: created.code, name: 'Asere', token: joined.token });
    const rejoined = await b2.waitFor('room_joined');
    assert.strictEqual(rejoined.playerId, joined.playerId, 'recupera su jugador');
    assert.strictEqual(rejoined.started, true);
    assert.strictEqual(rejoined.seed, startedA.seed);
    console.log('OK  reconexión con token recupera jugador y semilla');
    b2.close();

    // Sala Solo aparte para probar shoot/hit con daño del servidor.
    const c = new TestClient(port);
    const d = new TestClient(port);
    await c.connect(); await d.connect();
    c.send({ type: 'create_room', name: 'SoloUno', mode: 'solo', map: 'vinales' });
    const soloRoom = await c.waitFor('room_created');
    d.send({ type: 'join_room', code: soloRoom.code, name: 'SoloDos' });
    const soloJoined = await d.waitFor('room_joined');
    await c.waitFor('player_joined');
    c.send({ type: 'start_match' });
    await c.waitFor('match_started'); await d.waitFor('match_started');
    c.send({ type: 'shoot', targetId: soloJoined.playerId, weapon: 'akm' });
    const hit = await d.waitFor('hit');
    assert.strictEqual(hit.damage, 18);
    assert.strictEqual(hit.hp, 82);
    assert.strictEqual(hit.dead, false);
    console.log('OK  shoot/hit en Solo: akm hace 18, hp 100->82 según servidor');
    c.close(); d.close();

    console.log('\nTODAS LAS PRUEBAS PASARON');
  } finally {
    a.close(); b.close();
    await Promise.race([
      new Promise((r) => server.close(r)),
      new Promise((r) => setTimeout(r, 1000)),
    ]);
  }
}

main().then(() => process.exit(0)).catch((e) => { console.error('FALLO:', e.message); process.exit(1); });
