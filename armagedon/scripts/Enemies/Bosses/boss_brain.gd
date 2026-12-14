class_name BossBrain
extends EnemyAbility
## Cerebro del jefe de un círculo (GDD §7.3). BossSpawner lo añade con `Enemy.attach_ability()`:
## fija al jugador (sin cerco ni separación de la horda), acelera si el jugador se aleja y cada
## 7–10 s usa un ataque al azar del kit (aviso → golpe). Lo llama `Enemy.step_physics()`.

var profile: BossProfileData
var _attacks: Array[BossAttack] = []
var _current: BossAttack
var _last_attack: BossAttack
var _next_attack_left: float = 0.0


func _on_setup() -> void:
	if profile == null:
		push_error("BossBrain sin BossProfileData en %s" % enemy.name)
		return
	enemy.focus_player = profile.focus_player
	for attack_data: BossAttackData in profile.attacks:
		if attack_data == null:
			continue
		var attack: BossAttack = null
		if attack_data.attack_script != null:
			attack = attack_data.attack_script.new() as BossAttack
			if attack == null:
				push_error("attack_script de %s no extiende BossAttack" % attack_data.display_name)
				continue
		else:
			attack = BossAttack.new()
		attack.setup(enemy, attack_data)
		_attacks.append(attack)
	if not enemy.died.is_connected(_on_boss_died):
		enemy.died.connect(_on_boss_died)
	_schedule_next()


func step(delta: float, player: Node3D) -> bool:
	if profile == null or player == null:
		return false
	var far: bool = _flat_distance(player) > profile.catch_up_distance
	var speed_mult: float = profile.catch_up_speed_multiplier if far else 1.0
	var rate_mult: float = 1.0
	for attack: BossAttack in _attacks:
		attack.step_passive(delta, player)
		speed_mult *= attack.get_speed_multiplier()
		rate_mult *= attack.get_attack_rate_multiplier()
	enemy.pressure_speed_multiplier = speed_mult
	if _current != null:
		var controls: bool = _current.step(delta, player)
		if not _current.is_running():
			_current = null
			_schedule_next()
		return controls
	if _attacks.is_empty():
		return false
	_next_attack_left -= delta * rate_mult
	if _next_attack_left > 0.0:
		return false
	_current = _pick_attack()
	if _current != null:
		_last_attack = _current
		_current.begin(player)
	return false


func get_current_attack() -> BossAttack:
	return _current


func modify_damage(amount: float, ignore_armor: bool = false) -> float:
	for attack: BossAttack in _attacks:
		amount = attack.modify_damage(amount, ignore_armor)
	return amount


## Corta el ataque en curso y limpia avisos y áreas (derrota diferida de un jefe).
func stop_attacks() -> void:
	_current = null
	_on_boss_died()


func _on_boss_died(_dead_enemy: Node = null) -> void:
	for attack: BossAttack in _attacks:
		attack.on_boss_died()


func _schedule_next() -> void:
	var low: float = maxf(profile.attack_interval_min, 0.5)
	_next_attack_left = randf_range(low, maxf(profile.attack_interval_max, low))


func _pick_attack() -> BossAttack:
	var total: float = 0.0
	var active_count: int = 0
	for attack: BossAttack in _attacks:
		var w: float = maxf(attack.cfg.weight, 0.0)
		if w > 0.0:
			active_count += 1
			if attack != _last_attack:
				total += w
	if active_count == 1:
		for attack: BossAttack in _attacks:
			if maxf(attack.cfg.weight, 0.0) > 0.0:
				return attack
	if total <= 0.0:
		return null
	var roll: float = randf() * total
	for attack: BossAttack in _attacks:
		var w: float = maxf(attack.cfg.weight, 0.0)
		if w <= 0.0 or (active_count > 1 and attack == _last_attack):
			continue
		roll -= w
		if roll <= 0.0:
			return attack
	return null
