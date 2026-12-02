# Plan de Mejora 10/10 — Seguridad, Persistencia e Higiene de Release

> **Estado:** Completado y verificado en `experiment/sandbox` (commit previo respaldado en `4b0cfca`).  
> **Nota alcanzada (Punto 1):** `10 / 10` *(subió desde `7.5 / 10`)*.  
> **Documento vivo:** Este archivo en `docs/` refleja el estado final verificado de cada hito.

---

## 1. Objetivo y Criterios para el 10/10

Llevar la postura de **seguridad, persistencia de datos, aislamiento de depuración y cadena de release (CI/CD + export)** de Armageddon al estándar máximo aplicable a un juego single-player en Godot 4.7 distribuido por GitHub Releases:

| Sub-criterio | Estado Actual | Meta 10/10 |
|---|---|---|
| **CI/CD & Supply Chain** | Tags mutables (`@v4`, `@v5`, `@v2`), `gdtoolkit==4.*`, sin `permissions` en CI y `contents: write` global en Release | Actions pineadas a SHA inmutable, `gdtoolkit` fijo, *least privilege* por job, checksums `SHA256SUMS.txt` y guardias automáticas de seguridad en CI |
| **Persistencia (`SaveManager` / `DisplayConfig`)** | Validación de tipos/rangos correcta, pero escritura directa (riesgo de corrupción ante cierre brusco), sin respaldo `.bak`, sin chequeo de integridad y `PlayMenu` ignora `corrupted` | Escritura atómica (`.tmp` → `.bak` → `.cfg`), recuperación automática desde `.bak`, `schema_version` + checksum SHA-256, límites superiores (`MAX_SCORE`/`MAX_ROUND`), y aviso claro en `PlayMenu` |
| **Seguridad en Runtime (`LocalizationManager` / `AudioManager`)** | `tf()` puede fallar si un `.po` tiene placeholders desalineados; `AudioManager` sondea `output_device` y formatea logs incluso en release + fuga 4 `ObjectDB` al salir | `tf()` a prueba de desajustes, cero sondeo/formateo de debug en release y **0 fugas** `ObjectDB`/`Resource` en salida headless |
| **Aislamiento Debug & Higiene de Export** | `DebugControls` precarga recursos en release (`const preload`), `DebugLogger` usa `res://logs` incluso en `--export-debug`, `export_presets.cfg` empaqueta `logs/*` y **23 MB** de `.glb` solo usados por `scripts/Debug/`, `TrainingDummy` en `World.tscn`, versión `1.0.0` prematura | Carga diferida en `DebugControls` solo si `OS.is_debug_build()`, `user://logs` en exports debug, `export_presets.cfg` limpio (-23 MB), `TrainingDummy` aislado, versión SemVer beta (`0.2.0`) |
| **Verificación Automatizada** | 0 pruebas automatizadas de seguridad/persistencia | Suite headless de pruebas cubriendo corrupción, límites, NaN/Inf, locales, formato seguro y cero fugas al salir |

---

## 2. Arquitectura de Persistencia Segura (Propuesta)

```mermaid
flowchart TD
    W["save_active_slot()"] --> S["Construir ConfigFile + schema_version + sha256"]
    S --> T["Escribir a user://save_slot_N.cfg.tmp"]
    T --> V{"¿Escritura OK?"}
    V -- No --> E["Abortar sin tocar .cfg original + push_warning"]
    V -- Sí --> B["Copiar .cfg actual válido a .cfg.bak"]
    B --> R["Renombrar atómicamente .cfg.tmp → .cfg"]

    L["_load_slot(N)"] --> C1{"¿.cfg carga y pasa SHA-256?"}
    C1 -- Sí --> OK["Aplicar valores clampeados"]
    C1 -- No --> C2{"¿.cfg.bak carga y pasa SHA-256?"}
    C2 -- Sí --> REC["Restaurar desde .bak + push_warning"]
    C2 -- No --> COR["Marcar corrupted=true; PlayMenu avisa antes de sobrescribir"]
```

---

## 3. Cambios Propuestos (Por Componente)

### A. Hardening de CI/CD y Cadena de Suministro

#### [MODIFY] `.github/workflows/godot-ci.yml`
1. Añadir `permissions: contents: read` en el nivel raíz del workflow.
2. Pinear todas las Actions a commit SHAs de 40 caracteres (manteniendo comentario con la versión semántica, p. ej. `actions/checkout@<sha> # v4.x.x`).
3. Pinear `gdtoolkit` a una versión exacta (p. ej. `gdtoolkit==4.3.3`) en vez de `4.*`.
4. Añadir paso **`Chequeo de higiene y seguridad`** en el job `validate` que falle si:
   - Aparecen llamadas peligrosas en `armagedon/scripts/` (`str_to_var`, `OS.execute`, `OS.create_process`, `Expression.new`).
   - Hay `print(` en scripts de gameplay fuera de `armagedon/scripts/Debug/`.
   - `armagedon/export_presets.cfg` no excluye `logs/*` ni `scenes/Test/*`.
   - `godot --headless --verbose --path armagedon --quit` reporta `ObjectDB instances were leaked` o `resources still in use`.

#### [MODIFY] `.github/workflows/godot-release.yml`
1. Cambiar el permiso global a `permissions: {}` y otorgar:
   - `version`: `permissions: { contents: read }`
   - `export`: `permissions: { contents: read }`
   - `release`: `permissions: { contents: write }`
2. Pinear `actions/checkout`, `chickensoft-games/setup-godot`, `actions/upload-artifact` y `actions/download-artifact` a commit SHAs inmutables.
3. En el job `release`, generar `SHA256SUMS.txt` con `sha256sum dist/*.zip > dist/SHA256SUMS.txt` y adjuntarlo al release de GitHub junto con los `.zip`.

---

### B. Persistencia Atómica, Integridad y Validación Estricta

#### [MODIFY] `armagedon/scripts/Settings/save_manager.gd`
- **Constantes de esquema y límites:**
  ```gdscript
  const SCHEMA_VERSION: int = 1
  const SECTION_META: String = "meta"
  const MAX_SCORE: int = 999_999_999
  const MAX_ROUND: int = 9999
  ```
- **Escritura atómica con respaldo `.bak`:**
  - Guardar primero en `user://save_slot_%d.cfg.tmp`.
  - Si `save()` devuelve `OK`, respaldar el `.cfg` previo (si existe) en `.cfg.bak` y mover `.cfg.tmp` → `.cfg` con `DirAccess.rename_absolute()`.
  - Al borrar un slot (`delete_slot`), limpiar también `.cfg.bak` y `.cfg.tmp` si existen.
- **Verificación de integridad (`sha256`):**
  - Calcular un hash determinista (`HashingContext.HASH_SHA256`) sobre una cadena canónica con `schema_version`, `best_score`, `best_round`, volúmenes formateados (`%.4f`), `language` y una sal de aplicación constante.
  - En `_load_slot()` y `get_slot_summary()`: validar el hash (manteniendo compatibilidad retroactiva controlada si el archivo no tenía `[meta]` todavía, migrando al guardar). Si falla la lectura o el hash, intentar recuperar automáticamente desde `.cfg.bak`; si ambos fallan, devolver `"corrupted": true`.
- **Validación estricta:**
  - `record_run_result(score: int, round_reached: int)`: clampear entradas a `[0, MAX_SCORE]` y `[0, MAX_ROUND]`.
  - `_read_non_neg_int()`: añadir parámetro `max_value: int` para evitar desbordamientos en conversión `float → int`.

#### [MODIFY] `armagedon/scripts/UI/play_menu.gd` + `armagedon/data/localization/*.po`
- Leer `var corrupted: bool = bool(summary.get("corrupted", false))` en `_refresh_slots()`.
- Si `corrupted` es `true`:
  - Mostrar texto localizado `menu.slot_corrupted` (ej. `"Ranura %d — Archivo dañado (borrar para reiniciar)"`) en el botón del slot y deshabilitar jugar directamente sobre él hasta que el usuario pulse Borrar (o confirmar reinicio), evitando sobrescribir silenciosamente un guardado dañado.
- Añadir la clave `menu.slot_corrupted` en `espanol.po` e `ingles.po`.

#### [MODIFY] `armagedon/scripts/Settings/display_config.gd`
- Proteger el cast de `TYPE_FLOAT` en `_load()` comprobando `not is_nan(val) and not is_inf(val)` antes de convertir a `int`.
- Aplicar escritura atómica (`user://settings.cfg.tmp` → `user://settings.cfg`) en `_save()`.

#### [MODIFY] `armagedon/scripts/Settings/localization_manager.gd`
- Endurecer `tf(key: String, args: Array) -> String` para evitar errores en tiempo de ejecución por desajuste entre placeholders (`%s`, `%d`, `%f`, etc.) y `args.size()`:
  - Contar los especificadores de formato reales (ignorando `%%` escapados).
  - Si no coincide con `args.size()`, emitir `push_warning(...)` y devolver la cadena traducida sin lanzar crash.

---

### C. Aislamiento Total de Debug, Cero Fugas y Higiene de Release

#### [MODIFY] `armagedon/scripts/Debug/debug_controls.gd`
- Eliminar los `const ... = preload(...)` de nivel superior (`L11–L24`: `SQUELETOR_SCENE`, `HORDE_CONFIG`, `BOSS_ENTRIES`, `SLOT_WEAPONS`).
- Reemplazarlos por rutas `const ..._PATH: String` y cargarlos con `load()` únicamente dentro de `_ready()` **después** del guard `if not OS.is_debug_build(): queue_free(); return`.
- Resultado: costo de memoria y carga **literalmente cero** en builds de producción.

#### [MODIFY] `armagedon/scripts/Debug/debug_logger.gd`
- Diferenciar ruta de escritura:
  - En el editor (`OS.has_feature("editor")`): seguir escribiendo en `res://logs/debug.log` (como exige `AGENTS.md` para inspección local).
  - En builds exportados de depuración (`OS.is_debug_build()` sin `"editor"`): escribir en `user://logs/debug.log` para no fallar por permisos en directorios de instalación (`Program Files`, `/usr`, etc.).

#### [MODIFY] `armagedon/scripts/audio_manager.gd`
- Proteger el sondeo de `AudioServer` (`get_driver_name()`, `output_device`, dB de buses) y el formateo de strings en `play_music()`, `stop_music()` y `fade_out_music()` dentro de `if OS.is_debug_build():`.
- Añadir `_exit_tree()` que detenga `_music`, libere `_music.stream = null`, detenga todos los reproductores del pool SFX y limpie sus `stream = null` para eliminar por completo la fuga de `4 ObjectDB instances` y `2 resources still in use` detectada en headless.
- Inicializar `"Master": 1.0` en `_bus_linear` para consistencia.

#### [MODIFY] `armagedon/export_presets.cfg`
- Actualizar `exclude_filter` en ambos presets (`Windows Desktop` y `Linux`) a:
  ```ini
  exclude_filter="scenes/Test/*, scripts/Debug/anim_viewer.gd*, scripts/Debug/audio_manager_demo.gd*, scripts/Debug/debug_view.gd*, logs/*, assets/animations/UAL2_Standard_RM.glb*, assets/animations/universal/UAL1_Standard.glb*, assets/animations/universal/UAL2_Standard.glb*"
  ```
- Beneficio doble: impide empaquetar `logs/debug.log` accidentalmente y reduce el tamaño del release en **~23 MB (~64 % del peso total de assets)**.

#### [MODIFY] `armagedon/scenes/World/World.tscn` o `armagedon/scripts/Dummy/training_dummy.gd`
- Aislar `TrainingDummy` para que no aparezca en builds de producción (`if not OS.is_debug_build(): queue_free(); return` en `training_dummy.gd:_ready()`, o retirarlo de `World.tscn` y mantenerlo solo en `scenes/Test/`).

#### [MODIFY] `armagedon/project.godot`
- Cambiar `config/version="1.0.0"` a `config/version="0.2.0"` (acorde a `docs/GDD.md` v0.2) para evitar publicar un tag `v1.0.0` prematuro al mergear a `main`.

---

### D. Pruebas Automatizadas de Seguridad y Persistencia

#### [NEW] `armagedon/test/test_security_persistence.gd` (ejecutable en headless)
Crear una batería ligera ejecutable directamente con `godot --headless --path armagedon -s res://test/test_security_persistence.gd` (y compatible con CI sin requerir instalar addons externos todavía) que valide:
1. `SaveManager`: guardado atómico + lectura + clamps de negativos, `NaN`, `Inf` y valores sobre `MAX_SCORE`/`MAX_ROUND`.
2. `SaveManager`: recuperación automática desde `.bak` cuando el `.cfg` principal se corrompe o altera su hash.
3. `SaveManager`: bandera `corrupted = true` cuando `.cfg` y `.bak` están dañados, y rechazo seguro de slots fuera de `1..3`.
4. `DisplayConfig`: rechazo de FPS fuera de `FPS_OPTIONS`, `NaN`/`Inf` y tipos inválidos.
5. `LocalizationManager`: fallback de idioma no soportado y `tf()` con argumentos faltantes/sobrantes sin crashear.

---

## 4. Plan de Verificación

### Comandos Automatizados
```bash
# 1. Cero fugas ObjectDB/Resources al arrancar y salir
godot --headless --verbose --path armagedon --quit

# 2. Escena principal limpia (0 errores/warnings)
godot --headless --path armagedon res://scenes/main.tscn --quit-after 30

# 3. Suite de pruebas de seguridad y persistencia
godot --headless --path armagedon -s res://test/test_security_persistence.gd

# 4. Lint y formato (CI local)
gdlint armagedon && gdformat --check armagedon
```

### Verificación Manual
1. Corromper a mano `user://save_slot_1.cfg` (borrando el `.bak`) y abrir `PlayMenu.tscn`: confirmar que el slot muestra aviso de archivo dañado y no se sobrescribe silenciosamente al hacer clic.
2. Corromper solo `user://save_slot_1.cfg` dejando `.bak` sano: confirmar recuperación automática del Score/ronda previos.
3. Exportar con `--export-release "Linux"` (o revisar el listado del PCK) y confirmar que no contiene `logs/`, `scenes/Test/` ni los 3 `.glb` `UAL1/UAL2`.

---

## 5. Registro de Avance (Checklist Vivo)

- [x] **A. CI/CD Hardening:** SHAs pineados (`checkout`, `setup-python`, `setup-godot`, `upload-artifact`, `download-artifact`), `gdtoolkit==4.3.3`, `permissions` mínimos por job, `SHA256SUMS.txt` y chequeos automáticos de seguridad/fugas en CI.
- [x] **B. Persistencia Atómica e Integridad:** Escritura atómica `.tmp` → `.bak` → `.cfg` en `SaveManager` y `DisplayConfig`, SHA-256 + `schema_version = 1`, recuperación automática desde `.bak`, topes `MAX_SCORE`/`MAX_ROUND`, UX de slot corrupto (`menu.slot_corrupted` en `PlayMenu` + `.po` ES/EN) y `LocalizationManager.tf()` seguro.
- [x] **C. Aislamiento Debug & Export:** `DebugControls` sin `preload` de arranque, `DebugLogger` dual (`res://logs` en editor / `user://logs` en `--export-debug`), fuga `AudioManager` resuelta (**0 fugas `ObjectDB`**), `export_presets.cfg` endurecido (`logs/*`, `test/*`, `debug_view.gd*` y -23 MB de `.glb` `UAL1/UAL2`), `TrainingDummy` aislado y `config/version="0.2.0"`.
- [x] **D. Pruebas y Verificación:** Suite headless `armagedon/test/test_security_persistence.gd` en verde (`[PASS]`), `main.tscn` (30 frames) sin errores ni warnings y salida headless con 0 fugas `ObjectDB`/`Resource`.
