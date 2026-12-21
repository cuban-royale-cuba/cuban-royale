/*
 * Prueba de recargas USDT con RPC de BSC simulado (inyectable vía BSC_RPC_URL).
 * Levanta: mock RPC + wrangler dev con dirección de prueba + otro sin dirección.
 * Uso: npm run test:payments
 */
import { spawn } from 'node:child_process';
import http from 'node:http';
import fs from 'node:fs';

const TEST_ADDRESS = '0x1111111111111111111111111111111111111111'; // solo prueba local
let head = 1000;
let logs = [];
const mock = http.createServer((req, res) => {
  let body = '';
  req.on('data', (c) => (body += c));
  req.on('end', () => {
    const { method, params, id } = JSON.parse(body || '{}');
    let result = null;
    if (method === 'eth_blockNumber') result = '0x' + head.toString(16);
    if (method === 'eth_getLogs') {
      const from = parseInt(params[0].fromBlock, 16);
      const to = parseInt(params[0].toBlock, 16);
      result = logs.filter((l) => {
        const b = parseInt(l.blockNumber, 16);
        return b >= from && b <= to;
      });
    }
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ jsonrpc: '2.0', id, result }));
  });
});
await new Promise((r) => mock.listen(8791, '127.0.0.1', r));

const children = [];
function startWrangler(port, vars) {
  const dir = `/tmp/cr-pay-test-${port}-${Date.now()}`;
  fs.mkdirSync(dir, { recursive: true });
  const args = ['dev', '--port', String(port), '--inspector-port', String(port + 1000), '--persist-to', dir];
  for (const v of vars) args.push('--var', v);
  const child = spawn('./node_modules/.bin/wrangler', args, { stdio: ['ignore', 'ignore', 'pipe'] });
  child.stderr.on('data', (d) => process.stderr.write(`[wrangler ${port}] ${d}`));
  children.push(child);
  return `http://127.0.0.1:${port}`;
}
const BASE = startWrangler(8788, [
  `USDT_BEP20_ADDRESS:${TEST_ADDRESS}`,
  'BSC_RPC_URL:http://127.0.0.1:8791',
  'USDT_MIN_CONFIRMATIONS:12',
]);
const BASE_NOADDR = startWrangler(8789, ['BSC_RPC_URL:http://127.0.0.1:8791']);

let failures = 0;
const check = (label, cond) => {
  console.log((cond ? '  OK  ' : 'FALLO ') + label);
  if (!cond) failures++;
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function waitHealth(base) {
  for (let i = 0; i < 60; i++) {
    try {
      const r = await fetch(base + '/health');
      if (r.ok) return await r.json();
    } catch {}
    await sleep(1000);
  }
  throw new Error('wrangler no arrancó en ' + base);
}
async function call(base, method, path, body, token) {
  const res = await fetch(base + path, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: 'Bearer ' + token } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  return { status: res.status, data: await res.json().catch(() => ({})) };
}
function usdtToWei(s) {
  const [w, f = ''] = s.split('.');
  return BigInt(w) * 10n ** 18n + BigInt((f + '0'.repeat(18)).slice(0, 18));
}

try {
  const health = await waitHealth(BASE);
  check('health con pagos configurados', health.paymentsConfigured === true);
  await waitHealth(BASE_NOADDR);

  const pkgs = await call(BASE, 'GET', '/api/packages');
  check('paquetes con precios USDT del juego', pkgs.data.packages?.length === 6 &&
    pkgs.data.packages[1].priceUsdt === '2.99' && pkgs.data.packages[1].totalCrowns === 340);

  const acc = await call(BASE, 'POST', '/api/accounts', { name: 'Jugador1' });
  check('cuenta creada con ID CR-XXXXXX y token', acc.status === 201 &&
    /^CR-[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{6}$/.test(acc.data.playerId) && !!acc.data.token);
  check('saldo inicial 0', acc.data.crowns === 0);
  const token = acc.data.token;

  const badAuth = await call(BASE, 'GET', '/api/accounts/me/balance', null, 'token-malo');
  check('token malo -> 403', badAuth.status === 403);

  const order = await call(BASE, 'POST', '/api/orders', { packageId: 'coronas_310' }, token);
  check('orden creada pendiente', order.status === 201 && order.data.status === 'pending');
  check('monto único con sufijo (2.99xxxx)', /^2\.99\d+$/.test(order.data.amountUsdt) &&
    order.data.amountUsdt !== '2.99');
  check('orden trae dirección BEP20 y expiración', order.data.address === TEST_ADDRESS &&
    order.data.network === 'BEP20' && order.data.expiresAt > order.data.createdAt);

  const order2 = await call(BASE, 'POST', '/api/orders', { packageId: 'coronas_310' }, token);
  check('segunda orden con monto distinto', order2.data.amountUsdt !== order.data.amountUsdt);

  const before = await call(BASE, 'POST', `/api/orders/${order.data.orderId}/check`, {}, token);
  check('sin pago sigue pendiente y saldo 0', before.data.status === 'pending' && before.data.crownsBalance === 0);

  // Simular Transfer confirmado del monto exacto hacia la dirección de cobro
  const wei = usdtToWei(order.data.amountUsdt);
  logs = [{
    address: '0x55d398326f99059ff775485246999027b3197955',
    topics: [
      '0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef',
      '0x' + '0'.repeat(24) + '2222222222222222222222222222222222222222',
      '0x' + '0'.repeat(24) + TEST_ADDRESS.slice(2),
    ],
    data: '0x' + wei.toString(16).padStart(64, '0'),
    blockNumber: '0x' + (1005).toString(16),
    transactionHash: '0x' + 'ab'.repeat(32),
    logIndex: '0x0',
    removed: false,
  }];
  head = 1020; // bloque 1005 ya tiene >=12 confirmaciones

  const paid = await call(BASE, 'POST', `/api/orders/${order.data.orderId}/check`, {}, token);
  check('pago confirmado acredita 340 Coronas', paid.data.status === 'paid' && paid.data.crownsBalance === 340);
  check('orden guarda TXID', paid.data.txHash === '0x' + 'ab'.repeat(32));

  const again = await call(BASE, 'POST', `/api/orders/${order.data.orderId}/check`, {}, token);
  const balance = await call(BASE, 'GET', '/api/accounts/me/balance', null, token);
  check('repetir la revisión no duplica', again.data.crownsBalance === 340 && balance.data.crowns === 340);

  // Sin dirección configurada: la orden responde que falta configurar
  const acc2 = await call(BASE_NOADDR, 'POST', '/api/accounts', { name: 'SinDireccion' });
  const noAddr = await call(BASE_NOADDR, 'POST', '/api/orders', { packageId: 'coronas_100' }, acc2.data.token);
  check('sin USDT_BEP20_ADDRESS -> 503 payment_not_configured',
    noAddr.status === 503 && noAddr.data.code === 'payment_not_configured');
} finally {
  for (const c of children) c.kill('SIGTERM');
  mock.close();
}
console.log(failures === 0 ? '\nTODO VERDE' : `\n${failures} FALLO(S)`);
process.exit(failures === 0 ? 0 : 1);
