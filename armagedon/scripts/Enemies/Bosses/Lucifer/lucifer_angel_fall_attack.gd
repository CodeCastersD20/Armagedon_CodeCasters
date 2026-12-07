class_name LuciferAngelFallAttack
extends BossAttack
## Caída del ángel (Lucifer, GDD §7.3): salta y cae sobre el jugador con una onda enorme.

const ARENA_RADIUS: float = 21.5
const CENTER_HOLE_RADIUS: float = 6.5


func cancel() -> void:
	super.cancel()
	if enemy != null and is_instance_valid(enemy):
		enemy.visible = true


func _choose_target(player: Node3D) -> Vector3:
	if player == null or not is_instance_valid(player):
		return enemy.global_position
	var flat := Vector2(player.global_position.x, player.global_position.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, enemy.global_position.y, flat.y)


func _telegraph() -> void:
	enemy.visible = false
	var data := cfg as LuciferAngelFallData
	var impact_r: float = data.impact_radius if data != null else 5.5
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), _target, impact_r, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.visible = true
	enemy.global_position = _target
	enemy.velocity = Vector3.ZERO
	_face(player)
	enemy.trigger_ability_attack_anim(0.55)
	var data := cfg as LuciferAngelFallData
	var impact_r: float = data.impact_radius if data != null else 5.5
	var tree: SceneTree = enemy.get_tree()
	ExplosionFx.spawn(tree, _target, impact_r)
	if player != null and is_instance_valid(player):
		var diff: Vector3 = player.global_position - _target
		diff.y = 0.0
		if diff.length() <= impact_r:
			_damage_player(player, cfg.damage)
	var start_r: float = data.ring_start_radius if data != null else 2.0
	var max_r: float = data.ring_max_radius if data != null else 24.0
	var speed: float = data.ring_expand_speed if data != null else 13.0
	var thickness: float = data.ring_thickness if data != null else 1.5
	var clearance: float = data.jump_clearance_height if data != null else 0.9
	var color: Color = data.ring_color if data != null else Color(1.0, 0.35, 0.1, 0.95)
	(
		BossShockwaveRing
		. spawn(
			tree,
			_target,
			start_r,
			max_r,
			speed,
			thickness,
			clearance,
			cfg.damage * enemy.get_damage_multiplier() * 0.75,
			color,
			player,
		)
	)
