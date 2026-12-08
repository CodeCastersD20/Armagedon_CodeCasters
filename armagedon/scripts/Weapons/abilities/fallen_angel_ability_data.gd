class_name FallenAngelAbilityData
extends WeaponAbilityData
## Ángel Caído (Guadaña Caída, GDD §6.4): salto y golpe contra el suelo con onda de choque.
## Solo se activa en el suelo.

## Velocidad vertical del salto inicial (m/s).
@export var jump_speed: float = 9.0
## Segundos de subida antes de caer en picado.
@export var rise_seconds: float = 0.3
## Velocidad de la caída en picado (m/s).
@export var dive_speed: float = 32.0
## Si en este tiempo no ha tocado el suelo, la caída se cancela sin onda.
@export var max_air_seconds: float = 2.5
## Radio de la onda de choque y empuje hacia fuera (m/s).
@export var radius: float = 6.0
@export var knockback: float = 12.0
@export_group("Efecto visual")
@export var ring_seconds: float = 0.45
@export var ring_color: Color = Color(1.0, 0.55, 0.2, 0.9)
