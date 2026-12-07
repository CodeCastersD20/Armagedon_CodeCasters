class_name FraudeBackstabAttack
extends BossAttack
## Asesino a la espalda (Fraude, GDD §7.3): se vuelve invisible y aparece detrás del jugador para
## apuñalarlo.

const ARENA_RADIUS: float = 23.0
const CENTER_HOLE_RADIUS: float = 6.0


func cancel() -> void:
	super.cancel()
	if enemy != null and is_instance_valid(enemy):
		enemy.visible = true


func _choose_target(player: Node3D) -> Vector3:
	if player == null or not is_instance_valid(player):
		return enemy.global_position
	var data := cfg as FraudeBackstabData
	var dist: float = data.behind_distance if data != null else 2.4
	var behind: Vector3 = player.global_basis.z
	behind.y = 0.0
	behind = behind.normalized() if behind.length_squared() > 0.0001 else Vector3.BACK
	for dir: Vector3 in [
		behind,
		behind.rotated(Vector3.UP, PI * 0.5),
		behind.rotated(Vector3.UP, -PI * 0.5),
		-behind,
	]:
		var pos: Vector3 = player.global_position + dir * dist
		pos.y = enemy.global_position.y
		var flat := Vector2(pos.x, pos.z)
		if flat.length() <= ARENA_RADIUS and flat.length() >= CENTER_HOLE_RADIUS:
			return pos
	return enemy.global_position


func _telegraph() -> void:
	enemy.visible = false
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), _target, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.visible = true
	enemy.global_position = _target
	enemy.velocity = Vector3.ZERO
	_face(player)
	enemy.trigger_ability_attack_anim(0.5)
	if player == null or not is_instance_valid(player):
		return
	var diff: Vector3 = player.global_position - _target
	diff.y = 0.0
	if diff.length() <= cfg.radius:
		_damage_player(player, cfg.damage)
