class_name IraRageWavesData
extends BossAttackData
## Datos de «Ondas de rabia» (Jefe de Ira y Pereza, GDD §7.3). Valores provisionales: TODO(GDD).

@export_group("Ondas de rabia")
@export var wave_count: int = 3
@export var wave_interval: float = 0.75
@export var start_radius: float = 1.4
@export var max_radius: float = 22.0
@export var expand_speed: float = 11.5
@export var ring_thickness: float = 1.2
@export var jump_clearance_height: float = 0.85
@export var ring_color: Color = Color(1.0, 0.25, 0.1, 0.9)
