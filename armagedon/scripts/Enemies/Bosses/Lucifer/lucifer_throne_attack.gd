class_name LuciferThroneAttack
extends BossAttack
## Trono fijo (Lucifer, GDD §7.3): habilidad corta. Salta a su trono (AgujaTrono), se sienta,
## invoca enemigos, te lanza proyectiles y se cura muy poco; después salta de vuelta a la arena
## con un impacto. Sentado no se mueve por física: se fija en el trono cada frame.

enum Stage { ASCEND, SIT, DESCEND, RECOVER }

const SUMMON_SCENE: PackedScene = preload("res://scenes/Enemies/Squeletor.tscn")
const ARENA_RADIUS: float = 21.0
const CENTER_HOLE_RADIUS: float = 6.5
const BOLT_HEIGHT: float = 2.6

static var _bolt_cfg: AbilityData

var _stage: Stage = Stage.ASCEND
var _stage_time: float = 0.0
var _shot_left: float = 0.0
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _ground_y: float = 0.0
var _throne: Node3D


## Posición del suelo dentro de la arena y fuera del hueco central.
static func clamp_to_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)


func cancel() -> void:
	super.cancel()
	_release_animation()


func on_boss_died() -> void:
	_release_animation()


func _active_controls_movement() -> bool:
	return true


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	var data := cfg as LuciferThroneData
	_ground_y = enemy.global_position.y
	enemy.override_animation = String(data.clip_leap) if data != null else "throne_leap"
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(_player: Node3D) -> void:
	_begin_stage(Stage.ASCEND)
	_from = enemy.global_position
	_to = _seat_position()


func _step_active(delta: float, player: Node3D) -> bool:
	var data := cfg as LuciferThroneData
	if data == null:
		return false
	_stage_time += delta
	enemy.velocity = Vector3.ZERO
	_face(player)
	match _stage:
		Stage.ASCEND:
			_fly(data.ascend_seconds, data.jump_arc_height, Stage.SIT, player, data)
		Stage.SIT:
			_sit(delta, player, data)
		Stage.DESCEND:
			_fly(data.descend_seconds, data.jump_arc_height * 0.5, Stage.RECOVER, player, data)
		Stage.RECOVER:
			if _stage_time >= data.recover_seconds:
				_release_animation()
				return false
	return true


func _begin_stage(stage: Stage) -> void:
	_stage = stage
	_stage_time = 0.0


func _fly(
	seconds: float, arc: float, next_stage: Stage, player: Node3D, data: LuciferThroneData
) -> void:
	var t: float = clampf(_stage_time / maxf(seconds, 0.05), 0.0, 1.0)
	var pos: Vector3 = _from.lerp(_to, t)
	pos.y += arc * 4.0 * t * (1.0 - t)
	enemy.global_position = pos
	if t < 1.0:
		return
	enemy.global_position = _to
	if next_stage == Stage.SIT:
		_arrive_at_throne(data, player)
	else:
		_land(data, player)


func _arrive_at_throne(data: LuciferThroneData, player: Node3D) -> void:
	_begin_stage(Stage.SIT)
	enemy.override_animation = String(data.clip_sit)
	_shot_left = 0.6
	enemy.heal(enemy.get_max_health() * data.heal_fraction)
	_summon_minions(data, player)


func _sit(delta: float, player: Node3D, data: LuciferThroneData) -> void:
	enemy.global_position = _to
	if _stage_time >= data.sit_seconds:
		_begin_stage(Stage.DESCEND)
		_from = _to
		_to = clamp_to_arena(_player_ground(player), _ground_y)
		enemy.override_animation = String(data.clip_leap)
		TelegraphMarker.spawn_circle(
			enemy.get_tree(), _to, cfg.radius, data.descend_seconds, cfg.marker_color
		)
		return
	_shot_left -= delta
	if _shot_left <= 0.0:
		_shot_left = data.projectile_interval
		_fire_bolt(player, data)


func _land(data: LuciferThroneData, player: Node3D) -> void:
	_begin_stage(Stage.RECOVER)
	enemy.override_animation = String(data.clip_land)
	enemy.trigger_ability_attack_anim(0.4)
	ExplosionFx.spawn(enemy.get_tree(), _to, cfg.radius)
	if player != null and is_instance_valid(player):
		var diff: Vector3 = player.global_position - _to
		diff.y = 0.0
		if diff.length() <= cfg.radius:
			_damage_player(player, cfg.damage)


func _seat_position() -> Vector3:
	if _throne == null or not is_instance_valid(_throne):
		_throne = enemy.get_tree().get_first_node_in_group("lucifer_throne") as Node3D
	return _throne.global_position if _throne != null else enemy.global_position


func _player_ground(player: Node3D) -> Vector3:
	return player.global_position if player != null else Vector3.ZERO


func _release_animation() -> void:
	if enemy != null and is_instance_valid(enemy):
		enemy.override_animation = ""


func _summon_minions(data: LuciferThroneData, player: Node3D) -> void:
	var parent: Node = enemy.get_parent()
	if parent == null:
		return
	var count: int = maxi(data.summon_count, 1)
	var center: Vector3 = _player_ground(player)
	var base_angle: float = randf() * TAU
	for i: int in range(count):
		var minion := SUMMON_SCENE.instantiate() as Enemy
		if minion == null:
			continue
		minion.start_round = enemy.start_round
		var angle: float = base_angle + (TAU * float(i)) / float(count)
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * data.summon_distance
		parent.add_child(minion)
		minion.set_spawn_position(clamp_to_arena(center + offset, _ground_y))


func _fire_bolt(player: Node3D, data: LuciferThroneData) -> void:
	if player == null or not is_instance_valid(player):
		return
	if _bolt_cfg == null:
		_bolt_cfg = AbilityData.new()
	_bolt_cfg.color = data.projectile_color
	_bolt_cfg.gravity = 0.0
	var from: Vector3 = enemy.global_position + Vector3.UP * BOLT_HEIGHT
	var to_p: Vector3 = (player.global_position + Vector3.UP) - from
	var dir: Vector3 = to_p.normalized() if to_p.length_squared() > 0.0001 else Vector3.FORWARD
	EnemyProjectile.launch(
		enemy.get_tree(),
		from,
		dir * data.projectile_speed,
		_bolt_cfg,
		cfg.damage * enemy.get_damage_multiplier(),
		player
	)
