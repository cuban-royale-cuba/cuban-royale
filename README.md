# CUBAN ROYALE

Battle royale para Android con estilo cubano original: mapas del Malecón / La Habana Vieja,
Sierra Maestra, Viñales, Varadero y Juraguá (Zona Nuclear), Solo/Dúo/Escuadra, tiendas en el
mapa, cajas de suministros, Coronas y Monedas, Pase Reparto, ruletas y salas online con código.

**Estado: proyecto en pausa** (diciembre de 2026). Este repositorio publica el código tal como quedó.

## Qué hay aquí

- `godot/` — juego en **Godot 4.3** (renderer Compatibility / OpenGL ES 3.0, Android 6+,
  universal ARM32+ARM64): scripts GDScript, escenas, `project.godot` y presets de exportación.
- `cloudflare-server/` — servidor de salas y recargas USDT para Cloudflare Workers +
  Durable Objects (plan gratis). Sin desplegar; la dirección BEP20 va como variable al desplegar.
- `online-server/` — servidor MVP de salas en Node sin dependencias.

## Nota sobre los assets

Los modelos 3D, texturas e imágenes binarias (personaje, palmas, carros, PBR, logo) **no están
en este repo**: son archivos binarios grandes y se publicará el código solamente. Las licencias
de esos assets están en `godot/assets/prueba_visual/LICENCIAS.md` (CC0 de Quaternius,
Poly Haven y similares). Sin el pack de assets el proyecto no compila tal cual; el código sirve
como referencia y base.

Sin assets, personajes, mapas ni código de Free Fire ni de Garena: todo el contenido es
original o de licencia libre.

## Licencia

Código publicado para verlo y aprender de él. Todos los derechos reservados por el autor
salvo los assets de terceros citados en LICENCIAS.md, que conservan su licencia (CC0).
