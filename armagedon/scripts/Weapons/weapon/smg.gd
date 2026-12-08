class_name Smg
extends Weapon
## Subfusil, escopeta y rifle: reproduce las animaciones del modelo (fire, reload) y aplica recoil
## e inclinación procedurales con los valores de su WeaponData (data/weapons/*.tres). Su habilidad
## (GDD §6.4) es un nodo hijo `WeaponAbility` en cada escena.

const KICK_IN: float = 0.15
const TILT_IN: float = 0.18
const TILT_HOLD_END: float = 0.64
const TILT_OUT: float = 0.28

var _base_rotation: Vector3
var _base_y: float
var _pose_tween: Tween
var _anim: AnimationPlayer
var _fire_clip: StringName = &""
var _reload_clip: StringName = &""


func _ready() -> void:
	super._ready()
	_base_rotation = rotation
	_base_y = position.y
	var model := get_node_or_null("Model")
	if model != null:
		_anim = model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if _anim != null:
		_fire_clip = _find_clip("fire")
		_reload_clip = _find_clip("reload")
	attacked.connect(_on_attacked)
	reload_started.connect(_on_reload_started)


func _on_attacked() -> void:
	if _anim != null and _fire_clip != &"":
		_anim.stop()
		_anim.play(_fire_clip)
	_play_recoil()


func _on_reload_started(seconds: float) -> void:
	if _anim != null and _reload_clip != &"":
		var length: float = _anim.get_animation(_reload_clip).length
		_anim.play(_reload_clip, -1.0, length / maxf(seconds, 0.01))
	_play_reload_tilt(seconds)


## Gesto de su habilidad (GDD §6.4): fogonazo, clip de disparo y retroceso.
func play_ability_motion() -> void:
	_show_muzzle_flash()
	_on_attacked()


## El subfusil usa _play_recoil() con su propio _pose_tween.
func _play_base_recoil() -> void:
	pass


func _play_recoil() -> void:
	if data.recoil_kick_degrees == 0.0 and data.recoil_lift == 0.0:
		return
	_reset_pose_tween()
	var total: float = maxf(data.recoil_recovery_seconds, 0.01)
	var kick: float = _base_rotation.x + deg_to_rad(data.recoil_kick_degrees)
	var up: float = _base_y + data.recoil_lift
	_pose_tween.tween_property(self, "rotation:x", kick, total * KICK_IN)
	_pose_tween.parallel().tween_property(self, "position:y", up, total * KICK_IN)
	_pose_tween.tween_property(self, "rotation:x", _base_rotation.x, total * (1.0 - KICK_IN))
	_pose_tween.parallel().tween_property(self, "position:y", _base_y, total * (1.0 - KICK_IN))


func _play_reload_tilt(seconds: float) -> void:
	if (
		data.reload_tilt_pitch_degrees == 0.0
		and data.reload_tilt_roll_degrees == 0.0
		and data.reload_tilt_drop == 0.0
	):
		return
	_reset_pose_tween()
	var pitch: float = _base_rotation.x - deg_to_rad(data.reload_tilt_pitch_degrees)
	var roll: float = _base_rotation.z - deg_to_rad(data.reload_tilt_roll_degrees)
	var drop: float = _base_y - data.reload_tilt_drop
	var t_in: float = seconds * TILT_IN
	var t_hold: float = seconds * (TILT_HOLD_END - TILT_IN)
	var t_out: float = seconds * TILT_OUT
	(
		_pose_tween
		. tween_property(self, "rotation:x", pitch, t_in)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	_pose_tween.parallel().tween_property(self, "rotation:z", roll, t_in)
	_pose_tween.parallel().tween_property(self, "position:y", drop, t_in)
	_pose_tween.tween_interval(t_hold)
	_pose_tween.tween_property(self, "rotation:x", _base_rotation.x, t_out)
	_pose_tween.parallel().tween_property(self, "rotation:z", _base_rotation.z, t_out)
	_pose_tween.parallel().tween_property(self, "position:y", _base_y, t_out)


## Al guardar el arma se cancela la recarga y se limpia la pose.
func cancel_reload() -> void:
	super.cancel_reload()
	if _pose_tween != null and _pose_tween.is_valid():
		_pose_tween.kill()
	if _anim != null:
		_anim.stop()
	rotation = _base_rotation
	position.y = _base_y


func _reset_pose_tween() -> void:
	if _pose_tween != null and _pose_tween.is_valid():
		_pose_tween.kill()
	_pose_tween = create_tween()


func _find_clip(clip_name: String) -> StringName:
	for anim_name in _anim.get_animation_list():
		if anim_name == clip_name or anim_name.ends_with("/" + clip_name):
			return anim_name
	return &""
