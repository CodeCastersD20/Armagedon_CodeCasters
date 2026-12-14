class_name LuciferEntrance
extends Node
## Cinemática de aparición de Lucifer (ronda 100): el trono se ilumina, se levanta, salta desde
## la aguja (24 m) y cae en la arena. BossSpawner la espera antes de crear al jefe real, que nace
## en `landing`. Mantener `ui_accept` la salta. Termina con la pantalla en negro; el spawner
## llama a `fade_back()` cuando el jefe ya está en su sitio.

const DEFAULT_DATA: LuciferCinematicData = preload("res://data/lucifer_cinematic.tres")

@export var data: LuciferCinematicData

var _ctx: CircleTransitionContext
var _throne: LuciferThrone
var _actor: Node3D
var _cam: Camera3D
var _hint_layer: CanvasLayer
var _flash: ColorRect
var _skipped: bool = false
var _running: bool = false
var _held: float = 0.0
var _restore_silhouette: bool = false


func _ready() -> void:
	if data == null:
		data = DEFAULT_DATA
	set_process(false)


func _exit_tree() -> void:
	if _running:
		_cleanup()


func _process(delta: float) -> void:
	_held = _held + delta if Input.is_action_pressed("ui_accept") else 0.0
	if _held >= maxf(data.skip_hold_seconds, 0.1):
		_skipped = true


## Reproduce la cinemática entera. `landing` = donde caerá el jefe. `restore_silhouette`
## (depuración) devuelve la silueta al trono al terminar. Devuelve false si no pudo correr.
func play(landing: Vector3, restore_silhouette: bool = false) -> bool:
	_restore_silhouette = restore_silhouette
	if not _setup(landing):
		return false
	_running = true
	set_process(true)
	_begin()
	var ok: bool = await _establishing()
	ok = ok and await _rise()
	ok = ok and await _leap(landing)
	ok = ok and await _land(landing)
	if not _skipped:
		await _wait(0.2)
	await _ctx.fade(Color.BLACK, 1.0, data.black_fade_seconds)
	_cleanup()
	return true


## Quita el negro del final (el jefe real ya está en la arena).
func fade_back() -> void:
	if _ctx != null:
		await _ctx.fade(Color.BLACK, 0.0, data.black_fade_seconds * 1.5)


func _setup(landing: Vector3) -> bool:
	_throne = get_tree().get_first_node_in_group("lucifer_throne") as LuciferThrone
	if _throne == null:
		push_error("LuciferEntrance: no hay LuciferThrone en la escena")
		return false
	_ctx = CircleTransitionContext.new()
	return _ctx.setup(get_tree(), landing)


func _begin() -> void:
	_ctx.lock_all(true)
	_ctx.set_cinematic_view(true)
	AudioManager.fade_out_music(data.music_fade_seconds)
	_cam = Camera3D.new()
	_cam.fov = data.fov
	add_child(_cam)
	_cam.make_current()
	_build_hint()
	CircleTransition.play_sfx(CircleTransition.SFX_RUMBLE)


func _build_hint() -> void:
	_hint_layer = CanvasLayer.new()
	_hint_layer.layer = 90
	var label := Label.new()
	label.text = LocalizationManager.t("cinematic.skip_hint", "Mantén ENTER para saltar")
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	label.offset_left = -320.0
	label.offset_top = -48.0
	label.offset_right = -24.0
	label.modulate = Color(1.0, 1.0, 1.0, 0.6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_layer.add_child(label)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_hint_layer.add_child(_flash)
	add_child(_hint_layer)


# ===================================================================== fases
## Plano general de la aguja desde la arena, subiendo hacia el trono, con la silueta quieta.
func _establishing() -> bool:
	var top: Vector3 = _throne.global_position
	await _ctx.fade(Color.BLACK, 1.0, 0.3)
	_cam.look_at_from_position(top + data.establishing_from, top)
	await _ctx.fade(Color.BLACK, 0.0, data.fade_in_seconds)
	var step := func(t: float) -> void:
		_cam.look_at_from_position(top + data.establishing_from.lerp(data.establishing_to, t), top)
	var tw: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(step, 0.0, 1.0, data.establishing_seconds)
	return await _run_tween(tw)


## Relámpago, la silueta cobra vida y se levanta del trono.
func _rise() -> bool:
	await _ctx.fade(Color.WHITE, 1.0, data.flash_seconds)
	_actor = _throne.begin_entrance()
	if _actor == null:
		await _ctx.fade(Color.WHITE, 0.0, data.flash_seconds)
		return false
	var clip_len: float = _throne.play_actor_clip(data.clip_rise)
	CircleTransition.play_sfx(CircleTransition.SFX_STONE)
	await _ctx.fade(Color.WHITE, 0.0, data.flash_seconds * 3.0)
	var top: Vector3 = _throne.global_position
	var step := func(t: float) -> void:
		_cam.look_at_from_position(
			top + data.rise_from.lerp(data.rise_to, t),
			top + data.rise_look_from.lerp(data.rise_look_to, t)
		)
	var tw: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(step, 0.0, 1.0, maxf(clip_len, 0.1) + data.rise_hold_seconds)
	return await _run_tween(tw)


## Se agacha, salta (parábola) y la cámara lo sigue en la caída.
func _leap(landing: Vector3) -> bool:
	var start: Vector3 = _actor.global_position
	var flat: Vector3 = Vector3(landing.x - start.x, 0.0, landing.z - start.z)
	if flat.length_squared() > 0.0001:
		_actor.rotation.y = atan2(flat.x, flat.z)
	var total: float = maxf(data.crouch_seconds + data.flight_seconds, 0.1)
	var clip_len: float = _throne.play_actor_clip(data.clip_leap)
	_throne.set_actor_speed(clip_len / total)
	if not await _wait(data.crouch_seconds):
		return false
	var fly := func(t: float) -> void:
		var pos: Vector3 = start.lerp(landing, t)
		pos.y += data.arc_height * 4.0 * t * (1.0 - t)
		_actor.global_position = pos
		_cam.look_at_from_position(pos + data.follow_offset, pos + Vector3.UP * 3.0)
	var tw: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(fly, 0.0, 1.0, data.flight_seconds)
	return await _run_tween(tw)


## Aterriza: sacudida, destello, polvo y plano bajo de él recuperándose.
func _land(landing: Vector3) -> bool:
	_actor.global_position = landing
	_throne.set_actor_speed(1.0)
	_throne.play_actor_clip(data.clip_land)
	CircleTransition.play_sfx(CircleTransition.SFX_STONE)
	CircleTransition.play_sfx(CircleTransition.SFX_RUMBLE)
	_cam.look_at_from_position(_land_camera_position(landing), landing + _land_look())
	_impact_effects(landing)
	var tw: Tween = create_tween()
	tw.tween_method(_shake_step, 0.0, 1.0, data.shake_seconds)
	var punch: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	punch.tween_property(_cam, "fov", data.fov + data.fov_punch, 0.12)
	punch.tween_property(_cam, "fov", data.fov, 0.9)
	return await _wait(data.land_hold_seconds)


func _land_look() -> Vector3:
	return Vector3.UP * data.land_look_height


func _land_camera_position(landing: Vector3) -> Vector3:
	var to_player: Vector3 = _ctx.player.global_position - landing
	to_player.y = 0.0
	to_player = to_player.normalized() if to_player.length_squared() > 0.0001 else Vector3.BACK
	var side: Vector3 = to_player.cross(Vector3.UP)
	return (
		landing
		+ to_player * data.land_toward_player
		+ side * data.land_side
		+ (Vector3.UP * data.land_height)
	)


func _shake_step(t: float) -> void:
	var amount: float = data.shake_strength * (1.0 - t)
	_cam.h_offset = randf_range(-amount, amount)
	_cam.v_offset = randf_range(-amount, amount)


## Destello blanco corto y una nube de polvo (una sola vez por partida).
func _impact_effects(landing: Vector3) -> void:
	_flash.color.a = 0.55
	var flash_tween: Tween = create_tween()
	flash_tween.tween_property(_flash, "color:a", 0.0, 0.5)
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.emitting = false
	dust.amount = 48
	dust.lifetime = 1.6
	dust.explosiveness = 1.0
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 6.0
	dust.initial_velocity_max = 14.0
	dust.gravity = Vector3(0.0, -4.0, 0.0)
	dust.scale_amount_min = 1.5
	dust.scale_amount_max = 3.0
	var mesh := SphereMesh.new()
	mesh.radius = 0.4
	mesh.height = 0.8
	dust.mesh = mesh
	dust.material_override = CircleTransition.make_unshaded(Color(0.55, 0.5, 0.48, 0.8))
	add_child(dust)
	dust.global_position = landing + Vector3.UP * 0.3
	dust.emitting = true
	get_tree().create_timer(dust.lifetime + 0.5).timeout.connect(dust.queue_free)


# ===================================================================== utilidades
## Espera en tiempo real; false si se saltó la cinemática.
func _wait(seconds: float) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end_ms and not _skipped and is_inside_tree():
		await get_tree().process_frame
	return not _skipped and is_inside_tree()


## Espera a un tween; si se salta, lo corta. false si se saltó.
func _run_tween(tw: Tween) -> bool:
	while tw.is_running() and not _skipped and is_inside_tree():
		await get_tree().process_frame
	if _skipped and tw.is_valid():
		tw.kill()
	return not _skipped and is_inside_tree()


func _cleanup() -> void:
	_running = false
	set_process(false)
	if _throne != null and is_instance_valid(_throne):
		_throne.end_entrance(_restore_silhouette)
	_actor = null
	if _ctx != null and _ctx.player != null and is_instance_valid(_ctx.player):
		if _ctx.camera != null and is_instance_valid(_ctx.camera):
			_ctx.camera.make_current()
		_ctx.restore_player()
	if is_instance_valid(_cam):
		_cam.queue_free()
	if is_instance_valid(_hint_layer):
		_hint_layer.queue_free()
