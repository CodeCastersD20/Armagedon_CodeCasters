# Plan de Mejora 10/10 — Optimizaciones y Objetivo ≥30 FPS en PCs Humildes

> **Estado:** Borrador para revisión (pendiente de aprobación antes de modificar código o escenas).  
> **Nota actual (Punto 2):** `7.0 / 10` → **Objetivo:** `10 / 10`.  
> **Target de hardware:** PCs de bajos recursos / portátiles con GPU integrada (Intel HD / AMD Vega iGPU, OpenGL 3.3 / `gl_compatibility`, CPU dual-core) manteniendo **≥30 FPS estables (frame time p99 < 33.3 ms)** incluso con **30 enemigos simultáneos + habilidades + gibs + transiciones**.  
> **Documento vivo:** Este archivo en `docs/` se irá actualizando conforme se complete cada hito.

---

## 1. Diagnóstico y Presupuesto para el 10/10

Armageddon ya parte de una base excelente (`640×360` viewport stretch, `gl_compatibility`, cero *shadow maps* en combate, `EnemyManager` centralizado y `MultiMeshInstance3D` en huesos/drops/plumas). Para llegar a **10/10** hay que eliminar los 6 cuellos reales que hoy rompen el presupuesto de 33.3 ms en hardware humilde:

| Cuello Detectado | Costo Actual en Hardware Humilde | Meta 10/10 |
|---|---|---|
| **GPU — Overlays y Glow** | `SlideOverlay` y `StunOverlay` siempre `visible = true` (2× overdraw full-screen cada frame) + `glow_enabled = true` fijo en `WorldEnvironment` (cadena de mipmaps/blur HDR en iGPU) | Overlays ocultos con `visible = false` cuando `intensity <= 0.001`; `glow_enabled` configurable en `DisplayConfig` (desactivado por defecto en perfil bajo o conmutable) |
| **GPU — Luces en Transiciones** | `CatacombShaft` crea **32 `OmniLight3D`** dinámicas (excede el límite de 8 luces de OpenGL 3.3) y `GateStairsTransition` crea **11 `OmniLight3D`** | Máximo **2 `OmniLight3D`** dinámicas (siguiendo al jugador) + antorchas puramente emisivas sin luz propia |
| **GPU — Fill-rate en Combate** | `EnemyGib`: hasta `12 × 4 = 48` `GPUParticles3D` activos (~1,200 quads grandes); `Flamethrower` sin `fixed_fps`; `ExplosionFx` sin tope de luces/instancias | `EnemyGib` acotado (`MAX_ACTIVE_BURSTS = 6`, `SPRITE_MAX = 28`), `fixed_fps = 30` en `Flamethrower`/`ExplosionFx`, tope `MAX_ACTIVE = 4` en explosiones y precalentamiento de todos los shaders de habilidades/transiciones |
| **CPU/Física — Tormenta de Raycasts** | `BonePiece`: hasta **120 huesos** lanzan `intersect_ray()` en cada tick físico (**7,200 raycasts/s**) y actualizan `set_instance_transform()` incluso quietos en el suelo; `RicochetProjectile` usa máscara `0xFFFFFFFF` | `BonePiece` acotado a `60`, raycast cada 2 ticks (o suelo plano analítico), skip de `set_instance_transform()` en reposo; `RicochetProjectile` con `Weapon.HIT_MASK` (`6`) y sin `load()` en pool |
| **CPU — Simulación de Horda y Spawns** | `EnemyManager._physics_process` tiene crash en multi-kill (swap-remove), usa `.call()` dinámico y calcula $O(N^2)$ `atan2()` (~870/tick); `HordeSpawner` instancia 12 enemigos en 1 frame con doble `PsxStyle.apply()` y `find_child("HuecoCentral")` por enemigo | Fix de swap-remove + llamadas tipadas `Enemy` + `atan2` precalculado $O(N)$ + `HuecoCentral` cacheado una vez + eliminación de doble `PsxStyle.apply()` + spawn escalonado (1–2/frame) |
| **CPU — Polling de HUD y Rondas** | `HealthCounter` y `AmmoCounter` ejecutan `LocalizationManager.tf()` a 60 Hz en `_process()`; `RoundManager._process()` emite señales cada frame; `CircleAtmosphere` reconstruye `CSGCombiner3D` al cambiar de círculo | HUD 100 % por señales (`health_changed`, `weapon_changed`, `ammo_changed`, `_process` solo durante recarga); `RoundManager` emite solo al cambiar de segundo; `CircleAtmosphere` muta material compartido sin reconstruir CSG |

```mermaid
flowchart LR
    subgraph GPU["Presupuesto GPU (iGPU OpenGL 3.3)"]
        G1["Ocultar Slide/Stun ColorRects\n(-2x overdraw full-screen)"]
        G2["Glow configurable en DisplayConfig\n(-blur/mipmaps HDR)"]
        G3["CatacombShaft/GateStairs\n32/11 luces -> <=2 OmniLight3D"]
        G4["Cap EnemyGib (6) + fixed_fps=30\n+ prewarm ability/transition shaders"]
    end

    subgraph CPU["Presupuesto CPU & Fisica (Dual-Core)"]
        C1["BonePiece: 120->60, raycast/2 ticks,\nskip transform en suelo"]
        C2["EnemyManager: fix multi-kill,\ntyped calls, atan2 O(N)"]
        C3["Sin doble PsxStyle.apply() +\nspawn escalonado + sin load()"]
        C4["HUD 100% senales + RoundManager 1Hz\n+ Ricochet HIT_MASK=6"]
    end

    GPU --> Target["Objetivo: >=30 FPS estables\n(p99 < 33.3 ms con 30 enemigos)"]
    CPU --> Target
```

---

## 2. Cambios Propuestos (Por Subsistema)

### A. GPU — Overlays, Glow, Shaders y Luces en Transiciones

#### [MODIFY] `armagedon/scenes/Player/player.tscn` y `armagedon/scripts/Player/player_camera_feel.gd`
- Poner `visible = false` inicialmente en `SlideOverlay/SpeedLines` y `StunOverlay/StunRect`.
- En `PlayerCameraFeel.setup()`, `reset()`, `_update_slide_visual()` y `_update_stun_visual()`: sincronizar `_slide_lines.visible = _slide_effect_intensity > 0.001` y `_stun_rect.visible = _stun_effect_intensity > 0.001`.

#### [MODIFY] `armagedon/scripts/Settings/display_config.gd` y `armagedon/scenes/World/World.tscn`
- Añadir `glow_enabled: bool = false` (conservador para iGPUs; configurable con `set_glow_enabled(enabled: bool)` y persistido en `user://settings.cfg`) y aplicarlo automáticamente al `WorldEnvironment` activo (los shaders `moon_glow`, `fire_slash`, `feather_glow` ya generan brillo aditivo sin coste de bloom HDR).
- Desactivar `glow_enabled` por defecto en `World.tscn` (o dejar que `DisplayConfig` lo controle al entrar a escena).

#### [MODIFY] `armagedon/scripts/Rounds/Transitions/catacomb_shaft.gd`, `catacomb_torch.gd` y `gate_stairs_transition.gd`
- Añadir propiedad `enable_light: bool = false` en `CatacombTorch` (por defecto `false`, manteniendo el sprite de llama animado emisivo sin crear `OmniLight3D`).
- En `CatacombShaft` y `GateStairsTransition`: reemplazar las 32 / 11 `OmniLight3D` por **1 `OmniLight3D` cálida con parpadeo** que siga la altura del jugador (o 2 luces máximo en puntos clave), reduciendo drásticamente el costo de fragmentos y eliminando el *light popping* de OpenGL 3.3.

#### [MODIFY] `armagedon/assets/shaders/fire_slash.gdshader`, `river.gdshader`, `muzzle_flash.gdshader` y `game_flow.gd`
- `fire_slash.gdshader`: eliminar `discard` en shader aditivo (`ALBEDO = tex.rgb * tex.a * fade;`).
- `river.gdshader`: mover el cálculo de `world_pos` a `varying vec3 v_world_pos` en `vertex()` en lugar de multiplicar `INV_VIEW_MATRIX` por fragmento.
- `muzzle_flash.gdshader`: añadir `depth_draw_never, shadows_disabled`.
- Precalentar `catacomb_wall.gdshader`, `river.gdshader`, `damage_vignette.gdshader`, `burn_overlay.gdshader` y los efectos de habilidades (`ExplosionFx`, `CreepZone`, `EnemyProjectile`) durante la carga para evitar tirones en el primer uso.

---

### B. CPU/Física — `EnemyManager`, `BonePiece`, `EnemyGib` y Habilidades

#### [MODIFY] `armagedon/scripts/Enemies/enemy_manager.gd`
- **Fix crítico de crash en multi-kill:** en `_physics_process()`, tras `step_physics()` o `unregister()`, ajustar `i = mini(i - 1, _enemies.size() - 1)` y comprobar `if i >= _enemies.size(): i = _enemies.size() - 1` antes de indexar `_enemies[i]`.
- Reemplazar `enemy.call("is_dead")`, `enemy.call("step_physics", ...)` y `enemy.call("step_process", ...)` por cast seguro `var e := raw as Enemy` y llamadas tipadas directas.
- En `_apply_line_avoidance()`: precalcular `_crowd_angles: PackedFloat32Array` y `_crowd_dist_sq: PackedFloat32Array` una sola vez en $O(N)$ antes del doble bucle (de ~870 `atan2()`/tick a ≤30).
- Cachear el centro de `HuecoCentral` una vez en `EnemyManager` (exponiendo `get_center_hole_pos()`) para que los enemigos no hagan `scene.find_child("HuecoCentral")` en cada spawn.

#### [MODIFY] `armagedon/scripts/Enemies/bone_piece.gd`
- Reducir `MAX_ACTIVE` de `120` a `60`.
- Agregar `_tick_counter: int` y lanzar el raycast de colisión con el suelo cada 2 ticks físicos (con el segmento acumulado desde la última posición comprobada) o cuando `next_pos.y <= 0.35`, cortando los raycasts de física a menos de la mitad.
- En `_physics_process()`: cuando `_on_floor[i] != 0` y `_floor_timer[i] < _floor_lifetime[i]` (hueso en reposo sin encogerse), **omitir** el recálculo de `Basis.from_euler()` y `multimesh.set_instance_transform(i, ...)`.

#### [MODIFY] `armagedon/scripts/Enemies/enemy_gib.gd`
- Reducir `MAX_ACTIVE_BURSTS` (`12 → 6`), `SPRITE_MIN` (`36 → 16`), `SPRITE_MAX` (`64 → 28`) y `PARTICLE_MAX` (`24 → 16`) para proteger el *fill-rate* de iGPUs en muertes múltiples.
- Corregir el bucle post-`await` en `prewarm()` usando `Array` sin tipar + `is_instance_valid(raw)` antes de castear a `EnemyGib`.
- Evitar sobrescribir `albedo_color` global del material compartido en cada ráfaga (usar color fijo por estilo `BLOOD` / `BONES` o `instance_shader_parameters`).

#### [MODIFY] `armagedon/scripts/Enemies/Abilities/flamethrower.gd`, `explosion_fx.gd`, `enemy_projectile.gd`, `creep_zone.gd`
- Fijar `fixed_fps = 30` en los `GPUParticles3D` de `Flamethrower` y `ExplosionFx`.
- Añadir `MAX_ACTIVE = 4` en `ExplosionFx` (con reutilización limpia y limpieza de `_pool` en `_exit_tree()`), y añadir `_exit_tree()` + guard `if not _pool.has(self)` en `EnemyProjectile`, `CreepZone` y `ExplosionFx`.

#### [MODIFY] `armagedon/scripts/Enemies/enemy.gd`, `animated_enemy.gd`, `horde_spawner.gd` y `circle_atmosphere.gd`
- Eliminar la doble llamada a `PsxStyle.apply()` al spawnear `AnimatedEnemy`.
- En `HordeSpawner._fill()`: escalonar el spawn inicial de ronda (p. ej. máx. 2 enemigos por tick físico en vez de 12 en 1 frame) para evitar el tirón de arranque de ronda.
- En `CircleAtmosphere`: evitar reasignar `shape.material = material` sobre nodos `CSGPrimitive3D` (mutar un único `StandardMaterial3D.albedo_color` compartido para no forzar reconstrucción de malla/colisión CSG en caliente).

---

### C. Armas y HUD — Máscaras, Sin `load()` en Pool y 100 % Señales

#### [MODIFY] `armagedon/scripts/Weapons/ricochet_projectile.gd`, `hitscan_tracer.gd` y `weapon.gd`
- `ricochet_projectile.gd:117`: cambiar máscara `0xFFFFFFFF` → `Weapon.HIT_MASK` (`6`).
- Eliminar `load("res://scripts/Weapons/...")` en `RicochetProjectile._take_from_pool()` y `HitscanTracer._take_from_pool()`, usando `RicochetProjectile.new()` y `HitscanTracer.new()`.
- Cachear el `Array[RID]` de `_player_exclude()` en `weapon.gd` (evitar asignar array en cada disparo) y añadir `set_process(false)` cuando `data == null`.

#### [MODIFY] `armagedon/scripts/Player/counters/health_counter.gd`, `ammo_counter.gd` y `round_manager.gd`
- Migrar `HealthCounter` a señales (`player.health_changed` + `LocalizationManager.language_changed`), desactivando `_process()`.
- Migrar `AmmoCounter` a señales de `WeaponManager` (`weapon_changed`, `ammo_changed`, `reload_started`, `reload_finished`), activando `_process()` **solo** mientras un arma esté recargando.
- En `RoundManager._process()`: emitir `round_time_changed` / `rest_time_changed` únicamente cuando cambie el segundo entero (`int(timer)`) en lugar de 60 veces por segundo.

---

## 3. Plan de Verificación

### Pruebas Automatizadas (Headless)
```bash
# 1. Validación sin errores ni fugas ObjectDB/Resource
godot --headless --verbose --path armagedon --quit

# 2. Carga y simulación de main.tscn (60 frames)
godot --headless --path armagedon res://scenes/main.tscn --quit-after 60

# 3. Batería de pruebas (incluyendo test de multi-kill en EnemyManager y BonePiece)
godot --headless --path armagedon -s res://test/test_security_persistence.gd
godot --headless --path armagedon -s res://test/test_performance_stability.gd
```

### Verificación Manual (Profiler / Monitors de Godot)
1. Activar Debug (`F1`) → invocar **30 enemigos** (incluyendo Kamikazes, Lanzallamas y Esqueletos) → provocar multi-kills y comprobar que:
   - No hay crash en `EnemyManager`.
   - El *frame time* p99 se mantiene por debajo de **33.3 ms (≥30 FPS)** en `640×360` `gl_compatibility`.
2. Disparar `ElevatorTransition`, `ArenaCollapseTransition` y `GateStairsTransition` desde `F1`: confirmar iluminación suave sin *light popping* ni caídas bruscas de FPS.
3. Verificar que `HealthCounter` y `AmmoCounter` se actualizan correctamente al recibir daño, disparar, recargar, cambiar arma y cambiar de idioma.

---

## 4. Registro de Avance (Checklist Vivo)

- [ ] **A. GPU (Overlays, Glow, Luces en Transiciones y Shaders):** `Slide/Stun` ocultos en reposo, `glow_enabled` en `DisplayConfig`, ≤2 `OmniLight3D` en `CatacombShaft`/`GateStairs`, shaders pulidos y precalentados.
- [ ] **B. CPU/Física (Horda, Huesos, Gibs y Habilidades):** Fix crash multi-kill + llamadas tipadas + `atan2` $O(N)$ en `EnemyManager`, `BonePiece` optimizado, `EnemyGib` acotado, `fixed_fps = 30` en partículas, sin doble `PsxStyle.apply()`, spawn escalonado y CSG sin reconstrucción.
- [ ] **C. Armas y HUD:** Máscara `HIT_MASK` en `RicochetProjectile`, sin `load()` en pools, `HealthCounter`/`AmmoCounter` 100 % por señales y `RoundManager` a 1 Hz.
- [ ] **D. Pruebas y Verificación:** Suite headless de estabilidad/multi-kill en verde + 0 fugas/errores.
