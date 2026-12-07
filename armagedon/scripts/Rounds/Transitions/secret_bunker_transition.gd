class_name SecretBunkerTransition
extends CircleTransition
## Ruta secreta (GDD §7.4): al tomar el rayo rojo, fundido a negro y el jugador aparece en una
## zona de bolsillo (BunkerZone): bosque, búnker, pasillo y la arena del jefe secreto. Al vencerlo
## (+Esquirlas) un rayo de luz lo devuelve a la arena, ya en el círculo siguiente, y sigue el
## descanso de la ronda posterior al jefe del círculo.

## Zona de bolsillo, lejos de la arena y de la barca de Caronte, a la misma altura.
const POCKET: Vector3 = Vector3(8000.0, 0.0, 0.0)
const FADE_COLOR: Color = Color(0.0, 0.0, 0.0)
const RETURN_COLOR: Color = Color(1.0, 0.92, 0.8)

var _zone: BunkerZone


func play() -> void:
	var data := cfg as SecretBunkerData
	if data == null or data.zone_scene == null:
		push_error("SecretBunkerTransition: falta SecretBunkerData o zone_scene")
		ctx.swap_circle(true)
		return
	ctx.suspend_fall_respawn(true)
	AudioManager.fade_out_music(2.0)
	await ctx.fade(FADE_COLOR, 1.0, 1.2)
	if not alive():
		return
	_zone = data.zone_scene.instantiate() as BunkerZone
	if _zone == null:
		push_error("SecretBunkerTransition: zone_scene no es una BunkerZone")
		ctx.suspend_fall_respawn(false)
		await ctx.fade(FADE_COLOR, 0.0, 0.5)
		return
	_zone.setup(ctx, data)
	add_child(_zone)
	_zone.global_position = POCKET
	if not await _zone.play():
		return
	await _return_to_arena()


func cancel() -> void:
	if is_instance_valid(_zone):
		_zone.cancel()
	super.cancel()


func _return_to_arena() -> void:
	await ctx.fade(RETURN_COLOR, 1.0, 0.6)
	if not alive():
		return
	_zone.queue_free()
	_zone = null
	ctx.swap_circle(false)
	ctx.suspend_fall_respawn(false)
	ctx.teleport_player(ctx.safe_floor_point(Vector3(0.0, 0.0, 12.0)) + Vector3.UP * 0.3, 0.0)
	await ctx.fade(RETURN_COLOR, 0.0, 0.9)
	if alive():
		ctx.show_banner_now()
