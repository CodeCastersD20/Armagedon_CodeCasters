class_name IntroGate
extends Node3D
## Puerta del Infierno de la intro (lámina, tomas 1-4): muro de ladrillo oscuro, marco de piedra
## con arco apuntado de castillo, calavera con cuernos en el tímpano, un pentagrama rojo en cada
## hoja, la grieta roja que late entre las hojas y las hojas que se abren de par en par
## hacia dentro.
## Origen: centro del umbral a ras de suelo; la cara exterior mira a +Z.

const OPENING_HALF: float = 3.6
const DOOR_HEIGHT: float = 8.0
const ARCH_SPAN: float = 8.4
const STONE: Color = Color(0.36, 0.34, 0.32)
const BRICK: Color = Color(0.2, 0.15, 0.15)
const HELL_RED: Color = Color(0.9, 0.12, 0.04)
const GOAT_SKULL: PackedScene = preload("res://assets/models/props/goat_skull/GoatSkull.glb")
## Ancho de la calavera (envergadura de los cuernos) y centro en el tímpano.
const SKULL_WIDTH: float = 5.4
const SKULL_CENTER: Vector3 = Vector3(0.0, 12.2, 0.9)

var _door_l: Node3D
var _door_r: Node3D
var _seam_mat: StandardMaterial3D
var _inner_light: OmniLight3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 13
	var brick := IntroMesh.mat(Color.WHITE, IntroMesh.brick_texture(BRICK, _rng), 0.35)
	var stone := IntroMesh.mat(STONE)
	_build_wall(brick)
	_build_frame(stone)
	_build_skull()
	_build_doors()
	_build_glow()


## Abre las hojas de par en par y deja que la luz roja inunde la avenida.
func open(seconds: float) -> void:
	var t := create_tween().set_parallel(true)
	var rot: float = deg_to_rad(100.0)
	t.tween_property(_door_l, "rotation:y", rot, seconds).set_trans(Tween.TRANS_SINE)
	t.tween_property(_door_r, "rotation:y", -rot, seconds).set_trans(Tween.TRANS_SINE)
	t.tween_property(_inner_light, "light_energy", 10.0, seconds * 0.85)
	t.tween_property(_seam_mat, "emission_energy_multiplier", 0.0, seconds * 0.3)


## Latido de la grieta roja entre las hojas.
func pulse(beats: int) -> void:
	var t := create_tween().set_loops(beats)
	t.tween_property(_seam_mat, "emission_energy_multiplier", 5.0, 0.3)
	t.tween_property(_seam_mat, "emission_energy_multiplier", 1.2, 0.4)


func _build_wall(brick: StandardMaterial3D) -> void:
	var side_w: float = 18.0
	var x: float = OPENING_HALF + 1.2 + side_w * 0.5
	IntroMesh.box(self, Vector3(-x, 12.0, -1.5), Vector3(side_w, 24.0, 3.0), brick)
	IntroMesh.box(self, Vector3(x, 12.0, -1.5), Vector3(side_w, 24.0, 3.0), brick)
	# Por encima del arco y tímpano (relleno detrás de las dovelas, con los enjutos).
	IntroMesh.box(self, Vector3(0.0, 20.0, -1.5), Vector3(2.0 * x - side_w, 8.0, 3.0), brick)
	IntroMesh.box(self, Vector3(0.0, 12.0, -0.9), Vector3(ARCH_SPAN + 1.2, 8.0, 1.8), brick)
	# Postes rojos a los lados (como en la lámina).
	for s: float in [-1.0, 1.0]:
		IntroMesh.box(
			self,
			Vector3(s * 12.5, 9.0, 1.0),
			Vector3(1.4, 18.0, 1.4),
			IntroMesh.glow(HELL_RED, 0.6)
		)


## Marco de castillo: jambas de sillares y arco apuntado de dovelas con clave.
func _build_frame(stone: StandardMaterial3D) -> void:
	var jamb_x: float = OPENING_HALF + 0.6
	for i: int in 8:
		var w: float = 1.2 if i % 2 == 0 else 1.45
		for s: float in [-1.0, 1.0]:
			IntroMesh.box(
				self,
				Vector3(s * (jamb_x + (w - 1.2) * 0.5), 0.5 + i, 0.2),
				Vector3(w, 0.95, 1.6),
				stone
			)
	# Arco apuntado equilátero: cada lado es un arco de radio = luz, con centro en la jamba opuesta.
	var r: float = ARCH_SPAN
	var blocks: int = 7
	for s: float in [-1.0, 1.0]:
		var center := Vector2(-s * jamb_x, DOOR_HEIGHT)
		for k: int in blocks:
			var a0: float = deg_to_rad(0.0 + 60.0 * float(k) / blocks)
			var a1: float = deg_to_rad(0.0 + 60.0 * float(k + 1) / blocks)
			var p0 := center + Vector2(s * cos(a0), sin(a0)) * r
			var p1 := center + Vector2(s * cos(a1), sin(a1)) * r
			var mid := (p0 + p1) * 0.5
			var block := IntroMesh.box(
				self,
				Vector3(mid.x, mid.y, 0.2),
				Vector3(1.25, p0.distance_to(p1) * 0.96, 1.6),
				stone
			)
			block.rotation.z = (p1 - p0).angle() - PI * 0.5
	var apex_y: float = DOOR_HEIGHT + r * sin(deg_to_rad(60.0))
	IntroMesh.box(self, Vector3(0.0, apex_y, 0.25), Vector3(1.0, 1.6, 1.7), stone)
	# Dintel de piedra sobre las hojas.
	IntroMesh.box(
		self,
		Vector3(0.0, DOOR_HEIGHT + 0.35, 0.15),
		Vector3(OPENING_HALF * 2.0 + 0.4, 0.7, 1.4),
		stone
	)


## Calavera de carnero de cuernos negros (GoatSkull.glb, versión PSX) en el tímpano, con los
## ojos encendidos en rojo.
func _build_skull() -> void:
	var skull := GOAT_SKULL.instantiate() as Node3D
	skull.scale = Vector3.ONE * SKULL_WIDTH
	skull.position = SKULL_CENTER
	add_child(skull)
	for s: float in [-1.0, 1.0]:
		var eye := SKULL_CENTER + Vector3(s * 0.07, -0.04, 0.2) * SKULL_WIDTH
		IntroMesh.sphere(self, eye, 0.13, IntroMesh.glow(HELL_RED, 6.0))
	var eye_light := OmniLight3D.new()
	eye_light.light_color = HELL_RED
	eye_light.omni_range = 4.0
	eye_light.light_energy = 1.5
	eye_light.position = SKULL_CENTER + Vector3(0.0, 0.0, 1.6)
	add_child(eye_light)


## Hojas de la puerta: pivotan en las jambas; cada una lleva un pentagrama rojo.
func _build_doors() -> void:
	var wood := IntroMesh.mat(Color(0.24, 0.1, 0.07))
	var iron := IntroMesh.mat(Color(0.1, 0.08, 0.08))
	var penta := IntroMesh.glow(HELL_RED, 2.5, IntroMesh.pentagram_texture(Color(1.0, 0.18, 0.06)))
	_door_l = _door(-1.0, wood, iron, penta)
	_door_r = _door(1.0, wood, iron, penta)
	_seam_mat = IntroMesh.glow(Color(1.0, 0.25, 0.05), 1.2)
	IntroMesh.box(
		self, Vector3(0.0, DOOR_HEIGHT * 0.5, 0.25), Vector3(0.12, DOOR_HEIGHT, 0.1), _seam_mat
	)
	# Línea roja desde la calavera hasta el suelo y haz vertical sobre la muralla.
	IntroMesh.box(self, Vector3(0.0, 9.6, 0.35), Vector3(0.1, 1.6, 0.05), _seam_mat)
	IntroMesh.box(
		self, Vector3(0.0, 36.0, -1.5), Vector3(0.8, 24.0, 0.8), IntroMesh.glow(HELL_RED, 3.0)
	)


func _door(
	side: float, wood: StandardMaterial3D, iron: StandardMaterial3D, penta: StandardMaterial3D
) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(side * OPENING_HALF, 0.0, 0.0)
	add_child(pivot)
	var inward: float = -side
	IntroMesh.box(
		pivot,
		Vector3(inward * OPENING_HALF * 0.5, DOOR_HEIGHT * 0.5, 0.0),
		Vector3(OPENING_HALF, DOOR_HEIGHT, 0.35),
		wood
	)
	for y: float in [1.2, 4.0, 6.8]:
		IntroMesh.box(
			pivot,
			Vector3(inward * OPENING_HALF * 0.5, y, 0.2),
			Vector3(OPENING_HALF, 0.22, 0.06),
			iron
		)
	IntroMesh.quad(pivot, Vector3(inward * OPENING_HALF * 0.5, 4.9, 0.24), Vector2(2.6, 2.6), penta)
	return pivot


## Interior incandescente con rayos y la luz que sale al abrir.
func _build_glow() -> void:
	IntroMesh.box(
		self,
		Vector3(0.0, DOOR_HEIGHT * 0.5, -7.0),
		Vector3(OPENING_HALF * 2.4, DOOR_HEIGHT * 1.4, 0.5),
		IntroMesh.glow(Color(1.0, 0.55, 0.15), 2.5)
	)
	for i: int in 9:
		var x: float = _rng.randf_range(-3.0, 3.0)
		var h: float = _rng.randf_range(3.0, 9.0)
		IntroMesh.box(
			self,
			Vector3(x, h * 0.5, -6.6),
			Vector3(0.25, h, 0.1),
			IntroMesh.glow(Color(1.0, 0.85, 0.4), 3.0)
		)
	_inner_light = OmniLight3D.new()
	_inner_light.light_color = Color(1.0, 0.28, 0.08)
	_inner_light.omni_range = 45.0
	_inner_light.light_energy = 0.5
	_inner_light.position = Vector3(0.0, 6.0, -2.5)
	add_child(_inner_light)
