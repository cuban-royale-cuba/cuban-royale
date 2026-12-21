# Prueba visual CUBAN ROYALE — assets y licencias

Escena separada `scenes/prueba_visual.tscn` (no forma parte de la v4).
Capturas: `godot --path . res://scenes/prueba_visual.tscn -- --shot=personaje|esquina`

## Modelos (CC0 1.0, dominio público, uso comercial sin atribución)
- `personaje.glb` — «Casual Character», Quaternius (Ultimate Modular Men),
  vía Poly Pizza https://poly.pizza/m/kZ3DmIoGip — CC0. Animado (24 clips,
  incl. Idle_Gun, Run, Walk, Gun_Shoot). Recoloreado en código.
- `palma.glb` — «Palm Tree», Quaternius, vía Poly Pizza
  https://poly.pizza/m/A6cKJYFsIb — CC0.
- `carro1.glb` / `carro2.glb` — «Car», Quaternius, vía Poly Pizza
  https://poly.pizza/m/unqqkULtRU y https://poly.pizza/m/Cz6yDaUcM9 — CC0.
- `ak47.glb` — «Ak47», Quaternius, vía Poly Pizza
  https://poly.pizza/m/em1Hi9GuCv — CC0.

## Texturas PBR (CC0, Poly Haven, https://polyhaven.com/license)
- `tex/asfalto_*` — clean_asphalt (difusa/normal GL/rugosidad, 1K).
- `tex/acera_*` — concrete_pavement_03 (1K).
- `tex/pared_*` — plastered_wall_02 (1K, teñida por fachada).

## Peso
- Carpeta completa: ~3,1 MB (personaje 1,43 MB con animaciones; resto de
  modelos ~0,52 MB; texturas ~1,1 MB a 1K JPG).
- Sumarlo a la APK universal v4 (53,25 MB) la dejaría en ~56 MB aprox.
  (los GLB/JPG ya van comprimidos; Godot además comprime texturas ETC2/ASTC).

## Honestidad
- Mejora clara frente a los bloques v4 en la esquina (fachadas con balcones,
  palmas y carros reales, PBR, atardecer y sombras), pero sigue siendo
  low-poly plano: NO iguala a Free Fire ni a los renders estilo 3.
- El personaje CC0 es simple, sin textura pintada; corona/gorra/gafas/cadena/
  mochila son primitivas añadidas, ya enganchadas a los huesos Head/Chest y
  la AK47 al hueso Wrist.R (2026-12-20): siguen al cuerpo en Idle_Gun_Pointing
  y Run_Shoot, verificado en capturas prueba-personaje/corriendo/esquina.jpg.
  Agarre a una mano; la otra no llega al guardamanos.
- Kenney no permitió descarga directa sin navegador; Mixamo/Sketchfab
  piden cuenta. Quaternius + Poly Haven sí bajaron sin cuenta ni pago.

## Actualizacion 2026-12-21 (orden del usuario: la textura manda, pese lo que pese)
- Texturas PBR subidas de 1K a **2K** (Poly Haven, CC0, dl.polyhaven.org):
  `tex/asfalto_*` = clean_asphalt 2K, `tex/acera_*` = concrete_pavement_03 2K,
  `tex/pared_*` = plastered_wall_02 2K, `tex/hierba_*` = sparse_grass 2K (nueva,
  suelo Sierra/Vinales), `tex/arena_*` = sand_01 2K (nueva, suelo Varadero).
  Mapas dif + nor_gl + rough en los cinco sets.
