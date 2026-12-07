class_name LimboWanderingSoulsData
extends BossAttackData
## Datos de «Almas en pena» (Jefe de Limbo, GDD §7.3). Valores provisionales: TODO(GDD).

@export_group("Almas en pena")
@export var soul_count: int = 4
@export var soul_hp: float = 35.0
@export var soul_speed: float = 4.2
@export var soul_lifetime: float = 9.0
@export var soul_touch_radius: float = 1.1
@export var explosion_radius: float = 3.2
@export var spawn_ring_radius: float = 2.6
@export var soul_color: Color = Color(0.5, 0.85, 1.0, 0.9)
