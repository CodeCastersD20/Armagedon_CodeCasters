class_name AttackSprite
extends RefCounted
## Texturas de los proyectiles y efectos de ataque (antes eran esferas lisas). Cada una es un quad
## billboard sin sombreado con arte pixel art; las mallas y los materiales se comparten (nada de
## crear recursos por disparo). Los sprites en gris se tiñen con el color del ataque.

const ORB: Texture2D = preload("res://assets/textures/attacks/orb_flame.png")
const SOUL: Texture2D = preload("res://assets/textures/attacks/soul.png")
const KISS: Texture2D = preload("res://assets/textures/attacks/kiss.png")
const BOULDER: Texture2D = preload("res://assets/textures/attacks/boulder.png")
const BUBBLE: Texture2D = preload("res://assets/textures/attacks/bubble.png")
const FLASH: Texture2D = preload("res://assets/textures/attacks/flash.png")
const TRAP_ORB: Texture2D = preload("res://assets/textures/attacks/trap_orb.png")

static var _quads: Dictionary = {}
static var _materials: Dictionary = {}


## Quad cuadrado de `size` metros de lado (uno por tamaño distinto).
static func quad(size: float) -> QuadMesh:
	var key: String = "%.3f" % size
	if not _quads.has(key):
		var mesh := QuadMesh.new()
		mesh.size = Vector2(size, size)
		_quads[key] = mesh
	return _quads[key]


## Material billboard de `texture`, teñido por `tint` (alfa incluido).
static func material(texture: Texture2D, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key: String = "%d|%s" % [texture.get_instance_id(), tint.to_html()]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.albedo_color = tint
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = mat
	return _materials[key]
