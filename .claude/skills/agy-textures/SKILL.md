---
name: agy-textures
description: Genera texturas, sprites e imágenes del juego con agy (Antigravity CLI, Nano Banana) y las integra en Godot. Úsala siempre que haya que crear o reemplazar una textura de modelo, atlas UV, sprite de proyectil/efecto de ataque, icono o cualquier imagen nueva de Armageddon.
---

# Texturas con agy (Nano Banana)

Regla del repo (`AGENTS.md`): **toda imagen nueva la genera `agy`**. Esta skill es el procedimiento.

## 1. Preparar
- Directorio de trabajo temporal (nunca dentro del repo): usa el scratchpad de la sesión, p. ej. `<scratchpad>/agy_<tema>/`. Ejecuta `agy` **desde ese directorio**.
- Decide el tipo de imagen y cómo se recortará:
  - **Brillo/energía/fuego/almas** → fondo negro puro; alfa por luminancia (`alpha = max(r,g,b)·1.6`).
  - **Objeto sólido** (roca, burbuja, calavera) → fondo negro puro; alfa por relleno desde los bordes (píxeles `max(rgb) < 14` conectados al borde).
  - **Se tiñe por código** (proyectil con `color` configurable) → pídelo en **gris/blanco monocromático**, sin matiz, para multiplicarlo con el color.
  - **Textura de modelo/UV** → fondo según la región del atlas (ver `~/Documentos/armagedon_sources/<modelo>/make_texture.py`); sin alfa.

## 2. Generar (prompts genéricos)
Privacidad: el prompt describe **solo el arte**. Nada de nombres de personas, del equipo, del repo, rutas ni detalles del proyecto.

```
cd <scratchpad>/agy_<tema>
agy -p "Use your image generation tool (Nano Banana) to create ONE 256x256 pixel-art game sprite, PS1 low-poly retro dark-fantasy style, centered, filling about 80% of the frame, on a PURE BLACK (#000000) background, no text, no border. Subject: <descripción>. Save it as <nombre>.png in the current directory and reply only with the file path."
```
- Varias imágenes: lanza varias llamadas en paralelo con `&` (cada una ~10–40 s) y `wait`. Si va a tardar, en segundo plano (`run_in_background`).
- Un `agy` por imagen; el nombre del archivo en snake_case.

## 3. Revisar
- **Mira la imagen** (`Read` del PNG o una hoja de contacto con Pillow) antes de usarla. Si tiene texto, bordes, fondo sucio o estilo distinto, regenera con un prompt ajustado.

## 4. Procesar (Pillow + numpy; ejecutar con `python3 -I`)
- Recorta el fondo según el tipo (§1), suaviza el borde del alfa (blur 0.8 px) y reduce a **128×128** (LANCZOS) para el aspecto PSX; en texturas de modelo respeta el tamaño de la región del atlas.
- Guarda en `armagedon/assets/textures/<zona>/<nombre>.png` (p. ej. `attacks/`). Solo el resultado final entra al repo; los originales se quedan en el scratchpad.

## 5. Integrar en Godot
- Efectos y proyectiles: usa `AttackSprite` (`scripts/Enemies/Abilities/attack_sprite.gd`): `AttackSprite.quad(size)` + `AttackSprite.material(textura, tinte)`. Quad billboard sin sombreado, `TEXTURE_FILTER_NEAREST`, mallas y materiales compartidos. Añade la constante `preload` de la textura nueva ahí. Nada de `new()` de `Mesh`/`Material` por disparo.
- Modelos: la textura va al material del `.glb` (ver `AGENTS.md`, error «Modelo GLB se ve negro con `PsxStyle`»).
- Importa dos veces (carrera de primera importación): `godot --headless --path armagedon --import --quit` ×2, y valida con `godot --headless --path armagedon --quit` sin `ERROR`/`SCRIPT ERROR`.
- Revierte reformateos ajenos que Godot haga al importar (p. ej. `git checkout armagedon/assets/shaders/psx.gdshader`).

## 6. Cierre
- `gdlint armagedon && gdformat --check armagedon`.
- En el PR indica que las texturas son **generadas por IA** (licencias: `docs/GDD.md` §13).
