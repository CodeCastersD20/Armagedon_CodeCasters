class_name HolyBurstAbilityData
extends WeaponAbilityData
## Ráfaga Sagrada (Subfusil, GDD §6.4): unos segundos sin dispersión y con balas que perforan.

## Segundos que dura el efecto.
@export var duration_seconds: float = 5.0
## Enemigos extra que atraviesa cada bala mientras dura.
@export var pierce_bonus: int = 3
@export_group("Efecto visual")
@export var ring_seconds: float = 0.4
@export var ring_color: Color = Color(1.0, 0.95, 0.7, 0.8)
