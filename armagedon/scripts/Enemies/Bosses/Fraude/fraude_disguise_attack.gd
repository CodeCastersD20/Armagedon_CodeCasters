class_name FraudeDisguiseAttack
extends BossAttack
## Disfraz (Fraude, GDD §7.3): se encoge y se esconde entre la horda hasta emboscar o expirar.

var _disguised: bool = false
var _time_left: float = 0.0
var _applied_scale: float = 1.0


func cancel() -> void:
	super.cancel()
	_end_disguise()


func on_boss_died() -> void:
	_end_disguise()


func modify_damage(amount: float, _ignore_armor: bool) -> float:
	if _disguised and amount > 0.0:
		_end_disguise()
	return amount


func _choose_target(_player: Node3D) -> Vector3:
	return enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(_player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.4)
	var data := cfg as FraudeDisguiseData
	_time_left = data.disguise_duration if data != null else 6.0
	_start_disguise(data.disguise_scale if data != null else 0.6)


func _step_active(delta: float, player: Node3D) -> bool:
	if not _disguised:
		return false
	_time_left -= delta
	var data := cfg as FraudeDisguiseData
	var ambush_r: float = data.ambush_radius if data != null else 3.2
	if player != null and is_instance_valid(player):
		var diff: Vector3 = player.global_position - enemy.global_position
		diff.y = 0.0
		if diff.length() <= ambush_r:
			_end_disguise()
			enemy.trigger_ability_attack_anim(0.5)
			_damage_player(player, cfg.damage)
			return false
	if _time_left <= 0.0:
		_end_disguise()
		return false
	return true


func _start_disguise(target_scale: float) -> void:
	if _disguised or enemy == null:
		return
	_disguised = true
	_applied_scale = clampf(target_scale, 0.25, 1.0)
	enemy.focus_player = false
	_scale_children(_applied_scale)


func _end_disguise() -> void:
	if not _disguised or enemy == null or not is_instance_valid(enemy):
		_disguised = false
		return
	_disguised = false
	enemy.focus_player = true
	_scale_children(1.0 / _applied_scale)
	_applied_scale = 1.0


func _scale_children(factor: float) -> void:
	for child_name: String in ["Model", "CollisionShape3D"]:
		var child := enemy.get_node_or_null(child_name) as Node3D
		if child != null:
			child.scale *= factor
			child.position *= factor
