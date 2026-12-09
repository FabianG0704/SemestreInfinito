class_name App
extends Node
## Raíz de la aplicación (escena principal). Posee el perfil persistente y
## cambia entre la pantalla de inicio y la partida. Sigue sin usar Autoload:
## la App le pasa el perfil a cada escena que lo necesita.

@export var title_scene: PackedScene
@export var game_scene: PackedScene
## Ruta del guardado. Las pruebas usan otra para no tocar el perfil real.
@export var profile_path: String = ProfileStore.DEFAULT_PATH
## Fase 7: escenas de historia, documentos y final. Desactívalo para probar
## el juego sin interrupciones.
@export var story_enabled: bool = true

var profile: ProfileStore
var current: Node


func _ready() -> void:
	# 2.ª ronda 8D: varios perfiles; se abre el último que usaste.
	var slot := ProfileStore.read_active_slot(profile_path)
	profile = ProfileStore.new(ProfileStore.slot_path(profile_path, slot))
	profile.load_profile()
	show_title()


func show_title() -> void:
	_clear()
	get_tree().paused = false
	var title: TitleScreen = title_scene.instantiate()
	title.profile = profile
	title.profile_base = profile_path
	title.profile_changed.connect(func(p: ProfileStore) -> void: profile = p)
	var game_preview: Game = game_scene.instantiate()
	title.item_pool = game_preview.item_pool
	game_preview.free()
	title.start_requested.connect(start_game)
	title.quit_requested.connect(func() -> void: get_tree().quit())
	current = title
	add_child(title)


func start_game() -> void:
	_clear()
	var game: Game = game_scene.instantiate()
	game.profile = profile
	game.story_enabled = story_enabled
	game.exit_to_title.connect(show_title.call_deferred)
	current = game
	add_child(game)


func _clear() -> void:
	if current and is_instance_valid(current):
		remove_child(current)
		current.queue_free()
	current = null
