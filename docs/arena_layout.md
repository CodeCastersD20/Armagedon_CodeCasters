# Layout de la Arena — Coliseo Infernal (`#51`)

Documento de diseño de nivel del Coliseo de **Armageddon**, alineado con `docs/GDD.md` (§9, §10 y §17), la escena `armagedon/scenes/World/coliseo.tscn`, el script de vestido PSX `armagedon/scripts/arena/coliseo_arena.gd` y los parámetros configurables en `armagedon/data/arena_layout.tres` (`ArenaLayoutData`).

---

## 1. Forma y medidas base

El combate transcurre en un **coliseo circular poligonal de 24 lados** de estética low-poly PSX, con suelo plano, muralla perimetral cerrada y lectura espacial inmediata desde cualquier punto.

| Parámetro | Valor | Recurso / Nodo |
|---|---|---|
| Geometría | Cilindro poligonal de `24` lados (`smooth_faces = false`) | `coliseo.tscn` → `EstructuraFija` |
| Radio jugable (suelo interior) | `25.0 m` (diámetro `50.0 m`) | `arena_layout.tres` → `playable_radius` |
| Área total del suelo | `1,963.5 m²` (`~1,885 m²` fuera del foso central) | — |
| Muralla exterior | Radio exterior `27.0 m`, grosor `2.0 m`, altura `12.0 m` | `outer_wall_radius`, `wall_height` |
| Punto focal Norte (`AgujaTrono`) | `(0, 12, -26)`, radio `5.0 m`, altura `24.0 m` | `throne_spire_position` |
| Spawn del jugador | `(0, 0.1, 15)` (zona Sur despejada mirando al Norte) | `World.tscn` → `Player` |
| Compuerta de transición de círculo | `(0, 0, 24.6)` (muralla Sur despejada) | `GateStairsTransition` |
| Foso del Mercante (`HuecoCentral`) | Centro `(0, 0, 0)`, radio `5.0 m`, radio seguro `5.4 m` | `center_hole_radius`, `center_safe_radius` |
| Anillo de coberturas | Radio `14.0 m` (`6` coberturas), pasillo mínimo `≥ 6.0 m` | `cover_ring_radius`, `min_corridor_width` |
| Portones de aparición | `4` arcos con reja a `r = 24.3 m` (diagonales NE/NO/SE/SO) | `spawn_gate_radius` |
| `SpawnPoints` reales | `(±15.2, 0.5, ±15.2)` (`r = 21.5 m`, margen ≥ `1.2 m` al muro) | `spawn_points`, `spawn_wall_margin` |
| Tope duro de enemigos simultáneos | `30` (`target_horde_enemies = 12` en horda estándar) | `max_concurrent_enemies` |

---

## 2. Diagrama cenital del Coliseo

Orientación de ejes en Godot: **Norte = `-Z`**, **Sur = `+Z`**, **Oeste = `-X`**, **Este = `+X`**. Radio interior `25 m`.

```text
                                 NORTE (-Z)
                             [ AgujaTrono (0,-26) ]
                       .-===============================-.
                  .-'   [B1]                       [B2]    '-.
               .-'   (-7.2,-21.8)                (7.2,-21.8)  '-.
            .-'  [G-NO]                                   [G-NE] '-.
          .'     (r=24.3)   * SpawnNO       SpawnNE *    (r=24.3)   '.
         /                 (-15.2,-15.2) (15.2,-15.2)                 \
        /                                                              \
       ;               [P-NO]                     [P-NE]                ;
      ;              (-10,-10)                   (10,-10)                ;
      ;                                                                  ;
     ;  [T-O]                                                      [T-E]  ;
OESTE; (-22.6,0)   [R-O]              .--.               [R-E]  (22.6,0)  ;ESTE
(-X) ; escalera   (-14,0)           /      \            (14,0)  escalera  ;(+X)
     ; + terraza   ruina           |  (0,0) |            ruina + terraza  ;
      ;                            |MERCANTE|                            ;
      ;                             \ r=5m /                             ;
       ;               [P-SO]         '--'        [P-SE]                ;
        \            (-10,10)                    (10,10)               /
         \                                                            /
          '.     [G-SO]     * SpawnSO       SpawnSE *    [G-SE]     .'
            '-.  (r=24.3) (-15.2,15.2)   (15.2,15.2)    (r=24.3) .-'
               '-.                 [JUGADOR]                  .-'
                  '-.              (0,0.1,15)              .-'
                       '-======[Transición (0,24.6)]=====-'
                                   SUR (+Z)
```

**Leyenda:**
- `[P-NO]`, `[P-NE]`: pilares monumentales completos (`pillar.fbx`, altura `~6.2 m`) que enmarcan `AgujaTrono` sin bloquear su vista desde el centro ni desde el spawn.
- `[P-SO]`, `[P-SE]`: pilares fracturados (`pillar_collapsed_01.fbx`, altura `~3.8 m`) con escombros decorativos sin colisión; abren líneas de tiro rápidas desde el spawn Sur.
- `[R-O]`, `[R-E]`: ruinas bajas laterales en `(-14, 0, 0)` (`wall_ruin.fbx`) y `(14, 0, 0)` (`pillar_collapsed_01.fbx` + `pillar_collapsed_02.fbx`), altura `~3.0–3.2 m`.
- `[T-O]`, `[T-E]`: terrazas elevadas perimetrales (`stairs_wide.fbx` + `block_half.fbx`, altura `1.3 m`) con colisión en rampa continua para subir con sprint, salto o dash sin trabarse.
- `[B1]`, `[B2]`: bordillos bajos (`block_half.fbx`, altura `1.15 m`) flanqueando `AgujaTrono` para encadenar salto, doble salto y dash aéreo.
- `[G-NE]`, `[G-NO]`, `[G-SE]`, `[G-SO]`: arcos con reja (`arch.fbx` + `arch_fence.fbx`, sin colisión) adosados a la muralla interior con luz cálida sutil sin sombras.
- `* SpawnNE/NO/SE/SO`: `Marker3D` de aparición de enemigos (`r = 21.5 m`), separados de muros, coberturas y bordillos.

---

## 3. Coberturas, movilidad y arquitectura PSX

### 3.1 Coberturas (6 obstáculos en anillo `r ≈ 14.0 m`)
- **Distribución:** 4 pilares diagonales en `(±10, 0, ±10)` (`r = 14.14 m`) y 2 ruinas laterales en `(±14, 0, 0)`.
- **Línea de visión preservada:** el eje central Norte–Sur (`X = 0`) queda completamente despejado desde el spawn del jugador `(0, 0.1, 15)` pasando por el puesto central hasta `AgujaTrono (0, 12, -26)`, y también hacia la compuerta de transición en `(0, 0, 24.6)`.
- **Colisiones simples:** cada cobertura tiene un único `BoxShape3D` en `CoberturasColision` (capa `World = 2`). Todos los escombros (`debris.fbx`), rebordes, portones y props decorativos carecen de colisión para evitar trabas al retroceder o esquivar.

### 3.2 Zonas de movilidad vertical y perimetral (4 puntos)
- **Terrazas Este y Oeste (`X = ±22.1..24.0`, `Z = 0`, altura `1.3 m`):** combinan `stairs_wide.fbx` y `block_half.fbx`. Usan una rampa inclinada única (`BoxShape3D`) en lugar de peldaños individuales para permitir desplazamiento fluido, *slide*, salto y navegación enemiga. Dejan un corredor de **`6.4 m`** respecto a las ruinas laterales (`X = ±14`).
- **Bordillos Norte (`(±7.2, 0, -21.8)`, altura `1.15 m`):** plataformas de `2.8 m × 2.8 m` alcanzables con salto básico, ideales para encadenar doble salto y dash aéreo sobre la horda sin crear callejones cerrados (abiertos por tres lados).

### 3.3 Texturizado PSX y compatibilidad con `CircleAtmosphere`
- Suelo (`tex_ground_04.png`), murallas (`tex_wall_03.png`), plintos (`tex_pillar_01.png`), escalones (`tex_stair_02.png`), herrajes (`tex_metal_01.png`) y arquitectura modular (`dungeon_map.png`) usan filtrado **`TEXTURE_FILTER_NEAREST`** y proyección triplanar en las piezas CSG.
- `CircleAtmosphere` duplica y conserva los materiales texturizados originales de cada malla CSG (incluida la cara interior `CorteMuro`) y delega el tinte de los props a `ColiseoArena.apply_circle_tint()`, evitando sobrescribir texturas al cambiar de círculo infernal.
- La ambientación añade 4 luces cálidas parpadeantes (`shadow_enabled = false`, alcance `8 m`) en los portones y un único `CPUParticles3D` ligero (`32` cenizas) sin sombras.

---

## 4. Puntos de aparición de enemigos y seguridad anti-atasco

- **Portones visuales:** 4 arcos con reja (`arch.fbx` + `arch_fence.fbx`) a `r = 24.3 m` en las diagonales NE, NO, SE y SO.
- **Marcadores de spawn (`SpawnPoints`):** ubicados hacia el interior en `(±15.2, 0.5, ±15.2)` (`r = 21.5 m`). Incluso con el desplazamiento aleatorio máximo (`SPAWN_JITTER = ±1.5 m`), cada candidato queda dentro de `r ≤ 23.62 m`, manteniendo al menos `1.38 m` libres respecto a la muralla (`r = 25.0 m`).
- **Validación centralizada (`ArenaLayoutData`):**
  - `HordeSpawner` y `BossSpawner` cargan `armagedon/data/arena_layout.tres` y validan cada posición candidata con `is_within_walkable_bounds()`, `is_clear_of_covers()` y `is_clear_of_ledges()`, además de separación mínima contra otros enemigos y el jugador.
  - Si todos los intentos con *jitter* fallan, `HordeSpawner` recurre al `SpawnPoint` base garantizado y `BossSpawner` a uno de los `spawn_points` de `arena_layout.tres`, impidiendo apariciones fuera de la muralla o incrustadas en coberturas.
  - `HordeSpawner` respeta el tope duro `mini(config.hard_cap, arena_layout.max_concurrent_enemies)` (`30` enemigos simultáneos).

---

## 5. Zona del Mercante Anónimo (`PlataformaMercader`)

- **Ubicación:** centro exacto de la arena `(0, 0, 0)`, dentro de `HuecoCentral` (radio `5.0 m`, diámetro `10.0 m`), rodeado por un reborde metálico decorativo al ras del suelo (`RebordeHuecoCentral`, sin colisión).
- **Ciclo de elevador:**
  - **En ronda (combate):** la base circular (`PlataformaMercader`, `AnimatableBody3D`) permanece sellando `HuecoCentral` al ras del suelo (`y = 0.0 m`) mientras el cuerpo del quiosco (`KioskBody`) permanece retraído bajo tierra (`y = -5.4 m`, oculto y sin colisión), dejando el centro completamente transitable y seguro.
  - **En descanso (40 s):** el quiosco octogonal asciende en `1.5 s` desde `y = -5.4 m` hasta `y = 0.0 m`, revelando al Mercante Anónimo y su puesto circular tradicional. Al terminar el descanso (o al pulsar `[N]` para saltarlo), vuelve a descender a `y = -5.4 m` empujando con suavidad al jugador fuera del mostrador si quedase en el centro.
- **Estética tradicional gótica PSX:** quiosco circular de 8 lados con base de piedra y herrajes oscuros (`tex_wall_03.png`, `tex_metal_01.png`), mostrador octogonal bajo de madera envejecida (`tex_planks_01.png`), 8 postes delgados, techo cónico de 8 caras con cornisa y remate superior, linterna interior cálida única (`#ffb861`, sin sombras) y props decorativos sin colisión (`MerchantStallProps`: barriles, cajas, cofre, velas y cajas de munición), limpiando cualquier luz o cámara embebida de los modelos FBX.
- **Interacción y exhibición 3D:** conserva intactos el área de interacción `[F]`, el aviso `[N]` de saltar descanso y los 3 aros de luz dorados alrededor del puesto (`WeaponDisplays`) que exhiben las armas ofertadas a partir del 2.º descanso.

---

## 6. Justificación de capacidad para 30 enemigos simultáneos

El layout garantiza *kiting* fluido y sin embudos incluso en el peor caso (tope duro de **30 enemigos simultáneos**):

1. **Densidad espacial amplia:** los `~1,885 m²` transitables (descontando el foso central) ofrecen **`~62.8 m²` por enemigo** con 30 enemigos activos (y `~65.4 m²` cuando la plataforma sellada está bajada en ronda). Con un diámetro típico de cápsula enemiga de `~0.9–1.2 m`, la arena soporta grandes agrupaciones sin perder líneas de escape.
2. **Corredores holgados (`≥ 6.0 m` en todo el circuito):**
   - **Anillo interior libre** (entre el reborde central `r = 5.4 m` y la cara interna de las coberturas `r ≈ 12.6 m`): **`7.2 m`** de ancho continuo.
   - **Anillo exterior libre** (entre la cara externa de las coberturas `r ≈ 15.8 m` y la muralla `r = 25.0 m`): **`9.2 m`** de ancho continuo.
   - **Paso entre terrazas E/O y ruinas laterales** (`X = ±14.8` a `X = ±21.2`): **`6.4 m`** libres.
   - **Separación entre coberturas adyacentes:** entre **`8.3 m`** (pilar diagonal a ruina lateral) y **`17.8 m`** (entre pilares Norte o Sur).
3. **Cero callejones sin salida:** todas las coberturas son exentas y las terrazas/bordillos perimetrales son bajos (`1.15–1.30 m`) y accesibles con rampa o salto normal, por lo que el jugador nunca queda atrapado en una esquina.
4. **Costo controlado en física y navegación:** el suelo usa 8 losas simples (`SueloColision`), las 6 coberturas y 4 zonas de movilidad aportan solo 12 `BoxShape3D` en un único `StaticBody3D`, y cero props decorativos tienen colisión; esto minimiza el costo de `move_and_slide()` y mantiene limpio el flujo de `EnemyManager` con 30 enemigos en pantalla.
