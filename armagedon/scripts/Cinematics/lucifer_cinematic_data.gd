class_name LuciferCinematicData
extends Resource
## Tiempos, cámaras y clips de las cinemáticas de Lucifer (ronda 100): aparición (se levanta del
## trono y salta a la arena) y derrota (muerte lenta + victoria). Valores en data/.
## TODO(GDD): las cinemáticas de Lucifer no están en el GDD; documentar al aprobarlas.

@export_group("Cámara")
@export var fov: float = 62.0
@export var fov_punch: float = 14.0
## Mantener la acción para saltar la cinemática.
@export var skip_hold_seconds: float = 0.8

@export_group("Aparición: clips")
@export var clip_rise: StringName = &"throne_rise"
@export var clip_leap: StringName = &"throne_leap"
@export var clip_land: StringName = &"land"

@export_group("Aparición: tiempos")
@export var fade_in_seconds: float = 1.2
@export var establishing_seconds: float = 4.0
@export var flash_seconds: float = 0.15
@export var rise_hold_seconds: float = 1.0
## Agachado antes del impulso y duración del vuelo (el clip se estira para casar con ambos).
@export var crouch_seconds: float = 0.8
@export var flight_seconds: float = 1.7
@export var arc_height: float = 5.0
@export var land_hold_seconds: float = 2.7
@export var shake_strength: float = 0.5
@export var shake_seconds: float = 1.0
@export var black_fade_seconds: float = 0.45
@export var music_fade_seconds: float = 1.0

@export_group("Aparición: planos (relativos al trono o al punto de aterrizaje)")
@export var establishing_from: Vector3 = Vector3(0.0, -20.0, 26.0)
@export var establishing_to: Vector3 = Vector3(0.0, -4.0, 17.0)
@export var rise_from: Vector3 = Vector3(8.0, 1.0, 17.0)
@export var rise_to: Vector3 = Vector3(4.0, 3.5, 11.0)
@export var rise_look_from: Vector3 = Vector3(0.0, 3.0, 0.0)
@export var rise_look_to: Vector3 = Vector3(0.0, 4.5, 0.0)
@export var follow_offset: Vector3 = Vector3(10.0, 3.0, 13.0)
## Cámara de aterrizaje: metros hacia el jugador, de lado y de alto, y a qué altura mira.
@export var land_toward_player: float = 13.0
@export var land_side: float = 5.0
@export var land_height: float = 2.0
@export var land_look_height: float = 3.5

@export_group("Derrota")
@export var clip_death: StringName = &"death"
@export var hitstop_seconds: float = 0.3
@export var slowmo_scale: float = 0.3
@export var slowmo_seconds: float = 5.0
@export var defeat_cam_distance: float = 16.0
@export var defeat_cam_height: float = 3.5
@export var defeat_orbit_degrees: float = 110.0
@export var defeat_white_fade_seconds: float = 1.4
@export var victory_fade_seconds: float = 0.8
@export var defeat_shake_strength: float = 0.18
