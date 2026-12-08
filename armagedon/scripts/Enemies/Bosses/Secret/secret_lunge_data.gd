class_name SecretLungeData
extends BossAttackData
## Embestida del jefe secreto (GDD §7.4): carga en línea recta; se esquiva de lado.
## Valores provisionales: TODO(GDD).

@export_group("Embestida")
@export var distance: float = 9.0
@export var speed: float = 16.0
## Radio (m) alrededor del jefe que golpea durante la carga (una vez por embestida).
@export var hit_radius: float = 1.6
@export var line_width: float = 2.0
## Animación de la carga (vacío = la de ataque).
@export var animation: String = ""
