class_name LuciferDefeat
extends Node
## Derrota de Lucifer (ronda 100): hit-stop, cámara lenta orbitando mientras cae de rodillas
## (clip `death`), destello blanco y pantalla de victoria. Con ENTER sigue el juego: Lucifer
## muere de verdad (`Lucifer.finish_defeat()`) y el director pasa a El Vacío (ronda 101+).
## Todo corre en tiempo real: `Engine.time_scale` queda en 0 (hit-stop) y luego en cámara lenta.

const DEFAULT_DATA: LuciferCinematicData = preload("res://data/lucifer_cinematic.tres")

@export var data: LuciferCinematicData

var _boss: Lucifer
var _ctx: CircleTransitionContext
var _cam: Camera3D
var _layer: CanvasLayer
var _veil: ColorRect
var _embers: CPUParticles3D
var _shake: float = 0.0


func _ready() -> void:
	if data == null:
		data = DEFAULT_DATA
	set_process(false)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	if _cam == null or _shake <= 0.0:
		return
	_cam.h_offset = randf_range(-_shake, _shake)
	_cam.v_offset = randf_range(-_shake, _shake)


## Arranca la derrota de `boss` (que ya está marcado como muerto pero sigue en escena).
func play(boss: Lucifer) -> void:
	_boss = boss
	_ctx = CircleTransitionContext.new()
	var can_run: bool = _ctx.setup(get_tree(), boss.global_position)
	if can_run:
		_begin()
		await _slow_death()
		await _whiteout()
		await _victory_screen()
	_finish()


func _begin() -> void:
	_ctx.lock_all(true)
	_ctx.set_cinematic_view(true)
	_cam = Camera3D.new()
	_cam.fov = data.fov
	add_child(_cam)
	_cam.global_transform = (
		_ctx.camera.global_transform if _ctx.camera != null else _cam.global_transform
	)
	_cam.make_current()
	_layer = CanvasLayer.new()
	_layer.layer = 100
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.color = Color(1.0, 1.0, 1.0, 0.0)
	_layer.add_child(_veil)
	add_child(_layer)
	set_process(true)


## Hit-stop, cámara lenta con órbita y la caída de rodillas.
func _slow_death() -> void:
	_shake = data.defeat_shake_strength
	Engine.time_scale = 0.0
	await _real_wait(data.hitstop_seconds)
	Engine.time_scale = clampf(data.slowmo_scale, 0.05, 1.0)
	_boss.play_death_pose(data.clip_death)
	_spawn_embers()
	CircleTransition.play_sfx(CircleTransition.SFX_SOUL)
	var center: Vector3 = _boss.global_position + Vector3.UP * data.defeat_cam_height
	var start_angle: float = atan2(
		_cam.global_position.x - center.x, _cam.global_position.z - center.z
	)
	var orbit := func(t: float) -> void:
		var angle: float = start_angle + deg_to_rad(data.defeat_orbit_degrees) * t
		var offset := Vector3(sin(angle), 0.0, cos(angle)) * data.defeat_cam_distance
		_cam.look_at_from_position(center + offset, center)
	var tw: Tween = create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
	tw.tween_method(orbit, 0.0, 1.0, data.slowmo_seconds)
	await tw.finished


func _spawn_embers() -> void:
	_embers = CPUParticles3D.new()
	_embers.amount = 64
	_embers.lifetime = 2.5
	_embers.direction = Vector3.UP
	_embers.spread = 35.0
	_embers.initial_velocity_min = 2.0
	_embers.initial_velocity_max = 6.0
	_embers.gravity = Vector3(0.0, 1.0, 0.0)
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_embers.emission_sphere_radius = 2.0
	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16
	_embers.mesh = mesh
	_embers.material_override = CircleTransition.make_unshaded(Color(1.0, 0.55, 0.2), true)
	_boss.add_child(_embers)
	_embers.position = Vector3.UP * 2.5


func _whiteout() -> void:
	var tw: Tween = create_tween().set_ignore_time_scale(true)
	tw.tween_property(_veil, "color:a", 1.0, data.defeat_white_fade_seconds)
	await tw.finished
	_shake = 0.0
	Engine.time_scale = 1.0
	_boss.visible = false


## Pantalla de victoria: texto sobre el blanco, ENTER para seguir.
func _victory_screen() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	var title := _make_label(
		LocalizationManager.t("victory.title", "LUCIFER HA CAÍDO"), 56, Color(0.1, 0.02, 0.02)
	)
	var rounds := _make_label(
		LocalizationManager.t("victory.subtitle", "El trono está vacío"), 26, Color(0.2, 0.1, 0.1)
	)
	var score := _make_label(_score_text(), 30, Color(0.1, 0.02, 0.02))
	var hint := _make_label(
		LocalizationManager.t("victory.continue", "ENTER para descender al Vacío"),
		22,
		Color(0.3, 0.3, 0.3)
	)
	for label: Label in [title, rounds, score, hint]:
		label.modulate.a = 0.0
		box.add_child(label)
	_layer.add_child(box)
	var shown: Tween = create_tween().set_ignore_time_scale(true)
	for label: Label in [title, rounds, score, hint]:
		shown.tween_property(label, "modulate:a", 1.0, data.victory_fade_seconds * 0.5)
	await shown.finished
	while not Input.is_action_just_pressed("ui_accept") and is_inside_tree():
		await get_tree().process_frame
	box.queue_free()


func _score_text() -> String:
	var manager := get_tree().get_first_node_in_group("score_manager") as ScoreManager
	var points: int = manager.get_score() if manager != null else 0
	return LocalizationManager.tf("victory.score", [points])


func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


## Devuelve el control, mata de verdad a Lucifer y destapa la pantalla.
func _finish() -> void:
	set_process(false)
	Engine.time_scale = 1.0
	if _ctx != null and _ctx.player != null and is_instance_valid(_ctx.player):
		if _ctx.camera != null and is_instance_valid(_ctx.camera):
			_ctx.camera.make_current()
		_ctx.restore_player()
	if is_instance_valid(_embers):
		_embers.queue_free()
	if is_instance_valid(_boss):
		_boss.finish_defeat()
	if is_instance_valid(_veil) and is_inside_tree():
		var tw: Tween = create_tween().set_ignore_time_scale(true)
		tw.tween_property(_veil, "color:a", 0.0, data.victory_fade_seconds)
		await tw.finished
	queue_free()


## Espera en tiempo real (ignora Engine.time_scale).
func _real_wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
