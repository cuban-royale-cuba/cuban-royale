# CUBAN ROYALE — APK 3D (Godot 4.3)

Proyecto en motor 3D real (Godot 4.3, renderer Mobile), sin assets de pago.
Todo el mundo y los personajes se generan por código con primitivas,
materiales, iluminación con sombras y cielo procedural.

## Qué incluye esta fase
- **Lobby** con el arte de referencia aprobado de fondo: Coronas, Monedas,
  Tienda, Ruletas, Pase Reparto, Misiones, Salas, Ajustes y Descargas,
  mapas, Solo/Dúo/Escuadra y botón JUGAR.
- **Partida 3D en el Malecón**: calle, muro, mar turquesa con shader de
  olas, casas de colores con balcones y portales, palmas, farolas,
  almendrones, máquina tienda, cajas/barriles, caja con paracaídas,
  silueta del Morro y pared de zona.
- **Repartero** detallado por código: corona dorada con gemas, gorra al
  revés con franja, gafas naranjas, cadenas con dije, tatuajes, camisa
  abierta, short azul con palmeras, medias a rayas, tenis de colores,
  mochila y **AKM de madera/metal** (culata, guardamanos, cargador curvo,
  miras, correa). Animaciones de correr/idle por código.
- **Jugabilidad**: joystick táctil, arrastrar para mirar, botón FUEGO,
  salto, recarga, trazadoras, fogonazo, 9 bots con skins/nombres que
  persiguen y disparan, HUD con vida, munición, vivos/bajas y minimapa.
- **Centro de ruletas**: Reparto (giro gratis diario), Oro (Monedas),
  Corona (premium, pity: legendaria asegurada en el giro 30) y Varadero
  (evento). Probabilidades visibles, duplicados → fichas, premios
  acreditados al saldo guardado. Sin dinero real.
- **Ajustes**: calidad Suave/Estándar/Alta (MSAA y escala de render) para
  teléfonos modestos.

## Peso y paquetes (como Free Fire)
- **APK base: ~29 MB** (arm64, firma debug). Lo esencial va dentro:
  lobby, personaje principal, armas básicas y Malecón esencial.
  El motor Godot es la mayor parte del peso; el contenido propio es ~2 MB.
- El resto va en **paquetes PCK descargables** solo con permiso del
  jugador, mostrando megas antes y aviso de datos móviles, con caché en
  `user://packs/` y opción de borrar (panel Ajustes y Descargas):
  Sierra Maestra ~18 MB, Viñales ~14 MB, Varadero ~16 MB,
  Juraguá ~15 MB, skins/emotes ~25 MB, eventos ~10 MB, sonidos ~8 MB
  (estimados; aún no existen, falta conectar el servidor de recursos).
- **Parches pequeños**: actualizaciones como PCK de parche montados con
  `ProjectSettings.load_resource_pack()`, sin bajar la APK completa.
- Texturas JPG comprimidas (ETC2/ASTC al importar) y materiales/modelos
  reutilizados por código para no repetir peso.

## Compilar la APK (en la nube)
Toolchain en `../toolchain/` (Godot 4.3, JDK 17, Android SDK 34,
plantillas de exportación y keystore debug).

```bash
cd ~/workspace/cuban-royale
export JAVA_HOME=$PWD/toolchain/jdk
export PATH=$JAVA_HOME/bin:$PATH
./toolchain/Godot_v4.3-stable_linux.x86_64 --headless --path godot --import
./toolchain/Godot_v4.3-stable_linux.x86_64 --headless --path godot \
  --export-debug "Android" ../cuban-royale-debug.apk
BT=toolchain/android-sdk/build-tools/34.0.0
$BT/zipalign -f -p 4 cuban-royale-debug.apk /tmp/aligned.apk
$BT/apksigner sign --ks toolchain/debug.keystore --ks-pass pass:android \
  --key-pass pass:android --out cuban-royale-debug.apk /tmp/aligned.apk
$BT/apksigner verify cuban-royale-debug.apk
```

Capturas reales del motor (Xvfb + OpenGL):
```bash
xvfb-run -a ./toolchain/Godot_v4.3-stable_linux.x86_64 --path godot \
  --resolution 1280x720 --rendering-driver opengl3 -- --shot=lobby
# --shot=game | --shot=ruletas
```

## v2 personajes (2026-12-20, sin publicar)
- Personajes rehechos estilo caricatura colorida: proporciones battle
  royale (cabeza/torso presentes), brazos y piernas articulados
  (codo/rodilla), texturas procedurales (camisa y short con palmeras,
  tatuajes con nota musical, mochila turquesa con emblema), cadenas con
  eslabones y dije isla, gorra al reves con visera roja y parche bandera,
  gafas oscuras con reflejo naranja, corona mayor, tenis chunky y AKM
  1.28x agarrada con las dos manos (apuntar/correr) con retroceso.
- Camara de juego mas cercana y sobre el hombro (spring 4.9, FOV 58).
- Rendimiento: piezas chicas y detalles de edificios/palmas sin sombra
  ni dibujo a lo lejos (visibility_range).
- APK: `../cuban-royale-debug-v2.apk` (versionCode 2, 0.2.0); la v1 queda
  intacta como `cuban-royale-debug.apk` y `cuban-royale-debug-v1.apk`.
- Capturas reales: `capturas/partida-v2.jpg` (tres cuartos) y
  `capturas/juego-v2.jpg` (vista normal corriendo). En captura se usa
  escala 3D 0.65 sin MSAA (nube sin GPU); en el telefono va completo.

## Honestidad visual
Esto ya es 3D real con sombras y materiales, pero **no iguala los renders
de IA** de referencia: los personajes son estilizados de primitivas, no
modelos esculpidos con texturas pintadas. Para acercarse a Free Fire
faltan modelos 3D con rig/animaciones profesionales, texturas por
personaje/mapa y sonidos.

## Siguiente
1. Probar la APK en el Android del usuario (rendimiento/joystick).
2. Modelos y animaciones mejores; mapas restantes como paquetes PCK.
3. Conectar online Cloudflare (salas con código) y recargas USDT.
4. Servidor de paquetes/parches y firma release.

## v3 personajes + armas + ajustes + mapas (2026-12-20, sin publicar)
- Personajes: proporciones menos de bloques, cara completa (ojos tras gafas
  naranjas translucidas, cejas, nariz, labios/dientes, barba, pelo con
  mechones), manos con dedos sobre empunadura y guardamanos, ropa con
  texturas procedurales por skin (repartero, guajira floral/trenzas,
  marinero a rayas/bandana/panuelo, Juragua chaleco/casco, neon, playero),
  animaciones idle/correr/disparar con retroceso/recargar/saltar/agacharse.
- Arsenal (scripts/weapons.gd): AKM, M4, MP40, escopeta de corredera,
  doble canon, AWM, SVD, pistola potente, machete cubano, granada con
  explosion de area y pared de cobertura. Modelos distintos, dano/
  cadencia/alcance/retroceso/dispersion propios, 2 armas intercambiables
  (boton ⇄ o Q), HUD con icono/nombre/skin/municion/reserva, loot en mapa
  y cajas, accesorios (mira, silenciador, cargador, empunadura) y skins
  de arma (dorada, neon, Varadero) que cambian modelo y estadisticas.
  Bots con armas y skins variadas; su dano depende del arma.
- Ajustes (scripts/settings.gd + ajustes.gd): sensibilidad general,
  camara, al apuntar y miras 2x/4x/8x, tamano del boton de disparo,
  giroscopio opcional, HUD personalizable (mover/tamano/opacidad,
  3 perfiles, restablecer), texturas Suave/Media/Maxima, calidad general,
  sombras, antialias, escala de resolucion, distancia de vision, modo
  automatico (incluye bajar escala si el FPS real cae), FPS 30/60/90/120,
  contador FPS/ping opcional y FOV. Guardado en user://cuban_royale.cfg.
- Mapas jugables (scripts/maps.gd): Malecon, Sierra Maestra (rio, puente,
  selva, cabanas, montanas, torres de vigia), Vinales (mogotes, bohios,
  casa de tabaco, campo de tabaco, palmas, laguna), Varadero (playa, mar,
  hoteles, sombrillas, muelle, piscina) y Juragua (cupula, torres de
  enfriamiento, Ciudad Nuclear, contenedores, grua, carretera, bahia).
  Cada uno con loot, tienda, caja con paracaidas, zona, cobertura, bots
  y minimapa propio. Los mapas son procedurales y caben en la APK base;
  el manifiesto de paquetes por mapa con MB visibles se mantiene para
  cuando se dividan texturas/modelos pesados en PCK descargables.
- APK: ../cuban-royale-debug-v3.apk (versionCode 3, 0.3.0, firmada debug);
  v1/v2 intactas. Capturas reales *-v3.jpg en capturas/ (frente, espaldas,
  escuadra, arsenal, ajustes y los 5 mapas). Captura en nube sin GPU a
  escala 0.65 sin MSAA; en el telefono manda la pantalla de ajustes.

## APK universal ARM32+ARM64, Android 6+ (2026-12-20)

`../cuban-royale-debug-v3-universal.apk` (53.250.326 bytes, versionCode 3 / 0.3.0):
preset con `architectures/armeabi-v7a=true` y `architectures/arm64-v8a=true`.
Godot 4.3 no deja fijar Min SDK sin Gradle Build y exige minSdk >= 24 para el
renderer "mobile" (error de exportación literal), así que el manifiesto binario
se ajustó de minSdkVersion 21 a 23 tras exportar, con zipalign y firma debug.
Verificado: apksigner verify OK (v1/v2/v3), aapt/aapt2 badging sdkVersion 23,
targetSdk 34, y librerías lib/armeabi-v7a/ + lib/arm64-v8a/ dentro del APK.
Salvedad: el renderer mobile usa Vulkan (Android 7+ en la práctica); en un
Android 6 sin Vulkan puede instalar pero no arrancar. Soporte real de Android 6
pediría cambiar a renderer Compatibility (OpenGL ES 3.0) y re-verificar visuales.

## v4 Compatibility / Android 6 real (2026-12-20, sin publicar)
- Renderer cambiado de Mobile (Vulkan) a **Compatibility (OpenGL ES 3.0)**:
  `rendering_method="gl_compatibility"` tambien en `.mobile`, features
  "GL Compatibility". Asi arranca en Android 6 sin Vulkan.
- Ajustes visuales: glow desactivado (no soportado en Compatibility en
  Godot 4.3), compensado con saturacion 1.24 y exposicion 1.12; sombras
  direccionales a 2 splits (mas barato en telefonos viejos). MSAA 3D si
  esta soportado en Compatibility, el ajuste de antialias sigue valido.
  Shader del mar, niebla, cielo procedural y ajustes de color funcionan.
- APK: `../cuban-royale-debug-v4-universal.apk` (53.250.326 bytes,
  versionCode 4 / 0.4.0, universal armeabi-v7a + arm64-v8a, minSdk 23
  parcheado en manifiesto binario + zipalign + firma debug, igual que v3).
  Verificado: apksigner v1/v2/v3 OK, badging sdkVersion 23 / target 34,
  native-code arm64-v8a + armeabi-v7a, uses-gl-es 0x30000 y **sin**
  uses-feature de Vulkan (la v3 universal si lo declaraba).
- Capturas reales Compatibility: `capturas/lobby-v4.jpg` y
  `capturas/partida-v4.jpg` (modos --shot=lobby4 / --shot=game4).
  Se ve practicamente igual que v3; FPS 2 en captura es la nube sin GPU.
- Pendiente: probar en un Android 6/7 real (arranque, joystick, FPS).
