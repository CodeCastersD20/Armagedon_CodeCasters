class_name InfernalReapAbilityData
extends WeaponAbilityData
## Siega Ígnea (Guadaña Infernal, nombre provisional, GDD §6.4): giro de 360° con daño fijo
## que deja a los enemigos quemados.

## Radio del giro (metros alrededor del jugador).
@export var radius: float = 5.0
@export_group("Quemado")
## Daño por segundo y duración del estado quemado.
@export var burn_dps: float = 20.0
@export var burn_seconds: float = 4.0
@export_group("Efecto visual")
@export var ring_seconds: float = 0.4
@export var ring_color: Color = Color(1.0, 0.42, 0.1, 0.9)
