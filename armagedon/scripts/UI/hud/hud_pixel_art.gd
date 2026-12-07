class_name HudPixelArt
extends RefCounted
## Fábrica cacheada de texturas pixel-art PSX (32-bit con dithering) para el HUD gótico (#88).
## Todas las texturas se generan una sola vez en `static var` (cero new() por frame o golpe).

const ORB_SIZE: int = 50
const FAITH_W: int = 92
const FAITH_H: int = 16
const STAMINA_PIP_W: int = 28
const STAMINA_PIP_H: int = 10
const PLATE_SIZE: int = 36
const SLOT_SIZE: int = 36
const RUNES_W: int = 136
const RUNES_H: int = 48

const BAYER_4X4: Array[int] = [
	0,
	8,
	2,
	10,
	12,
	4,
	14,
	6,
	3,
	11,
	1,
	9,
	15,
	7,
	13,
	5,
]

static var _orb_under: ImageTexture
static var _orb_progress: ImageTexture
static var _orb_over: ImageTexture
static var _faith_under: ImageTexture
static var _faith_progress: ImageTexture
static var _faith_over: ImageTexture
static var _stamina_under: ImageTexture
static var _stamina_progress: ImageTexture
static var _stamina_over: ImageTexture
static var _iron_plate: ImageTexture
static var _slot_frame: ImageTexture
static var _chain_divider: ImageTexture
static var _score_runes: ImageTexture
static var _scythe_icon: ImageTexture
static var _faith_cross: ImageTexture
static var _stamina_chevron: ImageTexture


static func get_orb_under() -> ImageTexture:
	if _orb_under == null:
		_orb_under = _build_orb_under()
	return _orb_under


static func get_orb_progress() -> ImageTexture:
	if _orb_progress == null:
		_orb_progress = _build_orb_progress()
	return _orb_progress


static func get_orb_over() -> ImageTexture:
	if _orb_over == null:
		_orb_over = _build_orb_over()
	return _orb_over


static func get_faith_under() -> ImageTexture:
	if _faith_under == null:
		_faith_under = _build_bar_under(FAITH_W, FAITH_H, Color(0.05, 0.08, 0.14, 0.90))
	return _faith_under


static func get_faith_progress() -> ImageTexture:
	if _faith_progress == null:
		_faith_progress = _build_bar_progress(
			FAITH_W,
			FAITH_H,
			Color(0.14, 0.42, 0.86, 1.0),
			Color(0.32, 0.72, 1.0, 1.0),
			Color(0.76, 0.94, 1.0, 1.0),
		)
	return _faith_progress


static func get_faith_over() -> ImageTexture:
	if _faith_over == null:
		_faith_over = _build_bar_over(FAITH_W, FAITH_H, true)
	return _faith_over


static func get_stamina_under() -> ImageTexture:
	if _stamina_under == null:
		_stamina_under = _build_bar_under(
			STAMINA_PIP_W, STAMINA_PIP_H, Color(0.10, 0.06, 0.04, 0.9)
		)
	return _stamina_under


static func get_stamina_progress() -> ImageTexture:
	if _stamina_progress == null:
		_stamina_progress = _build_bar_progress(
			STAMINA_PIP_W,
			STAMINA_PIP_H,
			Color(0.74, 0.30, 0.06, 1.0),
			Color(0.96, 0.58, 0.14, 1.0),
			Color(1.0, 0.88, 0.48, 1.0),
		)
	return _stamina_progress


static func get_stamina_over() -> ImageTexture:
	if _stamina_over == null:
		_stamina_over = _build_bar_over(STAMINA_PIP_W, STAMINA_PIP_H, false)
	return _stamina_over


static func get_iron_plate_texture() -> ImageTexture:
	if _iron_plate == null:
		_iron_plate = _build_iron_plate()
	return _iron_plate


static func get_slot_frame_texture() -> ImageTexture:
	if _slot_frame == null:
		_slot_frame = _build_slot_frame()
	return _slot_frame


static func get_chain_divider_texture() -> ImageTexture:
	if _chain_divider == null:
		_chain_divider = _build_chain_divider()
	return _chain_divider


static func get_score_runes_watermark() -> ImageTexture:
	if _score_runes == null:
		_score_runes = _build_score_runes()
	return _score_runes


static func get_scythe_icon() -> ImageTexture:
	if _scythe_icon == null:
		_scythe_icon = _build_scythe_icon()
	return _scythe_icon


static func get_faith_cross_icon() -> ImageTexture:
	if _faith_cross == null:
		_faith_cross = _build_faith_cross_icon()
	return _faith_cross


static func get_stamina_chevron_icon() -> ImageTexture:
	if _stamina_chevron == null:
		_stamina_chevron = _build_stamina_chevron_icon()
	return _stamina_chevron


static func _bayer(x: int, y: int) -> float:
	return float(BAYER_4X4[(y & 3) * 4 + (x & 3)]) / 16.0


static func _new_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	return img


static func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _build_orb_under() -> ImageTexture:
	var img: Image = _new_img(ORB_SIZE, ORB_SIZE)
	var c: float = float(ORB_SIZE - 1) * 0.5
	for y: int in ORB_SIZE:
		for x: int in ORB_SIZE:
			var dx: float = float(x) - c
			var dy: float = float(y) - c
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist <= 18.8:
				var shade: float = clampf(1.0 - dist / 19.2, 0.0, 1.0)
				var d: float = _bayer(x, y) * 0.04
				(
					img
					. set_pixel(
						x,
						y,
						Color(
							0.10 + shade * 0.08 + d, 0.02 + shade * 0.02, 0.03 + shade * 0.02, 0.94
						),
					)
				)
	return ImageTexture.create_from_image(img)


static func _build_orb_progress() -> ImageTexture:
	var img: Image = _new_img(ORB_SIZE, ORB_SIZE)
	var c: float = float(ORB_SIZE - 1) * 0.5
	for y: int in ORB_SIZE:
		for x: int in ORB_SIZE:
			var dx: float = float(x) - c
			var dy: float = float(y) - c
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist > 18.2:
				continue
			# Esfera de sangre ditherada (paleta en blancos/rojos para permitir tinte dinámico).
			var light_dx: float = (float(x) - (c - 5.5)) / 17.0
			var light_dy: float = (float(y) - (c - 6.5)) / 17.0
			var ldist: float = sqrt(light_dx * light_dx + light_dy * light_dy)
			var grad: float = clampf(1.0 - ldist * 0.76, 0.0, 1.0)
			var rim: float = clampf((dist - 14.0) / 4.2, 0.0, 1.0)
			var tone: float = clampf(grad - rim * 0.42, 0.0, 1.0)
			var b: float = _bayer(x, y)
			var col: Color
			if tone + (b - 0.5) * 0.18 > 0.76:
				col = Color(1.0, 0.62, 0.52, 1.0)
			elif tone + (b - 0.5) * 0.22 > 0.46:
				col = Color(0.92, 0.18, 0.16, 1.0)
			elif tone + (b - 0.5) * 0.22 > 0.22:
				col = Color(0.68, 0.08, 0.09, 1.0)
			else:
				col = Color(0.38, 0.03, 0.05, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _build_orb_over() -> ImageTexture:
	var img: Image = _new_img(ORB_SIZE, ORB_SIZE)
	var c: float = float(ORB_SIZE - 1) * 0.5
	var iron_dark := Color(0.08, 0.06, 0.07, 1.0)
	var iron_mid := Color(0.26, 0.22, 0.24, 1.0)
	var iron_hi := Color(0.50, 0.44, 0.44, 1.0)
	var iron_rust := Color(0.38, 0.23, 0.18, 1.0)

	# Anillo de hierro envejecido con bisel y remaches.
	for y: int in ORB_SIZE:
		for x: int in ORB_SIZE:
			var dx: float = float(x) - c
			var dy: float = float(y) - c
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist < 17.5 or dist > 23.4:
				continue
			var b: float = _bayer(x, y)
			var top_lit: float = clampf((-dy * 0.65 - dx * 0.35) / 22.0 + 0.5, 0.0, 1.0)
			if dist < 18.5 or dist > 22.4:
				img.set_pixel(x, y, iron_dark)
			elif dist >= 19.4 and dist <= 21.2 and top_lit + (b - 0.5) * 0.25 > 0.56:
				img.set_pixel(x, y, iron_hi)
			elif (x + y * 3) % 7 == 0 and b > 0.55:
				img.set_pixel(x, y, iron_rust)
			else:
				img.set_pixel(x, y, iron_mid)

	# Reflejo sutil de cristal arriba-izquierda dentro del orbe.
	var glass := Color(1.0, 0.94, 0.88, 0.38)
	for pt: Vector2i in [
		Vector2i(14, 14),
		Vector2i(15, 13),
		Vector2i(16, 12),
		Vector2i(17, 12),
		Vector2i(13, 15),
		Vector2i(13, 16),
	]:
		_set_px(img, pt.x, pt.y, glass)

	# Puntas metálicas y remaches en los 8 ejes del anillo de hierro.
	for i: int in 8:
		var ang: float = float(i) * (TAU / 8.0) - PI * 0.5
		var cos_a: float = cos(ang)
		var sin_a: float = sin(ang)
		var long_spike: bool = i % 2 == 0
		var r_end: float = 24.4 if long_spike else 23.6
		var rx: int = roundi(c + cos_a * 20.4)
		var ry: int = roundi(c + sin_a * 20.4)
		_set_px(img, rx, ry, Color(0.76, 0.64, 0.48, 1.0))
		_set_px(img, rx + 1, ry + 1, iron_dark)
		var sx: int = roundi(c + cos_a * r_end)
		var sy: int = roundi(c + sin_a * r_end)
		var mx: int = roundi(c + cos_a * (r_end - 1.2))
		var my: int = roundi(c + sin_a * (r_end - 1.2))
		_set_px(img, mx, my, iron_hi)
		_set_px(img, sx, sy, iron_hi if long_spike else iron_mid)

	# Mini calaveras góticas en el remate superior e izquierdo del marco.
	_stamp_mini_skull(img, roundi(c) - 3, 0)
	_stamp_mini_skull(img, 0, roundi(c) - 3)
	return ImageTexture.create_from_image(img)


static func _stamp_mini_skull(img: Image, ox: int, oy: int) -> void:
	# Calavera pixel-art 7x6: borde oscuro, cráneo hueso luminoso y cuencas negras.
	var rows: PackedStringArray = [
		"..OOO..",
		".OBBBO.",
		"OBOOBOO",
		"OBOOBOO",
		".OBBBO.",
		"..O.O..",
	]
	var bone := Color(0.90, 0.84, 0.72, 1.0)
	var shade := Color(0.60, 0.52, 0.45, 1.0)
	var dark := Color(0.05, 0.03, 0.04, 1.0)
	for r: int in rows.size():
		var line: String = rows[r]
		for c_idx: int in line.length():
			var ch: String = line[c_idx]
			if ch == "O":
				_set_px(img, ox + c_idx, oy + r, dark)
			elif ch == "B":
				_set_px(img, ox + c_idx, oy + r, shade if r >= 4 else bone)


static func _build_bar_under(w: int, h: int, fill_col: Color) -> ImageTexture:
	var img: Image = _new_img(w, h)
	for y: int in range(1, h - 1):
		for x: int in range(1, w - 1):
			var cut: int = 1 if (y == 1 or y == h - 2) else 0
			if x >= w - 1 - cut:
				continue
			var shade: float = 0.85 if y <= 2 else 1.0
			img.set_pixel(
				x, y, Color(fill_col.r * shade, fill_col.g * shade, fill_col.b * shade, fill_col.a)
			)
	return ImageTexture.create_from_image(img)


static func _build_bar_progress(
	w: int, h: int, dark_col: Color, mid_col: Color, hi_col: Color
) -> ImageTexture:
	var img: Image = _new_img(w, h)
	for y: int in range(2, h - 2):
		var v: float = float(y - 2) / maxf(float(h - 5), 1.0)
		for x: int in range(2, w - 2):
			var b: float = _bayer(x, y)
			var col: Color
			if y == 2:
				col = hi_col if b < 0.75 else mid_col
			elif v + (b - 0.5) * 0.28 < 0.55:
				col = mid_col
			else:
				col = dark_col
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _build_bar_over(w: int, h: int, with_rivets: bool) -> ImageTexture:
	var img: Image = _new_img(w, h)
	var dark := Color(0.06, 0.04, 0.05, 1.0)
	var iron := Color(0.32, 0.27, 0.29, 1.0)
	var hi := Color(0.54, 0.47, 0.46, 1.0)
	var rivet := Color(0.72, 0.60, 0.44, 1.0)

	for x: int in w:
		_set_px(img, x, 0, dark)
		_set_px(img, x, h - 1, dark)
		if x > 0 and x < w - 1:
			_set_px(img, x, 1, hi if (x % 3 != 0) else iron)
			_set_px(img, x, h - 2, iron)
	for y: int in h:
		_set_px(img, 0, y, dark)
		_set_px(img, w - 1, y, dark)
		if y > 0 and y < h - 1:
			_set_px(img, 1, y, iron)
			_set_px(img, w - 2, y, iron)
	# Esquinas biseladas en el extremo derecho.
	_set_px(img, w - 1, 0, Color(0.0, 0.0, 0.0, 0.0))
	_set_px(img, w - 1, h - 1, Color(0.0, 0.0, 0.0, 0.0))
	_set_px(img, w - 2, 1, dark)
	_set_px(img, w - 2, h - 2, dark)
	if with_rivets:
		for rx: int in [4, w - 5]:
			_set_px(img, rx, 1, rivet)
			_set_px(img, rx, h - 2, rivet)
	return ImageTexture.create_from_image(img)


static func _build_iron_plate() -> ImageTexture:
	var img: Image = _new_img(PLATE_SIZE, PLATE_SIZE)
	var dark := Color(0.05, 0.03, 0.04, 0.96)
	var iron := Color(0.24, 0.20, 0.22, 0.96)
	var hi := Color(0.42, 0.36, 0.37, 0.96)
	var rust := Color(0.32, 0.18, 0.15, 0.94)
	var rivet := Color(0.68, 0.56, 0.42, 1.0)

	for y: int in PLATE_SIZE:
		for x: int in PLATE_SIZE:
			var edge: int = mini(mini(x, y), mini(PLATE_SIZE - 1 - x, PLATE_SIZE - 1 - y))
			var b: float = _bayer(x, y)
			if edge == 0:
				img.set_pixel(x, y, dark)
			elif edge == 1:
				img.set_pixel(x, y, hi if y == 1 or x == 1 else iron)
			elif edge == 2:
				img.set_pixel(x, y, rust if b > 0.68 else iron)
			elif edge == 3:
				img.set_pixel(x, y, dark)
			else:
				var grain: float = (b - 0.5) * 0.04
				(
					img
					. set_pixel(
						x,
						y,
						Color(0.07 + grain, 0.045 + grain * 0.5, 0.055 + grain * 0.5, 0.82),
					)
				)

	# Eslabones sutiles de cadena grabados en el riel superior e inferior.
	for cx: int in range(8, PLATE_SIZE - 8, 5):
		_set_px(img, cx, 1, dark)
		_set_px(img, cx + 1, 2, hi)
		_set_px(img, cx, PLATE_SIZE - 2, dark)
		_set_px(img, cx + 1, PLATE_SIZE - 3, hi)

	# Remaches en las 4 esquinas.
	for corner: Vector2i in [
		Vector2i(2, 2),
		Vector2i(PLATE_SIZE - 3, 2),
		Vector2i(2, PLATE_SIZE - 3),
		Vector2i(PLATE_SIZE - 3, PLATE_SIZE - 3),
	]:
		_set_px(img, corner.x, corner.y, rivet)
	return ImageTexture.create_from_image(img)


static func _build_slot_frame() -> ImageTexture:
	var img: Image = _new_img(SLOT_SIZE, SLOT_SIZE)
	var dark := Color(0.05, 0.03, 0.04, 0.96)
	var iron := Color(0.28, 0.23, 0.25, 0.96)
	var hi := Color(0.50, 0.42, 0.42, 0.96)
	var rivet := Color(0.76, 0.62, 0.42, 1.0)
	for y: int in SLOT_SIZE:
		for x: int in SLOT_SIZE:
			var edge: int = mini(mini(x, y), mini(SLOT_SIZE - 1 - x, SLOT_SIZE - 1 - y))
			if edge == 0:
				img.set_pixel(x, y, dark)
			elif edge == 1:
				img.set_pixel(x, y, hi if (y == 1 or x == 1) else iron)
			elif edge == 2:
				img.set_pixel(x, y, dark)
			else:
				var d: float = _bayer(x, y) * 0.03
				img.set_pixel(x, y, Color(0.06 + d, 0.04, 0.05 + d * 0.5, 0.78))
	for corner: Vector2i in [
		Vector2i(1, 1),
		Vector2i(SLOT_SIZE - 2, 1),
		Vector2i(1, SLOT_SIZE - 2),
		Vector2i(SLOT_SIZE - 2, SLOT_SIZE - 2),
	]:
		_set_px(img, corner.x, corner.y, rivet)
	return ImageTexture.create_from_image(img)


static func _build_chain_divider() -> ImageTexture:
	var w: int = 8
	var h: int = 24
	var img: Image = _new_img(w, h)
	var dark := Color(0.06, 0.04, 0.05, 0.95)
	var iron := Color(0.34, 0.28, 0.30, 0.95)
	var hi := Color(0.58, 0.50, 0.48, 0.95)
	for link: int in 4:
		var oy: int = 2 + link * 5
		if link % 2 == 0:
			for dy: int in 5:
				_set_px(img, 2, oy + dy, dark)
				_set_px(img, 5, oy + dy, dark)
				_set_px(img, 3, oy + dy, hi if dy <= 1 else iron)
				_set_px(img, 4, oy + dy, iron)
			_set_px(img, 3, oy + 2, dark)
			_set_px(img, 4, oy + 2, dark)
		else:
			for dy: int in 5:
				_set_px(img, 3, oy + dy, dark)
				_set_px(img, 4, oy + dy, hi if dy == 1 else iron)
	return ImageTexture.create_from_image(img)


static func _build_score_runes() -> ImageTexture:
	var img: Image = _new_img(RUNES_W, RUNES_H)
	var ink := Color(0.95, 0.86, 0.68, 1.0)
	var soft := Color(0.95, 0.86, 0.68, 0.60)
	# Emblema romboidal / sello gótico a la izquierda.
	var cx: int = 22
	var cy: int = 21
	for y: int in RUNES_H:
		for x: int in RUNES_W:
			var md: int = absi(x - cx) + absi(y - cy)
			if md == 17 or md == 12:
				_set_px(img, x, y, ink)
			elif md == 16 or md == 11:
				_set_px(img, x, y, soft)
	# Cruz gótica central dentro del sello.
	for dy: int in range(-10, 11):
		_set_px(img, cx, cy + dy, ink)
	for dx: int in range(-8, 9):
		_set_px(img, cx + dx, cy - 2, ink)
	# Riel de runas extendiéndose a la derecha bajo el puntaje.
	for x: int in range(38, RUNES_W - 6):
		var fade: float = clampf(1.0 - float(x - 38) / float(RUNES_W - 44), 0.15, 1.0)
		_set_px(img, x, 24, Color(ink.r, ink.g, ink.b, fade))
		if x % 6 == 0:
			_set_px(img, x, 22, Color(ink.r, ink.g, ink.b, fade * 0.85))
			_set_px(img, x, 26, Color(ink.r, ink.g, ink.b, fade * 0.85))
			_set_px(img, x + 2, 21, Color(ink.r, ink.g, ink.b, fade * 0.65))
	# Runas angulares discretas sobre la línea.
	for idx: int in 6:
		var rx: int = 44 + idx * 12
		var fade_r: float = clampf(1.0 - float(idx) * 0.14, 0.25, 1.0)
		var rc := Color(ink.r, ink.g, ink.b, fade_r)
		for dy: int in 7:
			_set_px(img, rx, 12 + dy, rc)
		_set_px(img, rx + 1, 13, rc)
		_set_px(img, rx + 2, 14, rc)
		_set_px(img, rx + 1, 16, rc)
		_set_px(img, rx - 1, 15, rc)
	return ImageTexture.create_from_image(img)


static func _build_scythe_icon() -> ImageTexture:
	var s: int = 16
	var img: Image = _new_img(s, s)
	var rows: PackedStringArray = [
		"....OOOOOO......",
		"..OOBBBBBBOO....",
		".OBBWWWWBBBO....",
		".OBWBBBO..BOO...",
		".OOBO....OBWO...",
		"..OO.....OHHO...",
		"........OHHO....",
		".......OHHO.....",
		"......OHHO......",
		".....OHHO.......",
		"....OHHO........",
		"...OHHO.........",
		"..OHHO..........",
		".OHHO...........",
		".OHO............",
		"..O.............",
	]
	var dark := Color(0.06, 0.04, 0.05, 1.0)
	var blade := Color(0.76, 0.78, 0.84, 1.0)
	var edge_w := Color(0.98, 0.96, 0.92, 1.0)
	var haft := Color(0.68, 0.50, 0.30, 1.0)
	for r: int in s:
		var line: String = rows[r]
		for c: int in s:
			var ch: String = line[c]
			if ch == "O":
				img.set_pixel(c, r, dark)
			elif ch == "B":
				img.set_pixel(c, r, blade)
			elif ch == "W":
				img.set_pixel(c, r, edge_w)
			elif ch == "H":
				img.set_pixel(c, r, haft)
	return ImageTexture.create_from_image(img)


## Cruz gótica/celeste afilada (16x16 Nearest) en azul cielo con contorno negro para Fe.
static func _build_faith_cross_icon() -> ImageTexture:
	var s: int = 16
	var img: Image = _new_img(s, s)
	var rows: PackedStringArray = [
		".......O........",
		"......OWO.......",
		".....OWBWO......",
		"......OBO.......",
		"..O...OBO...O...",
		".OWO..OBO..OWO..",
		"OWBBOOWBWOOBBWO.",
		".OBBBBBWBBBBBO..",
		"..OOOBBWBBOOO...",
		"......OBO.......",
		"......OBO.......",
		".....OWBWO......",
		"......OBO.......",
		"......OBO.......",
		".......O........",
		"................",
	]
	var dark := Color(0.04, 0.03, 0.05, 1.0)
	var sky := Color(0.36, 0.78, 1.0, 1.0)
	var hi := Color(0.78, 0.96, 1.0, 1.0)
	for r: int in s:
		var line: String = rows[r]
		for c: int in s:
			var ch: String = line[c]
			if ch == "O":
				img.set_pixel(c, r, dark)
			elif ch == "B":
				img.set_pixel(c, r, sky)
			elif ch == "W":
				img.set_pixel(c, r, hi)
	return ImageTexture.create_from_image(img)


## Mini doble chevrón / ala de impulso (16x16 Nearest) en ámbar con contorno negro para Estamina.
static func _build_stamina_chevron_icon() -> ImageTexture:
	var s: int = 16
	var img: Image = _new_img(s, s)
	var rows: PackedStringArray = [
		"................",
		"................",
		"..OO....OO......",
		".OWAO..OWAO.....",
		"..OAAO..OAAO....",
		"...OAAO..OAAO...",
		"....OAWO..OAWO..",
		".....OAWO..OAWO.",
		"....OAAO..OAAO..",
		"...OAAO..OAAO...",
		"..OAAO..OAAO....",
		".OAAO..OAAO.....",
		"..OO....OO......",
		"................",
		"................",
		"................",
	]
	var dark := Color(0.04, 0.03, 0.04, 1.0)
	var amber := Color(0.96, 0.62, 0.16, 1.0)
	var hi := Color(1.0, 0.88, 0.46, 1.0)
	for r: int in s:
		var line: String = rows[r]
		for c: int in s:
			var ch: String = line[c]
			if ch == "O":
				img.set_pixel(c, r, dark)
			elif ch == "A":
				img.set_pixel(c, r, amber)
			elif ch == "W":
				img.set_pixel(c, r, hi)
	return ImageTexture.create_from_image(img)
