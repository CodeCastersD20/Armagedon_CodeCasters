class_name AvariciaStealShardsAttack
extends BossAttack
## Robar Esquirlas (Avaricia, GDD §7.3): al golpear roba Esquirlas al jugador; las suelta si
## recibe un golpe fuerte o al morir.

var _stolen_shards: int = 0


func _choose_target(player: Node3D) -> Vector3:
	return player.global_position if player != null else enemy.global_position


func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), enemy.global_position, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	if player == null or not is_instance_valid(player):
		return
	var diff: Vector3 = player.global_position - enemy.global_position
	diff.y = 0.0
	if diff.length() <= cfg.radius:
		_damage_player(player, cfg.damage)
		_steal_from_economy()


func modify_damage(amount: float, _ignore_armor: bool) -> float:
	if _stolen_shards <= 0:
		return amount
	var data := cfg as AvariciaStealShardsData
	var threshold: float = data.heavy_hit_threshold if data != null else 80.0
	if amount >= threshold:
		_drop_stolen_shards()
	return amount


func on_boss_died() -> void:
	_drop_stolen_shards()


func _steal_from_economy() -> void:
	var tree: SceneTree = enemy.get_tree()
	if tree == null:
		return
	var economy: Node = tree.get_first_node_in_group("economy")
	if economy == null:
		return
	var data := cfg as AvariciaStealShardsData
	var want: int = maxi(data.steal_amount, 1) if data != null else 25
	var current: int = int(economy.get("balance"))
	var take: int = mini(want, maxi(current, 0))
	if take > 0 and economy.has_method("spend"):
		if economy.call("spend", take):
			_stolen_shards += take


func _drop_stolen_shards() -> void:
	if _stolen_shards <= 0:
		return
	var tree: SceneTree = enemy.get_tree()
	if tree == null:
		return
	var economy: Node = tree.get_first_node_in_group("economy")
	if economy != null and economy.has_method("add_shards"):
		economy.call("add_shards", _stolen_shards)
		_stolen_shards = 0
