class_name Lucifer
extends AnimatedEnemy
## Jefe final de la ronda 100 (GDD §2.1, §7). Usa las mismas reglas que un jefe
## genérico (más grande, más vida y daño) y añade la voz de Lucifer (#86).
## Tamaño relativo actual: 2× el Demonio del Averno. TODO(GDD): confirmar escala.

## Fracción de vida por debajo de la cual Lucifer se ríe (GDD §14: HP < 20%).
const LOW_HEALTH_FRACTION: float = 0.2
## Por encima de esta altura (m) está en el trono y no en la arena.
const THRONE_MIN_HEIGHT: float = 5.0
const ATTACK_VOICE_CHANCE: float = 0.35
const ATTACK_VOICE_COOLDOWN_MS: int = 8000
const HIT_VOICE_CHANCE: float = 0.15
const HIT_VOICE_COOLDOWN_MS: int = 10000
const SPAWN_VOICES: Array[AudioStream] = [
	preload("res://assets/audio/voice/lucifer/lucifer_spawn_01.ogg"),
	preload("res://assets/audio/voice/lucifer/lucifer_spawn_02.ogg"),
	preload("res://assets/audio/voice/lucifer/lucifer_spawn_03.ogg"),
	preload("res://assets/audio/voice/lucifer/lucifer_spawn_04.ogg"),
]
const ATTACK_VOICES: Array[AudioStream] = [
	preload("res://assets/audio/voice/lucifer/lucifer_attack_01.ogg"),
	preload("res://assets/audio/voice/lucifer/lucifer_attack_02.ogg"),
	preload("res://assets/audio/voice/lucifer/lucifer_attack_03.ogg"),
]
const HIT_VOICES: Array[AudioStream] = [
	preload("res://assets/audio/voice/lucifer/lucifer_hit_01.ogg"),
	preload("res://assets/audio/voice/lucifer/lucifer_hit_02.ogg"),
	preload("res://assets/audio/voice/lucifer/lucifer_hit_03.ogg"),
	preload("res://assets/audio/voice/lucifer/lucifer_hit_04.ogg"),
]

## Burla al aparecer en la arena (GDD §14, §15). TODO(#86): asignar la voz procesada.
@export var voice_line_spawn: AudioStream
## Risa al bajar de LOW_HEALTH_FRACTION (GDD §14). TODO(#86): asignar la voz procesada.
@export var voice_line_low_health: AudioStream

## Cinemática de derrota (muerte lenta y victoria) antes de soltar los drops y avisar la baja.
@export var defeat_cinematic: bool = true

var _defeat_started: bool = false
var _laughed_low_health: bool = false
var _prev_health: float = -1.0
var _attack_voice_next_ms: int = 0
var _hit_voice_next_ms: int = 0
var _last_attack_idx: int = -1
var _last_hit_idx: int = -1


func _ready() -> void:
	super._ready()
	_loop_throne_idle()
	health_changed.connect(_on_health_changed)
	var spawn_voice: AudioStream = (
		voice_line_spawn
		if voice_line_spawn != null
		else SPAWN_VOICES[randi() % SPAWN_VOICES.size()]
	)
	_play_voice(spawn_voice)


## La muerte se difiere: se congela su IA, suena la derrota (LuciferDefeat) y solo entonces
## `super._die()` emite `died`, suelta los drops y lo libera.
func _die() -> void:
	if _defeat_started or _dead:
		return
	if not defeat_cinematic:
		super._die()
		return
	_defeat_started = true
	_dead = true
	_come_down_from_throne()
	var brain: BossBrain = get_node_or_null("BossBrain") as BossBrain
	if brain != null:
		brain.stop_attacks()
	var defeat := LuciferDefeat.new()
	defeat.name = "LuciferDefeat"
	var host: Node = get_tree().current_scene
	if host == null:
		host = self
	host.add_child(defeat)
	defeat.play(self)


## Si muere sentado en el trono (24 m), baja a la arena: ahí caen los drops y se ve la derrota.
func _come_down_from_throne() -> void:
	if global_position.y <= THRONE_MIN_HEIGHT:
		return
	var ground: Vector3 = Vector3(global_position.x, _spawn_position.y, global_position.z + 14.0)
	global_position = LuciferThroneAttack.clamp_to_arena(ground, _spawn_position.y)
	velocity = Vector3.ZERO
	override_animation = ""


## `throne_idle` viene sin bucle del glTF: sentado tiene que respirar mientras dura el ataque.
func _loop_throne_idle() -> void:
	if _anim != null and _anim.has_animation(&"throne_idle"):
		_anim.get_animation(&"throne_idle").loop_mode = Animation.LOOP_LINEAR


## Pose de muerte (el clip `death`) con la animación avanzando sola, aunque haya cámara lenta.
func play_death_pose(clip: StringName) -> void:
	if _anim == null:
		return
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_play_animation(String(clip))


## Fin de la derrota: ahora sí muere de verdad (died, drops, Score).
func finish_defeat() -> void:
	_dead = false
	super._die()


func _on_contact_attack() -> void:
	var now_ms: int = Time.get_ticks_msec()
	if now_ms < _attack_voice_next_ms or randf() > ATTACK_VOICE_CHANCE:
		return
	if AudioManager.is_voice_playing():
		return
	var idx: int = _pick_non_repeating(ATTACK_VOICES.size(), _last_attack_idx)
	_last_attack_idx = idx
	_attack_voice_next_ms = now_ms + ATTACK_VOICE_COOLDOWN_MS
	_play_voice(ATTACK_VOICES[idx])


func _on_health_changed(current: float, maximum: float) -> void:
	var took_damage: bool = _prev_health >= 0.0 and current < _prev_health
	_prev_health = current
	if current <= 0.0 or maximum <= 0.0:
		return
	if not _laughed_low_health and current / maximum <= LOW_HEALTH_FRACTION:
		_laughed_low_health = true
		_play_voice(voice_line_low_health)
		return
	if not took_damage or AudioManager.is_voice_playing():
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms < _hit_voice_next_ms or randf() > HIT_VOICE_CHANCE:
		return
	var idx: int = _pick_non_repeating(HIT_VOICES.size(), _last_hit_idx)
	_last_hit_idx = idx
	_hit_voice_next_ms = now_ms + HIT_VOICE_COOLDOWN_MS
	_play_voice(HIT_VOICES[idx])


func _pick_non_repeating(count: int, last_idx: int) -> int:
	if count <= 1:
		return 0
	var idx: int = randi() % count
	if idx == last_idx:
		idx = (idx + 1 + (randi() % (count - 1))) % count
	return idx


func _play_voice(stream: AudioStream) -> void:
	if stream == null or AudioManager.is_voice_playing():
		return
	AudioManager.play_voice(stream)
