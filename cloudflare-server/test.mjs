/*
 * Prueba de integración contra un servidor local (wrangler dev).
 * Uso:
 *   npx wrangler dev --port 8787   (en otra terminal)
 *   npm test                       (o BASE_URL=http://127.0.0.1:8787 npm test)
 * Solo usa fetch y WebSocket globales de Node 18+ (probado en Node 24).
 */
const BASE = process.env.BASE_URL || 'http://127.0.0.1:8787';
const WS_BASE = BASE.replace(/^http/, 'ws');

let failures = 0;
function check(label, cond) {
  console.log((cond ? '  OK  ' : 'FALLO ') + label);
  if (!cond) failures++;
}

async function post(path, body) {
  const res = await fetch(BASE + path, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
  return { status: res.status, data: await res.json().catch(() => ({})) };
}

class Client {
  constructor(url) {
    this.messages = [];
    this.waiters = [];
    this.ws = new WebSocket(url);
    this.ws.addEventListener('message', (e) => {
      const msg = JSON.parse(e.data);
      this.messages.push(msg);
      this.waiters = this.waiters.filter((w) => !w(msg));
    });
  }
  ready() {
    return new Promise((resolve, reject) => {
      this.ws.addEventListener('open', resolve, { once: true });
      this.ws.addEventListener('error', reject, { once: true });
    });
  }
  send(obj) { this.ws.send(JSON.stringify(obj)); }
  waitFor(type, pred = () => true, timeoutMs = 5000) {
    const found = this.messages.find((m) => m.type === type && pred(m));
    if (found) return Promise.resolve(found);
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error('timeout esperando ' + type)), timeoutMs);
      this.waiters.push((msg) => {
        if (msg.type === type && pred(msg)) {
          clearTimeout(timer);
          resolve(msg);
          return true;
        }
        return false;
      });
    });
  }
  close() { try { this.ws.close(); } catch {} }
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function main() {
  console.log('Base:', BASE);

  const health = await fetch(BASE + '/health').then((r) => r.json());
  check('GET /health ok', health.ok === true);

  // Crear sala Escuadra + unirse con código
  const created = await post('/api/rooms', { name: 'Jugador1', mode: 'squad', map: 'malecon' });
  check('POST /api/rooms crea sala (201)', created.status === 201);
  check('código de 6 caracteres legibles', /^[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{6}$/.test(created.data.code || ''));
  check('anfitrión con token y wsPath', created.data.host === true && !!created.data.token && !!created.data.wsPath);
  const code = created.data.code;

  const badJoin = await post('/api/rooms/ZZZZZZ/join', { name: 'Nadie' });
  check('unirse con código malo -> 404', badJoin.status === 404);

  const joined = await post(`/api/rooms/${code.toLowerCase()}/join`, { name: 'Asere' });
  check('POST join con código en minúsculas', joined.status === 200 && joined.data.host === false);
  check('join devuelve jugadores y token', joined.data.players?.length === 2 && !!joined.data.token);

  const host = new Client(`${WS_BASE}${created.data.wsPath}?token=${created.data.token}`);
  const guest = new Client(`${WS_BASE}${joined.data.wsPath}?token=${joined.data.token}`);
  await Promise.all([host.ready(), guest.ready()]);
  const hostState = await host.waitFor('room_state');
  check('room_state al conectar (host, 2 jugadores)', hostState.players.length === 2 && hostState.you === created.data.playerId);

  guest.send({ type: 'set_ready', ready: true });
  const readyMsg = await host.waitFor('player_ready');
  check('player_ready difundido', readyMsg.playerId === joined.data.playerId && readyMsg.ready === true);

  guest.send({ type: 'start_match' });
  const guestErr = await guest.waitFor('error');
  check('invitado no puede iniciar', /anfitrión/.test(guestErr.message));

  host.send({ type: 'start_match' });
  const [startedHost, startedGuest] = await Promise.all([
    host.waitFor('match_started'), guest.waitFor('match_started'),
  ]);
  check('match_started con la misma semilla', startedHost.seed === startedGuest.seed && startedHost.mode === 'squad');

  host.send({ type: 'player_state', x: 10, y: 1, z: -5, rot: 0.5, weapon: 'akm', action: 'run' });
  const state = await guest.waitFor('player_state');
  check('player_state cruzado con hp del servidor', state.playerId === created.data.playerId && state.x === 10 && state.hp === 100);

  // Fuego amigo bloqueado en Escuadra (ambos en el equipo 0)
  host.send({ type: 'shoot', targetId: joined.data.playerId, weapon: 'akm' });
  const ffErr = await host.waitFor('error', (m) => /equipo/.test(m.message));
  check('fuego amigo bloqueado en escuadra', !!ffErr);

  guest.send({ type: 'ping', t: 123 });
  const pong = await guest.waitFor('pong');
  check('ping/pong', pong.t === 123);

  // Desconexión en partida + reconexión con el mismo token
  guest.close();
  const disc = await host.waitFor('player_disconnected');
  check('player_disconnected al caerse en partida', disc.playerId === joined.data.playerId);
  await sleep(300);
  const guest2 = new Client(`${WS_BASE}${joined.data.wsPath}?token=${joined.data.token}`);
  await guest2.ready();
  const reState = await guest2.waitFor('room_state');
  check('reconexión con token recupera jugador y semilla',
    reState.you === joined.data.playerId && reState.started === true && reState.seed === startedHost.seed);
  guest2.close();
  host.close();

  // Sala Solo: daño calculado por el servidor (AKM = 18, hp 100 -> 82)
  const solo = await post('/api/rooms', { name: 'Solo1', mode: 'solo', map: 'vinales' });
  const soloJoin = await post(`/api/rooms/${solo.data.code}/join`, { name: 'Solo2' });
  const s1 = new Client(`${WS_BASE}${solo.data.wsPath}?token=${solo.data.token}`);
  const s2 = new Client(`${WS_BASE}${soloJoin.data.wsPath}?token=${soloJoin.data.token}`);
  await Promise.all([s1.ready(), s2.ready()]);
  await s1.waitFor('room_state');
  s1.send({ type: 'start_match' });
  await s1.waitFor('match_started');
  // Posiciones conocidas por el servidor: 10 m de distancia.
  s1.send({ type: 'player_state', x: 0, y: 1, z: 0, rot: 0, weapon: 'akm', action: 'idle' });
  s2.send({ type: 'player_state', x: 10, y: 1, z: 0, rot: 0, weapon: 'akm', action: 'idle' });
  await s1.waitFor('player_state', (m) => m.playerId === soloJoin.data.playerId);
  // Machete a 10 m: fuera de alcance, sin dano.
  s1.send({ type: 'shoot', targetId: soloJoin.data.playerId, weapon: 'machete' });
  const rangeErr = await s1.waitFor('error', (m) => /alcance/.test(m.message));
  check('machete a 10 m rechazado por alcance', !!rangeErr);
  // Teletransporte: estado a 500 m ignorado, no se difunde.
  s2.send({ type: 'player_state', x: 500, y: 1, z: 0, rot: 0, weapon: 'akm', action: 'run' });
  await sleep(300);
  check('teletransporte no difundido',
    !s1.messages.some((m) => m.type === 'player_state' && m.x === 500));
  s1.send({ type: 'shoot', targetId: soloJoin.data.playerId, weapon: 'akm' });
  const hit = await s2.waitFor('hit');
  check('shoot AKM: daño 18 y hp 82 según servidor', hit.damage === 18 && hit.hp === 82 && hit.dead === false);
  // Cadencia: segundo AWM inmediato bloqueado (34 rpm), hp queda en 12.
  await sleep(500); // equipado al cambiar de AKM a AWM
  s1.send({ type: 'shoot', targetId: soloJoin.data.playerId, weapon: 'awm' });
  const hit2 = await s2.waitFor('hit', (m) => m.weapon === 'awm');
  check('shoot AWM: daño 70 y hp 12', hit2.damage === 70 && hit2.hp === 12);
  s1.send({ type: 'shoot', targetId: soloJoin.data.playerId, weapon: 'awm' });
  await sleep(400);
  check('segundo AWM inmediato bloqueado por cadencia',
    s2.messages.filter((m) => m.type === 'hit' && m.weapon === 'awm').length === 1);
  s1.close();
  s2.close();

  // Token inválido en el WebSocket
  const bad = await fetch(`${BASE}/api/rooms/${code}/ws?token=malo`, {
    headers: { Upgrade: 'websocket' },
  }).catch(() => null);
  check('token inválido rechazado', !bad || bad.status === 403);

  console.log(failures === 0 ? '\nTODO VERDE' : `\n${failures} FALLO(S)`);
  process.exit(failures === 0 ? 0 : 1);
}

main().catch((e) => {
  console.error('Error en la prueba:', e.message);
  process.exit(1);
});
