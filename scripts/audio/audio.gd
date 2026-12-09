class_name Audio
extends Node
## Fase 8E: música y efectos (originales, tools/make_audio.py).
##
## Sin Autoload: el primer script que pide un sonido crea un nodo «Audio» bajo
## la raíz del árbol, que sobrevive a los cambios de escena. Desde cualquier
## parte del juego:
##   Audio.sfx(self, "disparo")      efecto de sonido
##   Audio.music(self, "jefe")       cambia de pista con un fundido ("" = silencio)
## Buses: «Music» y «SFX» (default_bus_layout.tres).
## Tecla M: sonido completo → sin música → silencio (se recuerda en user://audio.cfg).

const MUSIC := {
	"menu": preload("res://assets/audio/music/menu.ogg"),
	"explorar": preload("res://assets/audio/music/explorar.ogg"),
	"jefe": preload("res://assets/audio/music/jefe.ogg"),
	"final": preload("res://assets/audio/music/final.ogg"),
	"reflejo": preload("res://assets/audio/music/reflejo.ogg"),
	"finales": preload("res://assets/audio/music/finales.ogg"),
}
const SFX_DIR := "res://assets/audio/sfx/"
const SFX_NAMES: Array[String] = ["disparo", "golpe", "dano", "enemigo_muere", "recoger", "moneda", "curar", "puerta",
	"sala_limpia", "menu_mover", "menu_aceptar", "menu_volver", "letra", "jefe_fase", "sello", "altavoz", "vs",
	"aprobado", "reprobado", "aviso"]
## Volumen de cada efecto (dB): los que se repiten mucho, más bajos.
const SFX_DB := {"disparo": -9.0, "letra": -14.0, "golpe": -6.0, "menu_mover": -6.0, "moneda": -4.0}
const POOL_SIZE := 10
const FADE_TIME := 0.8
const SETTINGS_PATH := "user://audio.cfg"
const MODES: Array[String] = ["Sonido: todo", "Sonido: sin música", "Sonido: silencio"]

## Pista que suena ahora ("" = ninguna) y último efecto (para pruebas).
var current_music: String = ""
var last_sfx: String = ""
var sfx_count: int = 0
## 0 todo, 1 sin música, 2 silencio.
var mode: int = 0

var _players: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _sfx_cache: Dictionary = {}
var _next: int = 0
static var _instance: Audio = null


# --- Acceso estático ----------------------------------------------------------------

static func get_or_create(from: Node) -> Audio:
	if from == null or not from.is_inside_tree():
		return null
	if is_instance_valid(_instance) and not _instance.is_queued_for_deletion():
		return _instance
	var root := from.get_tree().root
	_instance = Audio.new()
	_instance.name = "Audio"
	_instance._setup()
	root.add_child.call_deferred(_instance)
	return _instance


static func sfx(from: Node, sound: String, pitch_jitter: float = 0.0) -> void:
	var node := get_or_create(from)
	if node:
		node.play_sfx(sound, pitch_jitter)


static func music(from: Node, track: String) -> void:
	var node := get_or_create(from)
	if node:
		node.play_music(track)


# --- Nodo ------------------------------------------------------------------------------

func _setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = _new_player("Music")
	_music_b = _new_player("Music")
	for i in POOL_SIZE:
		_players.append(_new_player("SFX"))
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		mode = clampi(int(cfg.get_value("audio", "mode", 0)), 0, 2)
	_apply_mode()


func _new_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else "Master"
	add_child(p)
	return p


func play_sfx(sound: String, pitch_jitter: float = 0.0) -> void:
	last_sfx = sound
	sfx_count += 1
	if not is_inside_tree() or mode == 2:
		return
	if not _sfx_cache.has(sound):
		var path := SFX_DIR + sound + ".wav"
		_sfx_cache[sound] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = _sfx_cache[sound]
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = SFX_DB.get(sound, 0.0)
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func play_music(track: String) -> void:
	if track == current_music:
		return
	current_music = track
	if not is_inside_tree():
		ready.connect(func() -> void: _start_music(track), CONNECT_ONE_SHOT)
		return
	_start_music(track)


func _start_music(track: String) -> void:
	if track != current_music:
		return
	# fundido: la pista vieja baja en _music_a, la nueva sube en _music_b
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	if old.playing:
		var tween := create_tween()
		tween.tween_property(old, "volume_db", -40.0, FADE_TIME)
		tween.tween_callback(old.stop)
	if track == "" or not MUSIC.has(track):
		return
	var stream: AudioStream = MUSIC[track]
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_music_a.stream = stream
	_music_a.volume_db = -40.0
	_music_a.play()
	create_tween().tween_property(_music_a, "volume_db", -6.0, FADE_TIME)


func cycle_mode() -> void:
	mode = (mode + 1) % 3
	_apply_mode()
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "mode", mode)
	cfg.save(SETTINGS_PATH)


func _apply_mode() -> void:
	var music_bus := AudioServer.get_bus_index("Music")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if music_bus >= 0:
		AudioServer.set_bus_mute(music_bus, mode >= 1)
	if sfx_bus >= 0:
		AudioServer.set_bus_mute(sfx_bus, mode >= 2)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_M:
		cycle_mode()
