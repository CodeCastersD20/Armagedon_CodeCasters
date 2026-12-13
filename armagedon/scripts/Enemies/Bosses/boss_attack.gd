class_name BossAttack
extends RefCounted
## Ataque de jefe (GDD §7.3): aviso (marca en el suelo + sonido + voz de Lucifer) y golpe.
## La base hace un golpe en área sobre el punto donde estaba el jugador al avisar. Cada ataque
## concreto hereda y sobrescribe `_choose_target()`, `_telegraph()`, `_execute()` o
## `_step_active()`. BossBrain crea una instancia por ataque del kit y la reutiliza.

enum Phase { IDLE, TELEGRAPH, ACTIVE }

var enemy: Enemy
var cfg: BossAttackData
var _phase: Phase = Phase.IDLE
var _time: float = 0.0
var _target: Vector3 = Vector3.ZERO


func setup(owner_enemy: Enemy, attack_data: BossAttackData) -> void:
	enemy = owner_enemy
	cfg = attack_data


func is_running() -> bool:
	return _phase != Phase.IDLE


func begin(player: Node3D) -> void:
	_phase = Phase.TELEGRAPH
	_time = 0.0
	_target = _choose_target(player)
	_telegraph()
	if cfg.warning_sfx != null:
		AudioManager.play_sfx(cfg.warning_sfx)
	if cfg.lucifer_warning and _is_lucifer():
		AudioManager.play_lucifer_warning()


## Devuelve true si el ataque controla el movimiento del jefe este frame.
func step(delta: float, player: Node3D) -> bool:
	_time += delta
	if _phase == Phase.TELEGRAPH:
		if _time >= cfg.telegraph_seconds:
			_phase = Phase.ACTIVE
			_time = 0.0
			_execute(player)
		elif cfg.stop_while_telegraphing:
			enemy.velocity.x = 0.0
			enemy.velocity.z = 0.0
			_face(player)
			return true
		return false
	if _phase == Phase.ACTIVE:
		if not _step_active(delta, player):
			_phase = Phase.IDLE
		return _phase == Phase.ACTIVE and _active_controls_movement()
	return false


func cancel() -> void:
	_phase = Phase.IDLE


## Permite modificar el daño recibido por el jefe (p. ej. Escudo de oro, Ilusiones).
func modify_damage(amount: float, _ignore_armor: bool) -> float:
	return amount


## Se llama al morir el jefe para limpiar invocaciones o soltar recompensas.
func on_boss_died() -> void:
	pass


## Paso pasivo por frame físico (incluso cuando otro ataque está activo).
func step_passive(_delta: float, _player: Node3D) -> void:
	pass


## Multiplicador pasivo de velocidad de movimiento del jefe.
func get_speed_multiplier() -> float:
	return 1.0


## Multiplicador pasivo de ritmo de enfriamiento entre ataques.
func get_attack_rate_multiplier() -> float:
	return 1.0


## Punto al que apunta el ataque (base: donde está el jugador).
func _choose_target(player: Node3D) -> Vector3:
	return player.global_position if player != null else enemy.global_position


## Aviso visual (base: círculo en el suelo).
func _telegraph() -> void:
	TelegraphMarker.spawn_circle(
		enemy.get_tree(), _target, cfg.radius, cfg.telegraph_seconds, cfg.marker_color
	)


## El golpe (base: daño si el jugador sigue dentro del círculo).
func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim()
	if player == null or not is_instance_valid(player):
		return
	var diff: Vector3 = player.global_position - _target
	diff.y = 0.0
	if diff.length() <= cfg.radius:
		_damage_player(player, cfg.damage)


## true si, durante la fase activa, el ataque mueve al jefe (el jefe no persigue ni pega).
func _active_controls_movement() -> bool:
	return false


## Ataques con duración tras el golpe. Devuelve false cuando terminan.
func _step_active(_delta: float, _player: Node3D) -> bool:
	return false


func _damage_player(player: Node3D, base_damage: float) -> void:
	if player != null and player.has_method("take_damage"):
		player.call(
			"take_damage", base_damage * enemy.get_damage_multiplier(), enemy.global_position
		)


func _face(player: Node3D) -> void:
	if player == null:
		return
	var to_player: Vector3 = player.global_position - enemy.global_position
	to_player.y = 0.0
	if to_player.length_squared() > 0.0001:
		enemy.face_direction(to_player)


func _is_lucifer() -> bool:
	return enemy != null and enemy.data != null and enemy.data.enemy_type == &"lucifer"
