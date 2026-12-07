class_name HerejiaFalseFaithAttack
extends BossAttack
## Falsa fe (Herejía, GDD §7.3): convierte las esferas de Vida y Fe del suelo en trampas que
## explotan (y si hay pocas, genera esferas trampa adicionales).

const ARENA_RADIUS: float = 21.5
const CENTER_HOLE_RADIUS: float = 6.5

var _health_positions: Array[Vector3] = []
var _faith_positions: Array[Vector3] = []


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	var tree: SceneTree = enemy.get_tree()
	_health_positions.clear()
	_faith_positions.clear()
	DropManager.consume_health_and_faith(tree, _health_positions, _faith_positions)
	var data := cfg as HerejiaFalseFaithData
	var min_traps: int = maxi(data.min_traps, 1) if data != null else 3
	var dur: float = data.trap_duration if data != null else 10.0
	var trig_r: float = data.trigger_radius if data != null else 1.8
	var expl_r: float = data.explosion_radius if data != null else 3.6
	var scatter: float = data.scatter_radius if data != null else 10.0
	var hp_c: Color = data.health_trap_color if data != null else Color(0.95, 0.15, 0.25, 0.95)
	var faith_c: Color = data.faith_trap_color if data != null else Color(0.35, 0.75, 1.0, 0.95)
	var scaled_dmg: float = cfg.damage * enemy.get_damage_multiplier()
	for pos: Vector3 in _health_positions:
		HerejiaFalseFaithTrap.spawn(tree, pos, dur, trig_r, expl_r, scaled_dmg, hp_c, player)
	for pos: Vector3 in _faith_positions:
		HerejiaFalseFaithTrap.spawn(tree, pos, dur, trig_r, expl_r, scaled_dmg, faith_c, player)
	var total: int = _health_positions.size() + _faith_positions.size()
	var origin: Vector3 = player.global_position if player != null else enemy.global_position
	for i: int in range(total, min_traps):
		var angle: float = randf() * TAU
		var dist: float = randf_range(3.0, scatter)
		var pos: Vector3 = _clamp_arena(
			origin + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist), enemy.global_position.y
		)
		var c: Color = hp_c if i % 2 == 0 else faith_c
		HerejiaFalseFaithTrap.spawn(tree, pos, dur, trig_r, expl_r, scaled_dmg, c, player)


static func _clamp_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)
