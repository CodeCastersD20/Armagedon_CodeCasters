class_name FaithPickup
extends Area3D
## Esfera azul de Fe (#64, #80): se atrae al jugador al acercarse y restaura Fe.

const VISUAL_RADIUS: float = 0.22
const MAGNET_RADIUS: float = 2.6
const COLLECT_DISTANCE: float = 0.9
const BOB_SPEED: float = 3.2
const BOB_AMPLITUDE: float = 0.08

static var _shared_mesh: SphereMesh
static var _shared_material: StandardMaterial3D
static var _shared_shape: SphereShape3D

# TODO(GDD §7): cantidad exacta de Fe por esfera azul es [PENDIENTE].
@export var amount: float = 25.0
@export var magnet_speed: float = 12.0

var _target: Node3D
var _collected: bool = false
var _visual: MeshInstance3D
var _bob_time: float = 0.0


func _ready() -> void:
	_ensure_shared_resources()
	# El jugador está en Collision Layer 1.
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	if get_child_count() == 0:
		_visual = MeshInstance3D.new()
		_visual.mesh = _shared_mesh
		_visual.material_override = _shared_material
		_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_visual)

		var col := CollisionShape3D.new()
		col.shape = _shared_shape
		add_child(col)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _collected:
		return
	if _visual != null:
		_bob_time += delta
		_visual.position.y = sin(_bob_time * BOB_SPEED) * BOB_AMPLITUDE
	if is_instance_valid(_target):
		var aim_pos: Vector3 = _target.global_position + Vector3.UP * 0.9
		global_position = global_position.move_toward(aim_pos, magnet_speed * delta)
		if global_position.distance_to(aim_pos) <= COLLECT_DISTANCE:
			_collect()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		_target = body


func _collect() -> void:
	if _collected:
		return
	_collected = true
	var faith_sys: Node = get_tree().get_first_node_in_group("faith_system")
	if faith_sys != null and faith_sys.has_method("restore_faith"):
		faith_sys.call("restore_faith", amount)
	elif is_instance_valid(_target) and _target.has_method("restore_faith"):
		_target.call("restore_faith", amount)
	queue_free()


static func _ensure_shared_resources() -> void:
	if _shared_mesh == null:
		_shared_mesh = SphereMesh.new()
		_shared_mesh.radius = VISUAL_RADIUS
		_shared_mesh.height = VISUAL_RADIUS * 2.0
		_shared_mesh.radial_segments = 10
		_shared_mesh.rings = 6
	if _shared_material == null:
		_shared_material = StandardMaterial3D.new()
		_shared_material.albedo_color = Color(0.22, 0.72, 1.0, 1.0)
		_shared_material.emission_enabled = true
		_shared_material.emission = Color(0.15, 0.55, 1.0, 1.0)
		_shared_material.emission_energy_multiplier = 2.0
	if _shared_shape == null:
		_shared_shape = SphereShape3D.new()
		_shared_shape.radius = MAGNET_RADIUS
