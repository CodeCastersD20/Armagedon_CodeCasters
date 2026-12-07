class_name ScoreConfig
extends Resource
## Valores del Score (GDD §16): puntos por baja, combo, bonus de ronda, Fe y rangos.

@export_group("Bajas")
## Puntos base por `EnemyData.enemy_type` (se multiplican por el combo).
@export var points_by_enemy_type: Dictionary = {
	&"squeletor": 50,
	&"demonio": 120,
	&"the_wrapped": 350,
	&"jefe": 2500,
	&"lucifer": 15000,
}

@export_group("Combo")
## Dos bajas dentro de esta ventana (s) arrancan el combo.
@export var combo_start_window: float = 0.5
## Sin bajas durante este tiempo (s) el combo se reinicia.
@export var combo_expire_time: float = 1.5
## Multiplicador = 1 + step × bajas_en_combo.
@export var combo_step: float = 0.1
@export var combo_max_multiplier: float = 5.0

@export_group("Bonus (sin combo)")
## Ronda superada: este valor × número de ronda.
@export var round_clear_points_per_round: int = 500
@export var faith_orb_points: int = 15
## Poder de Fe comprado o subido de nivel en la tienda.
@export var faith_power_level_points: int = 250

@export_group("Rangos")
## Score mínimo de cada rango, de menor a mayor; mismo orden que `rank_names`.
@export var rank_thresholds: PackedInt32Array = PackedInt32Array([0, 15000, 40000, 80000, 150000])
@export var rank_names: PackedStringArray = PackedStringArray(["D", "C", "B", "A", "S"])
