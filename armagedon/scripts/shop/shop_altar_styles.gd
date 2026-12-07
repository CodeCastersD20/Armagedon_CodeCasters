class_name ShopAltarStyles
extends RefCounted
## Estilos 9-slice y recursos visuales PSX gótico/infernal del Altar del Mercante (ShopUI).

const TEX_STONE: Texture2D = preload("res://assets/textures/coliseo/tex_wall_03.png")
const TEX_METAL: Texture2D = preload("res://assets/textures/coliseo/tex_metal_01.png")
const TEX_PANEL_IRON: Texture2D = preload("res://assets/ui/shop/panel_wood_iron.png")
const TEX_PANEL_FIRE: Texture2D = preload("res://assets/ui/shop/panel_wood_fire.png")
const TEX_BTN_IRON: Texture2D = preload("res://assets/ui/shop/btn_iron.png")
const TEX_DIVIDER_SKULLS: Texture2D = preload("res://assets/ui/shop/divider_grate_skulls.png")
const TEX_MERCHANT_PORTRAIT: Texture2D = preload("res://assets/ui/shop/merchant_portrait.png")

const HOVER_SCALE := Vector2(1.015, 1.015)
const HOVER_TWEEN_SECONDS: float = 0.08
const PIP_SIZE: float = 6.0
const DIVIDER_HEIGHT: float = 28.0

var altar_outer: StyleBoxFlat
var altar_stone_bg: StyleBoxTexture
var portrait_outer: StyleBoxFlat
var portrait_plaque: StyleBoxTexture
var plate_hp_frame: StyleBoxFlat
var plate_faith_frame: StyleBoxFlat
var plate_shards_frame: StyleBoxFlat
var plate_iron_bg: StyleBoxTexture
var plate_shards_bg: StyleBoxTexture
var relic_normal: StyleBoxTexture
var relic_hover: StyleBoxTexture
var relic_pressed: StyleBoxTexture
var relic_disabled: StyleBoxTexture
var offer_normal: StyleBoxTexture
var offer_hover: StyleBoxTexture
var offer_disabled: StyleBoxTexture
var icon_frame: StyleBoxFlat
var icon_frame_dim: StyleBoxFlat
var buy_normal: StyleBoxTexture
var buy_hover: StyleBoxTexture
var buy_pressed: StyleBoxTexture
var buy_disabled: StyleBoxTexture
var close_normal: StyleBoxTexture
var close_hover: StyleBoxTexture
var close_pressed: StyleBoxTexture
var close_disabled: StyleBoxTexture
var next_normal: StyleBoxTexture
var next_hover: StyleBoxTexture
var next_pressed: StyleBoxTexture
var next_disabled: StyleBoxTexture
var pip_filled: StyleBoxFlat
var pip_filled_dim: StyleBoxFlat
var pip_empty: StyleBoxFlat


func _init() -> void:
	_build_shell_and_plate_styles()
	_build_card_and_pip_styles()
	_build_button_styles()


func _build_shell_and_plate_styles() -> void:
	altar_outer = ShopTheme.make_box(
		ShopTheme.COLOR_IRON_DARK, ShopTheme.COLOR_IRON_RIVET, 2, 0.0, 0.0, true
	)
	altar_outer.shadow_size = 5
	altar_outer.shadow_offset = Vector2(3.0, 3.0)

	altar_stone_bg = ShopTheme.make_textured_box(
		TEX_STONE, Color(0.24, 0.16, 0.18, 0.98), 0.0, 7.0, 4.0
	)

	portrait_outer = ShopTheme.make_box(
		ShopTheme.COLOR_IRON_DARK, ShopTheme.COLOR_GOLD, 2, 0.0, 0.0, true
	)
	portrait_outer.shadow_size = 3
	portrait_outer.shadow_offset = Vector2(2.0, 2.0)

	portrait_plaque = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.88, 0.80, 0.76, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 2.0, 14.0, 2.0
	)

	plate_hp_frame = ShopTheme.make_asym_box(
		ShopTheme.COLOR_IRON_DARK, ShopTheme.COLOR_CRIMSON, 3, 1, 1, 1, 0.0, 0.0, false
	)
	plate_faith_frame = ShopTheme.make_asym_box(
		ShopTheme.COLOR_IRON_DARK, ShopTheme.COLOR_SPECTRAL_CYAN, 3, 1, 1, 1, 0.0, 0.0, false
	)
	plate_shards_frame = ShopTheme.make_asym_box(
		ShopTheme.COLOR_IRON_DARK, ShopTheme.COLOR_GOLD, 3, 2, 2, 2, 0.0, 0.0, true
	)
	plate_iron_bg = ShopTheme.make_textured_box(
		TEX_METAL, Color(0.82, 0.74, 0.72, 0.98), 4.0, 6.0, 2.0
	)
	plate_shards_bg = ShopTheme.make_textured_box(
		TEX_METAL, Color(0.92, 0.78, 0.66, 0.98), 4.0, 7.0, 3.0
	)


func _build_card_and_pip_styles() -> void:
	# panel_wood_iron / panel_wood_fire (180x95): 52 px laterales protegen calaveras y cadenas.
	relic_normal = ShopTheme.make_nine_slice_box(
		TEX_PANEL_IRON, Color(1.0, 1.0, 1.0, 1.0), 52.0, 13.0, 52.0, 13.0, 0.0, 0.0, 0.0, 0.0
	)
	relic_hover = ShopTheme.make_nine_slice_box(
		TEX_PANEL_FIRE, Color(1.0, 1.0, 1.0, 1.0), 52.0, 13.0, 52.0, 13.0, 0.0, 0.0, 0.0, 0.0
	)
	relic_pressed = ShopTheme.make_nine_slice_box(
		TEX_PANEL_FIRE, Color(0.86, 0.78, 0.74, 1.0), 52.0, 13.0, 52.0, 13.0, 0.0, 0.0, 0.0, 0.0
	)
	relic_disabled = ShopTheme.make_nine_slice_box(
		TEX_PANEL_IRON, Color(0.76, 0.70, 0.68, 0.96), 52.0, 13.0, 52.0, 13.0, 0.0, 0.0, 0.0, 0.0
	)

	offer_normal = ShopTheme.make_nine_slice_box(
		TEX_PANEL_IRON, Color(1.0, 1.0, 1.0, 1.0), 52.0, 16.0, 52.0, 16.0, 15.0, 7.0, 15.0, 9.0
	)
	offer_hover = ShopTheme.make_nine_slice_box(
		TEX_PANEL_FIRE, Color(1.0, 1.0, 1.0, 1.0), 52.0, 16.0, 52.0, 16.0, 15.0, 7.0, 15.0, 9.0
	)
	offer_disabled = ShopTheme.make_nine_slice_box(
		TEX_PANEL_IRON, Color(0.76, 0.70, 0.68, 0.96), 52.0, 16.0, 52.0, 16.0, 15.0, 7.0, 15.0, 9.0
	)

	icon_frame = ShopTheme.make_box(
		ShopTheme.COLOR_CHARCOAL, ShopTheme.COLOR_GOLD, 1, 0.0, 0.0, false
	)
	icon_frame_dim = ShopTheme.make_box(
		ShopTheme.COLOR_CHARCOAL, ShopTheme.COLOR_IRON_RIVET, 1, 0.0, 0.0, false
	)

	var scorched_border := Color(0.14, 0.05, 0.03, 1.0)
	pip_filled = ShopTheme.make_box(ShopTheme.COLOR_FIRE_EMBER, scorched_border, 1, 0.0, 0.0, true)
	pip_filled.shadow_color = ShopTheme.COLOR_EMBER_SHADOW
	pip_filled.shadow_size = 2
	pip_filled.shadow_offset = Vector2.ZERO

	pip_filled_dim = ShopTheme.make_box(
		ShopTheme.COLOR_EMBER_DIM, scorched_border, 1, 0.0, 0.0, false
	)
	pip_empty = ShopTheme.make_box(
		ShopTheme.COLOR_CHARCOAL, ShopTheme.COLOR_IRON_BORDER, 1, 0.0, 0.0, false
	)


func _build_button_styles() -> void:
	# btn_iron (67x26): bandas laterales remachadas de 13 px protegidas con 9-slice.
	buy_normal = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.92, 0.92, 0.92, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 0.0, 14.0, 0.0
	)
	buy_hover = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(1.12, 1.04, 0.92, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 0.0, 14.0, 0.0
	)
	buy_pressed = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.74, 0.68, 0.64, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 0.0, 14.0, 0.0
	)
	buy_disabled = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.55, 0.50, 0.50, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 0.0, 14.0, 0.0
	)

	close_normal = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.92, 0.92, 0.92, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 1.0, 14.0, 1.0
	)
	close_hover = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(1.12, 1.04, 0.92, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 1.0, 14.0, 1.0
	)
	close_pressed = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.74, 0.68, 0.64, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 1.0, 14.0, 1.0
	)
	close_disabled = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.55, 0.50, 0.50, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 1.0, 14.0, 1.0
	)

	next_normal = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(1.04, 0.80, 0.74, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 1.0, 14.0, 1.0
	)
	next_hover = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(1.16, 0.98, 0.84, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 1.0, 14.0, 1.0
	)
	next_pressed = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.78, 0.60, 0.54, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 1.0, 14.0, 1.0
	)
	next_disabled = ShopTheme.make_nine_slice_box(
		TEX_BTN_IRON, Color(0.55, 0.50, 0.50, 1.0), 13.0, 4.0, 13.0, 4.0, 14.0, 1.0, 14.0, 1.0
	)


## Construye el separador de reja con calaveras y cadenas repetido horizontalmente.
func create_skulls_grate_divider() -> TextureRect:
	var divider := TextureRect.new()
	divider.name = "SkullsGrateDivider"
	divider.texture = TEX_DIVIDER_SKULLS
	divider.custom_minimum_size = Vector2(0.0, DIVIDER_HEIGHT)
	divider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	divider.stretch_mode = TextureRect.STRETCH_TILE
	divider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider


## Construye un indicador individual de nivel estilo brasa/gema (7x7 px).
func create_level_pip() -> PanelContainer:
	var pip := PanelContainer.new()
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.custom_minimum_size = Vector2(PIP_SIZE, PIP_SIZE)
	pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pip.add_theme_stylebox_override("panel", pip_empty)
	return pip


## Actualiza el aspecto encendido/apagado de todos los pips de nivel de una tarjeta.
func refresh_level_pips(pips: Array[PanelContainer], current_level: int, enabled: bool) -> void:
	for i: int in pips.size():
		var pip: PanelContainer = pips[i]
		if i < current_level:
			pip.add_theme_stylebox_override("panel", pip_filled if enabled else pip_filled_dim)
		else:
			pip.add_theme_stylebox_override("panel", pip_empty)


## Aplica un Tween sutil de escala (1.0 -> 1.015 en 0.08s) centrado al hacer hover/focus.
static func animate_card_scale(card: Control, active: bool) -> void:
	var target: Vector2 = HOVER_SCALE if active else Vector2.ONE
	card.z_index = 2 if active else 0
	if card.size.x > 0.0 and card.size.y > 0.0:
		card.pivot_offset = card.size * 0.5
	if card.has_meta("_hover_tween"):
		var prev := card.get_meta("_hover_tween") as Tween
		if prev != null and prev.is_valid():
			prev.kill()
	if not card.is_inside_tree():
		card.scale = target
		return
	var tw: Tween = card.create_tween().set_ignore_time_scale(true)
	(
		tw
		. tween_property(card, "scale", target, HOVER_TWEEN_SECONDS)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	card.set_meta("_hover_tween", tw)
