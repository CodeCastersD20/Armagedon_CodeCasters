class_name SecretBossIntro
extends EnemyAbility
## Presentación del jefe secreto (GDD §7.4): se queda quieto mirando al jugador mientras grita
## (`animation`) durante `seconds`; después deja pelear al BossBrain y se retira.

var seconds: float = 2.2
var animation: String = ""
var _left: float = 0.0


func _on_setup() -> void:
	_left = maxf(seconds, 0.0)
	if enemy is AnimatedEnemy and animation != "":
		enemy.override_animation = animation
	elif enemy is AnimatedEnemy:
		enemy.trigger_ability_attack_anim(_left)


func step(delta: float, player: Node3D) -> bool:
	if _left <= 0.0:
		return false
	_left -= delta
	enemy.velocity.x = 0.0
	enemy.velocity.z = 0.0
	if player != null:
		var to_player: Vector3 = player.global_position - enemy.global_position
		to_player.y = 0.0
		if to_player.length_squared() > 0.0001:
			enemy.face_direction(to_player)
	if _left <= 0.0 and enemy.override_animation == animation:
		enemy.override_animation = ""
	return true
