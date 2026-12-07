class_name IraGrowingFuryAttack
extends BossAttack
## Furia creciente (Ira y Pereza, GDD §7.3): cuanto más daño recibe, más rápido se mueve y ataca.
## Habilidad pasiva (`weight = 0.0`).


func get_speed_multiplier() -> float:
	var data := cfg as IraGrowingFuryData
	var bonus: float = data.max_speed_bonus if data != null else 0.65
	return 1.0 + bonus * _missing_hp_ratio()


func get_attack_rate_multiplier() -> float:
	var data := cfg as IraGrowingFuryData
	var bonus: float = data.max_attack_rate_bonus if data != null else 0.8
	return 1.0 + bonus * _missing_hp_ratio()


func _missing_hp_ratio() -> float:
	if enemy == null:
		return 0.0
	var max_hp: float = maxf(enemy.get_max_health(), 1.0)
	return 1.0 - clampf(enemy.get_health() / max_hp, 0.0, 1.0)
