class_name SecretSwipeData
extends BossAttackData
## Zarpazo del jefe secreto (GDD §7.4): golpe en cono corto delante de él. Provisional: TODO(GDD).

@export_group("Zarpazo")
## Alcance (m) y apertura total (grados) del cono.
@export var reach: float = 3.2
@export var cone_degrees: float = 110.0
## Animación del golpe (vacío = la de ataque) y cuánto dura.
@export var animation: String = ""
@export var animation_seconds: float = 0.8
