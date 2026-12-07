class_name AvariciaCoinRainData
extends BossAttackData
## Datos de «Lluvia de monedas» (Jefe de Avaricia, GDD §7.3). Valores provisionales: TODO(GDD).

@export_group("Lluvia de monedas")
@export var coin_count: int = 6
@export var scatter_radius: float = 10.0
@export var coin_radius: float = 2.2
@export var real_coin_chance: float = 0.35
@export var real_coin_shards: int = 15
@export var pickup_duration: float = 8.0
@export var pickup_radius: float = 1.6
@export var coin_color: Color = Color(1.0, 0.85, 0.15, 0.95)
