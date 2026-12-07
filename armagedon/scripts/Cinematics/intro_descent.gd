extends Node3D
## Cinemática de introducción "Descenso al abismo" (lámina de storyboard, GDD §15): 8 tomas, ~32 s.
## Solo se ve la primera vez por partida guardada (SaveManager.intro_seen); después el juego entra
## directo con la caída en primera persona de GameFlow. Se salta manteniendo aceptar/cancelar.
## Todo es visual: los escenarios se arman con primitivas PSX al cargar (una vez). El abismo usa el
## Coliseo real (coliseo.tscn) para que la intro desemboque en la arena: Zahariel mira desde el
## acantilado sur, como el spawn del juego, hacia la AgujaTrono donde se sentará Lucifer.

const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const ZAHARIEL_SCENE: PackedScene = preload("res://assets/models/player/Zahariel.glb")
const SWORD_SCENE: PackedScene = preload("res://assets/models/weapons/angel_sword/AngelSword.glb")
## Centro del puño en AngelSword.glb (entre la guarda y ≈ 0.75 y el pomo y ≈ 0.95).
const SWORD_GRIP_Y: float = 0.85
## Altura de la guarda en AngelSword.glb: la vaina cubre la hoja hasta aquí.
const SWORD_GUARD_Y: float = 0.74
## Inclinación de la vaina en el cinto (pomo hacia delante, contera hacia atrás).
const SHEATH_TILT: float = deg_to_rad(25.0)
## Contera inclinada hacia fuera para seguir el vuelo del faldón sin atravesarlo.
const SHEATH_ROLL: float = deg_to_rad(-12.0)
## Centro del puño en el espacio del esqueleto: cadera derecha, a la altura del cinto.
const SHEATH_GRIP_POS: Vector3 = Vector3(-0.25, 0.98, 0.03)
const COLISEO_SCENE: PackedScene = preload("res://scenes/World/coliseo.tscn")
const HORDE_SCENES: Array[PackedScene] = [
	preload("res://assets/models/enemies/skeleton/skeleton_ual2.glb"),
	preload("res://assets/models/enemies/demon/maxdamage_zombie-low-poly.gltf"),
	preload("res://assets/models/enemies/the wrapped/MonsterPSX.fbx"),
]
const MUSIC: AudioStream = preload("res://assets/audio/music/The_Gatekeeper_s_Toll.ogg")
## Duración de cada toma (s), como en la lámina.
const SHOT_SECONDS: Array[float] = [4.0, 3.0, 4.0, 3.0, 3.0, 5.0, 5.0, 5.0]
const SKIP_HOLD_SECONDS: float = 0.8
const GATE_Z: float = -42.0
## Set del abismo (lejos de la Tierra). Zahariel se asoma desde el acantilado en ABYSS.
const ABYSS: Vector3 = Vector3(600.0, 0.0, 0.0)
## Centro del Coliseo, más abajo y al norte del acantilado (AgujaTrono local: (0, 12, -26), 24 m).
const COLISEO_OFFSET: Vector3 = Vector3(0.0, -22.0, -62.0)
const SPIRE_LOCAL: Vector3 = Vector3(0.0, 0.0, -26.0)
const SPIRE_HEIGHT: float = 24.0
const GOLD: Color = Color(1.0, 0.78, 0.32)
const HELL_RED: Color = Color(0.85, 0.12, 0.04)

var _done: bool = false
var _skip_held: float = 0.0
var _rng := RandomNumberGenerator.new()
var _zahariel: Node3D
var _z_anim: AnimationPlayer
var _aura_light: OmniLight3D
var _aura_glow: Sprite3D
var _sparks: CPUParticles3D
var _gate: IntroGate
var _lava_mat: StandardMaterial3D
var _env: Environment
var _hand_sword: BoneAttachment3D
var _sword_root: Node3D
var _flicker_tween: Tween
var _move_tween: Tween

@onready var _camera: Camera3D = $Camera3D
@onready var _fade: ColorRect = $Overlay/Fade
@onready var _skip_label: Label = $Overlay/SkipHint
@onready var _skip_bar: ProgressBar = $Overlay/SkipBar


func _ready() -> void:
	_rng.seed = 6
	_env = ($WorldEnvironment as WorldEnvironment).environment
	_skip_label.text = LocalizationManager.t("intro.skip_hint", "Mantén ENTER para saltar")
	_build_earth()
	_build_abyss()
	_build_zahariel()
	_apply_psx()
	AudioManager.play_music(MUSIC)
	_fade.color = Color.BLACK
	_run.call_deferred()


func _process(delta: float) -> void:
	_lava_mat.uv1_offset += Vector3(0.03, 0.015, 0.0) * delta
	var holding: bool = Input.is_action_pressed("ui_accept") or Input.is_action_pressed("ui_cancel")
	_skip_held = _skip_held + delta if holding else 0.0
	_skip_bar.value = clampf(_skip_held / SKIP_HOLD_SECONDS, 0.0, 1.0)
	if _skip_held >= SKIP_HOLD_SECONDS and not _done:
		_finish()


# ===================================================================== guion
func _run() -> void:
	var shots: Array[Callable] = [
		_shot_1_avenue,
		_shot_2_threshold,
		_shot_3_doors,
		_shot_4_cross,
		_shot_5_gauntlet,
		_shot_6_abyss,
		_shot_7_throne,
		_shot_8_horde,
	]
	for shot: Callable in shots:
		if _done:
			return
		await shot.call()
	_finish()


## 1. Plano general, cámara fija: Zahariel avanza por la avenida gris; aura dorada al 100 %.
func _shot_1_avenue() -> void:
	_set_earth_env()
	_place_zahariel(Vector3(0.0, 0.0, -6.0), PI)
	_play_body("walk", true)
	_set_aura(1.0)
	_frame_camera(Vector3(0.0, 2.4, 6.0), Vector3(0.0, 3.2, GATE_Z))
	_move_zahariel(Vector3(0.0, 0.0, -12.0), SHOT_SECONDS[0])
	_fade_to(Color(0, 0, 0, 0), 1.2)
	await _wait(SHOT_SECONDS[0])


## 2. Plano medio largo contrapicado: se detiene ante el umbral; tilt ↑ revela las puertas.
func _shot_2_threshold() -> void:
	_place_zahariel(Vector3(0.0, 0.0, GATE_Z + 6.0), PI)
	_play_body("wings_open", false)
	_gate.pulse(4)
	_camera_move(
		Vector3(0.0, 0.5, GATE_Z + 11.0),
		Vector3(0.0, 1.6, GATE_Z + 6.0),
		Vector3(0.0, 0.5, GATE_Z + 11.0),
		Vector3(0.0, 12.0, GATE_Z),
		SHOT_SECONDS[1]
	)
	await _wait(SHOT_SECONDS[1])


## 3. Plano general, cámara baja: las hojas se abren de par en par hacia dentro y la luz roja
## inunda la avenida.
func _shot_3_doors() -> void:
	_frame_camera(Vector3(0.0, 0.35, GATE_Z + 16.0), Vector3(0.0, 6.0, GATE_Z))
	_gate.open(2.6)
	var t := create_tween().set_parallel(true)
	t.tween_property(_env, "fog_light_color", Color(0.55, 0.12, 0.08), 3.0)
	t.tween_property(_env, "ambient_light_color", Color(0.6, 0.2, 0.15), 3.0)
	await _wait(SHOT_SECONDS[2])


## 4. Primer plano, dolly in: cruza el umbral; el aura parpadea al 40 %
## y saltan chispas de las alas.
func _shot_4_cross() -> void:
	_play_body("wings_close", false)
	_move_zahariel(Vector3(0.0, 0.0, GATE_Z + 1.0), SHOT_SECONDS[3])
	_flicker_aura(0.4)
	_sparks.emitting = true
	_camera_move(
		Vector3(0.35, 2.0, GATE_Z + 9.0),
		Vector3(0.0, 1.7, GATE_Z + 4.0),
		Vector3(0.25, 1.9, GATE_Z + 5.5),
		Vector3(0.0, 1.75, GATE_Z + 1.0),
		SHOT_SECONDS[3]
	)
	_queue_body("walk", 0.45)
	await _wait(SHOT_SECONDS[3])
	_sparks.emitting = false


## 5. Plano detalle lateral: el aura se extingue; el guantelete aprieta la empuñadura.
## Termina disolviendo de gris a rojo.
func _shot_5_gauntlet() -> void:
	_play_body("idle", true)
	_stop_flicker()
	var hand: Vector3 = _hand_sword.global_position
	var side: Vector3 = -_zahariel.global_basis.x
	_camera_move(
		hand + side * 0.9 + Vector3(0.0, 0.25, 0.25),
		hand,
		hand + side * 0.65 + Vector3(0.0, 0.2, 0.2),
		hand + Vector3(0.0, -0.1, 0.0),
		SHOT_SECONDS[4]
	)
	var t := create_tween().set_parallel(true)
	t.tween_property(_aura_light, "light_energy", 0.0, 1.6)
	t.tween_property(_aura_glow, "modulate:a", 0.0, 1.6)
	_grip_squeeze()
	await _wait(SHOT_SECONDS[4] - 1.0)
	await _fade_to(Color(HELL_RED, 1.0), 1.0)


## 6. Plano general, travelling lateral: el abismo (lava, agujas, cadenas) y, abajo, el Coliseo.
func _shot_6_abyss() -> void:
	_set_abyss_env()
	_place_zahariel(ABYSS + Vector3(0.0, 0.0, -8.5), PI)
	_play_body("idle", true)
	var center := ABYSS + COLISEO_OFFSET
	_camera_move(
		ABYSS + Vector3(-20.0, 6.0, 6.0),
		center + Vector3(-6.0, 0.0, 0.0),
		ABYSS + Vector3(20.0, 6.0, 6.0),
		center + Vector3(6.0, 0.0, 0.0),
		SHOT_SECONDS[5]
	)
	_fade_to(Color(HELL_RED, 0.0), 1.2)
	await _wait(SHOT_SECONDS[5])


## 7. Plano general contrapicado: tilt ↑ por la AgujaTrono de la arena hasta el trono de Lucifer
## (vacío hasta que tenga modelo; hueco LuciferSlot).
func _shot_7_throne() -> void:
	var spire := ABYSS + COLISEO_OFFSET + SPIRE_LOCAL
	var cam := ABYSS + Vector3(-3.0, 0.8, -9.5)
	_camera_move(cam, spire, cam, spire + Vector3(0.0, SPIRE_HEIGHT + 3.0, 0.0), SHOT_SECONDS[6])
	await _wait(SHOT_SECONDS[6])


## 8. Sobre el hombro, dolly in lento: la horda despierta sobre las murallas del Coliseo.
## Funde a negro y entra la caída en primera persona.
func _shot_8_horde() -> void:
	var look := ABYSS + COLISEO_OFFSET + SPIRE_LOCAL + Vector3(0.0, 12.0, 0.0)
	_camera_move(
		ABYSS + Vector3(0.75, 2.2, -5.6),
		look,
		ABYSS + Vector3(0.55, 2.0, -7.4),
		look,
		SHOT_SECONDS[7]
	)
	await _wait(SHOT_SECONDS[7] - 1.2)
	await _fade_to(Color.BLACK, 1.2)


func _finish() -> void:
	if _done:
		return
	_done = true
	SaveManager.mark_intro_seen()
	AudioManager.fade_out_music(0.8)
	_fade.color = Color.BLACK
	# Carga normal (la pantalla ya está en negro). La carga en hilo dejaba recursos sin liberar
	# al cerrar el juego (aviso "ObjectDB instances were leaked").
	get_tree().change_scene_to_file.call_deferred(MAIN_SCENE_PATH)


# ===================================================================== cámara y tiempo
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frame_camera(pos: Vector3, look: Vector3) -> void:
	_camera.global_position = pos
	_camera.look_at(look)


func _camera_move(
	from_pos: Vector3, from_look: Vector3, to_pos: Vector3, to_look: Vector3, seconds: float
) -> void:
	_frame_camera(from_pos, from_look)
	var step := func(t: float) -> void:
		_frame_camera(from_pos.lerp(to_pos, t), from_look.lerp(to_look, t))
	create_tween().tween_method(step, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


func _fade_to(color: Color, seconds: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color", color, seconds)
	await t.finished


# ===================================================================== Zahariel
func _build_zahariel() -> void:
	_zahariel = ZAHARIEL_SCENE.instantiate() as Node3D
	add_child(_zahariel)
	var players: Array[Node] = _zahariel.find_children("*", "AnimationPlayer", true, false)
	_z_anim = players[0] as AnimationPlayer if not players.is_empty() else null
	for clip: String in ["idle", "walk"]:
		if _z_anim != null and _z_anim.has_animation(clip):
			_z_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	# Aura dorada: luz + resplandor aditivo detrás del cuerpo.
	_aura_light = OmniLight3D.new()
	_aura_light.light_color = GOLD
	_aura_light.omni_range = 7.0
	_aura_light.position = Vector3(0.0, 1.4, 0.0)
	_zahariel.add_child(_aura_light)
	_aura_glow = Sprite3D.new()
	_aura_glow.texture = IntroMesh.radial_texture(GOLD)
	_aura_glow.pixel_size = 0.03
	_aura_glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_aura_glow.shaded = false
	_aura_glow.transparent = true
	_aura_glow.position = Vector3(0.0, 1.2, 0.0)
	_zahariel.add_child(_aura_glow)
	_sparks = IntroMesh.particles(GOLD, 60, 0.9, Vector3(0.0, 1.5, 0.4), Vector3(0.7, 0.5, 0.2))
	_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_sparks.initial_velocity_max = 2.5
	_sparks.gravity = Vector3(0.0, -3.0, 0.0)
	_sparks.emitting = false
	_zahariel.add_child(_sparks)
	_attach_sword()


## Espada envainada en el cinto, cadera derecha, pegada al faldón; la mano derecha cuelga junto
## al puño para el plano detalle del guantelete (toma 5).
## `_hand_sword` es un ancla en hand.R para la cámara; la espada cuelga del hueso hips.
func _attach_sword() -> void:
	var skeletons: Array[Node] = _zahariel.find_children("*", "Skeleton3D", true, false)
	_hand_sword = BoneAttachment3D.new()
	_hand_sword.bone_name = "hand.R"
	if skeletons.is_empty():
		push_error("IntroDescent: Zahariel.glb sin Skeleton3D; no se coloca la espada")
		return
	var skeleton := skeletons[0] as Skeleton3D
	skeleton.add_child(_hand_sword)
	var hips_idx: int = skeleton.find_bone("hips")
	if hips_idx < 0:
		push_error("IntroDescent: falta el hueso hips; no se coloca la espada")
		return
	var belt := BoneAttachment3D.new()
	belt.bone_name = "hips"
	skeleton.add_child(belt)
	# Puño en el cinto y la vaina inclinada: pomo adelante y un poco hacia fuera, contera atrás.
	var grip: Vector3 = SHEATH_GRIP_POS
	var up := Vector3(0.0, cos(SHEATH_TILT), sin(SHEATH_TILT)).rotated(Vector3.BACK, SHEATH_ROLL)
	var side := up.cross(Vector3.RIGHT).normalized()
	var grip_basis := Basis(side, up, side.cross(up))
	_sword_root = Node3D.new()
	_sword_root.transform = (
		skeleton.get_bone_global_rest(hips_idx).affine_inverse() * Transform3D(grip_basis, grip)
	)
	belt.add_child(_sword_root)
	var sword := SWORD_SCENE.instantiate() as Node3D
	sword.position = Vector3(0.0, -SWORD_GRIP_Y, 0.0)
	_sword_root.add_child(sword)
	# Vaina: cuero oscuro sobre la hoja (y 0..0.72 del glb) con contera dorada.
	var sheath_len: float = SWORD_GUARD_Y - 0.02
	IntroMesh.box(
		_sword_root,
		Vector3(0.0, sheath_len * 0.5 - SWORD_GRIP_Y + 0.01, 0.0),
		Vector3(0.095, sheath_len, 0.05),
		IntroMesh.mat(Color(0.16, 0.09, 0.05))
	)
	IntroMesh.box(
		_sword_root,
		Vector3(0.0, 0.03 - SWORD_GRIP_Y, 0.0),
		Vector3(0.105, 0.07, 0.06),
		IntroMesh.mat(GOLD)
	)


func _place_zahariel(pos: Vector3, yaw: float) -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_zahariel.global_position = pos
	_zahariel.rotation = Vector3(0.0, yaw, 0.0)


func _move_zahariel(to: Vector3, seconds: float) -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(_zahariel, "global_position", to, seconds)


func _play_body(clip: String, restart: bool) -> void:
	if _z_anim == null or not _z_anim.has_animation(clip):
		return
	if restart or _z_anim.current_animation != clip:
		_z_anim.play(clip, 0.25)


func _queue_body(clip: String, delay: float) -> void:
	await _wait(delay)
	if not _done:
		_play_body(clip, true)


func _set_aura(level: float) -> void:
	_aura_light.light_energy = 3.0 * level
	_aura_glow.modulate = Color(1.0, 1.0, 1.0, 0.85 * level)


## Parpadeo nervioso del aura alrededor de `level` (toma 4).
func _flicker_aura(level: float) -> void:
	_stop_flicker()
	_flicker_tween = create_tween().set_loops()
	for i: int in 6:
		var e: float = _rng.randf_range(0.2, 1.6) * level
		_flicker_tween.tween_callback(_set_aura.bind(e))
		_flicker_tween.tween_interval(_rng.randf_range(0.04, 0.12))


func _stop_flicker() -> void:
	if _flicker_tween != null and _flicker_tween.is_valid():
		_flicker_tween.kill()


## El puño se cierra sobre la empuñadura: pequeños tirones de la espada.
func _grip_squeeze() -> void:
	if _sword_root == null:
		return
	var t := create_tween()
	for i: int in 3:
		t.tween_property(_sword_root, "scale", Vector3.ONE * 1.04, 0.08)
		t.tween_property(_sword_root, "scale", Vector3.ONE, 0.25)
		t.tween_interval(0.25)


# ===================================================================== entornos
func _set_earth_env() -> void:
	_env.background_color = Color(0.36, 0.36, 0.38)
	_env.ambient_light_color = Color(0.55, 0.55, 0.58)
	_env.fog_light_color = Color(0.42, 0.42, 0.44)
	_env.fog_density = 0.022


func _set_abyss_env() -> void:
	_env.background_color = Color(0.16, 0.02, 0.01)
	_env.ambient_light_color = Color(0.75, 0.25, 0.15)
	_env.fog_light_color = Color(0.35, 0.05, 0.02)
	_env.fog_density = 0.008


# ===================================================================== set 1: la Tierra
func _build_earth() -> void:
	var ash := IntroMesh.mat(Color(0.42, 0.42, 0.44))
	var dark := IntroMesh.mat(Color(0.22, 0.22, 0.24))
	IntroMesh.box(self, Vector3(0.0, -0.5, -30.0), Vector3(36.0, 1.0, 90.0), ash)
	for i: int in 9:
		var z: float = 6.0 - i * 4.4
		for s: float in [-1.0, 1.0]:
			var h: float = _rng.randf_range(6.0, 17.0)
			var w: float = _rng.randf_range(4.0, 6.5)
			var x: float = s * (8.0 + w * 0.5 + _rng.randf_range(0.0, 2.0))
			var tone := ash if i % 2 == 0 else dark
			IntroMesh.box(self, Vector3(x, h * 0.5, z), Vector3(w, h, 4.0), tone)
			for k: int in int(h / 3.0):
				var win := Vector3(x - s * w * 0.5, 2.0 + k * 3.0, z)
				IntroMesh.box(self, win, Vector3(0.1, 1.2, 1.6), dark)
	for i: int in 50:
		var p := Vector3(_rng.randf_range(-7.0, 7.0), 0.2, _rng.randf_range(-36.0, 8.0))
		var size := Vector3.ONE * _rng.randf_range(0.3, 1.2)
		var rubble := IntroMesh.box(self, p, size, ash if i % 3 else dark)
		rubble.rotation = Vector3(_rng.randf(), _rng.randf(), _rng.randf())
	for i: int in 6:
		var lamp := Vector3(-6.5 if i % 2 else 6.5, 2.5, 4.0 - i * 7.0)
		IntroMesh.box(self, lamp, Vector3(0.15, 5.0, 0.15), dark)
	var ash_fall := IntroMesh.particles(
		Color(0.75, 0.75, 0.78), 260, 6.0, Vector3(0.0, 10.0, -16.0), Vector3(14.0, 1.0, 26.0)
	)
	ash_fall.gravity = Vector3(0.3, -0.6, 0.0)
	add_child(ash_fall)
	_gate = IntroGate.new()
	_gate.position = Vector3(0.0, 0.0, GATE_Z)
	add_child(_gate)


# ===================================================================== set 2: el abismo y la arena
func _build_abyss() -> void:
	var rock := IntroMesh.mat(Color(0.14, 0.05, 0.04))
	_lava_mat = IntroMesh.glow(Color(1.0, 0.38, 0.05), 2.2, IntroMesh.lava_texture())
	_lava_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	_lava_mat.uv1_scale = Vector3(8.0, 8.0, 1.0)
	var lava_pos := ABYSS + Vector3(0.0, -60.0, -120.0)
	IntroMesh.box(self, lava_pos, Vector3(520.0, 1.0, 520.0), _lava_mat)
	# Acantilado sur desde donde mira Zahariel (como el spawn del juego).
	IntroMesh.box(self, ABYSS + Vector3(0.0, -15.0, 2.0), Vector3(26.0, 30.0, 20.0), rock)
	_build_coliseo(rock)
	var colis := ABYSS + COLISEO_OFFSET
	for i: int in 40:
		var x: float = _rng.randf_range(-160.0, 160.0)
		var z: float = _rng.randf_range(-280.0, -20.0)
		var p := ABYSS + Vector3(x, -60.0, z)
		if Vector2(p.x - colis.x, p.z - colis.z).length() < 42.0:
			continue
		IntroMesh.spire(self, p, _rng.randf_range(3.0, 9.0), _rng.randf_range(30.0, 110.0), rock)
	_build_chains(rock)
	var embers := IntroMesh.particles(
		Color(1.0, 0.55, 0.15),
		220,
		7.0,
		ABYSS + Vector3(0.0, -30.0, -60.0),
		Vector3(60.0, 4.0, 60.0)
	)
	embers.gravity = Vector3(0.0, 2.2, 0.0)
	add_child(embers)
	var sun_mat := IntroMesh.glow(Color(1.0, 0.32, 0.08), 2.5)
	var sun := IntroMesh.sphere(self, ABYSS + Vector3(0.0, 55.0, -330.0), 70.0, sun_mat)
	sun.scale = Vector3(1.0, 1.0, 0.05)


## El Coliseo real sobre una meseta de roca en el mar de lava, con el trono de Lucifer en la
## cumbre de la AgujaTrono y la horda sobre las murallas norte.
func _build_coliseo(rock: StandardMaterial3D) -> void:
	var center := ABYSS + COLISEO_OFFSET
	var coliseo := COLISEO_SCENE.instantiate() as Node3D
	add_child(coliseo)
	coliseo.global_position = center
	var base := CylinderMesh.new()
	base.top_radius = 30.0
	base.bottom_radius = 42.0
	base.height = 38.0
	base.radial_segments = 12
	IntroMesh.add(self, base, center + Vector3(0.0, -19.2, 0.0), rock)
	var top := center + SPIRE_LOCAL + Vector3(0.0, SPIRE_HEIGHT, 0.0)
	var throne := IntroMesh.mat(Color(0.08, 0.02, 0.02))
	IntroMesh.box(self, top + Vector3(0.0, 0.8, 0.0), Vector3(2.4, 1.6, 2.0), throne)
	IntroMesh.box(self, top + Vector3(0.0, 2.6, -0.9), Vector3(2.8, 5.2, 0.6), throne)
	var slot := Marker3D.new()
	slot.name = "LuciferSlot"
	add_child(slot)
	slot.global_position = top + Vector3(0.0, 1.6, 0.0)
	# Horda sobre las murallas (radio 26, altura 12), en el arco norte mirando al sur.
	for k: int in 18:
		var ang: float = deg_to_rad(-160.0 + 140.0 * float(k) / 17.0)
		var p := center + Vector3(cos(ang) * 26.0, 12.2, sin(ang) * 26.0)
		_horde_member(p, HORDE_SCENES[k % HORDE_SCENES.size()], center)


func _build_chains(rock: StandardMaterial3D) -> void:
	var iron := IntroMesh.mat(Color(0.1, 0.08, 0.08))
	var chains: Array[Array] = [
		[Vector3(-120.0, 40.0, -160.0), Vector3(-34.0, -14.0, -70.0)],
		[Vector3(130.0, 50.0, -190.0), Vector3(34.0, -14.0, -70.0)],
		[Vector3(-90.0, 70.0, -260.0), Vector3(90.0, 40.0, -230.0)],
	]
	var link_mesh := TorusMesh.new()
	link_mesh.inner_radius = 1.2
	link_mesh.outer_radius = 2.0
	for pair: Array in chains:
		var a: Vector3 = ABYSS + (pair[0] as Vector3)
		var b: Vector3 = ABYSS + (pair[1] as Vector3)
		var links: int = 26
		for i: int in links:
			var t: float = float(i) / float(links - 1)
			var p: Vector3 = a.lerp(b, t) + Vector3(0.0, -sin(t * PI) * 18.0, 0.0)
			var link := IntroMesh.add(self, link_mesh, Vector3.ZERO, iron)
			link.global_position = p
			link.look_at(p + (b - a).normalized())
			link.rotate_object_local(Vector3.FORWARD, (PI * 0.5) * float(i % 2))
			link.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	IntroMesh.spire(self, ABYSS + Vector3(-120.0, -60.0, -160.0), 8.0, 110.0, rock)
	IntroMesh.spire(self, ABYSS + Vector3(130.0, -60.0, -190.0), 8.0, 120.0, rock)


func _horde_member(pos: Vector3, scene: PackedScene, center: Vector3) -> void:
	var m := scene.instantiate() as Node3D
	add_child(m)
	m.global_position = pos
	m.scale = Vector3.ONE * 3.0
	m.look_at(Vector3(center.x, pos.y, center.z + 30.0), Vector3.UP, true)
	var players: Array[Node] = m.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var ap := players[0] as AnimationPlayer
	var clips: PackedStringArray = ap.get_animation_list()
	if not clips.is_empty():
		ap.play(clips[_rng.randi() % clips.size()])
		ap.seek(_rng.randf_range(0.0, 1.0), true)


## Shader PSX en todo lo que no brilla (PsxStyle no conserva la emisión).
func _apply_psx() -> void:
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var glow := mi.material_override as StandardMaterial3D
		if glow != null and glow.emission_enabled:
			continue
		PsxStyle.apply(mi)
