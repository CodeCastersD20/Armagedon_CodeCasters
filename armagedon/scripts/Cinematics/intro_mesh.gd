class_name IntroMesh
extends RefCounted
## Primitivas y texturas procedurales para las cinemáticas (se crean una vez al cargar la escena).
## Convención: lo que brilla va en material_override (PsxStyle lo salta porque no conserva la
## emisión); lo demás va como material de superficie para que PsxStyle lo convierta.


static func mat(
	color: Color, texture: Texture2D = null, uv_scale: float = 1.0
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	if texture != null:
		m.albedo_texture = texture
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * uv_scale
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


static func glow(color: Color, energy: float, texture: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if texture != null:
		m.albedo_texture = texture
		m.emission_texture = texture
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


static func set_mat(mi: MeshInstance3D, material: StandardMaterial3D) -> void:
	if material.emission_enabled:
		mi.material_override = material
	else:
		mi.set_surface_override_material(0, material)


static func add(
	parent: Node3D, mesh: Mesh, pos: Vector3, material: StandardMaterial3D
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	set_mat(mi, material)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func box(
	parent: Node3D, pos: Vector3, size: Vector3, material: StandardMaterial3D
) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return add(parent, b, pos, material)


static func sphere(
	parent: Node3D, pos: Vector3, radius: float, material: StandardMaterial3D
) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 10
	s.rings = 6
	return add(parent, s, pos, material)


static func spire(
	parent: Node3D, base: Vector3, radius: float, height: float, material: StandardMaterial3D
) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 6
	return add(parent, c, base + Vector3(0.0, height * 0.5, 0.0), material)


## Segmento cónico entre dos puntos (cuernos, huesos...).
static func segment(
	parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, material: StandardMaterial3D
) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = maxf(a.distance_to(b), 0.01)
	c.radial_segments = 6
	c.rings = 1
	var mi := add(parent, c, (a + b) * 0.5, material)
	var up: Vector3 = (b - a).normalized()
	var side: Vector3 = (
		up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	)
	mi.basis = Basis(side, up, side.cross(up))
	return mi


static func quad(
	parent: Node3D, pos: Vector3, size: Vector2, material: StandardMaterial3D
) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	return add(parent, q, pos, material)


static func particles(
	color: Color, amount: int, lifetime: float, pos: Vector3, extents: Vector3
) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	p.mesh = q
	var m := glow(color, 1.5)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	p.material_override = m
	p.amount = amount
	p.lifetime = lifetime
	p.position = pos
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(0.0, -1.0, 0.0)
	p.spread = 25.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.preprocess = lifetime
	return p


# ------------------------------------------------------------------ texturas
static func radial_texture(color: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.9))
	g.set_color(1, Color(color, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 96
	return tex


static func lava_texture() -> NoiseTexture2D:
	var tex := NoiseTexture2D.new()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	tex.noise = noise
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.45, 0.05, 0.0))
	ramp.set_color(1, Color(1.0, 0.75, 0.2))
	tex.color_ramp = ramp
	return tex


## Ladrillo oscuro: hiladas desfasadas con junta negra y variación por pieza.
static func brick_texture(base: Color, rng: RandomNumberGenerator) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var mortar := base.darkened(0.6)
	for y: int in 64:
		var row: int = floori(float(y) / 8.0)
		for x: int in 64:
			var shift: int = 8 if row % 2 == 1 else 0
			var col: int = floori(float(x + shift) / 16.0)
			var is_joint: bool = y % 8 == 0 or (x + shift) % 16 == 0
			if is_joint:
				img.set_pixel(x, y, mortar)
				continue
			var seed_v: float = sin(float(row * 31 + col * 17)) * 0.5 + 0.5
			var c := base.darkened(seed_v * 0.25).lightened(rng.randf() * 0.05)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Pentagrama rojo (círculo + estrella) sobre fondo transparente.
static func pentagram_texture(color: Color) -> ImageTexture:
	var size: int = 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(size * 0.5, size * 0.5)
	var r: float = size * 0.44
	for i: int in 720:
		var a: float = TAU * float(i) / 720.0
		for t: float in [r - 1.5, r, r + 1.5]:
			_plot(img, c + Vector2(cos(a), sin(a)) * t, color)
	var pts: Array[Vector2] = []
	for k: int in 5:
		var a: float = -PI * 0.5 + TAU * float(k) / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r - 3.0))
	for k: int in 5:
		_line(img, pts[k], pts[(k + 2) % 5], color)
	return ImageTexture.create_from_image(img)


static func _line(img: Image, a: Vector2, b: Vector2, color: Color) -> void:
	var steps: int = int(a.distance_to(b))
	for i: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(i) / maxf(float(steps), 1.0))
		for o: Vector2 in [
			Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)
		]:
			_plot(img, p + o, color)


static func _plot(img: Image, p: Vector2, color: Color) -> void:
	var x: int = int(p.x)
	var y: int = int(p.y)
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, color)
