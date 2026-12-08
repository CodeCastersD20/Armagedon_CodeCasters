class_name FpArms
extends Node3D
## Guantelete izquierdo de Zahariel en primera persona (ZaharielArms.glb). Solo visual: las armas
## siguen con su animación propia; el brazo izquierdo entra desde fuera de cámara al lanzar un
## poder de Fe o al hacer dash, slide o doble salto, hace su gesto y vuelve a ocultarse.
## No cambia mecánicas: solo escucha señales.

## Segundos de mezcla al encadenar un gesto sobre otro.
@export var blend_seconds: float = 0.06
@export var player: Player

var _anim: AnimationPlayer
var _faith_tries: int = 0

@onready var _model: Node3D = get_node_or_null("Model")


func _ready() -> void:
	if _model == null or player == null:
		push_error("FpArms: falta Model o player; guantelete desactivado.")
		visible = false
		return
	var players: Array[Node] = _model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("FpArms: ZaharielArms.glb sin AnimationPlayer.")
		visible = false
		return
	_anim = players[0] as AnimationPlayer
	PsxStyle.apply(_model)
	_model.visible = false
	_anim.animation_finished.connect(_on_gesture_finished)
	player.dashed.connect(play_gesture.bind(&"move_dash"))
	player.slid.connect(play_gesture.bind(&"move_slide"))
	player.double_jumped.connect(_on_double_jumped)
	_bind_faith.call_deferred()


## Muestra el guantelete y reproduce un gesto (clip de ZaharielArms.glb) desde el principio.
func play_gesture(clip: StringName) -> void:
	if _anim == null or not _anim.has_animation(clip):
		return
	_model.visible = true
	if _anim.current_animation == clip:
		_anim.seek(0.0, true)
	_anim.play(clip, blend_seconds)


func _bind_faith() -> void:
	var faith := get_tree().get_first_node_in_group("faith_power_manager") as FaithPowerManager
	if faith != null:
		faith.power_activated.connect(_on_power_activated)
		return
	# FaithPowerManager vive en main.tscn y puede entrar después que el jugador.
	_faith_tries += 1
	if _faith_tries < 10:
		get_tree().create_timer(0.5).timeout.connect(_bind_faith)


func _on_power_activated(_slot: int, power: FaithPowerData, _level: int) -> void:
	if power != null and power.arms_anim != &"":
		play_gesture(power.arms_anim)


func _on_double_jumped(_origin: Vector3) -> void:
	play_gesture(&"move_double_jump")


func _on_gesture_finished(_clip: StringName) -> void:
	_model.visible = false
