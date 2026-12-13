class_name BossSpawner
extends Node
## Spawnea el jefe del círculo en las rondas múltiplo de 10 y a Lucifer en la 100 (GDD §7.3, §9).
## El modelo sale al azar entre BOSS_SCENES; el kit (BossProfileData) es el del círculo. En El
## Vacío (después de Lucifer) sale un perfil al azar sin repetir el anterior.

signal boss_spawned(enemy: Enemy)
signal boss_health_changed(current: float, maximum: float)
signal boss_died(enemy: Node)
## El jefe secreto (GDD §7.4) murió. No emite boss_died: no dispara otra transición de círculo.
signal secret_boss_died(enemy: Node)

const BOSS_SCENES: Array[PackedScene] = [
	preload("res://scenes/Enemies/JefeSqueletor.tscn"),
	preload("res://scenes/Enemies/JefeDemonio.tscn"),
	preload("res://scenes/Enemies/JefeWrapped.tscn"),
]
const LUCIFER_SCENE: PackedScene = preload("res://scenes/Enemies/Lucifer.tscn")
const LUCIFER_PROFILE: BossProfileData = preload("res://data/enemies/bosses/lucifer.tres")
## Jefe de cada círculo, en orden (índice 0 = Limbo … 8 = Traición).
const CIRCLE_PROFILES: Array[BossProfileData] = [
	preload("res://data/enemies/bosses/limbo.tres"),
	preload("res://data/enemies/bosses/lujuria.tres"),
	preload("res://data/enemies/bosses/gula.tres"),
	preload("res://data/enemies/bosses/avaricia.tres"),
	preload("res://data/enemies/bosses/ira.tres"),
	preload("res://data/enemies/bosses/herejia.tres"),
	preload("res://data/enemies/bosses/violencia.tres"),
	preload("res://data/enemies/bosses/fraude.tres"),
	preload("res://data/enemies/bosses/traicion.tres"),
]
const ROUNDS_PER_CIRCLE: int = 10
const SPAWN_DISTANCE: float = 8.0
# TODO(GDD): puntos de aparición del arena y separación sin definir (§269).
const MIN_CLEARANCE: float = 3.0
const BOSS_ENTRANCE_FADE_SECONDS: float = 1.8
const CIRCLE_1_MAX_ROUND: int = 10
const DEFAULT_ARENA_LAYOUT: ArenaLayoutData = preload("res://data/arena_layout.tres")

@export var arena_layout: ArenaLayoutData

var _round_manager: RoundManager
var _boss: Enemy
var _last_boss_index: int = -1
var _last_void_profile: int = -1
var _spawn_request_id: int = 0
var _secret_boss: Enemy


func _ready() -> void:
	add_to_group("boss_spawner")
	if arena_layout == null:
		arena_layout = DEFAULT_ARENA_LAYOUT
	_connect_round_manager.call_deferred()


func _exit_tree() -> void:
	if _round_manager != null and _round_manager.round_started.is_connected(_on_round_started):
		_round_manager.round_started.disconnect(_on_round_started)


func _connect_round_manager() -> void:
	_round_manager = get_tree().get_first_node_in_group("round_manager") as RoundManager
	if _round_manager == null:
		push_error("BossSpawner sin RoundManager")
		return
	_round_manager.round_started.connect(_on_round_started)
	TelegraphMarker.prewarm(get_tree())


func _on_round_started(round_number: int, is_boss_round: bool) -> void:
	if round_number <= 1:
		_last_boss_index = -1
		_last_void_profile = -1
	if not is_boss_round or _round_manager == null:
		return
	if is_instance_valid(_boss) and not _boss.is_dead():
		return
	var lucifer_round: int = _round_manager.config.lucifer_round
	if round_number == lucifer_round:
		_spawn_lucifer(round_number)
		return
	var profile: BossProfileData = _profile_for_round(round_number, lucifer_round)
	var boss_index: int = _pick_boss_index()
	if boss_index < 0:
		return
	_spawn_request_id += 1
	var request_id: int = _spawn_request_id
	var circle_idx: int = _circle_index_for_round(round_number)
	if circle_idx > 0:
		AudioManager.fade_out_music(BOSS_ENTRANCE_FADE_SECONDS)
		await get_tree().create_timer(BOSS_ENTRANCE_FADE_SECONDS).timeout
		if not _entrance_still_valid(request_id, round_number):
			return
	_last_boss_index = boss_index
	_spawn_boss(BOSS_SCENES[boss_index], round_number, circle_idx, profile)


## Tras la espera de la entrada: el árbol, la solicitud y la ronda siguen vigentes.
func _entrance_still_valid(request_id: int, round_number: int) -> bool:
	if not is_inside_tree() or request_id != _spawn_request_id:
		return false
	return (
		_round_manager != null
		and _round_manager.current_state == RoundManager.State.ROUND
		and _round_manager.current_round == round_number
	)


## Lucifer: cinemática (se levanta del trono y salta) y, al aterrizar, nace el jefe real.
func _spawn_lucifer(round_number: int) -> void:
	_spawn_request_id += 1
	var request_id: int = _spawn_request_id
	var landing: Vector3 = _lucifer_landing_point()
	var entrance := LuciferEntrance.new()
	entrance.name = "LuciferEntrance"
	add_child(entrance)
	var played: bool = await entrance.play(landing)
	if not _entrance_still_valid(request_id, round_number):
		entrance.queue_free()
		return
	_spawn_boss(LUCIFER_SCENE, round_number, 0, LUCIFER_PROFILE, landing)
	if played:
		await entrance.fade_back()
	entrance.queue_free()


## Punto de caída de Lucifer: el mismo que usaría el spawn normal (delante del jugador).
func _lucifer_landing_point() -> Vector3:
	var probe: Enemy = LUCIFER_SCENE.instantiate() as Enemy
	if probe == null:
		return _find_spawn_point(null)
	var point: Vector3 = _find_spawn_point(probe)
	probe.free()
	return point


## Depuración: repite la cinemática de aparición sin crear al jefe.
func debug_replay_lucifer_entrance() -> void:
	if not OS.is_debug_build():
		return
	var entrance := LuciferEntrance.new()
	entrance.name = "LuciferEntrance"
	add_child(entrance)
	var played: bool = await entrance.play(_lucifer_landing_point(), true)
	if played:
		await entrance.fade_back()
	entrance.queue_free()


## Depuración: Lucifer sin cinemática y lo mata al instante para ver la derrota.
func debug_kill_lucifer() -> void:
	if not OS.is_debug_build() or is_instance_valid(_boss):
		return
	var round_number: int = _round_manager.current_round if _round_manager != null else 100
	_spawn_boss(LUCIFER_SCENE, round_number, 0, LUCIFER_PROFILE)
	if is_instance_valid(_boss):
		_boss.take_damage(_boss.get_max_health() * 2.0, false, true)


func _spawn_boss(
	scene: PackedScene,
	round_number: int,
	circle_idx: int = 0,
	profile: BossProfileData = null,
	spawn_pos: Vector3 = Vector3.INF
) -> void:
	var boss: Enemy = scene.instantiate() as Enemy
	if boss == null:
		push_error("BossSpawner: escena de jefe inválida en la ronda %d" % round_number)
		return
	boss.start_round = round_number
	if profile != null:
		boss.visual_scale = maxf(profile.size_multiplier, 0.1)
	boss.health_changed.connect(_on_boss_health_changed)
	boss.died.connect(_on_boss_died)
	add_child(boss)
	if profile != null:
		var brain := BossBrain.new()
		brain.name = "BossBrain"
		brain.profile = profile
		boss.attach_ability(brain)
	boss.set_spawn_position(spawn_pos if spawn_pos.is_finite() else _find_spawn_point(boss))
	DebugLogger.log_spawn("BossSpawner", boss, boss.global_position, round_number)
	_boss = boss
	_on_boss_health_changed(boss.get_health(), boss.get_max_health())
	if circle_idx == 1:
		AudioManager.play_boss_limbo_music()
	elif circle_idx == 2:
		AudioManager.play_boss_lujuria_music()
	elif circle_idx == 3:
		AudioManager.play_boss_gula_music()
	elif circle_idx == 4:
		AudioManager.play_boss_avaricia_music()
	elif circle_idx == 5:
		AudioManager.play_boss_ira_music()
	elif circle_idx == 6:
		AudioManager.play_boss_herejia_music()
	elif circle_idx == 7:
		AudioManager.play_boss_violencia_music()
	elif circle_idx == 8:
		AudioManager.play_boss_fraude_music()
	boss_spawned.emit(boss)


## Perfil del jefe: el del círculo de la ronda (10 = Limbo … 90 = Traición). En El Vacío
## (después de Lucifer), uno al azar sin repetir el anterior.
func _profile_for_round(round_number: int, lucifer_round: int) -> BossProfileData:
	if CIRCLE_PROFILES.is_empty():
		return null
	if round_number < lucifer_round:
		var idx: int = clampi(
			floori(float(round_number - 1) / float(ROUNDS_PER_CIRCLE)),
			0,
			CIRCLE_PROFILES.size() - 1
		)
		return CIRCLE_PROFILES[idx]
	var count: int = CIRCLE_PROFILES.size()
	var pick: int = randi_range(0, count - 1)
	if count > 1 and _last_void_profile >= 0:
		pick = randi_range(0, count - 2)
		if pick >= _last_void_profile:
			pick += 1
	_last_void_profile = pick
	return CIRCLE_PROFILES[pick]


## Depuración: invoca ya un jefe con el perfil dado (modelo al azar), sin esperar a su ronda.
func spawn_debug_boss(profile: BossProfileData) -> void:
	# Sin matarlo: su muerte dispararía la transición de círculo.
	if is_instance_valid(_boss):
		var old: Enemy = _boss
		_clear_boss()
		old.queue_free()
	var round_number: int = _round_manager.current_round if _round_manager != null else 1
	var boss_index: int = _pick_boss_index()
	if boss_index < 0:
		return
	_last_boss_index = boss_index
	_spawn_boss(BOSS_SCENES[boss_index], maxi(round_number, 1), 0, profile)


## Jefe secreto (GDD §7.4) en `pos`, con el kit dado. Muestra su barra de vida (boss_spawned) y
## al morir emite secret_boss_died.
func spawn_secret_boss(
	scene: PackedScene, profile: BossProfileData, pos: Vector3, round_number: int
) -> Enemy:
	clear_secret_boss()
	var boss: Enemy = scene.instantiate() as Enemy if scene != null else null
	if boss == null:
		push_error("BossSpawner: escena de jefe secreto inválida")
		return null
	boss.start_round = maxi(round_number, 1)
	if profile != null:
		boss.visual_scale = maxf(profile.size_multiplier, 0.1)
	boss.health_changed.connect(_on_boss_health_changed)
	boss.died.connect(_on_secret_boss_died)
	add_child(boss)
	if profile != null:
		var brain := BossBrain.new()
		brain.name = "BossBrain"
		brain.profile = profile
		boss.attach_ability(brain)
	boss.set_spawn_position(pos)
	DebugLogger.log_spawn("BossSpawner", boss, boss.global_position, round_number)
	_secret_boss = boss
	_on_boss_health_changed(boss.get_health(), boss.get_max_health())
	boss_spawned.emit(boss)
	return boss


## Quita el jefe secreto sin matarlo (cancelación de la zona o depuración).
func clear_secret_boss() -> void:
	if not is_instance_valid(_secret_boss):
		_secret_boss = null
		return
	if _secret_boss.health_changed.is_connected(_on_boss_health_changed):
		_secret_boss.health_changed.disconnect(_on_boss_health_changed)
	if _secret_boss.died.is_connected(_on_secret_boss_died):
		_secret_boss.died.disconnect(_on_secret_boss_died)
	if not _secret_boss.is_dead():
		_secret_boss.queue_free()
	_secret_boss = null
	secret_boss_died.emit(null)


func _on_secret_boss_died(enemy: Node) -> void:
	if enemy != _secret_boss:
		return
	if _secret_boss.health_changed.is_connected(_on_boss_health_changed):
		_secret_boss.health_changed.disconnect(_on_boss_health_changed)
	_secret_boss = null
	secret_boss_died.emit(enemy)


func _circle_index_for_round(round_number: int) -> int:
	var limits: Array[int] = [
		CIRCLE_1_MAX_ROUND,
		AudioManager.CIRCLE_2_MAX_ROUND,
		AudioManager.CIRCLE_3_MAX_ROUND,
		AudioManager.CIRCLE_4_MAX_ROUND,
		AudioManager.CIRCLE_5_MAX_ROUND,
		AudioManager.CIRCLE_6_MAX_ROUND,
		AudioManager.CIRCLE_7_MAX_ROUND,
		AudioManager.CIRCLE_8_MAX_ROUND,
	]
	for i in limits.size():
		if round_number <= limits[i]:
			return i + 1
	return 0


func _pick_boss_index() -> int:
	var count: int = BOSS_SCENES.size()
	if count <= 0:
		push_error("BossSpawner: no hay escenas de jefe configuradas")
		return -1
	if count == 1:
		return 0
	if _last_boss_index < 0:
		return randi_range(0, count - 1)
	var index: int = randi_range(0, count - 2)
	if index >= _last_boss_index:
		index += 1
	return index


func _find_spawn_point(boss: Enemy) -> Vector3:
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	var origin: Vector3 = player.global_position if player != null else Vector3.ZERO
	var forward: Vector3 = -player.global_basis.z if player != null else -Vector3.FORWARD
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		forward = -Vector3.FORWARD
	forward = forward.normalized()
	var desired: Vector3 = origin + forward * SPAWN_DISTANCE
	var occupied: Array[Node] = []
	if player != null:
		occupied.append(player)
	for other: Node in get_tree().get_nodes_in_group("enemies"):
		if other is Node3D and other != boss:
			occupied.append(other)
	var clearance: float = MIN_CLEARANCE + _get_body_radius(boss)
	var avoid_center: bool = _has_center_hole()
	if _is_spot_clear(desired, occupied, clearance, avoid_center):
		return desired
	for ring in range(1, 8):
		var radius: float = clearance * float(ring)
		for slot in range(8):
			var angle: float = TAU * float(slot) / 8.0
			var candidate: Vector3 = (
				desired + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
			)
			if _is_spot_clear(candidate, occupied, clearance, avoid_center):
				return candidate
	if arena_layout != null and not arena_layout.spawn_points.is_empty():
		return arena_layout.spawn_points[randi() % arena_layout.spawn_points.size()]
	return desired


func _has_center_hole() -> bool:
	var scene: Node = get_tree().current_scene
	return scene != null and scene.find_child("HuecoCentral", true, false) != null


func _get_body_radius(boss: Enemy) -> float:
	if boss == null:
		return 0.0
	var shape_node: CollisionShape3D = boss.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node != null and shape_node.shape is CapsuleShape3D:
		return (shape_node.shape as CapsuleShape3D).radius
	return 0.0


func _is_spot_clear(
	pos: Vector3, occupied: Array[Node], clearance: float, avoid_center: bool = false
) -> bool:
	if arena_layout != null:
		var layout_ok: bool = (
			arena_layout.is_within_walkable_bounds(pos, avoid_center, 1.0)
			and arena_layout.is_clear_of_covers(pos, clearance * 0.35)
			and arena_layout.is_clear_of_ledges(pos, 0.6)
		)
		if not layout_ok:
			return false
	elif (
		avoid_center
		and (
			Vector2(pos.x, pos.z).length_squared()
			< Enemy.CENTER_HOLE_RADIUS * Enemy.CENTER_HOLE_RADIUS
		)
	):
		return false
	var min_sq: float = clearance * clearance
	for other in occupied:
		if not is_instance_valid(other) or not (other is Node3D):
			continue
		var diff: Vector3 = pos - (other as Node3D).global_position
		diff.y = 0.0
		if diff.length_squared() < min_sq:
			return false
	return true


func _on_boss_health_changed(current: float, maximum: float) -> void:
	boss_health_changed.emit(current, maximum)


func _on_boss_died(enemy: Node) -> void:
	if enemy != _boss:
		return
	AudioManager.fade_out_music(1.5)
	boss_died.emit(enemy)
	_clear_boss()


func _clear_boss() -> void:
	if _boss != null:
		if _boss.health_changed.is_connected(_on_boss_health_changed):
			_boss.health_changed.disconnect(_on_boss_health_changed)
		if _boss.died.is_connected(_on_boss_died):
			_boss.died.disconnect(_on_boss_died)
	_boss = null
