class_name FraudeIllusionsAttack
extends BossAttack
## Ilusiones (Fraude, GDD §7.3): crea copias de sí mismo; solo el real recibe daño (sin sombra
## en las copias).

const ARENA_RADIUS: float = 21.0
const CENTER_HOLE_RADIUS: float = 7.0

var _decoys: Array[FraudeIllusionDecoy] = []


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.45)
	on_boss_died()
	var data := cfg as FraudeIllusionsData
	var count: int = maxi(data.illusion_count, 1) if data != null else 2
	var spawn_r: float = data.spawn_radius if data != null else 7.0
	var total_slots: int = count + 1
	var boss_slot: int = randi() % total_slots
	var center: Vector3 = player.global_position if player != null else enemy.global_position
	var base_angle: float = randf() * TAU
	var tree: SceneTree = enemy.get_tree()
	for i: int in range(total_slots):
		var angle: float = base_angle + (TAU * float(i)) / float(total_slots)
		var pos: Vector3 = _clamp_arena(
			center + Vector3(cos(angle) * spawn_r, 0.0, sin(angle) * spawn_r),
			enemy.global_position.y,
		)
		if i == boss_slot:
			enemy.global_position = pos
			enemy.velocity = Vector3.ZERO
		else:
			var decoy: FraudeIllusionDecoy = FraudeIllusionDecoy.spawn(tree, pos, data, player)
			if decoy != null:
				if not decoy.vanished.is_connected(_on_decoy_vanished):
					decoy.vanished.connect(_on_decoy_vanished)
				_decoys.append(decoy)


func on_boss_died() -> void:
	for decoy: FraudeIllusionDecoy in _decoys:
		if is_instance_valid(decoy):
			decoy.recycle()
	_decoys.clear()


func _on_decoy_vanished(decoy: FraudeIllusionDecoy) -> void:
	_decoys.erase(decoy)


static func _clamp_arena(pos: Vector3, ground_y: float) -> Vector3:
	var flat := Vector2(pos.x, pos.z)
	var dist: float = flat.length()
	if dist > 0.001:
		flat = (flat / dist) * clampf(dist, CENTER_HOLE_RADIUS, ARENA_RADIUS)
	return Vector3(flat.x, ground_y, flat.y)
