# CUBAN ROYALE — servidor de salas en Cloudflare (gratis, sin tarjeta)

Servidor online por **salas con código** para Solo / Dúo / Escuadra, adaptado
del servidor Node de `../online-server/` a **Cloudflare Workers + Durable
Objects**, para alojarlo en el plan gratis de Cloudflare (sin tarjeta, sin
VPS propia):

- **Un Durable Object por sala** (clase `Room`, backend **SQLite**, que es el
  que entra en el plan gratis), con pista de ubicación `enam` (este de
  Norteamérica, cerca de Cuba/Miami) para menos lag.
- **WebSockets con API de hibernación** (`ctx.acceptWebSocket`): el objeto
  puede dormir entre mensajes sin cortar las conexiones, y eso cuida la
  cuota gratuita.
- Mensajes JSON cortos y `player_state` pensado a **~10 veces/segundo** por
  cliente, para gastar pocos datos móviles y poca cuota.
- CORS abierto (`*`) para que el juego web y la APK (WebView) puedan crear y
  unirse a salas desde cualquier origen.

> Estado: código listo y probado en local con `wrangler dev`.
> **Todavía no está desplegado** en ninguna cuenta.

## Despliegue (cuando se decida)

Requiere Node.js 18+ y una cuenta gratuita de Cloudflare (no pide tarjeta
para el plan Workers Free).

```bash
cd cloudflare-server
npm install            # instala wrangler como dependencia local
npx wrangler login     # abre el navegador; entra con la cuenta del dueño
npm run deploy         # publica el Worker "cuban-royale-rooms"
```

Al desplegar, Wrangler imprime la dirección pública, algo como
`https://cuban-royale-rooms.<subdominio>.workers.dev`. Esa es la base que hay
que poner en el juego:

- HTTP: `https://cuban-royale-rooms.<subdominio>.workers.dev`
- WebSocket: `wss://cuban-royale-rooms.<subdominio>.workers.dev/api/rooms/<CODIGO>/ws?token=<token>`

Para probar en local sin cuenta:

```bash
npx wrangler dev --port 8787   # servidor local en http://127.0.0.1:8787
npm test                       # prueba de integración con 2 clientes simulados
```

## Protocolo

### HTTP

| Ruta | Cuerpo | Respuesta |
|---|---|---|
| `GET /health` | — | `{ok, service, time}` |
| `POST /api/rooms` | `{name, mode, map}` | `201 {code, playerId, token, host:true, mode, map, players, wsPath}` |
| `POST /api/rooms/:code/join` | `{name}` (o `{token}` para reconectar) | `{code, playerId, token, host:false, mode, map, players, wsPath}` |
| `GET /api/rooms/:code/ws?token=...` | — | WebSocket (upgrade) |

`mode`: `solo` | `duo` | `squad`. El código de sala son 6 caracteres
legibles sin ambiguos (`0/O/1/I/L` no se usan) y no distingue mayúsculas al
unirse. Errores: JSON `{type:"error", message}` con su código HTTP
(400 datos inválidos, 403 token inválido, 404 sala no encontrada,
409 sala llena/partida empezada, 410 reconexión vencida).

### WebSocket (JSON)

Cliente → servidor:

| Mensaje | Campos | Notas |
|---|---|---|
| `set_ready` | `ready` (bool) | Listo / no listo en el lobby |
| `start_match` | — | Solo el anfitrión; genera la semilla común |
| `player_state` | `x,y,z,rot,weapon,action` | Enviar ~10/s; el servidor reenvía con su `hp` |
| `shoot` | `targetId, weapon` | El servidor calcula daño y vida |
| `ping` | `t` (opcional) | Medir latencia |

Servidor → cliente:

| Mensaje | Campos |
|---|---|
| `room_state` | `code, mode, map, hostId, started, seed, you, players[]` (al conectar/reconectar) |
| `player_joined` | `player` |
| `player_left` | `playerId, hostId` (si el anfitrión se va, pasa a otro) |
| `player_disconnected` | `playerId` (en partida; 60 s para volver con el token) |
| `player_ready` | `playerId, ready` |
| `match_started` | `seed, mode, map, players[]` — misma semilla para todos |
| `player_state` | igual que el del cliente, más `playerId` y `hp` del servidor |
| `hit` | `shooterId, targetId, weapon, damage, hp, dead` |
| `error` | `message` |
| `pong` | `t, serverTime` |

Cada jugador en `players[]`: `{id, name, ready, host, team, connected, hp}`.
Equipos por orden de llegada (Solo=1, Dúo=2, Escuadra=4), capacidad
**20 humanos** por sala; los huecos los llenan los bots en el cliente con la
semilla. Fuego amigo bloqueado en Dúo/Escuadra. El token se guarda hasheado
(SHA-256) en el Durable Object, nunca en claro.

Ejemplo mínimo en el juego (web/APK):

```js
const BASE = 'https://cuban-royale-rooms.<subdominio>.workers.dev';
const res = await fetch(BASE + '/api/rooms', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ name: 'Jugador1', mode: 'squad', map: 'malecon' }),
});
const room = await res.json();
console.log('Pasa este código:', room.code);
const ws = new WebSocket(BASE.replace('https', 'wss') + room.wsPath + '?token=' + room.token);
ws.onmessage = (e) => console.log(JSON.parse(e.data));
```

## Validación y límites incluidos

- Nombre 1–20 caracteres; modo y mapa validados; coordenadas acotadas.
- Cuerpo HTTP y mensajes WebSocket máximo 16 KB.
- Ritmo por conexión: 40 mensajes/s en total, 15 `player_state`/s,
  15 disparos/s. El exceso se descarta.
- Solo el anfitrión inicia; no se puede unir a una partida empezada
  (salvo reconexión con token dentro de los 60 s).
- Salas vacías se borran; salas sin empezar y sin actividad por 30 minutos
  se limpian solas (alarma del Durable Object). El estado de la sala vive
  en el almacenamiento SQLite del objeto, así que sobrevive a la
  hibernación y a reinicios del Worker.

## Límites del plan gratis (a tener en cuenta)

Cifras del plan Workers Free consultadas en diciembre de 2026; verificar en
el panel de Cloudflare antes de abrirlo al público, porque pueden cambiar:

- **100.000 peticiones/día** en Workers y en Durable Objects. En
  Durable Objects, **20 mensajes WebSocket entrantes cuentan como
  1 petición**; los salientes y los ping de control no cuentan.
  Estimación con `player_state` a 10/s por jugador:
  una escuadra de 4 humanos ≈ 40 mensajes/s ≈ 2 peticiones/s
  (≈ 7.200/hora, unas 13 horas de partida de escuadra al día);
  una sala llena de 20 humanos ≈ 200 mensajes/s ≈ 10 peticiones/s
  (≈ 36.000/hora, unas 2–3 horas al día). Sobra para validar con amigos;
  si pega, el salto es Workers Paid (5 USD/mes) o bajar el ritmo de estado.
- **Duración de Durable Objects**: 13.000 GB-s/día en gratis. Con la
  hibernación, el objeto solo «despierta» al llegar mensajes.
- Sin tarjeta y sin servidor que mantener; si se agota la cuota diaria,
  Cloudflare corta hasta el día siguiente (no cobra de sorpresa en Free).

## Limitaciones de este MVP

- Sin emparejamiento público: solo salas con código, a propósito. (Las
  cuentas de jugador existen para saldo/recargas, ver sección USDT.)
- La posición la declara cada cliente (validada en rango, no simulada):
  suficiente para jugar con amigos, no para ranking público anti-trampa.
  El daño y la vida sí los manda el servidor.
- WebSocket/TCP, no UDP: algo más de lag con mala conexión, a cambio de
  funcionar en cualquier red y en WebView.
- Antes de abrirlo al público: límite de creación de salas por IP,
  nombres reservados/cuentas y revisión anti-trampa.

## Recargas automáticas USDT BEP20

Cuentas de jugador, saldo de Coronas en servidor y órdenes USDT que se
acreditan solas al confirmarse el pago en BSC. Persistencia en un Durable
Object global `Bank` (SQLite: `accounts`, `orders`, `credits`), migración
`v2`. Las salas no cambian.

### Configurar la dirección de cobro (obligatorio para vender)

Sin dirección **no se crean órdenes**: la API responde `503
{code:"payment_not_configured"}`. Nunca hay una dirección inventada en el
código. Al desplegar, el dueño pone su dirección USDT **BEP20** (red BSC)
como variable del Worker:

```bash
npx wrangler deploy --var USDT_BEP20_ADDRESS:0xTU_DIRECCION_REAL_BEP20
```

o en el panel de Cloudflare: Worker → Settings → Variables →
`USDT_BEP20_ADDRESS`. Opcionales: `BSC_RPC_URL` (por defecto el RPC público
`https://bsc-dataseed.binance.org/`) y `USDT_MIN_CONFIRMATIONS` (def. 12).

### Cómo funciona

1. El cliente crea cuenta una vez y guarda `playerId` + `token` (el token se
   guarda hasheado SHA-256 en servidor; perderlo = perder la cuenta, aún no
   hay recuperación).
2. Al recargar, el servidor crea una orden con **monto único**: precio del
   paquete + sufijo de 0.0001–0.0099 (ej. `2.9917` USDT). Ese sufijo
   identifica la orden; el jugador debe enviar el monto **exacto** a la
   dirección, en red **BEP20**, antes de que expire (30 minutos).
3. Un **cron cada minuto** (y el endpoint `check` cuando el cliente lo
   pide) escanea `eth_getLogs` del contrato USDT BEP20
   `0x55d398326f99059fF775485246999027B3197955`, evento `Transfer` hacia la
   dirección de cobro, en trozos de 2000 bloques y solo hasta el bloque con
   las confirmaciones mínimas.
4. Si el monto coincide con una orden pendiente, acredita las Coronas en
   una transacción SQLite con clave única `TXID:logIndex`: **nunca acredita
   dos veces**, aunque el cron y el cliente revisen a la vez.
5. Órdenes vencidas pasan a `expired`; un pago tardío o con monto distinto
   no acredita solo (soporte manual por WhatsApp con el TXID).

Paquetes (precios actuales del juego): 100👑 $0.99 · 310+30 $2.99 ·
520+80 $4.99 · 1060+200 $9.99 · 2180+500 $19.99 · 5600+1500 $49.99.

### API de pagos (para conectar el cliente)

Autenticación: cabecera `Authorization: Bearer <token>` en todo salvo
crear cuenta y listar paquetes.

| Ruta | Cuerpo | Respuesta |
|---|---|---|
| `GET /api/packages` | — | `{packages:[{id,crowns,bonus,totalCrowns,priceUsdt,currency,network}], paymentsConfigured}` |
| `POST /api/accounts` | `{name}` | `201 {playerId:"CR-XXXXXX", name, crowns:0, token}` |
| `GET /api/accounts/me` · `GET /api/accounts/me/balance` | — | `{playerId, name, crowns}` |
| `POST /api/orders` | `{packageId}` | `201 {orderId, packageId, crowns, amountUsdt, currency:"USDT", network:"BEP20", address, status:"pending", createdAt, expiresAt}` o `503 payment_not_configured` |
| `GET /api/orders/:id` | — | orden + `crownsBalance` |
| `POST /api/orders/:id/check` | — | fuerza revisión en cadena y devuelve orden + `crownsBalance` |

`status`: `pending` → `paid` (con `txHash`, `paidAt`) o `expired`.
Flujo en el cliente: crear cuenta al primer arranque → guardar token →
`POST /api/orders` → mostrar dirección + monto exacto + red BEP20 →
consultar `GET /api/orders/:id` cada ~10 s (o `check`) hasta `paid` →
refrescar saldo con `GET /api/accounts/me/balance`.

### Pruebas locales

```bash
npm test               # salas (con wrangler dev en :8787)
npm run test:payments  # pagos: levanta RPC simulado + wrangler dev solo
```

`test-payments.mjs` inyecta un RPC falso vía `BSC_RPC_URL`, simula un
`Transfer` confirmado del monto exacto y verifica acreditación única,
no-duplicado al repetir, y el `503` sin dirección configurada.

### Límites de pagos (MVP)

- Hasta **99 órdenes pendientes por paquete** a la vez (sufijos únicos);
  sobra para validar, ampliar sufijo si pega.
- RPC público gratuito: puede limitar `eth_getLogs` si hay muchas órdenes;
  se puede poner un RPC propio en `BSC_RPC_URL` sin tocar código.
- El cron de 1 minuto + 12 confirmaciones de BSC ≈ acreditación en
  1–2 minutos típicos. El cliente puede forzar con `check`.
- Sin recuperación de cuenta, sin reembolsos automáticos, sin CUP/saldo
  automático (esos siguen por WhatsApp/aprobación manual).
- Antes de vender en serio: límite de creación de cuentas/órdenes por IP,
  precios finales aprobados por el dueño y prueba con un pago real pequeño.
