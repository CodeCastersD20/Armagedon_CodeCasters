class_name FaithFireball
extends Area3D
## Proyectil del poder de Fe "Bola de fuego" (GDD §8.1, #80).
## Reutiliza malla, material y forma estáticos para evitar asignaciones por lanzamiento.

const DEFAULT_SPEED: float = 28.0
const DEFAULT_LIFETIME: float = 3.5
const VISUAL_RADIUS: float = 0.24
const HIT_RADIUS: float = 0.32

static var _shared_mesh: SphereMesh
static var _shared_material: StandardMaterial3D
static var _shared_shape: SphereShape3D

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = DEFAULT_SPEED
var _damage: float = 20.0
var _life_left: float = DEFAULT_LIFETIME
var _caster: Node
var _hit_done: bool = false


func setup(
	direction: Vector3,
	damage: float,
	caster: Node = null,
	speed: float = DEFAULT_SPEED,
	lifetime: float = DEFAULT_LIFETIME
) -> void:
	_direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector3.FORWARD
	_damage = maxf(damage, 0.0)
	_caster = caster
	_speed = maxf(speed, 1.0)
	_life_left = maxf(lifetime, 0.1)


func _ready() -> void:
	_ensure_shared_resources()
	collision_layer = 0
	# Capas 1 (enemigos base), 2 (mundo) y 3 (enemigos/TrainingDummy).
	collision_mask = 7
	monitoring = true
	monitorable = false

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = _shared_mesh
	mesh_inst.material_override = _shared_material
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_inst)

	var col := CollisionShape3D.new()
	col.shape = _shared_shape
	add_child(col)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _hit_done:
		return
	global_position += _direction * _speed * delta
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if _hit_done or body == null or body == _caster or body.is_in_group("player"):
		return
	_hit_done = true
	if body.has_method("take_damage"):
		body.call("take_damage", _damage, false)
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
		_shared_material.albedo_color = Color(1.0, 0.42, 0.08, 1.0)
		_shared_material.emission_enabled = true
		_shared_material.emission = Color(1.0, 0.25, 0.02, 1.0)
		_shared_material.emission_energy_multiplier = 2.5
	if _shared_shape == null:
		_shared_shape = SphereShape3D.new()
		_shared_shape.radius = HIT_RADIUS
