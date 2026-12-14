class_name LuciferThrone
extends Node3D
## Lucifer sentado en su trono sobre la AgujaTrono (GDD §10.1): silueta negra con las 6 alas
## retraídas. Casi inmóvil; mueve la cabeza o una mano cuando suena una de sus líneas de voz.
## Desaparece del trono cuando baja como jefe (ronda 100, `BossSpawner.boss_spawned`).

const THRONE_SCENE: PackedScene = preload("res://assets/models/enemies/lucifer/LuciferThrone.glb")
const LUCIFER_SCENE: PackedScene = preload("res://assets/models/enemies/lucifer/Lucifer.glb")

## Tinte de silueta: misterio hasta su llegada.
@export var silhouette_tint: Color = Color(0.06, 0.05, 0.06, 1.0)
@export var idle_animation: StringName = &"throne_still"
@export var talk_animations: Array[StringName] = [
	&"throne_talk_head_a", &"throne_talk_head_b", &"throne_talk_hand"
]
## Solo las voces de esta carpeta (las de Lucifer) disparan gestos.
@export_dir var voice_dir: String = "res://assets/audio/voice/lucifer"
@export var crossfade: float = 0.4

var _lucifer: Node3D
var _actor: Node3D
var _actor_anim: AnimationPlayer
var _anim: AnimationPlayer
var _spawner: BossSpawner
var _last_talk: int = -1
var _gone: bool = false


func _ready() -> void:
	add_to_group("lucifer_throne")
	var throne := THRONE_SCENE.instantiate() as Node3D
	if throne == null:
		push_error("LuciferThrone: no se pudo instanciar LuciferThrone.glb")
		return
	throne.name = "Trono"
	add_child(throne)
	PsxStyle.apply(throne)

	_lucifer = LUCIFER_SCENE.instantiate() as Node3D
	if _lucifer == null:
		push_error("LuciferThrone: no se pudo instanciar Lucifer.glb")
		return
	_lucifer.name = "Lucifer"
	add_child(_lucifer)
	PsxStyle.apply(_lucifer)
	PsxStyle.apply_tint(_lucifer, silhouette_tint)

	var players: Array[Node] = _lucifer.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("LuciferThrone: Lucifer.glb no trae AnimationPlayer")
		return
	_anim = players[0] as AnimationPlayer
	if not _anim.has_animation(idle_animation):
		push_error("LuciferThrone: falta la animación %s" % idle_animation)
		_anim = null
		return
	_anim.get_animation(idle_animation).loop_mode = Animation.LOOP_LINEAR
	_anim.animation_finished.connect(_on_animation_finished)
	_anim.play(idle_animation)

	AudioManager.voice_started.connect(_on_voice_started)
	_connect_spawner.call_deferred()


func _exit_tree() -> void:
	if AudioManager.voice_started.is_connected(_on_voice_started):
		AudioManager.voice_started.disconnect(_on_voice_started)
	if _spawner != null and _spawner.boss_spawned.is_connected(_on_boss_spawned):
		_spawner.boss_spawned.disconnect(_on_boss_spawned)


func _connect_spawner() -> void:
	_spawner = get_tree().get_first_node_in_group("boss_spawner") as BossSpawner
	if _spawner != null:
		_spawner.boss_spawned.connect(_on_boss_spawned)


func _on_voice_started(stream: AudioStream) -> void:
	if _gone or _anim == null or stream == null or talk_animations.is_empty():
		return
	if not stream.resource_path.begins_with(voice_dir):
		return
	var idx: int = randi() % talk_animations.size()
	if talk_animations.size() > 1 and idx == _last_talk:
		idx = (idx + 1) % talk_animations.size()
	_last_talk = idx
	var anim_name: StringName = talk_animations[idx]
	if _anim.has_animation(anim_name):
		_anim.play(anim_name, crossfade)


func _on_animation_finished(anim_name: StringName) -> void:
	if not _gone and anim_name != idle_animation:
		_anim.play(idle_animation, crossfade)


## Cinemática de aparición: sustituye la silueta por un Lucifer iluminado (sin tinte) con las
## alas ya abiertas y devuelve ese modelo para que la cinemática lo mueva. Null si falla.
func begin_entrance() -> Node3D:
	_gone = true
	if _lucifer == null:
		return null
	if _anim != null:
		_anim.stop()
	_lucifer.visible = false
	_discard_actor()
	_actor = LUCIFER_SCENE.instantiate() as Node3D
	if _actor == null:
		push_error("LuciferThrone: no se pudo instanciar Lucifer.glb para la cinemática")
		return null
	_actor.name = "LuciferActor"
	add_child(_actor)
	PsxStyle.apply(_actor)
	var players: Array[Node] = _actor.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_actor_anim = players[0] as AnimationPlayer
	return _actor


## Reproduce un clip del actor de la cinemática y devuelve su duración (0 si no existe).
func play_actor_clip(clip: StringName, blend: float = 0.0) -> float:
	if _actor_anim == null or not _actor_anim.has_animation(clip):
		push_error("LuciferThrone: falta el clip %s" % clip)
		return 0.0
	_actor_anim.play(clip, blend)
	return _actor_anim.get_animation(clip).length


## Velocidad del clip del actor (para estirar el salto al tiempo de vuelo).
func set_actor_speed(speed: float) -> void:
	if _actor_anim != null:
		_actor_anim.speed_scale = speed


## Quita el actor de la cinemática (el jefe real ya está en la arena). En depuración
## (`restore_silhouette`) devuelve la silueta al trono.
func end_entrance(restore_silhouette: bool = false) -> void:
	_discard_actor()
	if restore_silhouette and _lucifer != null:
		_gone = false
		_lucifer.visible = true
		if _anim != null:
			_anim.play(idle_animation)


func _discard_actor() -> void:
	if is_instance_valid(_actor):
		_actor.queue_free()
	_actor = null
	_actor_anim = null


func _on_boss_spawned(enemy: Enemy) -> void:
	if enemy is Lucifer:
		_gone = true
		if _anim != null:
			_anim.stop()
		if _lucifer != null:
			_lucifer.visible = false
			_lucifer.process_mode = Node.PROCESS_MODE_DISABLED
