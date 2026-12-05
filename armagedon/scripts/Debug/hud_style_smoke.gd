extends Node
## Prueba de humo: instancia main.tscn y recorre todos los estilos de HUD.


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	for _i in range(5):
		await get_tree().process_frame
	var hud := get_tree().get_first_node_in_group("hud_view") as HudView
	if hud == null:
		push_error("HUD smoke: no hay HudView")
		get_tree().quit(1)
		return
	for i in range(hud.get_style_names().size()):
		hud.set_style(i)
		for _f in range(3):
			await get_tree().process_frame
		var shot_dir: String = OS.get_environment("HUD_SHOT_DIR")
		if shot_dir != "":
			get_viewport().get_texture().get_image().save_png("%s/hud_%d.png" % [shot_dir, i])
		print("HUDSMOKE style ", i, " ", hud.get_style_names()[i], " ok")
	get_tree().quit()
