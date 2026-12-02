class_name Lucifer
extends AnimatedEnemy
## Jefe final de la ronda 100 (GDD §2.1, §7). Usa las mismas reglas que un jefe
## genérico (más grande, más vida y daño) y añade la voz de Lucifer (#86).
## Tamaño relativo actual: 2× el Demonio del Averno. TODO(GDD): confirmar escala.

## Fracción de vida por debajo de la cual Lucifer se ríe (GDD §14: HP < 20%).
const LOW_HEALTH_FRACTION: float = 0.2

## Burla al aparecer en la arena (GDD §14, §15). TODO(#86): asignar la voz procesada.
@export var voice_line_spawn: AudioStream
## Risa al bajar de LOW_HEALTH_FRACTION (GDD §14). TODO(#86): asignar la voz procesada.
@export var voice_line_low_health: AudioStream

var _laughed_low_health: bool = false


func _ready() -> void:
	super._ready()
	health_changed.connect(_on_health_changed)
	_play_voice(voice_line_spawn)


func _on_health_changed(current: float, maximum: float) -> void:
	if _laughed_low_health or current <= 0.0 or maximum <= 0.0:
		return
	if current / maximum > LOW_HEALTH_FRACTION:
		return
	_laughed_low_health = true
	_play_voice(voice_line_low_health)


func _play_voice(stream: AudioStream) -> void:
	if stream == null:
		return
	AudioManager.play_voice(stream)
