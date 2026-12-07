extends Node
## Preview de depuración del medidor de estilo y la pantalla de Score (escena en scenes/Test/).
## Uso: godot --path armagedon res://scenes/Test/ScorePreview.tscn -- --shots=<carpeta>

const CONFIG: ScoreConfig = preload("res://data/score_config.tres")
const STYLE: HudStyleData = preload("res://data/ui/hud/gothic.tres")
const SCREEN_SCENE: PackedScene = preload("res://scenes/UI/ScoreScreen.tscn")

var _shots: String = ""


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_run.call_deferred()


func _run() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.25, 0.3)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(bg)
	var manager := ScoreManager.new()
	manager.config = CONFIG
	add_child(manager)
	var plate := HudPlate.new()
	plate.fill_color = STYLE.color_bg
	plate.border_color = STYLE.color_accent
	plate.padding = 3.0
	plate.chamfer = 4.0
	layer.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var meter := HudStyleMeter.new()
	plate.add_child(meter)
	meter.setup(manager, STYLE)
	for i in 22:
		EnemyEvents.report_death(&"demonio" if i % 3 else &"squeletor", Vector3.ZERO)
		await get_tree().create_timer(0.08).timeout
	manager._on_faith_collected(1)
	manager._on_faith_collected(1)
	await get_tree().create_timer(0.6).timeout
	await _shot("meter.png")
	manager._score = 187450
	manager._kill_count = 412
	manager._best_combo = 31
	manager._played_seconds = 1834.0
	manager._final_round = 14
	manager._best_before = 120000
	manager._finished = true
	manager._breakdown = {&"kills": 121230, &"rounds": 52500, &"time": 9120, &"faith": 4600}
	var screen := SCREEN_SCENE.instantiate() as ScoreScreen
	add_child(screen)
	screen.show_result(manager)
	await get_tree().create_timer(1.2).timeout
	await _shot("screen_mid.png")
	await get_tree().create_timer(4.0).timeout
	await _shot("screen_final.png")
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	if _shots == "":
		return
	get_viewport().get_texture().get_image().save_png(_shots.path_join(file_name))
