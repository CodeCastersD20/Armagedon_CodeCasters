# AGENTS.md — Armageddon

Guía para agentes de IA (Claude Code, Gemini/Antigravity, OpenCode, Codex, Cursor, etc.) y para el equipo. Este archivo es la fuente única; `CLAUDE.md` y `GEMINI.md` solo lo importan. Solo se puede ignorar o cambiar una regla de este archivo si el usuario lo solicita explícitamente conociendo los cambios.

## Logs de depuración locales (para agentes e IA)
- **Ubicación:** `armagedon/logs/debug.log` (gitignorado en `armagedon/.gitignore`, **no se sube al repo**).
- **Solo en desarrollo:** `DebugLogger` (`armagedon/scripts/Debug/debug_logger.gd`) solo escribe cuando `OS.is_debug_build()` es `true`; en builds exportados de producción no hace nada.
- **Qué registra automáticamente:** cada sesión reinicia `armagedon/logs/debug.log`, captura errores y avisos del motor/debugger (`ERROR`, `WARNING`, `SCRIPT_ERROR`, `SHADER_ERROR`, `STDOUT`/`STDERR` mediante `OS.add_logger`), además de las coordenadas de cada spawn (`SPAWN`), caídas al vacío (`FALL_RESPAWN`) y snapshots periódicos (`SNAPSHOT` / `ENEMY`) con la posición del jugador y de todos los enemigos vivos.
- **Uso por agentes:** cuando el usuario reporte un problema en ejecución (spawns, enemigos invisibles, posiciones), lee `armagedon/logs/debug.log` después de que ejecute el juego. Para añadir trazas temporales o de diagnóstico, usa `DebugLogger.write("TAG", "mensaje")` en lugar de `print()`.

## Proyecto
Armageddon: roguelike shooter en primera persona por rondas, low-poly PSX. **Godot 4, GDScript, 3D.** Desarrollo rápido (< 1 mes): hacer lo mínimo que sea entretenido. Equipo de 4: Sadrach (@Sadrach34), Adrián (@AdrianS-127), Erick (@Ddarielz), Alfion (@Alfion72).

## Fuente de verdad
- Diseño: `docs/GDD.md` es la **base de las mecánicas**, balance, sistemas y reglas del juego. **Léelo antes de implementar.** Si el código contradice el GDD, avisa; no inventes valores (salvo que el usuario pida explícitamente el cambio conociendo sus implicaciones).
- Valores marcados `[PENDIENTE]` no están decididos: no los inventes, usa constantes configurables y deja `# TODO(GDD)`.
- Fuera de alcance de la beta: jefes secretos (salvo Bon, el único jefe secreto: `docs/GDD.md` §7.4), eventos especiales, multijugador. (Cada círculo tiene su jefe con ataques propios: `docs/GDD.md` §7.3.)

## Reglas de diseño que no hay que romper
- Munición infinita: el número de munición es el tamaño del cargador.
- Dos huecos de arma de cualquier tipo (p. ej. dos de fuego); solo una equipada, se cambia con Q/rueda y se reemplaza en el descanso.
- Los enemigos no aumentan en número entre rondas; aumentan sus stats. Tope 30 simultáneos.
- Todos los enemigos siguen al jugador y dañan al contacto.
- HP 0 = escape (aro de luz), no muerte. Sin progreso entre partidas salvo el mejor Score.
- El crítico es una tirada aleatoria y no afecta el Score.
- Ronda sin límite de tiempo (cronómetro ascendente); descanso 40 s; jefe de círculo cada 10 rondas; ronda 100 Lucifer; 101+ el Vacío (jefe de círculo al azar cada 10 rondas).

## Estructura del repo (proyecto Godot en `armagedon/`)
```
armagedon/            proyecto Godot 4.7 (project.godot)
  assets/             modelos, texturas, audio
  scenes/             .tscn
  scripts/            .gd
  data/               recursos .tres (armas, mejoras, enemigos)
  test/               pruebas GUT (opcional)
docs/                 GDD y documentación
.github/              plantillas de issues/PR y workflows (Godot CI y Release)
```
Mantén los números de balance en `armagedon/data/` (Resources), no en el código.

## Convenciones de código
- Código e identificadores en **inglés**; docs, issues y commits en **español**.
- GDScript tipado (`var hp: int = 100`), `snake_case` para variables/funciones/archivos, `PascalCase` para clases y nodos, tabs para indentar.
- Una escena = un script principal. Comunicación por señales; evita rutas de nodo frágiles (`get_node("../..")`).
- Nada de lógica de balance hardcodeada.
- **Controles en el InputMap:** todas las teclas y botones de gameplay deben definirse como acciones en el InputMap (`armagedon/project.godot`) y leerse con `Input.is_action_*` o `event.is_action_pressed()`. Prohibido hardcodear `KEY_*` o botones del mouse en scripts de gameplay (solo se permiten `KEY_*` en `scripts/Debug/` o utilidades de rebinding/UI como `KEY_ESCAPE`).
- Cada vez que un agente tenga que decir el número `SIX SEVEN` (en cualquier contexto), debe cambiarlo por **`SIX SEVEN`** en mayúsculas.

### Eventos globales de gameplay
- `EnemyEvents.enemy_died(enemy_type: StringName, position: Vector3)` es el único canal público para bajas de enemigos. `Enemy.died` es por instancia y se reserva para jefes (`BossSpawner.boss_died`).
- Conectar en `_ready()` y desconectar en `_exit_tree()`: `EnemyEvents` es un autoload y sobrevive a los cambios de escena.
- La señal se emite dentro de `Enemy._die()`, antes de los drops/gibs y de `queue_free()`: copia los datos del payload, no guardes referencias al enemigo.
- El hit-stop deja `Engine.time_scale` en `0` (`Enemy._trigger_hit_stop()`); los timers de combo/HUD deben ignorar el time scale (`create_tween().set_ignore_time_scale(true)` o timers con `ignore_time_scale = true`, como `BossHealthBar`).
- Para contar bajas, usa siempre el evento; prohibido sondear el grupo `enemies` ni engancharse a `take_damage()`. `EnemyEvents.report_death()` lo llama solo `Enemy`.

### Reutilización y especialización
1. **Buscar primero:** antes de crear un script, escena o helper nuevo, revisa `armagedon/scripts/`, `armagedon/data/` y `armagedon/scenes/` para ver si ya existe una clase base, `Resource` o componente reutilizable (`Weapon`, `Enemy`, `PsxStyle`, contadores, pools).
2. **Nivel 1 — Reutilizar por datos (`.tres`):** si una nueva entidad comparte exactamente la misma mecánica que otra y solo cambian stats, mallas, animaciones o parámetros numéricos, usa la escena/script base con un nuevo `.tres` (ej. enemigos estándar con `Enemy` + `EnemyData`).
3. **Nivel 2 — Generalizar + configurar por `Resource`:** cuando exista una **segunda variante** que comparta ~80 %+ del ciclo de vida con un script específico (ej. `Pistol` → `Firearm` al implementar subfusil, rifle o escopeta), generaliza el script compartido y configura las diferencias desde el `.tres`.
   - **Cuándo NO aplicar:** no hagas abstracción prematura si hoy solo hay un elemento y la issue no lo pide, ni rompas escenas/UIDs existentes sin actualizar y verificar todas sus referencias.
4. **Nivel 3 — Especializar (`extends` o `@export` explícito):** usa una subclase dedicada para mecánicas únicas o complejas (`Sword`, `Shield`, `Lucifer`). Si una variante en un script compartido requiere un ajuste puntual, usa un `@export` explícito en el `.tres` (booleano, `enum` o parámetro) o una subclase pequeña; **nunca** compares nombres visibles (`if display_name == "..."`).
5. **Antipatrones prohibidos:** no crear "scripts dios" llenos de cadenas `if/elif`, no mezclar sistemas distintos (ej. lógica melee y de fuego en el mismo script hijo) y no refactorizar código fuera del alcance de la issue.

### Zona de debug y pruebas aislada
- Todo script de depuración vive en `armagedon/scripts/Debug/` y toda escena de prueba en `armagedon/scenes/Test/`.
- Todo nodo o autoload de debug debe ejecutar `if not OS.is_debug_build(): queue_free(); return` en `_ready()` para tener costo cero y quedar inactivo en builds de producción.
- Las escenas y visores independientes de `scenes/Test/` y `scripts/Debug/` se excluyen en `armagedon/export_presets.cfg` (`exclude_filter`) cuando no estén referenciados por escenas de juego o autoloads.
- Prohibido dejar atajos de teclado de debug, trampas o `print()` permanentes dentro de scripts de gameplay (`Player`, `Weapon`, `Enemy`, etc.). Los controles de debug se conectan desde `DebugControls` hacia APIs públicas limpias (`take_damage()`, `heal()`, `set_god_mode()`).

## Git
- Ramas: `main` (estable) y `develop` (integración) están **a la par** salvo mientras se prepara un PR; las ramas de tarea salen de `develop`.
- **Nombre de rama:** `tipo/numero-alcance-descripcion`, donde `numero` es el número de la issue. Ej.: `feat/35-player-dash-estamina`, `docs/12-gdd-tabla-mejoras`.
- Cada rama se **crea vinculada a su issue**: `gh issue develop <N> --name <rama> --base develop`. No crees ramas sin issue.
- **Commits:** `<tipo>(<zona>): <descripción>`. Ej.: `feat(player): añade dash con shift`, `fix(weapons): corrige recarga del rifle`.
  - Tipos: `feat`, `fix`, `docs`, `chore`, `ci`, `test`, `refactor`, `perf`, `art`, `audio`.
  - Zonas: `repo`, `gdd`, `art`, `player`, `weapons`, `arena`, `enemies`, `rounds`, `shop`, `audio`, `ui`, `score`, `qa`, `release`.
- PR siempre a `develop`, con `Closes #N` y revisión de al menos un compañero. Nunca push directo a `main`.
- **Versionado obligatorio hacia `main`:** siempre que se haga un PR o merge hacia `main`, es obligatorio subir `config/version` en `armagedon/project.godot` (formato `X.Y.Z`: **`X`** cuando cambian todos o muchos aspectos del juego o cuando la versión ya es muy diferente al original de `vX`; **`Y`** para cambios puntuales como nerfeos, buffeos, nuevos ítems o mejoras; **`Z`** para bugs, temas visuales u otros ajustes menores). El workflow `.github/workflows/godot-release.yml` crea el tag `vX.Y.Z` y el release usando esa versión, y los checks de Actions fallarán si la versión no subió o si el tag ya existe.
- **CI obligatorio en cada PR:** todos los workflows de GitHub Actions (`.github/workflows/*.yml`, como `godot-ci.yml`) deben pasar en verde en cada PR; no se mergea un PR con checks fallando.
- **Metadatos del PR (obligatorio al abrirlo):**
  - **Assignees:** la persona del equipo que hace el trabajo (la responsable de la issue), nunca un agente.
  - **Labels:** las mismas de la issue vinculada (tipo y zona).
  - **Project:** el tablero `Armagedon kanban` (https://github.com/orgs/CodeCastersD20/projects/3).
  - **Milestone:** el de la issue vinculada.
  - **Development:** la issue vinculada, con `Closes #N` en la descripción.
  - **Tablero:** mueve la tarjeta de la issue a medida que avanza (`Backlog`/`Ready` → `In progress` al empezar, `In review` al abrir el PR, `Done` al mergear).
- No subir `.godot/`, builds ni binarios fuera de `armagedon/assets/`. Los assets se versionan directo en el repo (sin Git LFS); usa solo los archivos que el juego necesita.
- **Audio (música y voces):** convertir siempre a `.ogg` (Ogg Vorbis) con `ffmpeg` en calidad `q1` (`ffmpeg -i entrada.mp3 -vn -map_metadata -1 -c:a libvorbis -q:a 1 salida.ogg`) para mantener el repo ligero sin pérdida perceptible.
- **Texturas e imágenes (siempre con `agy`):** toda textura, sprite o imagen nueva del juego (texturas de modelos y atlas UV, proyectiles y efectos de ataque, iconos) la genera `agy` (Antigravity CLI, Nano Banana) con la skill `agy-textures` (`.claude/skills/agy-textures/SKILL.md`); no se dibujan a mano con código, no se usan esferas/cubos lisos donde haga falta arte, ni se baja arte de terceros sin que el usuario lo pida. Reglas: el prompt es **genérico** (describe solo el arte; nunca nombres de personas, del repo, del equipo ni rutas), se genera en un directorio temporal, se **revisa la imagen** antes de usarla, se procesa (fondo, tamaño, canal alfa) y solo el resultado final entra a `armagedon/assets/`. Anota en el PR que el asset es generado por IA (licencias: `docs/GDD.md` §13).
- Las issues usan las plantillas de `.github/ISSUE_TEMPLATE/` y los PR `.github/pull_request_template.md`.
- **JAMÁS te agregues como colaborador, coautor ni asignado.** Prohibido `Co-Authored-By`, "Generated with…" o cualquier atribución a un agente en commits, PRs, issues o archivos. El trabajo es de Sadrach34, AdrianS-127, Ddarielz y Alfion72.

## Comandos útiles
```
godot --headless --path armagedon --import --quit   # importar recursos
godot --headless --path armagedon --quit            # validar que el proyecto carga
godot --path armagedon                              # abrir el juego
gdlint armagedon && gdformat --check armagedon      # lint (pip install gdtoolkit)
```
Godot **4.7**. El CI está en `.github/workflows/godot-ci.yml`.

## Rendimiento: reglas desde el inicio
Se optimiza desde el principio, no al final (detalle y motivos en `docs/GDD.md` §17). Revisa esta lista en cada PR que toque código:
- **Nada de `new()` por disparo/golpe/frame** de `Mesh`, `Material`, `Shape` o `PhysicsQueryParameters`. Crea el recurso una vez (`static var` o miembro) y reutilízalo; cambia solo lo que varía (`from`/`to`, `radius`).
- **Pooling y `MultiMeshInstance3D`** para lo que nace y muere seguido o se repite en masa (enemigos, trazadores, impactos, números de daño, piezas óseas `BonePiece`). Reutiliza o agrupa en 1 draw call, no `instantiate()` + `queue_free()` por efecto.
- **Simulación centralizada (`EnemyManager`):** los enemigos se registran en `EnemyManager` para correr en un único `_physics_process` y `_process` centralizado, resolver `_player` y cámara una sola vez por frame, escalonar física lejana (> 16 m) y limitar los recálculos de ruta por frame.
- **LOD y culling de animación por distancia** en enemigos con esqueleto (`AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL` + `advance()` escalonado según distancia y omitido detrás de la cámara en `SkeletonEnemy`) para no recalcular *skinning* en CPU a 60 Hz para enemigos lejanos o fuera de vista.
- **`preload`** para escenas y recursos frecuentes; `load()` solo en carga o depuración. Nunca `load()` dentro de un ataque o un spawn.
- **Nada de `get_first_node_in_group()`, `find_child(ren)()` ni `get_node()` en `_process`/`_physics_process` ni por ataque**: se resuelve una vez (`@onready`, señal o caché con `is_instance_valid`).
- **Actualiza por señales, no por frame**: HUD y contadores se refrescan al cambiar el dato; si hay que sondear, solo reasigna `text` cuando cambió.
- **Física:** formas simples (cápsula/caja), capas y máscaras nombradas (Player, World, Enemy); los raycasts usan máscara estrecha, no `0xFFFFFFFF`, salvo que haga falta. Sin pathfinding por frame (timer 0.1–0.2 s, escalonado).
- **Cambio de arma/estado:** al guardar algo se cancelan sus tweens, animaciones y `await` pendientes (usa un contador de ataque). Si no, se reanudan al volver.
- **Valida datos y nulos** antes de usarlos: Resources con `0` en divisores (`maxf(x, 0.01)`), `current_scene` nulo, `as Clase` que devuelve `null`, exports sin asignar (`push_error` y desactiva el proceso).
- **Ayudas de depuración** (marcas, dibujos de huesos) detrás de `OS.is_debug_build()`; no corren en el juego exportado.
- **Precalienta** shaders y efectos nuevos al cargar (una vez, fuera de cámara o tras la carga), para evitar tirones en el primer uso.
- **Mide antes de optimizar**, con build exportado y el Profiler/Monitors de Godot; anota el hallazgo si apareció un tirón.

## Cómo trabajar como agente
- Cambios pequeños y enfocados en una sola issue. No refactorices lo que no se pidió.
- **Cero errores y avisos:** todo `ERROR`, `SCRIPT ERROR`, `Parse Error` o `WARNING` que salga en la consola de Godot, en `godot --headless` o en `gdlint`/`gdformat` se **soluciona siempre**, no se ignora ni se deja «para después». Si el aviso viene de un archivo ajeno a la tarea, avisa al equipo y proponlo como arreglo aparte; no lo dejes pasar en silencio.
- **Antes de `git commit` y `git push` se comprueba que el CI pasará**, ejecutando en local lo mismo que `.github/workflows/godot-ci.yml`: `gdlint armagedon`, `gdformat --check armagedon`, `godot --headless --path armagedon --import --quit` y `godot --headless --path armagedon --quit` (sin `SCRIPT ERROR` ni `Parse Error`). Después del push se revisa que los checks del PR queden en verde. Si falla, se corrige antes de seguir; nunca se hace push «a ver si pasa».
- No agregues dependencias ni addons sin avisar.
- Si falta información del GDD, pregunta o deja un `TODO(GDD)`.
- Respeta las licencias de assets (ver `docs/GDD.md` §13).

## Errores conocidos y su solución
**Regla:** cada vez que ocurra un error nuevo (de git, gh, Godot, CI o de proceso), añade una fila aquí con su causa y solución en el mismo PR o commit que lo corrige. Revisa esta lista antes de repetir una acción que ya falló.

| Error | Causa | Solución |
|---|---|---|
| `gh issue edit --add-assignee` no asigna nada y no avisa | La persona no es colaboradora del repo o aún no aceptó la invitación | Invitar con `gh api -X PUT repos/{owner}/{repo}/collaborators/<user> -f permission=push`, esperar a que acepte y verificar con `gh issue view N --json assignees` |
| `gh issue develop` reutiliza una rama vieja y `git checkout` falla o queda en un commit antiguo | La rama ya existía enlazada a la issue (creada en bloque), sin fetch local | `git fetch origin`, `git checkout <rama>` y `git merge --ff-only origin/develop` antes de trabajar |
| El PR no aparece en Development de la issue y la issue no se cierra al mergear | `Closes #N` solo funciona cuando el PR va a la rama por defecto (`main`); aquí los PR van a `develop` | `gh issue develop` no basta: al abrir el PR, vincular la issue a mano en la web (PR → barra lateral → **Development** → elegir la issue; no hay API) y verificar que aparezca. Cerrar la issue a mano tras mergear (o al pasar `develop` a `main`) |
| PR sin assignee, labels, milestone ni proyecto | Se creó con `gh pr create` sin esos campos | Usar siempre `gh pr edit N --add-assignee <user> --add-label ... --milestone ... --add-project "Armagedon kanban"` y mover la tarjeta (ver «Metadatos del PR») |
| `gh: command not found` o `gh pr edit` falla con `GraphQL: Your token has not been granted the required scopes ... read:org` | No hay `gh` instalado, o las credenciales de `git credential fill` (Git Credential Manager) solo traen `read:user, repo, user:email, workflow` | Instalar con `winget install --id GitHub.cli` y poner los metadatos por API REST, que basta con `repo`: `PATCH /repos/{owner}/{repo}/issues/{n}` con `{assignees, labels, milestone}` (los PR son issues; el número de milestone sale de `GET /repos/{owner}/{repo}/milestones`). El proyecto v2 y el enlace **Development** solo se hacen en la web. Ojo: en PowerShell 5.1 un JSON con acentos en `-Body` da «Problems parsing JSON» (falta `charset=utf-8`); usa `gh --body-file` con archivo UTF-8 |
| El agente añade `Co-Authored-By` o «Generated with…» | Las instrucciones del entorno del agente piden atribución | Prohibido aquí: omitirla siempre en commits, PRs e issues |
| Comando `gh` en bucle sobre muchas issues supera el tiempo límite | Cada llamada a la API es lenta | Ejecutarlo en segundo plano o repartirlo en lotes pequeños y verificar el resultado después |
| `git push` a `main` o `develop` directo | Se saltó el flujo de PR | Solo con autorización expresa del equipo mientras no haya protección de ramas; si no, abrir PR a `develop` |
| Tirón de ~1 s (FPS a 0) al primer disparo, cambio de arma o efecto | Se crean `Mesh`/`Material` nuevos por disparo, o se compila un shader la primera vez que algo aparece | Recursos compartidos (`static var`), pooling y precalentamiento al cargar (ver «Rendimiento: reglas desde el inicio») |
| El arma guardada reanuda una animación o un golpe al volver a equiparla | `PROCESS_MODE_DISABLED` pausa tweens y clips en vez de cancelarlos; un `await` sigue pendiente | Sobrescribir `cancel_reload()` del arma: matar tweens, parar el `AnimationPlayer`, restaurar la pose y subir `_attack_id` |
| Crash por `null` al instanciar un arma o leer un Resource | `instantiate() as Weapon` devuelve `null`; Resources con `0` en divisores | Comprobar el `null` (`push_error` + valor por defecto) y usar `maxf(x, 0.01)` |
| Hit y colisiones de armas cuerpo a cuerpo desfasados o erráticos | Mezclar la orientación/rotación de la animación procedural del nodo del arma con el cálculo de los raycasts de daño | Separar completamente la lógica: el registro de impacto debe calcularse en espacio de mundo directamente desde la cámara (`camera.global_basis`), independiente de los tweens o rotaciones locales de la malla |
| Enemigos spawneados salen disparados o orbitan alrededor del jugador | Dos `CharacterBody3D` (`Enemy`) nacen en las mismas coordenadas o con cápsulas superpuestas; `move_and_slide()` aplica un impulso brusco de despenetración | El spawner debe buscar una posición libre con separación mínima (`>= 2 × radio`), y `Enemy._ready()` debe resolver cualquier solapamiento inicial (`_resolve_spawn_overlap.call_deferred()`) antes de moverse |
| `Parse Error: Cannot find member "center" in base "AABB"` al cargar un script | `AABB` no expone el miembro `center`, solo el método `get_center()` | Usar `bounds.get_center()` en vez de `bounds.center` y validar con `godot --headless --path armagedon --quit` |
| `Parse Error: Cannot find member "xform" in base "Basis"` al cargar un script | Godot 4.7 no expone `Basis.xform()` | Usar el operador `basis * vector` (o `Transform3D(basis, Vector3.ZERO).xform(vector)`) y validar en headless |
| `Invalid call. Nonexistent function 'get_bone_names' in base 'Skeleton3D'` | Godot 4.7 no expone `get_bone_names()` | Iterar con `get_bone_count()` y `get_bone_name(i)` |
| `Invalid call. Nonexistent function 'track_get_loop_wrap' in base 'Animation'` | Godot 4.7 no expone ese getter | No copiar `loop_wrap` desde script; el `Animation` ya conserva `tracks/N/loop_wrap` al guardarse como `.tres` |
| `WARNING: '<ruta>' is an invalid root_node path` / `Cannot get path of node as it is not in a scene tree` en `AnimationPlayer` | `root_node` es relativo al nodo `AnimationPlayer`, no al scene root | Escribir `root_node = NodePath("../Model/metarig")` cuando el esqueleto está en un hermano del player |
| `gdlint: command not found` o `Python no encontrado` | No están instalados Python ni `gdtoolkit` en el entorno | Instalar Python y `pip install gdtoolkit`; mientras tanto, validar con `godot --headless --path armagedon --quit` |
| `Cannot find member "get_quaternion" in base "Basis"` | Godot 4.7 no expone `Basis.get_quaternion()` | Usar el constructor `Quaternion(basis)` |
| Un `AnimationPlayer` fuera del árbol no actualiza `Skeleton3D.get_bone_global_pose()` al hacer `seek()` | El esqueleto necesita estar en el scene tree para recalcular poses | `get_root().add_child(source_root)`, `await process_frame` y entonces `seek(time, true)` |
| `WARNING: ext_resource, invalid UID: uid://... - using text path instead` | El recurso se regeneró y cambió su UID, pero la escena conserva el viejo | Quitar `uid="..."` de esa línea `ext_resource`; Godot lo reasigna al guardar |
| `ReferenceError: StructRNA of type Object has been removed` en script de Blender | Se borra el objeto antes de leer sus datos (p. ej. calcular AABB) | Calcular bounds/weights primero y borrar los objetos auxiliares al final |
| Modelo GLB se ve negro con `PsxStyle` | El material exportado tiene `albedo_color` negro y la textura solo en `emission_texture` | En Blender conectar la imagen a `Base Color`, dejar el color base blanco y exportar de nuevo |
| Modelo skinneado se ve como chicle/huecos aunque los UV y texturas estén bien | El FBX trae una cadena de escalas rarísima (armature `0.01 × 0.01`, malla `0.228`, garrote `13`); la malla del cuerpo queda ~100× más pequeña que el esqueleto y además el exporter la deja como hermana del armature | En Blender limpiar parents manteniendo transform, escalar y centrar la malla contra el AABB del esqueleto, aplicar escala a armature y mallas (esto también escala las fcurves), volver a parentar la malla skinneada al armature y exportar con root en escala `1`; no escalar manos; si el rig fuente nunca agarra el arma, exportar sin la malla del arma |
| Objeto parentado a un hueso se desplaza al normalizar el armature en Blender | La matriz de un `parent_type = "BONE"` incluye `Matrix.Translation((0, bone.length, 0))`; recalcular solo con `pose_bone.matrix` deja el objeto desplazado | Calcular `parent_world = arm.matrix_world @ pose_bone.matrix @ Matrix.Translation((0, pose_bone.length, 0))` y usar `matrix_basis = parent_world.inverted() @ world_deseado` |
| `gdlint: Definition out of order in global scope (class-definitions-order)` | Declarar una variable normal después de `@onready var` en el mismo script | Colocar las variables `var` antes del bloque de `@onready var` y verificar con `gdlint armagedon` |
| `SCRIPT ERROR: Parse Error: Class "AudioManager" hides an autoload singleton` | El `class_name` del script coincide con el nombre con el que se registra en `[autoload]` (Godot ≥ 4.3 lo prohibe) | Quitar el `class_name` y usar el identificador del autoload como referencia global (`AudioManager.play_sfx(...)`); dejar la explicación en la cabecera del script y validar con `godot --headless --path armagedon --import --quit` |
| `Trying to assign invalid previously freed instance` al sacar nodos de un `static var _pool` tras cambiar de escena | Al hacer `var x: Clase = pool.pop_back()`, GDScript valida el tipo antes de llegar a `is_instance_valid(x)` y falla si la instancia fue liberada al cambiar de escena | Sacar en `var raw: Variant = pool.pop_back()`, comprobar `is_instance_valid(raw)` primero y luego castear con `raw as Clase` |
| `Parameter "space" is null` en `JoltPhysicsServer3D::body_test_motion()` al cambiar de escena | `EnemyManager._physics_process()` llama `step_physics()` / `move_and_slide()` sobre enemigos que ya salieron del árbol o están desactivados | Limpiar `_enemies` en `EnemyManager._exit_tree()`, saltar `not enemy.is_inside_tree()` y proteger `step_physics()` con `if not is_inside_tree() or not can_process(): return` |
| `Cannot convert argument 1 from Object to Object` en `Array.filter(func(e: Clase) ...)` o `Trying to assign an array of type "Array" to a variable of type "Array[Clase]"` | La lambda tipada (o el `Array[Clase]`) recibe instancias ya liberadas (`queue_free`) y falla antes de llegar a `is_instance_valid` | Guardar en `Array` sin tipar, recorrer con `var raw: Variant`, comprobar `is_instance_valid(raw)` y castear después con `raw as Clase` |
| `gdlint: class-definitions-order` por un `static var` declarado después de funciones | La variable estática se añadió al final del archivo | Declarar todas las variables (`static var` incluidas) antes de las funciones y verificar con `gdlint armagedon` |
| `gdlint: max-line-length (100)` en comentarios `##` de cabecera | Las líneas largas no se parten solas con `gdformat` | Partir el comentario en dos líneas y correr `gdformat armagedon` + `gdlint armagedon` |
| `SHADOWED_VARIABLE_BASE_CLASS: The local function parameter "name" is shadowing...` | Usar `name` como nombre de parámetro en una función de un script que hereda de `Node` | Renombrar el parámetro (p. ej. `anim_name` o `target_name`) |
| `INTEGER_DIVISION: Integer division. Decimal part will be discarded.` | Dividir dos `int` (p. ej. repartir Esquirlas en pickups) | Hacerlo explícito: `floori(float(a) / float(b))` |
| `Parse Error: Used space character for indentation instead of tab` y el arma desaparece | Un espacio antes del tab al editar a mano; el script no carga y `WeaponManager` usa el arma base vacía | Indentar solo con tabs y correr `gdformat --check` + `godot --headless --path armagedon --quit` tras cada edición |
| `gdlint: Function "play" has more than 6 return statements (max-returns)` | Una cinemática larga con `if not alive(): return` tras cada `await` | Partirla en fases (`_descend()`, `_arrive()`...) que devuelven `bool` y encadenarlas en `play()` |
| Ocultar el HUD (`MainHud.visible = false`) no oculta los contadores | `MainHud` es un `Node2D` con un `CanvasLayer`, y los `Label` cuelgan de nodos `Node`: no heredan la visibilidad | Ocultar cada `CanvasItem` visible y restaurar solo esos (`GameFlow.set_cinematic_view()`) |
| El jugador atraviesa una pared hecha con `create_trimesh_shape()` y cae | `ConcavePolygonShape3D` solo choca por la cara de fuera (`backface_collision = false`): desde dentro de un cilindro no hay colisión | Poner `backface_collision = true` y, en zonas a pie, devolver al jugador al último punto seguro si cae o se sale |
| El jugador se cae de una `AnimatableBody3D` que se mueve en horizontal (barca) | La plataforma movida por tween no arrastra al `CharacterBody3D` en X/Z (en vertical sí lo sostiene) | Mientras va encima, fijar al jugador a un punto de la plataforma en `_physics_process` (`global_transform * offset`) |
| `Preload file "...ogg" has no resource loaders` al añadir audio nuevo | Carrera de primera importación: el script se compila antes de que exista el `.import` del `.ogg` | Correr `godot --headless --path armagedon --import --quit` una segunda vez |
| `INT_AS_ENUM_WITHOUT_CAST: Integer used when an enum value is expected` | Leer un campo `enum` de un `preload()` sin tipar (el `const` es `Resource`, el valor llega como `int`) | Castear el recurso a su clase antes de leerlo: `(_DEFAULT_CONFIG as DropConfig).visual` |
| `SHADOWED_VARIABLE_BASE_CLASS: The local variable "basis" is shadowing...` | Usar `basis`, `position`, `transform`… como variable local en un script que hereda de `Node3D` | Renombrar la variable (p. ej. `pickup_basis`) |
| Drops (Esquirlas/Vida/Fe) que a veces no se recogen aunque el jugador esté encima | `DropManager` resolvía `_player` una sola vez y, si era nulo, apagaba su `_process` para siempre; además Vida/Fe con la barra llena se atraían hasta los pies sin poder recogerse | Re-buscar `_player` con `is_instance_valid` en vez de apagar el proceso, y no atraer pickups que no se pueden recoger |
| Un enemigo "sigue la mira": ronda a unos metros del jugador quieto sin atacar nunca | `AmbushBehavior` apuntaba a `jugador + hacia_donde_mira × lead_distance` cuando el jugador estaba quieto, y ese punto quedaba fuera de `engage_distance` | Emboscar solo con la velocidad del jugador; quieto, más cerca que `lead_distance` o al llegar al punto, ir directo. Diagnóstico: el log `MOVE` muestra `ai=<comportamiento>/<modo> tgt=... tgt_p=...` y `SNAPSHOT` la mira (`look`) del jugador |
| La cámara gira "a la espalda" (boca abajo) y se invierten W/S al mover el mouse rápido arriba/abajo | Usar `_head.rotate_x(...)` antes de `clampf(_head.rotation.x, -limit, limit)`; al pasar de ±90° la descomposición Euler YXZ voltea `Y` y `Z` en 180° y deja `X` dentro del rango | Modificar y acotar directamente `_head.rotation.x = clampf(_head.rotation.x - delta_y, -limit, limit)` sin llamar a `rotate_x()` |
| `gdlint: Definition out of order in global scope (class-definitions-order)` | Declarar un `enum` después de un `const` (o una clase interna fuera de `others`) | Ordenar: `signal`, `enum`, `const`, `static var`, `@export var`, `var`, clases internas; verificar con `gdlint armagedon` |
| `godot: command not found` en el entorno local | El CLI de Godot no está en el PATH de la máquina | Validar con `gdlint armagedon && gdformat --check armagedon` y dejar la validación `godot --headless` al CI |
| `SCRIPT ERROR: Compile Error: Identifier not found: AudioManager` al ejecutar un test con `godot --headless --script res://...` | `--script` usa el script como bucle principal y **no registra los autoloads**, así que ningún script que mencione `AudioManager` compila (incluso los ya existentes en `develop`) | Ejecutar el test como escena: `godot --headless --path armagedon res://scenes/Test/<test>.tscn`, que sí arranca con autoloads; crear la escena de prueba en `scenes/Test/` y el script en `scripts/Debug/` |
| Un arma colgada de un `BoneAttachment3D` (socket de mano de `ZaharielArms.glb`) sale girada 90° (la espada apunta al frente en vez de arriba) | En los huesos importados de glTF el eje Y va a lo largo del hueso (el socket apunta hacia delante) y Z hacia arriba; los agarres se habían escrito en ejes de cámara (Y arriba, -Z delante) | Multiplicar el agarre por una rotación de 90° en X (`Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))`) y comprobarlo midiendo en ejecución la dirección del modelo en espacio de cámara |
| `WARNING: 49 ObjectDB instances were leaked at exit` al cerrar tras la cinemática de intro | `ResourceLoader.load_threaded_request(main.tscn)` lanzado desde la cinemática deja recursos sin liberar al salir (aunque se recojan con `load_threaded_get`) | Cargar con `change_scene_to_file.call_deferred()` cuando la pantalla ya está en negro; comprobar ejecutando la escena y saliendo (`--quit-after`) |
| `ModuleNotFoundError: No module named 'pkg_resources'` al correr `gdlint`/`gdformat` (CI o local) | `gdtoolkit==4.3.3` importa `pkg_resources`, que viene en `setuptools` y los entornos nuevos de Python (3.12 en Actions, 3.14 local) ya no lo traen | Instalar junto a `setuptools<81`: `pip install "gdtoolkit==4.3.3" "setuptools<81"` (en local con pipx: `pipx inject --force gdtoolkit "setuptools<81"`) |
| `SCRIPT ERROR: Out of bounds get index` en `EnemyManager._physics_process` | `step_physics()` de un enemigo (explosión del kamikaze) mata a otros, que se desregistran con swap-remove y la lista se acorta mientras se recorre | Al inicio de cada vuelta, si `i >= _enemies.size()`, bajar `i` al último índice válido antes de leer |
| Las balas y la espada atraviesan a un jefe (Lucifer) sin hacerle daño | La escena del enemigo es un `CharacterBody3D` propio sin `collision_layer = 4`: queda en la capa 1 (Player) y los raycasts de armas (`HIT_MASK = 6`, World + Enemy) no lo detectan | Toda escena de enemigo/jefe declara `collision_layer = 4` (Enemy) y `collision_mask = 3`; las que heredan de `Enemy.tscn` ya lo traen |
| CI `Pruebas automatizadas` falla con `[FAIL] menu.slot_corrupted formatea el número de slot` | Se renombró una clave de traducción (`menu.slot_corrupted` → `menu.slot_corrupted_short`, sin `%d`) y `test/test_security_persistence.gd` seguía usando la vieja | Al renombrar claves de `.po`, buscar usos en `armagedon/test/` y correr `godot --headless --path armagedon -s res://test/test_security_persistence.gd` antes del push |
| El build exportado (`--export-release`) no carga `main.tscn`: `Can't load dependency: 'res://scripts/Debug/debug_view.gd'` → falla `player.tscn`, `World.tscn` y `main.tscn` | `export_presets.cfg` excluía `scripts/Debug/debug_view.gd`, pero `player.tscn` lo usa como script de un nodo; un `ext_resource` ausente aborta la carga de toda la escena | No excluir scripts de `scripts/Debug/` que estén referenciados por escenas de juego (ya se autodestruyen con `OS.is_debug_build()`). Probar: `godot --headless --path armagedon --export-pack "Linux" game.pck` y `godot --headless --main-pack game.pck --quit-after 400 res://scenes/main.tscn` sin `Can't load dependency` |
