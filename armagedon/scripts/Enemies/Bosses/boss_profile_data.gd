class_name BossProfileData
extends Resource
## Jefe de un círculo (GDD §7.3): tamaño, ritmo de ataques, fijación al jugador y su kit.
## El modelo sale al azar (BossSpawner); el perfil es lo que pertenece al círculo.
## Valores provisionales: TODO(GDD).

## Círculo (1 = Limbo … 9 = Traición).
@export var circle_index: int = 1
## Nombre propio [PENDIENTE]: por ahora «Jefe de <círculo>».
@export var display_name: String = ""
## Escala extra sobre el modelo de jefe (GDD: ×1.3; Lucifer siempre el más grande).
@export var size_multiplier: float = 1.3
## Segundos entre ataques (al azar entre mínimo y máximo).
@export var attack_interval_min: float = 7.0
@export var attack_interval_max: float = 10.0
## Kit de ataques del círculo (vacío = solo persigue y fija al jugador).
@export var attacks: Array[BossAttackData] = []

@export_group("Fijación al jugador")
## Va directo al jugador, sin cerco ni separación de la horda, y lo mira siempre.
@export var focus_player: bool = true
## Si el jugador está más lejos que esto (m), acelera para alcanzarlo.
@export var catch_up_distance: float = 12.0
@export var catch_up_speed_multiplier: float = 1.6
