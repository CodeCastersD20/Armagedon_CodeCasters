class_name Lucifer
extends AnimatedEnemy
## Jefe final de la ronda 100 (GDD §2.1, §7). Usa las mismas reglas que un jefe
## genérico (más grande, más vida y daño) y añade la voz de Lucifer (#86).
## Tamaño relativo actual: 2× el Demonio del Averno. TODO(GDD): confirmar escala.

## Fracción de vida por debajo de la cual Lucifer se ríe (GDD §14: HP < 20%).
const LOW_HEALTH_FRACTION: float = 0.2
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

var _laughed_low_health: bool = false
var _prev_health: float = -1.0
var _attack_voice_next_ms: int = 0
var _hit_voice_next_ms: int = 0
var _last_attack_idx: int = -1
var _last_hit_idx: int = -1


func _ready() -> void:
	super._ready()
	health_changed.connect(_on_health_changed)
	var spawn_voice: AudioStream = (
		voice_line_spawn
		if voice_line_spawn != null
		else SPAWN_VOICES[randi() % SPAWN_VOICES.size()]
	)
	_play_voice(spawn_voice)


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
