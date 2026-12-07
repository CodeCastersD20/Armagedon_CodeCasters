extends Node
## Audio del juego (GDD §14): buses Music/SFX/Voice, reproducción y ducking.
## Autoload "AudioManager" (Godot 4.7 no deja declarar `class_name AudioManager`
## junto a un autoload del mismo nombre: "Class hides an autoload singleton").
## El volumen del jugador se expone en linear 0..1 con
## set_bus_volume()/get_bus_volume(); guardarlo en user:// lo hace #91 (ConfigFile).

signal bus_volume_changed(bus_name: String, linear: float)
signal voice_started(stream: AudioStream)
signal voice_finished

enum MusicMode {
	NONE,
	MENU,
	CIRCLE_1,
	CIRCLE_2,
	CIRCLE_3,
	CIRCLE_4,
	CIRCLE_5,
	CIRCLE_6,
	CIRCLE_7,
	CIRCLE_8,
	BOSS,
}

const BUS_MUSIC: String = "Music"
const BUS_SFX: String = "SFX"
const BUS_VOICE: String = "Voice"
## Reproductores simultáneos de efectos: un SFX nunca corta a otro.
const SFX_POOL_SIZE: int = 16
## GDD §14: la voz de Lucifer baja la música 30% durante 3 s.
const DEFAULT_DUCK_AMOUNT: float = 0.3
const DEFAULT_DUCK_SECONDS: float = 3.0
const DUCK_FADE_SECONDS: float = 0.25
const PAUSE_MUSIC_FACTOR: float = 0.45
## Atenuación base de la música para dejar margen a SFX y diálogos sin bajar el slider a 10%.
const MUSIC_BASE_DB: float = -16.0
## Por debajo de este nivel se trata como silencio (linear_to_db(0.0) es -inf).
const SILENCE_DB: float = -80.0
const CIRCLE_1_MAX_ROUND: int = 10
const CIRCLE_2_MAX_ROUND: int = 20
const CIRCLE_3_MAX_ROUND: int = 30
const CIRCLE_4_MAX_ROUND: int = 40
const CIRCLE_5_MAX_ROUND: int = 50
const CIRCLE_6_MAX_ROUND: int = 60
const CIRCLE_7_MAX_ROUND: int = 70
const CIRCLE_8_MAX_ROUND: int = 80

const MUSIC_MENU: AudioStream = preload("res://assets/audio/music/Seventh_Circle_Hymn.ogg")
const MUSIC_BOSS_LIMBO: AudioStream = preload("res://assets/audio/music/Last_Gate_of_the_Maze.ogg")
const MUSIC_BOSS_LUJURIA: AudioStream = preload(
	"res://assets/audio/music/Throne_of_Velvet_Thorns.ogg"
)
const MUSIC_BOSS_GULA: AudioStream = preload("res://assets/audio/music/Maw_of_the_Third_Circle.ogg")
const MUSIC_BOSS_AVARICIA: AudioStream = preload(
	"res://assets/audio/music/The_Gilded_Suffocation.ogg"
)
const MUSIC_BOSS_IRA: AudioStream = preload("res://assets/audio/music/Mire_of_the_Fifth.ogg")
const MUSIC_BOSS_HEREJIA: AudioStream = preload(
	"res://assets/audio/music/Crown_of_Fallen_Pride.ogg"
)
const MUSIC_BOSS_VIOLENCIA: AudioStream = preload(
	"res://assets/audio/music/Where_Traitors_Sleep.ogg"
)
const MUSIC_BOSS_FRAUDE: AudioStream = preload("res://assets/audio/music/Titan_Waking.ogg")
## Voz de Lucifer «¡Esquiva esto!» antes de los ataques fuertes de jefe (GDD §7.3).
const VOICE_LUCIFER_DODGE: AudioStream = preload(
	"res://assets/audio/voice/lucifer/lucifer_attack_01.ogg"
)
const CIRCLE_1_TRACKS: Array[AudioStream] = [
	MUSIC_MENU,
	preload("res://assets/audio/music/The_Gatekeeper_s_Toll.ogg"),
	preload("res://assets/audio/music/Piston_and_Bone.ogg"),
]
const CIRCLE_2_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/Architecture_of_Want.ogg"),
	preload("res://assets/audio/music/Black_Iron_Altar.ogg"),
	preload("res://assets/audio/music/Pressure_at_Redline.ogg"),
	preload("res://assets/audio/music/The_Iron_Maw.ogg"),
]
const CIRCLE_3_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/Beneath_the_Grinding_Piston.ogg"),
	preload("res://assets/audio/music/Maw_of_the_Leviathan.ogg"),
	preload("res://assets/audio/music/Cathedral_of_Excess.ogg"),
	preload("res://assets/audio/music/The_Grinding_Maw.ogg"),
]
const CIRCLE_4_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/Weight_of_Possession.ogg"),
	preload("res://assets/audio/music/A_Vault_of_Empty_Coin.ogg"),
	preload("res://assets/audio/music/Scepter_of_Heavy_Gold.ogg"),
	preload("res://assets/audio/music/Crushing_the_Iron_Altar.ogg"),
]
const CIRCLE_5_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/Weight_of_the_Boiling_Mire.ogg"),
	preload("res://assets/audio/music/The_Weight_of_the_Mire.ogg"),
	preload("res://assets/audio/music/Tomb_for_the_Sunless.ogg"),
	preload("res://assets/audio/music/Beneath_the_Boiling_Muck.ogg"),
]
const CIRCLE_6_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/Seven_Circles_Of_Lead.ogg"),
	preload("res://assets/audio/music/Crown_of_Cinders.ogg"),
	preload("res://assets/audio/music/March_of_the_False_Icon.ogg"),
	preload("res://assets/audio/music/Titan_s_Final_Requiem.ogg"),
]
const CIRCLE_7_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/Beneath_the_Weight_of_Empires.ogg"),
	preload("res://assets/audio/music/Ironclad_March_to_Ruin.ogg"),
	preload("res://assets/audio/music/Sepulcher_of_the_Fallen_Warmaster.ogg"),
	preload("res://assets/audio/music/The_Iron_Threnody.ogg"),
]
const CIRCLE_8_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/music/The_Glass_Labyrinth.ogg"),
	preload("res://assets/audio/music/Beneath_The_Permafrost.ogg"),
	preload("res://assets/audio/music/Titan_Hull_Breach.ogg"),
	preload("res://assets/audio/music/Engine_of_Fraud.ogg"),
]

var _music: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
## Volumen elegido por el usuario en cada bus (linear 0..1), sin el ducking encima.
var _bus_linear: Dictionary = {}
## Multiplicador de ducking sobre Music: 1.0 = sin atenuar.
var _duck_factor: float = 1.0
var _duck_tween: Tween
## Multiplicador de fade-out sobre Music (p. ej. entrada dramática del jefe).
var _music_fade_factor: float = 1.0
var _pause_factor: float = 1.0
var _fade_tween: Tween
var _music_mode: MusicMode = MusicMode.NONE
var _last_circle_track: AudioStream
var _active_boss_track: AudioStream = MUSIC_BOSS_LIMBO
var _subtitle_overlay: SubtitleOverlay


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	_ensure_bus(BUS_VOICE)
	_music = _new_player(BUS_MUSIC)
	_music.volume_db = MUSIC_BASE_DB
	_music.finished.connect(_on_music_finished)
	_voice = _new_player(BUS_VOICE)
	_voice.process_mode = Node.PROCESS_MODE_PAUSABLE
	_voice.finished.connect(_on_voice_finished)
	_subtitle_overlay = SubtitleOverlay.new()
	add_child(_subtitle_overlay)
	for _i in SFX_POOL_SIZE:
		var sfx_player: AudioStreamPlayer = _new_player(BUS_SFX)
		sfx_player.process_mode = Node.PROCESS_MODE_PAUSABLE
		_sfx_pool.append(sfx_player)
	_bus_linear = {"Master": 1.0, BUS_MUSIC: 1.0, BUS_SFX: 1.0, BUS_VOICE: 1.0}


func _exit_tree() -> void:
	_kill_music_fade()
	_kill_duck()
	if _music != null:
		_music.stop()
		_music.stream = null
	if _voice != null:
		_voice.stop()
		_voice.stream = null
	for player: AudioStreamPlayer in _sfx_pool:
		if player != null:
			player.stop()
			player.stream = null


## Pone una pista de música (bus Music).
func play_music(stream: AudioStream) -> void:
	if stream == null:
		push_error("AudioManager.play_music: stream nulo")
		return
	_kill_music_fade()
	_set_music_fade_factor(1.0)
	_music.stream = stream
	if AudioServer.get_driver_name() != "Dummy":
		_music.play()
	if OS.is_debug_build():
		var bus_idx: int = AudioServer.get_bus_index(BUS_MUSIC)
		var bus_db: float = AudioServer.get_bus_volume_db(bus_idx) if bus_idx != -1 else -999.0
		var master_db: float = AudioServer.get_bus_volume_db(0)
		var master_mute: bool = AudioServer.is_bus_mute(0)
		(
			DebugLogger
			. write(
				"AUDIO",
				(
					(
						"play_music=%s | playing=%s | bus=%s(idx=%d,db=%.1f,mute=%s)"
						+ " | master(db=%.1f,mute=%s) | drv=%s dev=%s | mode=%d"
					)
					% [
						stream.resource_path,
						str(_music.playing),
						_music.bus,
						bus_idx,
						bus_db,
						str(AudioServer.is_bus_mute(bus_idx) if bus_idx != -1 else true),
						master_db,
						str(master_mute),
						AudioServer.get_driver_name(),
						AudioServer.output_device,
						_music_mode,
					]
				),
			)
		)


## Detiene la pista que esté sonando.
func stop_music() -> void:
	if OS.is_debug_build():
		DebugLogger.write("AUDIO", "stop_music()")
	_kill_music_fade()
	_music.stop()
	_set_music_fade_factor(1.0)


## Inicia la música del menú principal sin reiniciarla si ya está sonando.
func play_menu_music() -> void:
	_music_mode = MusicMode.MENU
	if _music.playing and _music.stream == MUSIC_MENU:
		_kill_music_fade()
		_set_music_fade_factor(1.0)
		return
	play_music(MUSIC_MENU)


## Actualiza la música al iniciar una ronda (círculos 1..8: rondas 1..80).
func on_round_started(round_number: int, is_boss_round: bool) -> void:
	if round_number > CIRCLE_8_MAX_ROUND:
		if _music_mode != MusicMode.NONE and _music_mode != MusicMode.MENU:
			_music_mode = MusicMode.NONE
			fade_out_music(1.5)
		return
	if is_boss_round:
		return
	var target_mode: MusicMode = MusicMode.CIRCLE_8
	var tracks: Array[AudioStream] = CIRCLE_8_TRACKS
	if round_number <= CIRCLE_1_MAX_ROUND:
		target_mode = MusicMode.CIRCLE_1
		tracks = CIRCLE_1_TRACKS
	elif round_number <= CIRCLE_2_MAX_ROUND:
		target_mode = MusicMode.CIRCLE_2
		tracks = CIRCLE_2_TRACKS
	elif round_number <= CIRCLE_3_MAX_ROUND:
		target_mode = MusicMode.CIRCLE_3
		tracks = CIRCLE_3_TRACKS
	elif round_number <= CIRCLE_4_MAX_ROUND:
		target_mode = MusicMode.CIRCLE_4
		tracks = CIRCLE_4_TRACKS
	elif round_number <= CIRCLE_5_MAX_ROUND:
		target_mode = MusicMode.CIRCLE_5
		tracks = CIRCLE_5_TRACKS
	elif round_number <= CIRCLE_6_MAX_ROUND:
		target_mode = MusicMode.CIRCLE_6
		tracks = CIRCLE_6_TRACKS
	elif round_number <= CIRCLE_7_MAX_ROUND:
		target_mode = MusicMode.CIRCLE_7
		tracks = CIRCLE_7_TRACKS
	_music_mode = target_mode
	if _music.playing and _music.stream in tracks:
		return
	_play_next_circle_track(tracks)


## Inicia la música del jefe del primer círculo (Limbo).
func play_boss_limbo_music() -> void:
	_play_boss_track(MUSIC_BOSS_LIMBO)


## Inicia la música del jefe del segundo círculo (Lujuria).
func play_boss_lujuria_music() -> void:
	_play_boss_track(MUSIC_BOSS_LUJURIA)


## Inicia la música del jefe del tercer círculo (Gula).
func play_boss_gula_music() -> void:
	_play_boss_track(MUSIC_BOSS_GULA)


## Inicia la música del jefe del cuarto círculo (Avaricia y Prodigalidad).
func play_boss_avaricia_music() -> void:
	_play_boss_track(MUSIC_BOSS_AVARICIA)


## Inicia la música del jefe del quinto círculo (Ira y Pereza).
func play_boss_ira_music() -> void:
	_play_boss_track(MUSIC_BOSS_IRA)


## Inicia la música del jefe del sexto círculo (Herejía).
func play_boss_herejia_music() -> void:
	_play_boss_track(MUSIC_BOSS_HEREJIA)


## Inicia la música del jefe del séptimo círculo (Violencia).
func play_boss_violencia_music() -> void:
	_play_boss_track(MUSIC_BOSS_VIOLENCIA)


## Inicia la música del jefe del octavo círculo (Fraude).
func play_boss_fraude_music() -> void:
	_play_boss_track(MUSIC_BOSS_FRAUDE)


func _play_boss_track(track: AudioStream) -> void:
	_active_boss_track = track
	_music_mode = MusicMode.BOSS
	play_music(_active_boss_track)


## Baja poco a poco el volumen de la música actual hasta detenerla.
func fade_out_music(duration: float = 1.8) -> void:
	if OS.is_debug_build():
		DebugLogger.write(
			"AUDIO", "fade_out_music(duration=%.2f, playing=%s)" % [duration, str(_music.playing)]
		)
	_kill_music_fade()
	if not _music.playing:
		_set_music_fade_factor(1.0)
		return
	if duration <= 0.0:
		stop_music()
		return
	_fade_tween = create_tween()
	_fade_tween.tween_method(_set_music_fade_factor, _music_fade_factor, 0.0, duration)
	_fade_tween.tween_callback(stop_music)


## Reproduce un efecto desde el pool: el siguiente SFX no corta al anterior.
func play_sfx(stream: AudioStream, volume_db: float = 0.0) -> void:
	if stream == null:
		push_error("AudioManager.play_sfx: stream nulo")
		return
	var player: AudioStreamPlayer = _acquire_sfx_player()
	player.stream = stream
	player.volume_db = volume_db
	if AudioServer.get_driver_name() != "Dummy":
		player.play()


## Devuelve un reproductor libre; si todos suenan, reutiliza el más antiguo (rotación).
func _acquire_sfx_player() -> AudioStreamPlayer:
	var size: int = _sfx_pool.size()
	for offset in size:
		var index: int = (_sfx_cursor + offset) % size
		if not _sfx_pool[index].playing:
			_sfx_cursor = (index + 1) % size
			return _sfx_pool[index]
	var oldest: AudioStreamPlayer = _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % size
	return oldest


## Lucifer avisa de un ataque fuerte de jefe: «¡Esquiva esto!» (GDD §7.3). Si ya está hablando,
## no lo corta.
func play_lucifer_warning() -> void:
	if _voice != null and _voice.playing:
		return
	play_voice(VOICE_LUCIFER_DODGE)


## Reproduce una línea en el bus Voice y atenúa la música mientras suena
## (GDD §14: "Baja la música 30% durante 3 s al hablar").
func play_voice(stream: AudioStream) -> void:
	if stream == null:
		push_error("AudioManager.play_voice: stream nulo")
		return
	_voice.stream = stream
	if AudioServer.get_driver_name() != "Dummy":
		_voice.play()
	duck_music()
	voice_started.emit(stream)
	if _subtitle_overlay != null:
		_subtitle_overlay.show_for_stream(stream)


## Corta la línea de voz en curso, su subtítulo y la atenuación de la música.
## Los menús no reproducen diálogo: PlayMenu y PauseMenu la llaman al salir de la partida.
func stop_voice() -> void:
	if _voice != null:
		_voice.stop()
		_voice.stream = null
	_kill_duck()
	_set_duck_factor(1.0)
	if _subtitle_overlay != null:
		_subtitle_overlay.hide_subtitle()


func _on_voice_finished() -> void:
	voice_finished.emit()
	if _subtitle_overlay != null:
		_subtitle_overlay.hide_subtitle()


func is_voice_playing() -> bool:
	return _voice != null and _voice.playing


## Atenua la música un `amount` (0..1) durante `seconds` segundos y luego la restaura.
## No se acumulan ducks: otro que llegue mientras dura el anterior solo reinicia el reloj.
func duck_music(amount := DEFAULT_DUCK_AMOUNT, seconds := DEFAULT_DUCK_SECONDS) -> void:
	if seconds <= 0.0:
		return
	var target: float = 1.0 - clampf(amount, 0.0, 1.0)
	_kill_duck()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck_factor, _duck_factor, target, DUCK_FADE_SECONDS)
	_duck_tween.tween_interval(seconds)
	_duck_tween.tween_method(_set_duck_factor, target, 1.0, DUCK_FADE_SECONDS)


## Cambia el volumen de un bus (0..1 lineal). #91 solo llamará a esto.
func set_bus_volume(bus_name: String, linear: float) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		push_warning("AudioManager.set_bus_volume: bus inexistente '%s'" % bus_name)
		return
	_bus_linear[bus_name] = clampf(linear, 0.0, 1.0)
	_apply_bus_volume(bus_name)
	bus_volume_changed.emit(bus_name, float(_bus_linear[bus_name]))


## Volumen elegido por el usuario en un bus (0..1 lineal), sin el ducking de la voz.
func get_bus_volume(bus_name: String) -> float:
	return float(_bus_linear.get(bus_name, 1.0))


## Atenúa sutilmente la música mientras el juego está en pausa sin alterar el volumen guardado.
func set_pause_attenuation(is_paused: bool) -> void:
	_pause_factor = PAUSE_MUSIC_FACTOR if is_paused else 1.0
	_apply_bus_volume(BUS_MUSIC)


func _apply_bus_volume(bus_name: String) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	var linear: float = float(_bus_linear.get(bus_name, 1.0))
	if bus_name == BUS_MUSIC:
		linear *= _duck_factor * _music_fade_factor * _pause_factor
	AudioServer.set_bus_volume_db(index, SILENCE_DB if linear <= 0.0 else linear_to_db(linear))


func _set_duck_factor(value: float) -> void:
	_duck_factor = clampf(value, 0.0, 1.0)
	_apply_bus_volume(BUS_MUSIC)


func _kill_duck() -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = null


func _set_music_fade_factor(value: float) -> void:
	_music_fade_factor = clampf(value, 0.0, 1.0)
	_apply_bus_volume(BUS_MUSIC)


func _kill_music_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func _on_music_finished() -> void:
	match _music_mode:
		MusicMode.MENU:
			play_music(MUSIC_MENU)
		MusicMode.CIRCLE_1:
			_play_next_circle_track(CIRCLE_1_TRACKS)
		MusicMode.CIRCLE_2:
			_play_next_circle_track(CIRCLE_2_TRACKS)
		MusicMode.CIRCLE_3:
			_play_next_circle_track(CIRCLE_3_TRACKS)
		MusicMode.CIRCLE_4:
			_play_next_circle_track(CIRCLE_4_TRACKS)
		MusicMode.CIRCLE_5:
			_play_next_circle_track(CIRCLE_5_TRACKS)
		MusicMode.CIRCLE_6:
			_play_next_circle_track(CIRCLE_6_TRACKS)
		MusicMode.CIRCLE_7:
			_play_next_circle_track(CIRCLE_7_TRACKS)
		MusicMode.CIRCLE_8:
			_play_next_circle_track(CIRCLE_8_TRACKS)
		MusicMode.BOSS:
			play_music(_active_boss_track)


func _play_next_circle_track(tracks: Array[AudioStream]) -> void:
	var count: int = tracks.size()
	if count == 0:
		return
	if count == 1:
		_last_circle_track = tracks[0]
		play_music(_last_circle_track)
		return
	var candidates: Array[AudioStream] = []
	for track: AudioStream in tracks:
		if track != _last_circle_track:
			candidates.append(track)
	if candidates.is_empty():
		candidates = tracks
	var chosen: AudioStream = candidates[randi_range(0, candidates.size() - 1)]
	_last_circle_track = chosen
	play_music(chosen)


## Crea el bus si aún no existe; los buses se hacen en runtime para no versionar
## un default_bus_layout.tres que chocaría con el importador del CI.
func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")


func _new_player(bus_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	add_child(player)
	return player
