class_name HerejiaBurningTombsData
extends BossAttackData
## Datos de «Tumbas ardientes» (Jefe de Herejía, GDD §7.3). Valores provisionales: TODO(GDD).

@export_group("Tumbas ardientes")
@export var tomb_count: int = 3
@export var tomb_hp: float = 70.0
@export var tomb_duration: float = 7.5
@export var fire_interval: float = 2.1
@export var fire_telegraph: float = 0.75
@export var line_length: float = 16.0
@export var line_width: float = 1.6
@export var spawn_radius: float = 8.0
@export var tomb_color: Color = Color(0.28, 0.22, 0.25, 1.0)
@export var flame_color: Color = Color(1.0, 0.4, 0.1, 0.85)
