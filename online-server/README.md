# CUBAN ROYALE — servidor online MVP (salas con código)

Servidor de partidas online por **salas con código** para Solo / Dúo / Escuadra,
pensado para gastar pocos datos y aguantar conexiones inestables (Cuba):
mensajes JSON cortos, el estado de cada jugador se reenvía tal cual a su sala
y se descarta si el receptor va atrasado, y quien se desconecta en partida
tiene 60 segundos para reconectar con su token sin perder su jugador.

**Sin dependencias**: solo la librería estándar de Node.js (`http` + `crypto`).
El WebSocket (RFC 6455) está implementado a mano en `server.js` — handshake,
frames de texto con máscara, fragmentación, ping/pong y cierre — así que no
hay nada que instalar.

> Estado: MVP probado en local/nube de Muse. **No está desplegado ni es
> online público todavía.**

## Cómo correrlo

Requiere Node.js 18 o superior.

```bash
cd online-server
npm start          # escucha en el puerto 8080 (o el de la variable PORT)
npm test           # prueba con clientes simulados, sin abrir puertos públicos
```

- Salud: `GET http://localhost:8080/health` → `{ok, rooms, players, uptimeSec}`
- Juego: WebSocket en la misma dirección, `ws://localhost:8080`

## Protocolo (JSON por WebSocket)

Cliente → servidor:

| Mensaje | Campos | Notas |
|---|---|---|
| `create_room` | `name`, `mode` (`solo`/`duo`/`squad`), `map` | Crea sala y te hace anfitrión |
| `join_room` | `code`, `name`, `token` (opcional) | Con `token` reconecta a tu jugador si te caíste en partida |
| `set_ready` | `ready` (bool) | Listo / no listo en el lobby |
| `start_match` | — | Solo el anfitrión; genera la semilla de partida |
| `player_state` | `x,y,z,rot,hp,weapon,action` | Posición/estado; se reenvía a la sala (enviar ~10–15 veces/seg basta) |
| `shoot` | `targetId`, `weapon` | El servidor calcula el daño y la vida restante |
| `ping` | `t` (opcional) | Para medir latencia |

Servidor → cliente:

| Mensaje | Campos |
|---|---|
| `room_created` / `room_joined` | `code, playerId, token, host, mode, map, players[]` (al reconectar también `started, seed`) |
| `player_joined` | `player` |
| `player_left` | `playerId, hostId` (si el anfitrión se va, pasa a otro) |
| `player_disconnected` | `playerId` (en partida; tiene 60 s para volver) |
| `player_ready` | `playerId, ready` |
| `match_started` | `seed, mode, map, players[]` — misma semilla para todos (loot/zona/bots iguales en cada teléfono) |
| `player_state` | igual que el del cliente, más `playerId` |
| `hit` | `shooterId, targetId, weapon, damage, hp, dead` |
| `error` | `message` |
| `pong` | `t, serverTime` |

Cada jugador en `players[]`: `{id, name, ready, host, team, connected, hp}`.
Los equipos se asignan en orden de llegada según el modo (Solo=1, Dúo=2,
Escuadra=4). Capacidad de la sala: **20 jugadores humanos**; los huecos de la
partida los llenan los bots en el cliente usando la semilla.

Ejemplo mínimo en el navegador / APK (WebView):

```js
const ws = new WebSocket('wss://tu-dominio.example');
ws.onopen = () => ws.send(JSON.stringify({type:'create_room', name:'Jugador1', mode:'squad', map:'malecon'}));
ws.onmessage = (e) => {
  const msg = JSON.parse(e.data);
  if (msg.type === 'room_created') console.log('Pasa este código:', msg.code);
};
```

## Validación y límites incluidos

- Código de sala de 6 caracteres legibles (sin `0/O/1/I/L`), único entre salas vivas.
- Nombre 1–20 caracteres; modo y mapa validados; coordenadas y vida acotadas.
- Mensaje máximo 16 KB; máximo 80 mensajes/seg y 15 disparos/seg por conexión.
- Solo el anfitrión inicia; no se puede unir a una partida ya empezada
  (salvo reconexión con token); fuego amigo bloqueado en Dúo/Escuadra.
- Salas vacías se borran al momento; salas sin empezar y sin actividad por
  30 minutos se limpian solas.

## Qué falta para desplegarlo (servidor barato cerca de Miami)

1. **Un servidor con IP pública y puertos abiertos** (una VPS pequeña en
   Miami o cerca sirve para empezar; comparar precio antes de pagar nada).
   Ojo: una VPS tras NAT sin reenvío de puertos no sirve para que los
   jugadores se conecten.
2. **Dominio + HTTPS/WSS**: el cliente debe conectar por `wss://`, no `ws://`.
   Lo más simple es poner un proxy inverso delante (Caddy consigue el
   certificado solo; Nginx + Certbot también) que pase el WebSocket a
   `localhost:8080`, y abrir solo los puertos 80/443.
3. **Servicio fijo**: correrlo con systemd (o similar) para que rearranque
   solo si se cae o reinicia la máquina, con vigilancia de `/health`.
4. **Conectar el juego**: el cliente del prototipo/APK debe hablar este
   protocolo (crear/unirse a sala, enviar `player_state`, pintar a los demás
   jugadores y usar la semilla para bots/loot/zona idénticos).
5. **Antes de abrirlo al público**: cuentas/nombres reservados, límite de
   salas por IP, registro de errores, y revisar anti-trampa (hoy el servidor
   manda en daño/vida, pero la posición la declara cada cliente).

## Limitaciones de este MVP

- Todo vive **en memoria de un solo proceso**: si el servidor se reinicia,
  las salas se pierden. No hay base de datos ni cuentas.
- Sin emparejamiento público (matchmaking): solo salas con código, a propósito.
- La posición es declarada por el cliente (validada en rango, no simulada en
  el servidor); un tramposo podría teletransportarse. Suficiente para probar
  con amigos, no para ranking público.
- WebSocket/TCP, no UDP: con mala conexión habrá algo más de lag que en un
  juego comercial, a cambio de que funcione en cualquier red y en WebView.
