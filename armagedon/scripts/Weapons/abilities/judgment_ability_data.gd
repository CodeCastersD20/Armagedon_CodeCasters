class_name JudgmentAbilityData
extends WeaponAbilityData
## Juicio (Guadaña Angelical, GDD §6.4): un rayo de luz cae sobre cada enemigo del frente.
## El daño es fijo: en rondas tempranas casi siempre mata; en rondas altas solo hace mucho daño.

## Tope de enemigos alcanzados (GDD: máximo 5).
@export var max_targets: int = 5
## Metros hacia delante y ángulo total del frente donde se buscan objetivos.
@export var reach: float = 22.0
@export_range(10.0, 360.0, 5.0) var cone_degrees: float = 100.0
@export_group("Efecto visual")
@export var beam_height: float = 16.0
@export var beam_radius: float = 0.9
@export var beam_seconds: float = 0.55
@export var beam_color: Color = Color(1.0, 0.92, 0.6, 0.85)
