class_name Game
extends Node2D
## Raíz de partida: posee el estado del intento y conecta las piezas con señales.
## No usa Autoload: cada componente recibe sus referencias desde aquí.
##
## Fase 2: genera un bloque procedural con semilla, crea solo la sala actual,
## recuerda qué salas se limpiaron y gestiona las transiciones entre puertas.
## Fase 3: elige los enemigos de cada sala según su distancia al inicio y
## entrega una recompensa al limpiarla. Todo sale de la semilla: misma semilla,
## mismos enemigos y mismas recompensas.
## Fase 4: el bloque pertenece a una materia (SubjectData). El Aula de parciales
## tiene al jefe de esa materia; al vencerlo se aprueba la materia y aparece su
## objeto de recompensa.
## Fase 5: objetos y sinergias reales, Biblioteca y Cafetería, menú de pausa,
## presentación "Protagonista VS Jefe" y un perfil persistente (ProfileStore)
## que sobrevive a la derrota: historial, créditos académicos y desbloqueos.
## Fase 6: un semestre tiene varias materias (bloques) en orden aleatorio. El
## morral, la estabilidad y los créditos pasan de un bloque al siguiente, y la
## dificultad sube según la posición del bloque (no según la materia).
## Fase 6C: al aprobar todas las materias llega la Evaluación definitiva
## (El Mariscal), y El de Rojo aparece de vez en cuando.

enum State { PLAYING, DEFEAT, VICTORY, CANCELLED }

## El jugador pidió volver a la pantalla de inicio (desde la pausa o el final).
signal exit_to_title

const BOSS_REWARD_POSITION := Vector2(320, 232)
const EL_DE_ROJO := preload("res://scenes/npc/el_de_rojo.tscn")
const STORY_NOTE := preload("res://scenes/story/story_note.tscn")
## Dónde deja el jefe su documento clave (a la izquierda de la recompensa).
const KEY_NOTE_POSITION := Vector2(250, 232)
const CANCEL_WINDOW := preload("res://scenes/secrets/cancel_window.tscn")
const CLERK_NAME := "Funcionario sin rostro"
const CLERK_PORTRAIT := preload("res://assets/sprites/portraits/funcionario.png")
## Fase 8C: minijefe Quiz y su punto de guardado.
const QUIZ := preload("res://scenes/enemies/quiz.tscn")
const SAVE_POINT := preload("res://scenes/items/save_point.tscn")
## Enemigos normales que acompañan al Quiz (los demás de la sala no aparecen).
const QUIZ_ESCORTS := 2
## Clave de la sala secreta en `offers` y `notes` (no es una celda del mapa).
const SECRET_KEY := Vector2i(9999, 9999)
const FINAL_MESSAGE := "La salida sigue cerrada... El horario muestra una asignatura nueva: EVALUACIÓN DEFINITIVA — Docente desconocido"
## Correcciones 8D: final verdadero (GDD 2, ampliación). Aparece tu reflejo
## después de El Mariscal si ya ganaste el semestre varias veces y leíste
## todos los documentos de las salas secretas. Cambia estos números para
## que sea más fácil o más difícil de desbloquear.
const TRUE_ENDING_VICTORIES := 2
const TRUE_ENDING_SECRETS := 3
const REFLECTION_SCENE := preload("res://scenes/bosses/reflejo/el_reflejo.tscn")
const REFLECTION_NAME := "Tu reflejo"
const REFLECTION_QUOTE := "«Yo nunca descanso. Yo siempre apruebo. Tú solo me estorbas»."
const REFLECTION_PHASE := "Si no apruebas, no vales nada. ¿Verdad que eso es lo que piensas?"
const REFLECTION_DEFEAT := "Entonces... ¿quién soy si no apruebo?"
const EPILOGUE := "Despiertas en tu habitación. Todo aprobado. Cierras el portátil y llega una notificación: «Bienvenido al nuevo semestre. Su matrícula ha sido generada exitosamente»."
const FADE_TIME := 0.12

## Materia del bloque actual (nombre, jefe, arena, recompensa). Si `subjects`
## está vacío, el semestre tiene solo esta materia.
@export var subject: SubjectData
## Materias del semestre. Su orden se mezcla al matricular (GDD 4).
@export var subjects: Array[SubjectData] = []
## Jefe final (GDD 7). Llega tras aprobar todas las materias de un semestre
## de varias materias. Vacío = el semestre termina al aprobar la última.
@export var final_exam: SubjectData
## Prueba: empezar directamente en la Evaluación definitiva.
@export var debug_start_final: bool = false
## Probabilidad de que El de Rojo aparezca en un bloque (GDD 8: poco frecuente).
@export_range(0.0, 1.0) var rojo_chance: float = 0.15
## Fase 7: historia (prólogo, documentos, escenas y final). La App la activa
## al jugar desde el menú (F5). Al abrir game.tscn sola (F6) y en las pruebas
## antiguas queda apagada para no interrumpir con escenas.
@export var story_enabled: bool = false
## Fase 8C: probabilidad de que una materia tenga un Quiz (minijefe) en una de
## sus salas. Al vencerlo deja un punto de guardado.
@export_range(0.0, 1.0) var quiz_chance: float = 0.45
## Fase 7B: plantilla de las salas secretas.
@export var secret_template: RoomTemplate
@export_group("Dificultad por bloque")
## Vida extra de los enemigos por cada bloque superado (0.25 = +25 %).
@export var enemy_health_per_block: float = 0.25
## Vida extra del jefe por cada bloque superado.
@export var boss_health_per_block: float = 0.15
## Fase 7B: desde este bloque (contando desde 1) los golpes quitan +1 de
## estabilidad, también en la Evaluación definitiva. Compensa las recompensas de vida.
@export var damage_bonus_from_block: int = 4
@export var late_damage_bonus: int = 1
@export_group("")
@export var room_scene: PackedScene
@export var player_scene: PackedScene
## Plantillas disponibles (inicio, combate y jefe). Se eligen según el tipo de sala.
@export var room_templates: Array[RoomTemplate] = []
## Enemigos que pueden aparecer y desde qué distancia.
@export var enemy_pool: Array[EnemyEntry] = []
## Objetos que pueden aparecer en Biblioteca y Cafetería (si están desbloqueados).
@export var item_pool: Array[ItemData] = []
@export_group("Recompensas")
## Probabilidad de que la recompensa de una sala sea café (si no, créditos).
@export_range(0.0, 1.0) var coffee_chance: float = 0.35
@export var min_credits: int = 1
@export var max_credits: int = 3
## Fase 7B: probabilidad de que una sala dé un Bono de estabilidad (+1 máx.),
## desde el bloque 2.
@export_range(0.0, 1.0) var stability_bonus_chance: float = 0.08
## Precio del café en la Cafetería.
@export var shop_coffee_price: int = 3
@export_group("Generación")
## 0 = semilla aleatoria en cada intento. Otro valor = siempre el mismo mapa.
@export var fixed_seed: int = 0
@export var min_rooms: int = 5
@export var max_rooms: int = 8
## Salas especiales por bloque (se alternan Biblioteca y Cafetería).
@export var special_rooms: int = 2

@onready var room_holder: Node2D = $World/RoomHolder
@onready var player_holder: Node2D = $World/PlayerHolder
@onready var projectiles: Node2D = $World/Projectiles
@onready var camera: CameraShake = $Camera
@onready var hud: Hud = $HUD
@onready var end_screen: EndScreen = $EndScreen
@onready var fade_rect: ColorRect = $Transition/Fade
@onready var vs_screen: VsScreen = $VsScreen
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var story_overlay: StoryOverlay = $StoryOverlay
## Fase 8A: caja de diálogo (jefes, Porti_lla, ventanilla y cambio de objetos).
var dialog: DialogBox
## Fase 8D: avisos que no pausan (Altavoz y jefes al cambiar de fase).
var announcer: AnnouncementBox
const ALTAVOZ_PORTRAIT := preload("res://assets/sprites/portraits/altavoz.png")

var state: State = State.PLAYING
var attempt: int = 0
var seed_value: int = 0
var layout: FloorLayout
var room: Room
var player: Player
var current_cell: Vector2i = Vector2i.ZERO
## Estado ligero de las salas: se conserva aunque la escena de la sala se destruya.
var visited_cells: Dictionary = {}
var cleared_cells: Dictionary = {}
## Recompensa de cada sala limpia: {"kind", "amount", "taken"}.
var rewards: Dictionary = {}
var is_transitioning: bool = false
var subject_approved: bool = false
## Productos de Biblioteca y Cafetería por sala: cell -> Array de
## {"kind", "amount", "item", "price", "pos", "taken"}.
var offers: Dictionary = {}
## Perfil persistente. Lo asigna la App; si game.tscn se ejecuta sola, se usa
## uno en memoria (no se guarda en disco).
var profile: ProfileStore
## Resultado del último intento registrado en el perfil (para pruebas y pantalla final).
var last_record: Dictionary = {}
## Orden de las materias de este semestre y bloque actual (0 = primero).
var semester_order: Array[SubjectData] = []
## Materia del editor; se usa sola si `subjects` está vacío (no cambia entre partidas).
var _home_subject: SubjectData = null
var block_index: int = 0
## Semilla del bloque actual (derivada de seed_value; el bloque 1 usa seed_value).
var block_seed: int = 0
## Estado de cada materia: nombre -> "APROBADA" / "REPROBADA" / "PENDIENTE".
var subject_results: Dictionary = {}
## Salas limpiadas y salas de combate de los bloques ya terminados.
var _rooms_before: int = 0
var _combat_rooms_before: int = 0
var _templates_by_type: Dictionary = {}
## true durante la Evaluación definitiva.
var in_final: bool = false
## El de Rojo: sala donde aparece en este bloque (si aparece) y si ya habló.
var has_rojo: bool = false
var rojo_cell: Vector2i = Vector2i.ZERO
var rojo_talked: bool = false
var rojo: ElDeRojo
## Ya se contó este semestre para el logro de El de Rojo.
var rojo_counted: bool = false
## Fase 7: documentos de este bloque: celda -> {id, key, taken}.
var notes: Dictionary = {}
## Documentos ya ofrecidos en este intento (no se repiten entre bloques).
var notes_offered: Array[String] = []
## Documentos leídos en este intento (para pruebas y la pantalla final).
var notes_read: Array[String] = []
## Fase 7B: sala secreta del bloque (detrás de una pared agrietada).
var has_secret: bool = false
var secret_cell: Vector2i = Vector2i.ZERO
var secret_dir: Vector2i = Vector2i.UP
var secret_opened: bool = false
var in_secret: bool = false
var secret_doc: String = ""
var secret_doc_taken: bool = false
## Fase 8C: Quiz de este bloque.
var has_quiz: bool = false
var quiz_cell: Vector2i = Vector2i.ZERO
var quiz_defeated: bool = false
var save_point_taken: bool = false
var save_point_pos: Vector2 = Vector2.ZERO
var quiz: EnemyQuiz
## true si esta partida empezó desde un punto de guardado.
var continued: bool = false
## Correcciones 8D: tiempo jugado en este intento (sale en la hoja final).
var run_seconds: float = 0.0
## Correcciones 8D: final verdadero. El reflejo ya apareció / ya fue vencido.
var reflection_spawned: bool = false
var reflection_defeated: bool = false
var reflection: ElReflejo


func _ready() -> void:
	for template in room_templates:
		if not _templates_by_type.has(template.room_type):
			_templates_by_type[template.room_type] = []
		_templates_by_type[template.room_type].append(template)
	if profile == null:
		profile = ProfileStore.new()
	dialog = DialogBox.new()
	add_child(dialog)
	announcer = AnnouncementBox.new()
	add_child(announcer)
	attempt = profile.get_attempts()
	end_screen.restart_requested.connect(start_run)
	end_screen.continue_requested.connect(continue_from_checkpoint)
	end_screen.title_requested.connect(_on_title_requested)
	pause_menu.resume_requested.connect(_close_pause)
	pause_menu.title_requested.connect(_on_pause_quit)
	start_run()


## Fase 8C: vuelve a empezar desde el último punto de guardado: misma semilla,
## al inicio de la materia donde se guardó, con el morral, las estadísticas,
## los créditos y la estabilidad de ese momento.
func continue_from_checkpoint() -> void:
	var checkpoint := profile.get_checkpoint()
	if checkpoint.is_empty():
		start_run()
		return
	start_run(checkpoint)


## Matricular semestre: limpia el intento anterior y genera un bloque nuevo.
## Con `checkpoint` (Fase 8C), sigue desde un punto de guardado.
func start_run(checkpoint: Dictionary = {}) -> void:
	get_tree().paused = false
	for holder in [room_holder, player_holder, projectiles]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	room = null
	player = null

	attempt += 1
	state = State.PLAYING
	run_seconds = 0.0
	reflection_spawned = false
	reflection_defeated = false
	is_transitioning = false
	fade_rect.color.a = 0.0
	visited_cells.clear()
	cleared_cells.clear()
	rewards.clear()
	offers.clear()
	last_record = {}
	subject_approved = false
	in_final = false
	rojo_counted = false
	notes.clear()
	notes_offered.clear()
	notes_read.clear()
	in_secret = false
	has_secret = false
	hud.hide_boss_bar()
	vs_screen.hide()
	pause_menu.hide()

	continued = not checkpoint.is_empty()
	if not continued:
		profile.clear_checkpoint()  # un semestre nuevo empieza sin puntos de guardado
	seed_value = fixed_seed if fixed_seed != 0 else randi_range(1, 999999)
	if continued:
		seed_value = int(checkpoint.get("seed", seed_value))
	_build_semester()

	player = player_scene.instantiate()
	player.projectile_container = projectiles
	player.set_look(profile.get_look())
	player_holder.add_child(player)
	player.item_collected.connect(_on_item_collected)
	player.synergy_activated.connect(_on_synergy_activated)
	player.health.health_changed.connect(hud.set_stability)
	player.health.damaged.connect(_on_player_damaged)
	player.health.died.connect(_on_player_died)
	player.credits_changed.connect(hud.set_credits)
	player.item_dropped.connect(_on_item_dropped)
	player.swap_requested.connect(_on_swap_requested)
	player.bag_changed.connect(hud.set_bag)
	hud.set_bag(player.items, player.max_items)

	hud.set_stability(player.health.current_health, player.health.max_health)
	hud.set_credits(0)
	if continued:
		player.restore(checkpoint.get("player", {}))
		var results: Dictionary = checkpoint.get("results", {})
		for key in results:
			subject_results[key] = results[key]
		_rooms_before = int(checkpoint.get("rooms_before", 0))
		_combat_rooms_before = int(checkpoint.get("combat_before", 0))
		var block := clampi(int(checkpoint.get("block", 0)), 0, semester_order.size() - 1)
		_start_block(block)
		hud.show_message("Continúas desde el punto de guardado: %s" % subject.display_name, 4.0)
	elif debug_start_final and final_exam:
		_start_final_block()
	else:
		_start_block(0)
	if story_enabled and not continued:
		_play_prologue.call_deferred()
	Audio.music(self, "explorar")  # Fase 8E


## Mezcla las materias del semestre con la semilla (misma semilla, mismo orden).
func _build_semester() -> void:
	semester_order.clear()
	subject_results.clear()
	_rooms_before = 0
	_combat_rooms_before = 0
	var pool: Array[SubjectData] = []
	if _home_subject == null:
		_home_subject = subject
	if subjects.is_empty():
		pool.append(_home_subject)
	else:
		pool.assign(subjects)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "semestre"])
	for i in range(pool.size() - 1, 0, -1):  # Fisher-Yates
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	semester_order = pool
	for s in semester_order:
		subject_results[s.display_name] = "PENDIENTE"
	if has_final():
		subject_results[final_exam.display_name] = "PENDIENTE"


## La Evaluación definitiva solo existe en semestres de varias materias
## (con una sola materia, el modo de prueba, se termina al aprobarla).
func has_final() -> bool:
	return final_exam != null and semester_order.size() > 1


## Empieza el bloque `index` del semestre: nueva materia y nuevo mapa.
## El jugador (morral, estabilidad, créditos) se conserva.
func _start_block(index: int) -> void:
	block_index = index
	subject = semester_order[index]
	block_seed = seed_value if index == 0 else hash([seed_value, "bloque", index]) % 999999 + 1
	visited_cells.clear()
	cleared_cells.clear()
	rewards.clear()
	offers.clear()
	subject_approved = false
	notes.clear()
	hud.hide_boss_bar()
	_roll_rojo(index)
	var generator := FloorGenerator.new()
	generator.min_rooms = min_rooms
	generator.max_rooms = max_rooms
	generator.combat_variants = _combat_templates().size()
	generator.special_rooms = special_rooms
	layout = generator.generate(block_seed)
	_place_rojo()
	_roll_note(index)
	_roll_secret(index)
	_roll_quiz(index)
	player.damage_taken_bonus = late_damage_bonus if index + 1 >= damage_bonus_from_block else 0
	print("Bloque %d/%d: %s (semilla %d, %d salas, intentos: %d):\n%s" % [index + 1, semester_order.size(),
			subject.display_name, block_seed, layout.room_count(), layout.attempts, layout.to_ascii()])
	hud.set_run_info(attempt, "%s (%d/%d)" % [subject.display_name, index + 1, semester_order.size()],
			seed_value, player.get_display_name())
	_load_room(layout.start_cell, Vector2i.ZERO)
	if semester_order.size() > 1:
		var text := "Bloque %d de %d: %s. Encuentra el Aula de parciales" % [index + 1, semester_order.size(), subject.display_name]
		if story_enabled and index > 0:
			# Fase 8D: el Altavoz habla en su caja roja que tiembla.
			announcer.announce("Altavoz", announcement(index), ALTAVOZ_PORTRAIT, "altavoz", 5.5)
		if index + 1 == damage_bonus_from_block and late_damage_bonus > 0:
			text += "\nDesde ahora, cada golpe te quita +%d de estabilidad" % late_damage_bonus
		hud.show_message(text, 5.0 if story_enabled and index > 0 else 4.0)
	else:
		hud.show_message("Explora el bloque y encuentra el Aula de parciales", 4.0)


func is_last_block() -> bool:
	return block_index >= semester_order.size() - 1


## Evaluación definitiva: un pasillo y el auditorio de El Mariscal.
func _start_final_block() -> void:
	in_final = true
	block_index = semester_order.size()
	subject = final_exam
	block_seed = hash([seed_value, "definitiva"]) % 999999 + 1
	visited_cells.clear()
	cleared_cells.clear()
	rewards.clear()
	offers.clear()
	subject_approved = false
	has_rojo = false
	has_secret = false
	has_quiz = false
	in_secret = false
	notes.clear()
	if story_enabled and not profile.has_document(StoryCatalog.FINAL_DOCUMENT):
		notes[layout_start_cell_final()] = {"id": StoryCatalog.FINAL_DOCUMENT, "key": false, "taken": false}
	hud.hide_boss_bar()
	layout = FloorLayout.new()
	layout.seed_value = block_seed
	var start := RoomData.new(Vector2i.ZERO)
	start.type = RoomData.Type.START
	start.connections.append(Vector2i.RIGHT)
	var auditorium := RoomData.new(Vector2i.RIGHT)
	auditorium.type = RoomData.Type.BOSS
	auditorium.connections.append(Vector2i.LEFT)
	auditorium.distance = 1
	layout.rooms[start.cell] = start
	layout.rooms[auditorium.cell] = auditorium
	layout.start_cell = start.cell
	layout.boss_cell = auditorium.cell
	player.damage_taken_bonus = late_damage_bonus
	hud.set_run_info(attempt, final_exam.display_name, seed_value, player.get_display_name())
	_load_room(layout.start_cell, Vector2i.ZERO)
	hud.show_message(FINAL_MESSAGE, 6.0)


## Plantillas de combate de este bloque: las comunes + las de la materia.
func _combat_templates() -> Array:
	var options: Array = _templates_by_type.get(RoomData.Type.COMBAT, []).duplicate()
	if subject:
		options.append_array(subject.extra_templates)
	return options


## Crea la sala de `cell`. entry_dir = lado por el que entra el jugador (ZERO = centro).
func _load_room(cell: Vector2i, entry_dir: Vector2i) -> void:
	if room and entry_dir != Vector2i.ZERO:
		Audio.sfx(self, "puerta")
	if room:
		room_holder.remove_child(room)
		room.queue_free()
	for shot in projectiles.get_children():
		shot.queue_free()

	in_secret = false
	var data := layout.get_room(cell)
	room = room_scene.instantiate()
	room_holder.add_child(room)
	room.build(data, get_template_for(data))
	match data.type:
		RoomData.Type.LIBRARY:
			room.set_tint(Color(0.85, 0.9, 1.12))
		RoomData.Type.SHOP:
			room.set_tint(Color(1.12, 0.98, 0.82))
		_:
			room.set_tint(subject.tint)
			room.set_theme(subject.resource_path.get_file().get_basename())
	room.set_board_text(board_text(data.type))
	for dir in data.connections:
		if layout.get_room(cell + dir).type == RoomData.Type.BOSS:
			room.get_door(dir).set_boss_style()

	room.enemy_count_changed.connect(hud.set_enemies)
	room.cleared.connect(_on_room_cleared)
	room.door_exited.connect(_on_room_door_exited)
	room.block_exit_reached.connect(_on_block_exit_reached)
	room.reward_collected.connect(_on_reward_collected)

	current_cell = cell
	visited_cells[cell] = true
	if entry_dir == Vector2i.ZERO:
		player.global_position = room.get_player_spawn_position()
	else:
		player.global_position = room.get_entry_position(entry_dir)
	player.reset_physics_interpolation()
	camera.global_position = room.get_camera_position()
	var was_cleared := cleared_cells.has(cell)
	player.recharge_shield()  # Excusa médica: un golpe absorbido por sala
	if data.is_special():
		room.start(player, true)
		_spawn_offers(cell)
		_spawn_offer_list(cell, true)
	elif data.type == RoomData.Type.BOSS and not was_cleared:
		room.start(player, false, [], room_rng(cell, "combate"), subject.boss_scene)
		_start_boss_fight(room.get_boss())
	else:
		room.start(player, was_cleared, pick_enemies(data, room.get_spawn_count()), room_rng(cell, "combate"))
		if has_quiz and cell == quiz_cell and not was_cleared and not quiz_defeated:
			_spawn_quiz()
		_scale_enemies(enemy_health_per_block)
		if is_instance_valid(quiz) and quiz.is_inside_tree():
			hud.set_boss_health(quiz.health.current_health, quiz.health.max_health)
	if has_secret and cell == secret_cell:
		if secret_opened:
			room.open_secret_passage(secret_dir)
		else:
			room.add_secret_wall(secret_dir)
		room.secret_opened.connect(_on_secret_opened)
	if has_rojo and cell == rojo_cell and room.is_cleared:
		_spawn_rojo()
	if room.is_cleared:
		_spawn_note(cell)
	if not data.is_special():
		_spawn_offer_list(cell, false)
	if was_cleared and rewards.has(cell) and not rewards[cell]["taken"]:
		_spawn_saved_reward(cell)
	if has_quiz and cell == quiz_cell and quiz_defeated and not save_point_taken:
		_spawn_save_point()
	hud.minimap.show_floor(layout, visited_cells, current_cell)
	if entry_dir != Vector2i.ZERO and not (data.type == RoomData.Type.BOSS and not was_cleared):
		hud.show_message(room.template.display_name, 1.5)


## Más vida para los enemigos en los bloques posteriores (GDD 4: la dificultad
## escala según la posición del bloque, no según la materia).
func _scale_enemies(per_block: float) -> void:
	if block_index == 0 or in_final:
		return  # El Mariscal ya tiene su propia vida de jefe final
	for enemy: Enemy in room.enemies.get_children():
		var hp := ceili(enemy.health.max_health * (1.0 + per_block * block_index))
		enemy.health.max_health = hp
		enemy.health.current_health = hp


func _start_boss_fight(boss: Boss) -> void:
	if boss == null:
		return
	_scale_enemies(boss_health_per_block)
	hud.show_message("", 0.0)
	# Presentación "Protagonista VS Jefe": dura lo mismo que la aparición del
	# jefe, y mientras tanto el jugador no se mueve ni dispara.
	vs_screen.show_vs(player, boss, subject.display_name, subject.boss_name, subject.boss_quote, boss.spawn_delay)
	Audio.music(self, "final" if in_final else "jefe")
	player.set_physics_process(false)
	var tween := create_tween()
	tween.tween_interval(boss.spawn_delay)
	tween.tween_callback(func() -> void:
		vs_screen.hide()
		if state == State.PLAYING and is_instance_valid(player) and not player.health.is_dead:
			player.set_physics_process(true))
	hud.show_boss_bar(subject.boss_name, boss.phase_thresholds)
	boss.health.health_changed.connect(hud.set_boss_health)
	boss.phase_changed.connect(_on_boss_phase_changed)


func _on_boss_phase_changed(new_phase: int) -> void:
	var index := new_phase - 2
	var text := "¡%s cambia de fase!" % subject.boss_name
	if index >= 0 and index < subject.phase_messages.size():
		text = subject.phase_messages[index]
	# Fase 8D: el jefe lo dice con su retrato (sin pausar el combate).
	announcer.announce(subject.boss_name, text, subject.get_boss_portrait(), "", 3.0)


func _spawn_saved_reward(cell: Vector2i) -> void:
	var reward: Dictionary = rewards[cell]
	if reward["kind"] == Pickup.Kind.ITEM:
		room.spawn_reward(Pickup.Kind.ITEM, 1, reward["item"], BOSS_REWARD_POSITION)
	else:
		room.spawn_reward(reward["kind"], reward["amount"])


# --- Biblioteca y Cafetería ----------------------------------------------------

## Crea (la primera vez) y coloca los productos de una sala especial.
func _spawn_offers(cell: Vector2i) -> void:
	if not offers.has(cell):
		offers[cell] = _roll_offers(layout.get_room(cell))
	hud.show_message(_special_room_hint(layout.get_room(cell)), 3.0)


## Coloca los productos de `cell` que siguen sin recoger (también los objetos
## que dejaste en el suelo al cambiar uno con el morral lleno).
func _spawn_offer_list(cell: Vector2i, _special: bool) -> void:
	if not offers.has(cell):
		return
	for offer: Dictionary in offers[cell]:
		if offer["taken"] or offer.get("spawned_in", 0) == room.get_instance_id():
			continue
		offer["spawned_in"] = room.get_instance_id()
		var pickup := room.spawn_offer(offer["kind"], offer["amount"], offer["item"], offer["price"], offer["pos"])
		pickup.collected.connect(_on_offer_collected.bind(offer))
		pickup.purchase_refused.connect(func(price: int) -> void:
			hud.show_message("Te faltan créditos: cuesta %d y tienes %d" % [price, player.credits], 2.0))


## Morral lleno: el objeto más antiguo queda en el suelo, gratis, en esta sala.
func _on_item_dropped(item: ItemData, at: Vector2) -> void:
	if room == null:
		return
	var key := SECRET_KEY if in_secret else current_cell
	if not offers.has(key):
		offers[key] = []
	var offer := _offer(Pickup.Kind.ITEM, 1, item, 0, room.to_local(at))
	offers[key].append(offer)
	_spawn_offer_list.call_deferred(key, false)


func _special_room_hint(data: RoomData) -> String:
	if data.type == RoomData.Type.LIBRARY:
		return "Biblioteca: toma un objeto gratis"
	return "Cafetería: tócalo para comprar (tienes %d créditos)" % player.credits


## Productos de la sala, decididos por la semilla. Nunca repite objetos que
## ya se ofrecieron en este intento ni objetos que ya están en el morral.
func _roll_offers(data: RoomData) -> Array:
	var rng := room_rng(data.cell, "ofertas")
	var result: Array = []
	if data.type == RoomData.Type.LIBRARY:
		var item := _pick_item(rng)
		if item:
			result.append(_offer(Pickup.Kind.ITEM, 1, item, 0, Room.CENTER))
	elif data.type == RoomData.Type.SHOP:
		for x in [224.0, 416.0]:
			var item := _pick_item(rng)
			if item:
				result.append(_offer(Pickup.Kind.ITEM, 1, item, item.price, Vector2(x, 160.0)))
		result.append(_offer(Pickup.Kind.COFFEE, 2, null, shop_coffee_price, Room.CENTER))
	return result


func _offer(kind: Pickup.Kind, amount: int, item: ItemData, price: int, pos: Vector2) -> Dictionary:
	return {"kind": kind, "amount": amount, "item": item, "price": price, "pos": pos, "taken": false}


## Objeto al azar entre los desbloqueados que no se han ofrecido ni tomado.
func _pick_item(rng: RandomNumberGenerator) -> ItemData:
	var used: Array[StringName] = []
	for cell: Vector2i in offers:
		for offer: Dictionary in offers[cell]:
			if offer["item"]:
				used.append(offer["item"].id)
	for owned in player.items:
		used.append(owned.id)
	var candidates: Array[ItemData] = []
	for item in available_items():
		if not item.id in used:
			candidates.append(item)
	if candidates.is_empty():
		return null
	return candidates[rng.randi_range(0, candidates.size() - 1)]


## Objetos del pool que el perfil ya desbloqueó (los persistentes).
func available_items() -> Array[ItemData]:
	var pool: Array[ItemData] = []
	for item in item_pool:
		if item.in_pool:
			pool.append(item)
	return profile.unlocked_items(pool)


func _on_offer_collected(offer: Dictionary) -> void:
	offer["taken"] = true


func _on_item_collected(item: ItemData) -> void:
	var bag := "" if item.consumable else "  (morral %d/%d)" % [player.items.size(), player.max_items]
	hud.show_message("%s: %s%s" % [item.display_name, item.description, bag], 3.0)


func _on_synergy_activated(synergy: SynergyData) -> void:
	hud.show_message("¡Sinergia! %s" % synergy.description, 4.0)
	camera.shake(2.0, 0.15)


func get_template_for(data: RoomData) -> RoomTemplate:
	if data.type == RoomData.Type.BOSS and subject and subject.boss_template:
		return subject.boss_template
	var options: Array = _combat_templates() if data.type == RoomData.Type.COMBAT else _templates_by_type.get(data.type, [])
	if options.is_empty():
		push_error("No hay plantillas para el tipo de sala %d" % data.type)
		options = room_templates
	return options[data.variant % options.size()]


## Generador aleatorio propio de una sala, derivado de la semilla del bloque.
## Cada sala y cada uso ("enemigos", "recompensa", "combate") tiene el suyo:
## así el resultado no depende del orden en que el jugador recorra el mapa.
func room_rng(cell: Vector2i, purpose: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([block_seed, cell.x, cell.y, purpose])
	return rng


## Elige qué enemigo aparece en cada punto 'E' de la sala.
## Solo se usan enemigos cuya distancia mínima ya se alcanzó (dificultad por posición).
func pick_enemies(data: RoomData, count: int) -> Array[PackedScene]:
	var result: Array[PackedScene] = []
	if data.type == RoomData.Type.START:
		return result
	var candidates: Array[EnemyEntry] = []
	var total_weight := 0.0
	var pool: Array[EnemyEntry] = enemy_pool.duplicate()
	if subject:
		pool.append_array(subject.extra_enemies)
	# En bloques posteriores aparecen antes los enemigos difíciles.
	var effective_distance := data.distance + block_index * 2
	for entry in pool:
		if entry.min_distance <= effective_distance or data.type == RoomData.Type.BOSS:
			candidates.append(entry)
			total_weight += entry.weight
	if candidates.is_empty():
		return result
	var rng := room_rng(data.cell, "enemigos")
	for i in count:
		var roll := rng.randf() * total_weight
		for entry in candidates:
			roll -= entry.weight
			if roll <= 0.0:
				result.append(entry.scene)
				break
		if result.size() < i + 1:
			result.append(candidates.back().scene)
	return result


func roll_reward(cell: Vector2i) -> Dictionary:
	var rng := room_rng(cell, "recompensa")
	var roll := rng.randf()
	if roll < coffee_chance:
		return {"kind": Pickup.Kind.COFFEE, "amount": 1, "taken": false}
	if block_index >= 1 and not in_final and roll > 1.0 - stability_bonus_chance:
		return {"kind": Pickup.Kind.STABILITY_UP, "amount": 1, "taken": false}
	return {"kind": Pickup.Kind.CREDITS, "amount": rng.randi_range(min_credits, max_credits), "taken": false}


## Número de salas con enemigos del bloque (para el historial).
func count_combat_rooms() -> int:
	var total := 0
	for cell: Vector2i in layout.rooms:
		var data := layout.get_room(cell)
		if data.type != RoomData.Type.START and not data.is_special():
			total += 1
	return total


func _on_room_door_exited(dir: Vector2i) -> void:
	if state != State.PLAYING or is_transitioning:
		return
	is_transitioning = true
	if in_secret:  # volver de la sala secreta
		_transition_to.call_deferred(secret_cell, secret_dir)
	elif has_secret and current_cell == secret_cell and dir == secret_dir:
		_transition_to.call_deferred(secret_cell, Vector2i.ZERO, true)
	else:
		_transition_to.call_deferred(current_cell + dir, -dir)


func _transition_to(cell: Vector2i, entry_dir: Vector2i, to_secret: bool = false) -> void:
	player.set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, FADE_TIME)
	await tween.finished
	if to_secret:
		_load_secret_room()
	else:
		_load_room(cell, entry_dir)
	tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 0.0, FADE_TIME)
	await tween.finished
	# Si empezó la presentación VS, el jugador sigue quieto hasta que termine.
	if state == State.PLAYING and not player.health.is_dead and not vs_screen.visible:
		player.set_physics_process(true)
	is_transitioning = false


func _on_player_damaged(_amount: int) -> void:
	camera.shake(3.0, 0.2)


func _on_room_cleared() -> void:
	cleared_cells[current_cell] = true
	if room.data.type != RoomData.Type.BOSS:
		Audio.sfx(self, "sala_limpia")
	if room.data.type == RoomData.Type.BOSS:
		if in_final and story_enabled and not reflection_spawned and true_ending_available():
			hud.hide_boss_bar()
			room.clear_effects()
			_start_reflection.call_deferred()
			return
		if in_final and reflection_spawned:
			reflection_defeated = true
		subject_approved = true
		subject_results[subject.display_name] = "APROBADA"
		Audio.music(self, "explorar")
		hud.hide_boss_bar()
		room.clear_effects()
		if subject.reward_item:
			rewards[current_cell] = {"kind": Pickup.Kind.ITEM, "amount": 1, "item": subject.reward_item, "taken": false}
			_spawn_saved_reward(current_cell)
		var said := ""
		if reflection_defeated:
			dialog.say(REFLECTION_NAME, [REFLECTION_DEFEAT], reflection.get_portrait() if is_instance_valid(reflection) else null)
		elif story_enabled and subject.defeat_line != "":
			dialog.say(subject.boss_name, [subject.defeat_line], subject.get_boss_portrait())
		if story_enabled and subject.story_document != "":
			notes[current_cell] = {"id": subject.story_document, "key": true, "taken": false}
			_spawn_note.call_deferred(current_cell)
			said += "Dejó caer un documento. "
		var seconds := 6.0 if said != "" else 4.0
		if in_final:
			hud.show_message(said + "¡Evaluación definitiva aprobada! Toca la salida", seconds)
		else:
			var next_text := "toca la salida" if is_last_block() and not has_final() else "toca la salida hacia el siguiente bloque"
			hud.show_message(said + "¡%s aprobada! Recoge tu recompensa y %s" % [subject.display_name, next_text], seconds)
		return
	var reward := roll_reward(current_cell)
	rewards[current_cell] = reward
	room.spawn_reward(reward["kind"], reward["amount"])
	hud.show_message("¡Sala despejada! Recompensa en el centro", 3.0)
	if has_rojo and current_cell == rojo_cell:
		_spawn_rojo.call_deferred()
	if notes.has(current_cell):
		_spawn_note.call_deferred(current_cell)


func _on_reward_collected() -> void:
	if rewards.has(current_cell):
		rewards[current_cell]["taken"] = true
	var reward: Dictionary = rewards.get(current_cell, {})
	if reward.get("kind") == Pickup.Kind.ITEM:
		pass  # el mensaje lo muestra _on_item_collected
	elif reward.get("kind") == Pickup.Kind.COFFEE:
		hud.show_message("Café de la cafetería: +1 estabilidad", 2.0)
	elif reward.get("kind") == Pickup.Kind.STABILITY_UP:
		hud.show_message("Bono de estabilidad: +1 de estabilidad máxima", 2.5)
	else:
		hud.show_message("+%d créditos" % (reward.get("amount", 0) + int(player.stats.get_value(&"credit_bonus"))), 2.0)


func _on_block_exit_reached() -> void:
	if state != State.PLAYING or is_transitioning:
		return
	if not in_final and not is_last_block():
		is_transitioning = true
		_next_block.call_deferred()
		return
	if not in_final and has_final():
		is_transitioning = true
		_next_block.call_deferred(true)
		return
	state = State.VICTORY
	profile.clear_checkpoint()  # semestre terminado: el punto de guardado ya no sirve
	_end_run()
	_record("aprobado")
	var pages: Array = []
	var ending_name := ""
	if in_final and story_enabled:
		# Correcciones 8D: primero la hoja de resumen; con [ VER EL FINAL ]
		# vienen las escenas (con fundidos y cuadros de texto) y los créditos.
		if reflection_defeated:
			profile.record_ending("verdadero")
			pages = StoryScenes.true_ending()
			ending_name = "Final verdadero"
		else:
			profile.record_ending("principal")
			pages = StoryScenes.ending()
			ending_name = "Semestre aprobado"
	end_screen.set_run_info(player.items, run_seconds)
	end_screen.show_victory(attempt, rooms_done(), combat_rooms_total(), seed_value,
			semester_status_text(), ", ".join(item_names()), progress_text(),
			EPILOGUE if in_final and not story_enabled else "")
	if reflection_defeated:
		end_screen.title_label.text = "SEMESTRE TERMINADO"
	await _show_ending_sheet(pages, ending_name)


func _process(delta: float) -> void:
	if state == State.PLAYING and not get_tree().paused:
		run_seconds += delta


## Correcciones 8D: la hoja final y luego las escenas del final (si hay
## historia). `pages` son las escenas; `ending_name` sale en la hoja al volver.
func _show_ending_sheet(pages: Array, ending_name: String) -> void:
	if not story_enabled or pages.is_empty():
		return
	end_screen.wait_for_ending()
	await end_screen.ending_requested
	Audio.music(self, "finales")
	story_overlay.play(pages, true)
	await story_overlay.finished
	var seen := 0
	for ending in ["principal", "cancelacion", "verdadero"]:
		if profile.has_ending(ending):
			seen += 1
	end_screen.finish_ending("Final: %s   ·   Finales descubiertos: %d de 3" % [ending_name, seen])


## Pasa al siguiente bloque del semestre conservando al jugador.
func _next_block(to_final: bool = false) -> void:
	player.set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, FADE_TIME * 3.0)
	await tween.finished
	_rooms_before += cleared_cells.size()
	_combat_rooms_before += count_combat_rooms()
	if to_final:
		_start_final_block()
	else:
		_start_block(block_index + 1)
	tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 0.0, FADE_TIME * 3.0)
	await tween.finished
	if state == State.PLAYING and not player.health.is_dead:
		player.set_physics_process(true)
	is_transitioning = false
	if to_final and story_enabled and state == State.PLAYING:
		story_overlay.play(StoryScenes.final_event(semester_order))


## Salas completadas en todo el semestre.
func rooms_done() -> int:
	return _rooms_before + cleared_cells.size()


func combat_rooms_total() -> int:
	return _combat_rooms_before + count_combat_rooms()


## Estado de cada materia para la pantalla final (como en el GDD, sección 11).
func semester_status_text() -> String:
	var lines := PackedStringArray()
	for s in semester_order:
		lines.append("%s    —    %s" % [s.display_name, subject_results.get(s.display_name, "PENDIENTE")])
	if has_final():
		lines.append("%s    —    %s" % [final_exam.display_name, subject_results.get(final_exam.display_name, "PENDIENTE")])
	return "\n".join(lines)


func approved_names() -> Array:
	var result: Array = []
	for s in semester_order:
		if subject_results.get(s.display_name) == "APROBADA":
			result.append(s.display_name)
	if has_final() and subject_results.get(final_exam.display_name) == "APROBADA":
		result.append(final_exam.display_name)
	return result


func _on_player_died() -> void:
	if state != State.PLAYING:
		return
	state = State.DEFEAT
	subject_results[subject.display_name] = "REPROBADA"
	_end_run()
	_record("reprobado")
	end_screen.set_run_info(player.items, run_seconds)
	end_screen.show_defeat(attempt, rooms_done(), combat_rooms_total(), seed_value,
			semester_status_text(), progress_text(), checkpoint_text(), player.look)


func item_names() -> PackedStringArray:
	var names := PackedStringArray()
	for item in player.items:
		names.append(item.display_name)
	return names


## Guarda el intento en el perfil persistente (historial + créditos académicos).
func _record(result: String) -> void:
	var names: Array = []
	for item_name in item_names():
		names.append(item_name)
	var approved := approved_names()
	var where := "Semestre completo" if result == "aprobado" and semester_order.size() > 1 else subject.display_name
	last_record = profile.record_run(result, where, rooms_done(), approved.size(), names, seed_value,
			item_pool, approved)


## Texto de progreso persistente para la pantalla final.
func progress_text() -> String:
	if last_record.is_empty():
		return ""
	var text := "Créditos académicos: +%d (total %d)" % [last_record["earned"], last_record["total"]]
	var unlocked := PackedStringArray()
	for item: ItemData in last_record["unlocked"]:
		unlocked.append(item.display_name)
	if not unlocked.is_empty():  # en una sola línea para que la pantalla no se desborde
		text += "\nDesbloqueado: %s" % ", ".join(unlocked)
	return text


# --- Quiz y puntos de guardado (Fase 8C) ------------------------------------------

## Decide (con la semilla) si esta materia tiene Quiz y en qué sala de combate.
## Nunca en la sala inicial, el Aula de parciales, la Cafetería ni la Biblioteca.
func _roll_quiz(index: int) -> void:
	has_quiz = false
	quiz_defeated = false
	save_point_taken = false
	quiz = null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "quiz", index])
	if rng.randf() >= quiz_chance:
		return
	var options: Array[Vector2i] = []
	for cell: Vector2i in layout.rooms:
		var data := layout.get_room(cell)
		if data.type == RoomData.Type.COMBAT and cell != layout.start_cell:
			options.append(cell)
	if options.is_empty():
		return
	options.sort()  # mismo orden siempre: misma semilla, misma sala
	has_quiz = true
	quiz_cell = options[rng.randi_range(0, options.size() - 1)]


func _spawn_quiz() -> void:
	var rng := room_rng(current_cell, "quiz")
	# Solo lo acompañan unos pocos enemigos: el Quiz ya es bastante.
	var regular := room.enemies.get_children()
	for i in regular.size():
		if i >= QUIZ_ESCORTS and regular[i] is Enemy:
			(regular[i] as Enemy).die(true)
	quiz = QUIZ.instantiate()
	var at := room.get_random_floor_position(rng, room.to_local(player.global_position), 140.0)
	room.add_enemy(quiz, at, player, rng)
	quiz.died.connect(_on_quiz_defeated)
	quiz.health.health_changed.connect(hud.set_boss_health)
	hud.show_boss_bar("QUIZ SORPRESA DE %s" % subject.display_name.to_upper())
	hud.show_message("¡Quiz sorpresa! Apruébalo y deja un punto de guardado", 3.5)


func _on_quiz_defeated(enemy: Enemy) -> void:
	quiz_defeated = true
	save_point_pos = enemy.position
	hud.hide_boss_bar()
	hud.show_message("¡Quiz aprobado! Toca el disquete para guardar tu progreso", 4.0)
	_spawn_save_point.call_deferred()


func _spawn_save_point() -> void:
	if not is_instance_valid(room) or current_cell != quiz_cell or in_secret:
		return
	var point: SavePoint = SAVE_POINT.instantiate()
	point.position = save_point_pos
	point.touched.connect(save_checkpoint)
	room.effects.add_child(point)


## Guarda el progreso en el perfil: si pierdes, puedes seguir desde el inicio
## de esta materia con lo que llevas ahora.
func save_checkpoint() -> void:
	save_point_taken = true
	profile.set_checkpoint({
		"seed": seed_value,
		"block": block_index,
		"subject": subject.display_name,
		"results": subject_results.duplicate(),
		"rooms_before": _rooms_before,
		"combat_before": _combat_rooms_before,
		"player": player.snapshot(),
	})
	hud.show_message("Progreso guardado. Si pierdes, sigues desde el inicio de %s" % subject.display_name, 4.0)


## Texto para el botón de la pantalla de derrota (vacío si no hay punto de guardado).
func checkpoint_text() -> String:
	var checkpoint := profile.get_checkpoint()
	return str(checkpoint.get("subject", "")) if not checkpoint.is_empty() else ""


# --- El de Rojo (GDD 8) --------------------------------------------------------------

## Decide (con la semilla) si El de Rojo aparece en este bloque y dónde:
## en la Cafetería, la Biblioteca o una sala junto al Aula de parciales.
func _roll_rojo(index: int) -> void:
	has_rojo = false
	rojo_talked = false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "rojo", index])
	has_rojo = rng.randf() < rojo_chance
	rojo_cell = Vector2i(rng.randi(), 0)  # se fija al generar el mapa (abajo)


func _place_rojo() -> void:
	if not has_rojo or layout == null:
		return
	var candidates: Array[Vector2i] = []
	for cell: Vector2i in layout.rooms:
		var data := layout.get_room(cell)
		if data.is_special():
			candidates.append(cell)
		elif data.type == RoomData.Type.COMBAT and data.has_connection(layout.boss_cell - cell):
			candidates.append(cell)
	if candidates.is_empty():
		has_rojo = false
		return
	candidates.sort()
	rojo_cell = candidates[absi(rojo_cell.x) % candidates.size()]


func _spawn_rojo() -> void:
	if rojo_talked or room == null or (is_instance_valid(rojo) and rojo.get_parent() == room.effects):
		return
	var rng := room_rng(current_cell, "rojo")
	rojo = EL_DE_ROJO.instantiate()
	rojo.position = room.get_random_floor_position(rng, Room.CENTER, 110.0)
	rojo.choose(rng, int(profile.data.get("rojo_semesters", 0)) > 0 or rojo_counted)
	rojo.talked.connect(_on_rojo_talked)
	room.effects.add_child(rojo)


func _on_rojo_talked(_gift: ElDeRojo.Gift, line: String) -> void:
	rojo_talked = true
	var said: Array[String] = []
	if int(profile.data.get("rojo_semesters", 0)) == 0 and not rojo_counted:
		said.append(ElDeRojo.INTRO_LINE)  # la primera vez se presenta
	said.append_array(Array(line.split("\n")))
	if not rojo_counted:
		rojo_counted = true
		var achievement := profile.record_rojo_semester()
		if achievement != "":
			hud.show_message("Logro secreto: %s" % achievement, 5.0)
	dialog.say(ElDeRojo.DISPLAY_NAME, said)


# --- Cambio de objetos con el morral lleno (Fase 8A) --------------------------------

var _swap_pickup: Pickup = null


func _on_swap_requested(pickup: Pickup) -> void:
	if dialog.is_open() or not is_instance_valid(pickup):
		return
	_swap_pickup = pickup
	var names: Array[String] = []
	var details: Array[String] = []
	var icons: Array = []
	for item in player.items:
		names.append(item.display_name)
		details.append("Dejas: " + item.description)
		icons.append(item.get_icon())
	names.append("Nada (lo dejo ahí)")
	details.append("")
	icons.append(null)
	var question := "Morral lleno (%d/%d). Nuevo: %s. %s\n¿Qué dejas en el suelo?" % [
			player.items.size(), player.max_items, pickup.item.display_name, pickup.item.description]
	if pickup.price > 0:
		question = question.replace("Nuevo:", "Cuesta %d créditos:" % pickup.price)
	# Corrección 8C: los íconos se ven en grande encima de la caja.
	dialog.ask("Morral", question, names, details, icons, pickup.item.get_icon())
	dialog.chosen.connect(_on_swap_chosen, CONNECT_ONE_SHOT)


func _on_swap_chosen(index: int) -> void:
	var pickup := _swap_pickup
	_swap_pickup = null
	if not is_instance_valid(pickup) or index >= player.items.size():
		return
	player.replace_item(player.items[index], pickup)


func _on_cancel_window_opened(window: CancelWindow) -> void:
	if dialog.is_open() or state != State.PLAYING:
		return
	# 2.ª ronda 8D: atiende un funcionario de traje blanco, sin cara.
	dialog.ask(CLERK_NAME, "«Formulario C-0. ¿Cancelar el semestre? Fuera de plazo... pero aquí nadie mira el plazo».",
			["Firmar la cancelación", "Mejor no"], ["Final alternativo: escapas del semestre.", ""],
			[], null, CLERK_PORTRAIT)
	dialog.chosen.connect(func(index: int) -> void:
		if index == 0 and is_instance_valid(window):
			window.confirm(), CONNECT_ONE_SHOT)


# --- Historia (Fase 7) ---------------------------------------------------------------

func _play_prologue() -> void:
	if state != State.PLAYING:
		return
	var first: bool = not profile.data["prologue_seen"]
	story_overlay.play(StoryScenes.prologue(semester_order, first, attempt))
	profile.mark_prologue_seen()


## Fase 8D: lo que dice la pizarra de cada sala.
func board_text(type: RoomData.Type) -> String:
	match type:
		RoomData.Type.BOSS:
			return "PARCIAL: %s" % subject.display_name
		RoomData.Type.LIBRARY:
			return "Silencio, por favor"
		RoomData.Type.SHOP:
			return "Menú del día"
		RoomData.Type.START:
			return "Bienvenido (otra vez)"
	return subject.display_name


## Aviso de los altavoces al empezar el bloque `index` (fijo por semilla).
func announcement(index: int) -> String:
	var list := StoryCatalog.ANNOUNCEMENTS
	return list[absi(hash([seed_value, "altavoz", index])) % list.size()]


## La sala de inicio del bloque final (el pasillo).
func layout_start_cell_final() -> Vector2i:
	return Vector2i.ZERO


## Decide (con la semilla) qué documento hay en este bloque y en qué sala de
## combate. Solo ofrece documentos que aún no has leído.
func _roll_note(index: int) -> void:
	if not story_enabled:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "nota", index])
	var id := StoryCatalog.pick(subject.display_name, profile.data["documents"], notes_offered, rng)
	if id == "":
		return
	var cells: Array[Vector2i] = []
	for cell: Vector2i in layout.rooms:
		if layout.get_room(cell).type == RoomData.Type.COMBAT:
			cells.append(cell)
	if cells.is_empty():
		return
	cells.sort()
	var cell := cells[rng.randi_range(0, cells.size() - 1)]
	notes[cell] = {"id": id, "key": false, "taken": false}
	notes_offered.append(id)


## Celda donde está el documento `doc_id` en este bloque (o (-999, -999)).
func note_cell_of(doc_id: String) -> Vector2i:
	for cell: Vector2i in notes:
		if notes[cell]["id"] == doc_id:
			return cell
	return Vector2i(-999, -999)


func _spawn_note(cell: Vector2i) -> void:
	if not notes.has(cell) or notes[cell]["taken"] or room == null or cell != current_cell:
		return
	for child in room.effects.get_children():
		if child is StoryNote and not child.is_queued_for_deletion():
			return  # ya está en la sala
	var info: Dictionary = notes[cell]
	var note: StoryNote = STORY_NOTE.instantiate()
	note.doc_id = info["id"]
	note.is_key = info["key"]
	if info["key"]:
		note.position = KEY_NOTE_POSITION
	else:
		note.position = room.get_random_floor_position(room_rng(cell, "nota"), Room.CENTER, 70.0)
	note.picked.connect(_on_note_picked.bind(cell))
	room.effects.add_child(note)


func _on_note_picked(doc_id: String, cell: Vector2i) -> void:
	if notes.has(cell):
		notes[cell]["taken"] = true
	if not doc_id in notes_read:
		notes_read.append(doc_id)
	var is_new := profile.mark_document(doc_id)
	story_overlay.play.call_deferred([StoryScenes.document_page(doc_id)])
	var text := "Guardado en el ARCHIVO (%d/%d)" % [profile.document_count(), StoryCatalog.total()]
	if not is_new:
		text = "Ya tenías este documento en el ARCHIVO"
	if doc_id == StoryCatalog.LOOP_DOCUMENT and is_new:
		text += "\nAhora entiendes el bucle. Otros documentos empezarán a aparecer."
	hud.show_message(text, 4.0)


# --- Secretos (Fase 7B) ---------------------------------------------------------------

## Decide (con la semilla) qué sala de combate esconde una pared agrietada, en
## qué lado, y qué hay en la sala secreta.
func _roll_secret(index: int) -> void:
	has_secret = false
	secret_opened = false
	secret_doc = ""
	secret_doc_taken = false
	offers.erase(SECRET_KEY)
	if not story_enabled or secret_template == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "secreto", index])
	var cells: Array[Vector2i] = []
	for cell: Vector2i in layout.rooms:
		var data := layout.get_room(cell)
		if data.type == RoomData.Type.COMBAT and data.connections.size() < 4:
			cells.append(cell)
	if cells.is_empty():
		return
	cells.sort()
	secret_cell = cells[rng.randi_range(0, cells.size() - 1)]
	var sides: Array[Vector2i] = []
	for dir in RoomData.DIRECTIONS:
		if not layout.get_room(secret_cell).has_connection(dir):
			sides.append(dir)
	secret_dir = sides[rng.randi_range(0, sides.size() - 1)]
	has_secret = true
	secret_doc = StoryCatalog.pick_secret(profile.data["documents"], notes_offered, rng)
	if secret_doc != "":
		notes_offered.append(secret_doc)
	var item := _pick_item(rng)
	if item:
		offers[SECRET_KEY] = [_offer(Pickup.Kind.ITEM, 1, item, 0, Vector2(440, 200))]
	else:
		offers[SECRET_KEY] = [_offer(Pickup.Kind.STABILITY_UP, 1, null, 0, Vector2(440, 200))]


func _on_secret_opened(_dir: Vector2i) -> void:
	secret_opened = true
	camera.shake(3.0, 0.25)
	hud.show_message("¡La pared se derrumbó! Hay un pasadizo secreto", 3.0)


## Ventanilla de cancelaciones: solo si ya leíste el informe del bucle.
## Correcciones 8D: documentos de salas secretas leídos (en todo el perfil).
func secret_documents_read() -> int:
	var count := 0
	for id: String in StoryCatalog.DOCS:
		if StoryCatalog.DOCS[id]["group"] == "secreto" and profile.has_document(id):
			count += 1
	return count


func true_ending_available() -> bool:
	return int(profile.data.get("victories", 0)) >= TRUE_ENDING_VICTORIES \
			and secret_documents_read() >= TRUE_ENDING_SECRETS


## Después de El Mariscal: su frase, la escena y aparece tu reflejo.
func _start_reflection() -> void:
	reflection_spawned = true
	if subject.defeat_line != "":
		dialog.say(subject.boss_name, [subject.defeat_line], subject.get_boss_portrait())
		await dialog.finished
	story_overlay.play(StoryScenes.reflection_appears())
	await story_overlay.finished
	if state != State.PLAYING or not is_instance_valid(room):
		return
	reflection = REFLECTION_SCENE.instantiate()
	reflection.look = player.look
	room.reopen_for_boss(reflection, player, room_rng(current_cell, "reflejo"))
	vs_screen.show_vs(player, reflection, subject.display_name, REFLECTION_NAME, REFLECTION_QUOTE, reflection.spawn_delay)
	Audio.music(self, "reflejo")
	player.set_physics_process(false)
	var tween := create_tween()
	tween.tween_interval(reflection.spawn_delay)
	tween.tween_callback(func() -> void:
		vs_screen.hide()
		if state == State.PLAYING and is_instance_valid(player) and not player.health.is_dead:
			player.set_physics_process(true))
	hud.show_boss_bar(REFLECTION_NAME, reflection.phase_thresholds)
	reflection.health.health_changed.connect(hud.set_boss_health)
	reflection.phase_changed.connect(func(_phase: int) -> void:
		announcer.announce(REFLECTION_NAME, REFLECTION_PHASE, reflection.get_portrait(), "", 3.0))


func cancel_window_available() -> bool:
	return profile.has_document(StoryCatalog.LOOP_DOCUMENT)


func _load_secret_room() -> void:
	if room:
		room_holder.remove_child(room)
		room.queue_free()
	for shot in projectiles.get_children():
		shot.queue_free()
	var data := RoomData.new(secret_cell + secret_dir)
	data.type = RoomData.Type.SECRET
	data.connections.append(-secret_dir)
	room = room_scene.instantiate()
	room_holder.add_child(room)
	room.build(data, secret_template)
	room.set_tint(Color(0.85, 0.75, 1.15))
	room.enemy_count_changed.connect(hud.set_enemies)
	room.door_exited.connect(_on_room_door_exited)
	in_secret = true
	player.global_position = room.get_entry_position(-secret_dir)
	player.reset_physics_interpolation()
	camera.global_position = room.get_camera_position()
	room.start(player, true)
	if secret_doc != "" and not secret_doc_taken:
		var note: StoryNote = STORY_NOTE.instantiate()
		note.doc_id = secret_doc
		note.is_key = true
		note.position = Vector2(200, 200)
		note.picked.connect(func(doc_id: String) -> void:
			secret_doc_taken = true
			_on_note_picked(doc_id, SECRET_KEY))
		room.effects.add_child(note)
	_spawn_offer_list(SECRET_KEY, true)
	var text := "Sala secreta"
	if cancel_window_available():
		var window: CancelWindow = CANCEL_WINDOW.instantiate()
		window.position = Vector2(320, 96)
		window.cancel_confirmed.connect(_on_cancel_confirmed)
		window.opened.connect(_on_cancel_window_opened.bind(window))
		room.effects.add_child(window)
		text += ". Hay una ventanilla que no debería estar abierta..."
	hud.show_message(text, 3.0)


## Final alternativo: Cancelación (GDD 2). Escapas, pero el bucle sigue.
func _on_cancel_confirmed() -> void:
	if state != State.PLAYING:
		return
	state = State.CANCELLED
	profile.clear_checkpoint()
	for s in semester_order:
		if subject_results.get(s.display_name) != "APROBADA":
			subject_results[s.display_name] = "CANCELADA"
	if has_final() and subject_results.get(final_exam.display_name) != "APROBADA":
		subject_results[final_exam.display_name] = "CANCELADA"
	_end_run()
	_record("cancelado")
	profile.record_ending("cancelacion")
	end_screen.set_run_info(player.items, run_seconds)
	end_screen.show_cancelled(attempt, rooms_done(), combat_rooms_total(), seed_value,
			semester_status_text(), progress_text())
	await _show_ending_sheet(StoryScenes.cancellation(), "Cancelación")


# --- Pausa y salida al menú ------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and state == State.PLAYING and not is_transitioning:
		get_viewport().set_input_as_handled()
		if pause_menu.visible:
			_close_pause()
		else:
			open_pause()


func open_pause() -> void:
	pause_menu.open(player, subject.display_name, attempt, seed_value)
	get_tree().paused = true


func _close_pause() -> void:
	pause_menu.hide()
	get_tree().paused = false


## Abandonar desde la pausa cuenta como intento terminado (no se pueden
## esquivar derrotas saliendo al menú).
func _on_pause_quit() -> void:
	if state == State.PLAYING:
		state = State.DEFEAT
		_record("abandonado")
	_on_title_requested()


func _on_title_requested() -> void:
	get_tree().paused = false
	exit_to_title.emit()


func _end_run() -> void:
	# Pausar en diferido: estamos dentro de un callback de física.
	get_tree().set_deferred("paused", true)
