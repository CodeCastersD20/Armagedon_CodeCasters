class_name LuciferThroneAttack
extends BossAttack
## Trono fijo (Lucifer, GDD §7.3): habilidad corta; se sienta, invoca enemigos, lanza proyectiles
## y se cura muy poco.

const SUMMON_SCENE: PackedScene = preload("res://scenes/Enemies/Squeletor.tscn")
const ARENA_RADIUS: float = 21.0
const CENTER_HOLE_RADIUS: float = 6.5

var _active_left: float = 0.0
var _shot_left: float = 0.0


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	var data := cfg as LuciferThroneData
	_active_left = data.duration if data != null else 3.2
	_shot_left = 0.25
	var heal_frac: float = data.heal_fraction if data != null else 0.025
	enemy.heal(enemy.get_max_health() * heal_frac)
	_summon_minions(data)
	_fire_bolt(player, data)


func _step_active(delta: float, player: Node3D) -> bool:
	_active_left -= delta
	if _active_left <= 0.0:
		return false
	enemy.velocity.x = 0.0
	enemy.velocity.z = 0.0
	_face(player)
	_shot_left -= delta
	if _shot_left <= 0.0:
		var data := cfg as LuciferThroneData
		_shot_left = data.projectile_interval if data != null else 0.85
		_fire_bolt(player, data)
	return true


func _summon_minions(data: LuciferThroneData) -> void:
	var count: int = maxi(data.summon_count, 1) if data != null else 2
	var radius: float = data.summon_radius if data != null else 4.5
	var parent: Node = enemy.get_parent()
	if parent == null:
		return
	var base_angle: float = randf() * TAU
	for i: int in range(count):
		var minion := SUMMON_SCENE.instantiate() as Enemy
		if minion == null:
			continue
		minion.start_round = enemy.start_round
		var angle: float = base_angle + (TAU * float(i)) / float(count)
		var pos: Vector3 = _clamp_arena(
			enemy.global_position + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius),
			enemy.global_position.y,
		)
		parent.add_child(minion)
		minion.set_spawn_position(pos)


func _fire_bolt(player: Node3D, data: LuciferThroneData) -> void:
	if player == null or not is_instance_valid(player):
		return
	var speed: float = data.projectile_speed if data != null else 16.0
	var color: Color = data.projectile_color if data != null else Color(1.0, 0.2, 0.1, 1.0)
	var from: Vector3 = enemy.global_position + Vector3.UP * 2.4
	var to_p: Vector3 = (player.global_position + Vector3.UP * 1.0) - from
	var dir: Vector3 = to_p.normalized() if to_p.length_squared() > 0.0001 else Vector3.FORWARD
	(
		ViolenciaArrow
		. launch(
			enemy.get_tree(),
			from,
			dir * speed,
			cfg.damage * enemy.get_damage_multiplier(),
			color,
			player,
		)
	)


static func _clamp_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)
