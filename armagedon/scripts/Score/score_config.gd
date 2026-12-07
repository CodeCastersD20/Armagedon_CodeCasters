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
@export var combo_start_window: float = 2.0
## Sin bajas durante este tiempo (s) el combo se reinicia. Cada baja recarga la ventana completa.
@export var combo_expire_time: float = 4.0
## Multiplicador = 1 + step × bajas_en_combo.
@export var combo_step: float = 0.1
@export var combo_max_multiplier: float = 5.0
## Fracción de las bajas en combo que se conserva al recibir un golpe (0 = se rompe entero).
@export_range(0.0, 1.0, 0.05) var damage_combo_keep_ratio: float = 0.5

@export_group("Rango de combo (HUD)")
## Bajas en combo mínimas de cada letra del medidor, de menor a mayor.
@export var combo_rank_kills: PackedInt32Array = PackedInt32Array([2, 5, 9, 14, 20, 28, 40])
@export
var combo_rank_names: PackedStringArray = PackedStringArray(["D", "C", "B", "A", "S", "SS", "SSS"])
## Claves de traducción del título de cada letra (mismos nombres que el rango final, §16.3).
@export var combo_rank_title_keys: PackedStringArray = PackedStringArray(
	["rank.d", "rank.c", "rank.b", "rank.a", "rank.s", "rank.ss", "rank.sss"]
)
@export var combo_rank_colors: PackedColorArray = PackedColorArray(
	[
		Color(0.78, 0.74, 0.7),
		Color(0.45, 0.75, 1.0),
		Color(0.45, 1.0, 0.6),
		Color(1.0, 0.85, 0.3),
		Color(1.0, 0.55, 0.15),
		Color(1.0, 0.22, 0.18),
		Color(1.0, 0.97, 0.8),
	]
)

@export_group("Bonus (sin combo)")
## Ronda superada: este valor × número de ronda.
@export var round_clear_points_per_round: int = 500
@export var faith_orb_points: int = 15
## Poder de Fe comprado o subido de nivel en la tienda.
@export var faith_power_level_points: int = 250

@export_group("Rango final")
## Score mínimo de cada rango, de menor a mayor; mismo orden que `rank_names`.
@export var rank_thresholds: PackedInt32Array = PackedInt32Array(
	[0, 10000, 25000, 50000, 90000, 150000, 250000, 400000]
)
@export
var rank_names: PackedStringArray = PackedStringArray(["E", "D", "C", "B", "A", "S", "SS", "SSS"])
@export var rank_title_keys: PackedStringArray = PackedStringArray(
	["rank.e", "rank.d", "rank.c", "rank.b", "rank.a", "rank.s", "rank.ss", "rank.sss"]
)
@export var rank_colors: PackedColorArray = PackedColorArray(
	[
		Color(0.55, 0.5, 0.5),
		Color(0.78, 0.74, 0.7),
		Color(0.45, 0.75, 1.0),
		Color(0.45, 1.0, 0.6),
		Color(1.0, 0.85, 0.3),
		Color(1.0, 0.55, 0.15),
		Color(1.0, 0.22, 0.18),
		Color(1.0, 0.97, 0.8),
	]
)


## Índice del último umbral alcanzado (`-1` si no alcanza el primero).
static func tier_index(value: int, thresholds: PackedInt32Array) -> int:
	var index: int = -1
	for i in thresholds.size():
		if value >= thresholds[i]:
			index = i
	return index
