class_name DragonBreathAbilityData
extends WeaponAbilityData
## Bala de Dragón (Escopeta, GDD §6.4): cono de fuego de corto alcance que empuja a los enemigos.

## Alcance (m) y ángulo total del cono.
@export var reach: float = 9.0
@export_range(10.0, 180.0, 5.0) var cone_degrees: float = 70.0
## Empuje hacia fuera (m/s).
@export var knockback: float = 14.0
@export_group("Quemado")
## Quemado opcional (0 = sin quemado).
@export var burn_dps: float = 0.0
@export var burn_seconds: float = 0.0
@export_group("Efecto visual")
@export var cone_seconds: float = 0.3
@export var cone_color: Color = Color(1.0, 0.45, 0.08, 0.85)
