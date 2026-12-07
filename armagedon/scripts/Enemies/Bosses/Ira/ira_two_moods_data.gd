class_name IraTwoMoodsData
extends BossAttackData
## Datos de «Dos humores» (Jefe de Ira y Pereza, GDD §7.3). Valores provisionales: TODO(GDD).

@export_group("Modo Ira (embestida en cadena)")
@export var wrath_speed_multiplier: float = 1.35
@export var charge_count: int = 2
@export var charge_speed: float = 17.0
@export var charge_duration: float = 0.55
@export var charge_pause: float = 0.35
@export var charge_hit_radius: float = 2.0

@export_group("Modo Pereza (aura ralentizadora)")
@export var sloth_speed_multiplier: float = 0.65
@export var sloth_duration: float = 5.0
@export var sloth_aura_radius: float = 7.5
@export var sloth_player_slow: float = 0.6
@export var sloth_aura_color: Color = Color(0.45, 0.55, 0.3, 0.35)
