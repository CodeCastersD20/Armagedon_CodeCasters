class_name HerejiaFalseFaithData
extends BossAttackData
## Datos de «Falsa fe» (Jefe de Herejía, GDD §7.3). Valores provisionales: TODO(GDD).

@export_group("Falsa fe")
@export var min_traps: int = 3
@export var trap_duration: float = 10.0
@export var trigger_radius: float = 1.8
@export var explosion_radius: float = 3.6
@export var scatter_radius: float = 10.0
@export var health_trap_color: Color = Color(0.95, 0.15, 0.25, 0.95)
@export var faith_trap_color: Color = Color(0.35, 0.75, 1.0, 0.95)
