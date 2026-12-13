class_name LuciferThroneData
extends BossAttackData
## Datos de «Trono fijo» (Lucifer, GDD §7.3): salta a su trono, se sienta, invoca enemigos,
## lanza proyectiles y se cura muy poco; luego baja a la arena. Valores provisionales: TODO(GDD).

@export_group("Trono fijo")
## Segundos sentado en el trono (invocando y disparando).
@export var sit_seconds: float = 6.0
@export var ascend_seconds: float = 1.1
@export var descend_seconds: float = 1.0
@export var recover_seconds: float = 0.7
@export var jump_arc_height: float = 8.0
@export var summon_count: int = 2
## Distancia al jugador a la que aparecen los invocados.
@export var summon_distance: float = 9.0
@export var projectile_interval: float = 0.85
@export var projectile_speed: float = 22.0
@export var heal_fraction: float = 0.025
@export var projectile_color: Color = Color(1.0, 0.2, 0.1, 1.0)
@export_group("Trono fijo: clips")
@export var clip_leap: StringName = &"throne_leap"
@export var clip_sit: StringName = &"throne_idle"
@export var clip_land: StringName = &"land"
