class_name HarvestAbilityData
extends WeaponAbilityData
## Cosecha (Guadaña del Segador, GDD §6.4): lanza la guadaña como bumerán; atraviesa enemigos
## y vuelve. Cada baja durante el vuelo reduce el enfriamiento.

## Metros de ida antes de volver (o hasta chocar con una pared).
@export var reach: float = 18.0
## Velocidad de ida y de vuelta (m/s).
@export var speed: float = 26.0
@export var return_speed: float = 30.0
## Radio con el que golpea en vuelo.
@export var hit_radius: float = 1.4
## Segundos que se restan al enfriamiento por cada baja en vuelo.
@export var kill_cooldown_reduction: float = 1.5
## Si no vuelve en este tiempo, reaparece en la mano.
@export var max_flight_seconds: float = 3.0
@export_group("Efecto visual")
## Vueltas por segundo del giro de la guadaña en vuelo.
@export var spin_turns_per_second: float = 3.0
## Escala y giro del modelo en vuelo (para que vuele de plano).
@export var model_scale: float = 1.0
@export var model_rotation_degrees: Vector3 = Vector3(90.0, 0.0, 0.0)
