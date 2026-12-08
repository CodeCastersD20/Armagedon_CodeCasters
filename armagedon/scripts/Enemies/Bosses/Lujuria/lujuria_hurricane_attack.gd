class_name LujuriaHurricaneAttack
extends BossAttack
## Huracán (Lujuria, GDD §7.3): viento que empuja al jugador en una dirección unos segundos;
## hay que caminar contra él o usar coberturas.

const WORLD_MASK: int = 2
const TELEGRAPH_LINE_LENGTH: float = 14.0
const TELEGRAPH_LINE_OFFSET: float = 3.5

static var _cover_ray: PhysicsRayQueryParameters3D

var _wind_dir: Vector3 = Vector3.FORWARD
var _wind_left: float = 0.0
var _telegraph_origin: Vector3 = Vector3.ZERO


func _choose_target(player: Node3D) -> Vector3:
	var angle: float = randf() * TAU
	_wind_dir = Vector3(cos(angle), 0.0, sin(angle)).normalized()
	_telegraph_origin = player.global_position if player != null else enemy.global_position
	return _telegraph_origin


func _telegraph() -> void:
	var tree: SceneTree = enemy.get_tree()
	var perp := Vector3(-_wind_dir.z, 0.0, _wind_dir.x)
	var half: Vector3 = _wind_dir * (TELEGRAPH_LINE_LENGTH * 0.5)
	for lane: int in [-1, 0, 1]:
		var center: Vector3 = _telegraph_origin + perp * (float(lane) * TELEGRAPH_LINE_OFFSET)
		(
			TelegraphMarker
			. spawn_line(
				tree,
				center - half,
				center + half,
				0.9,
				cfg.telegraph_seconds,
				cfg.marker_color,
			)
		)


func _execute(_player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.4)
	var data := cfg as LujuriaHurricaneData
	_wind_left = data.wind_duration if data != null else 3.2


func _step_active(delta: float, player: Node3D) -> bool:
	_wind_left -= delta
	if _wind_left <= 0.0:
		return false
	if player == null or not is_instance_valid(player):
		return false
	var data := cfg as LujuriaHurricaneData
	var speed: float = data.wind_speed if data != null else 7.0
	var check_h: float = data.cover_check_height if data != null else 1.1
	var ray_dist: float = data.cover_ray_distance if data != null else 2.5
	var p := player as Player
	if p != null and not _is_in_cover(player, check_h, ray_dist):
		p.external_push += _wind_dir * speed
	return true


func _is_in_cover(player: Node3D, check_height: float, ray_distance: float) -> bool:
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	if space == null:
		return false
	if _cover_ray == null:
		_cover_ray = PhysicsRayQueryParameters3D.new()
		_cover_ray.collision_mask = WORLD_MASK
	var from: Vector3 = player.global_position + Vector3.UP * check_height
	_cover_ray.from = from
	_cover_ray.to = from - _wind_dir * ray_distance
	return not space.intersect_ray(_cover_ray).is_empty()
