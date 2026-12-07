class_name ViolenciaBloodTideAttack
extends BossAttack
## Marea de sangre (Violencia, GDD §7.3): ola de sangre que cruza la arena; hay que saltarla o
## subir a cobertura.

const SWEEP_HALF_SPAN: float = 23.0

var _sweep_dir: Vector3 = Vector3.FORWARD
var _sweep_start: Vector3 = Vector3.ZERO


func _choose_target(_player: Node3D) -> Vector3:
	var angle: float = randf() * TAU
	_sweep_dir = Vector3(cos(angle), 0.0, sin(angle)).normalized()
	_sweep_start = Vector3(
		-_sweep_dir.x * SWEEP_HALF_SPAN, enemy.global_position.y, -_sweep_dir.z * SWEEP_HALF_SPAN
	)
	return _sweep_start


func _telegraph() -> void:
	var data := cfg as ViolenciaBloodTideData
	var width: float = data.wave_width if data != null else 46.0
	var end_pos: Vector3 = _sweep_start + _sweep_dir * (SWEEP_HALF_SPAN * 2.0)
	TelegraphMarker.spawn_line(
		enemy.get_tree(),
		_sweep_start,
		end_pos,
		minf(width, 28.0),
		cfg.telegraph_seconds,
		cfg.marker_color
	)


func _execute(player: Node3D) -> void:
	enemy.trigger_ability_attack_anim(0.5)
	var data := cfg as ViolenciaBloodTideData
	(
		ViolenciaBloodTideWave
		. spawn(
			enemy.get_tree(),
			_sweep_start,
			_sweep_dir,
			data,
			cfg.damage * enemy.get_damage_multiplier(),
			player,
		)
	)
