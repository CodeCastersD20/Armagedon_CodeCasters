class_name TitleStage
extends Node3D
## Fondo 3D de la pantalla de inicio (GDD §15, escena 1 "Splash"): sala de ladrillo morado ante la
## Puerta del Infierno (IntroGate), pilares con antorchas, rayo rojo desde la calavera hasta el
## suelo, brasas flotando y Zahariel de espaldas con las alas abiertas. La cámara orbita despacio.
## Todo se arma con primitivas PSX al cargar (una vez); nada se crea por frame.

const ZAHARIEL_SCENE: PackedScene = preload("res://assets/models/player/Zahariel.glb")
## Clip de pose del splash en Zahariel.glb; si no existe se usa `idle`.
const POSE_CLIPS: Array[String] = ["splash_pose", "idle"]
const BRICK_PURPLE: Color = Color(0.24, 0.13, 0.3)
const STONE_DARK: Color = Color(0.16, 0.1, 0.16)
const HELL_RED: Color = Color(0.9, 0.12, 0.04)
const EMBER: Color = Color(1.0, 0.42, 0.08)
const TORCH: Color = Color(1.0, 0.55, 0.15)
const GOLD: Color = Color(1.0, 0.78, 0.32)
const ZAHARIEL_POS: Vector3 = Vector3(0.0, 0.0, 6.0)
const ZAHARIEL_SCALE: float = 1.6
const PILLAR_X: float = 7.5
const PILLAR_Z: float = 4.0
const HALL_HALF_WIDTH: float = 10.0
const HALL_LENGTH: float = 18.0
## Encuadre del concept: cámara baja detrás de Zahariel mirando a la puerta.
const CAMERA_OFFSET: Vector3 = Vector3(0.0, 3.6, 11.5)
const CAMERA_TARGET: Vector3 = Vector3(0.0, 5.2, 0.0)
## Selección de partida: la cámara se acerca a Zahariel y gira hacia la tarjeta enfocada.
const CAMERA_SLOT_OFFSET: Vector3 = Vector3(0.0, 3.1, 8.8)
const SLOT_YAW_DEGREES: Array[float] = [-8.0, 0.0, 8.0]
const SLOT_MOVE_SECONDS: float = 0.6
const BEAM_ENERGY: float = 2.5
const AURA_ENERGY: float = 1.2
const FLASH_MULTIPLIER: float = 2.6
const FLASH_SECONDS: float = 0.5

## Media amplitud de la órbita de cámara (grados) y segundos por pasada.
@export var orbit_degrees: float = 8.0
@export var orbit_seconds: float = 14.0
@export var torch_flicker: float = 0.35

var _rng := RandomNumberGenerator.new()
var _torch_lights: Array[OmniLight3D] = []
var _torch_base_energy: float = 2.2
var _time: float = 0.0
var _gate: IntroGate
var _beam_light: OmniLight3D
var _aura_light: OmniLight3D
var _orbit_tween: Tween
var _camera_tween: Tween
var _yaw_tween: Tween
var _flash_tween: Tween

@onready var _pivot: Node3D = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/Camera3D


func _ready() -> void:
	_rng.seed = 21
	_gate = IntroGate.new()
	add_child(_gate)
	_gate.pulse(0)
	var brick := IntroMesh.mat(Color.WHITE, IntroMesh.brick_texture(BRICK_PURPLE, _rng), 0.35)
	_build_hall(brick)
	_build_pillars(brick)
	_build_beam()
	_build_zahariel()
	_build_embers()
	_apply_psx()
	_setup_camera()
	_play_orbit()


func _process(delta: float) -> void:
	_time += delta
	for i: int in _torch_lights.size():
		var n: float = sin(_time * 11.0 + float(i) * 2.1) * 0.5 + sin(_time * 23.0 + float(i))
		_torch_lights[i].light_energy = _torch_base_energy * (1.0 + n * torch_flicker * 0.5)


func _build_hall(brick: StandardMaterial3D) -> void:
	var stone := IntroMesh.mat(STONE_DARK)
	IntroMesh.box(
		self,
		Vector3(0.0, -0.1, HALL_LENGTH * 0.5),
		Vector3(HALL_HALF_WIDTH * 2.0 + 4.0, 0.2, HALL_LENGTH + 4.0),
		stone
	)
	for s: float in [-1.0, 1.0]:
		IntroMesh.box(
			self,
			Vector3(s * (HALL_HALF_WIDTH + 1.0), 12.0, HALL_LENGTH * 0.5),
			Vector3(2.0, 24.0, HALL_LENGTH + 2.0),
			brick
		)
	# Escalones ante la puerta.
	for i: int in 3:
		var depth: float = 3.0 - float(i)
		IntroMesh.box(
			self,
			Vector3(0.0, 0.12 + 0.25 * float(i), 0.9 + depth * 0.5),
			Vector3(12.0 - float(i) * 1.5, 0.25, depth),
			stone
		)
	# Charco de luz roja al pie de Zahariel, como una alfombra encendida.
	var pool := IntroMesh.quad(
		self,
		Vector3(0.0, 0.02, ZAHARIEL_POS.z + 3.0),
		Vector2(4.0, 12.0),
		IntroMesh.glow(HELL_RED, 1.4)
	)
	pool.rotation.x = -PI * 0.5


func _build_pillars(brick: StandardMaterial3D) -> void:
	var cap := IntroMesh.mat(STONE_DARK.lightened(0.15))
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * PILLAR_X, 0.0, PILLAR_Z)
		IntroMesh.box(self, base + Vector3(0.0, 9.0, 0.0), Vector3(2.0, 18.0, 2.0), brick)
		IntroMesh.box(self, base + Vector3(0.0, 0.4, 0.0), Vector3(2.5, 0.8, 2.5), cap)
		_build_torch(base + Vector3(-s * 1.05, 5.5, 0.0))


func _build_torch(pos: Vector3) -> void:
	IntroMesh.box(self, pos, Vector3(0.3, 0.7, 0.3), IntroMesh.mat(Color(0.08, 0.05, 0.05)))
	IntroMesh.spire(self, pos + Vector3(0.0, 0.35, 0.0), 0.22, 0.8, IntroMesh.glow(TORCH, 4.0))
	var light := OmniLight3D.new()
	light.light_color = TORCH
	light.omni_range = 9.0
	light.light_energy = _torch_base_energy
	light.position = pos + Vector3(0.0, 0.9, 0.4)
	add_child(light)
	_torch_lights.append(light)
	var sparks := IntroMesh.particles(
		TORCH, 10, 1.2, pos + Vector3(0.0, 0.9, 0.0), Vector3.ONE * 0.15
	)
	sparks.direction = Vector3.UP
	sparks.gravity = Vector3(0.0, 1.0, 0.0)
	add_child(sparks)


## Rayo rojo vertical desde la calavera hasta el suelo, detrás de Zahariel.
func _build_beam() -> void:
	IntroMesh.box(
		self, Vector3(0.0, 6.0, 0.45), Vector3(0.35, 12.0, 0.1), IntroMesh.glow(EMBER, 3.5)
	)
	_beam_light = OmniLight3D.new()
	_beam_light.light_color = HELL_RED
	_beam_light.omni_range = 14.0
	_beam_light.light_energy = BEAM_ENERGY
	_beam_light.position = Vector3(0.0, 3.0, 2.5)
	add_child(_beam_light)


func _build_zahariel() -> void:
	var zahariel := ZAHARIEL_SCENE.instantiate() as Node3D
	if zahariel == null:
		push_error("TitleStage: no se pudo instanciar Zahariel.glb")
		return
	add_child(zahariel)
	zahariel.position = ZAHARIEL_POS
	zahariel.rotation.y = PI
	zahariel.scale = Vector3.ONE * ZAHARIEL_SCALE
	var players: Array[Node] = zahariel.find_children("*", "AnimationPlayer", true, false)
	var anim := players[0] as AnimationPlayer if not players.is_empty() else null
	if anim != null:
		for clip: String in POSE_CLIPS:
			if anim.has_animation(clip):
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				anim.play(clip)
				break
	_aura_light = OmniLight3D.new()
	_aura_light.light_color = GOLD
	_aura_light.omni_range = 5.0
	_aura_light.light_energy = AURA_ENERGY
	_aura_light.position = Vector3(0.0, 1.4, 0.6)
	zahariel.add_child(_aura_light)
	var glow := Sprite3D.new()
	glow.texture = IntroMesh.radial_texture(GOLD)
	glow.pixel_size = 0.025
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shaded = false
	glow.transparent = true
	glow.modulate = Color(1.0, 1.0, 1.0, 0.35)
	glow.position = Vector3(0.0, 1.3, -0.3)
	zahariel.add_child(glow)


func _build_embers() -> void:
	for color: Color in [EMBER, GOLD]:
		var embers := IntroMesh.particles(
			color, 40, 7.0, Vector3(0.0, 2.0, 7.0), Vector3(HALL_HALF_WIDTH, 2.0, 7.0)
		)
		embers.direction = Vector3.UP
		embers.spread = 35.0
		embers.gravity = Vector3(0.0, 0.25, 0.0)
		embers.initial_velocity_min = 0.4
		embers.initial_velocity_max = 1.2
		add_child(embers)


## Selección de partida: acerca la cámara a Zahariel y detiene la órbita; al salir la reanuda.
func set_slot_view(active: bool) -> void:
	_kill(_camera_tween)
	_camera_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var target: Vector3 = CAMERA_SLOT_OFFSET if active else CAMERA_OFFSET
	_camera_tween.tween_property(_camera, "position", target, SLOT_MOVE_SECONDS)
	if active:
		_kill(_orbit_tween)
	else:
		_kill(_yaw_tween)
		_play_orbit()


## Tarjeta enfocada (0, 1, 2): la cámara gira hacia ella y el rayo y el aura destellan.
func highlight_slot(index: int) -> void:
	var yaw: float = deg_to_rad(SLOT_YAW_DEGREES[clampi(index, 0, SLOT_YAW_DEGREES.size() - 1)])
	_kill(_orbit_tween)
	_kill(_yaw_tween)
	_yaw_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_yaw_tween.tween_property(_pivot, "rotation:y", yaw, SLOT_MOVE_SECONDS)
	if _beam_light == null or _aura_light == null:
		return
	_kill(_flash_tween)
	_flash_tween = create_tween().set_parallel(true)
	_beam_light.light_energy = BEAM_ENERGY * FLASH_MULTIPLIER
	_aura_light.light_energy = AURA_ENERGY * FLASH_MULTIPLIER
	_flash_tween.tween_property(_beam_light, "light_energy", BEAM_ENERGY, FLASH_SECONDS)
	_flash_tween.tween_property(_aura_light, "light_energy", AURA_ENERGY, FLASH_SECONDS)


func _setup_camera() -> void:
	_pivot.position = ZAHARIEL_POS
	_pivot.rotation.y = 0.0
	_camera.position = CAMERA_OFFSET
	_camera.look_at(CAMERA_TARGET)
	_pivot.rotation.y = -deg_to_rad(orbit_degrees)


## Órbita lenta de la cámara alrededor de Zahariel (ida y vuelta, sin fin), desde el giro actual.
func _play_orbit() -> void:
	_kill(_orbit_tween)
	var half: float = deg_to_rad(orbit_degrees)
	var first_leg: float = absf(half - _pivot.rotation.y) / maxf(2.0 * half, 0.001)
	_orbit_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_orbit_tween.tween_property(_pivot, "rotation:y", half, maxf(orbit_seconds * first_leg, 0.05))
	_orbit_tween.tween_callback(_loop_orbit)


func _loop_orbit() -> void:
	var half: float = deg_to_rad(orbit_degrees)
	_orbit_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_orbit_tween.tween_property(_pivot, "rotation:y", -half, orbit_seconds)
	_orbit_tween.tween_property(_pivot, "rotation:y", half, orbit_seconds)


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _apply_psx() -> void:
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var glow := mi.material_override as StandardMaterial3D
		if glow != null and glow.emission_enabled:
			continue
		PsxStyle.apply(mi)
