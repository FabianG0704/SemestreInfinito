class_name Room
extends Node2D
## Habitación construida a partir de una plantilla de texto y de los datos del generador.
## - Pinta paredes, suelo y pupitres en un TileMapLayer.
## - Crea puertas solo en los lados conectados.
## - Cierra las puertas mientras haya enemigos y las abre al limpiar la sala.
## - Registra a los enemigos (también a los que nacen durante el combate, como
##   los bugs pequeños) y aloja proyectiles enemigos, explosiones y recompensas.
## Los contenedores Enemies y Effects están en el origen de la sala, así que
## la posición local de un enemigo y la de la sala coinciden.

signal enemy_count_changed(count: int)
signal cleared
## El jugador salió por la puerta del lado indicado (Vector2i.UP, RIGHT, DOWN o LEFT).
signal door_exited(direction: Vector2i)
## El jugador tocó la salida del aula de parciales (fin del bloque).
signal block_exit_reached
## El jugador recogió la recompensa de esta sala.
signal reward_collected
## Fase 7B: se derrumbó la pared agrietada del lado indicado.
signal secret_opened(direction: Vector2i)

const TILE := 32
const SOURCE_ID := 0
const ATLAS_FLOOR := Vector2i(0, 0)
const ATLAS_WALL := Vector2i(1, 0)
const ATLAS_DESK := Vector2i(2, 0)
const ATLAS_DOOR_FLOOR := Vector2i(3, 0)
## Distancia desde el centro de la puerta hasta donde aparece el jugador al entrar.
const ENTRY_DISTANCE := 56.0

const DOOR_POSITIONS := {
	Vector2i.UP: Vector2(320, 16),
	Vector2i.DOWN: Vector2(320, 304),
	Vector2i.LEFT: Vector2(16, 160),
	Vector2i.RIGHT: Vector2(624, 160),
}
const DOOR_ROTATIONS := {
	Vector2i.UP: 0.0,
	Vector2i.RIGHT: PI / 2.0,
	Vector2i.DOWN: PI,
	Vector2i.LEFT: -PI / 2.0,
}
const DOOR_GAP_CELLS := {
	Vector2i.UP: [Vector2i(9, 0), Vector2i(10, 0)],
	Vector2i.DOWN: [Vector2i(9, 9), Vector2i(10, 9)],
	Vector2i.LEFT: [Vector2i(0, 4), Vector2i(0, 5)],
	Vector2i.RIGHT: [Vector2i(19, 4), Vector2i(19, 5)],
}

@export var enemy_scene: PackedScene
@export var door_scene: PackedScene
@export var pickup_scene: PackedScene

## Centro de la sala: aquí aparecen la recompensa y la salida del bloque.
const CENTER := Vector2(320, 160)

@onready var tiles: TileMapLayer = $Tiles
@onready var doors: Node2D = $Doors
@onready var enemies: Node2D = $Enemies
@onready var effects: Node2D = $Effects
@onready var block_exit: Area2D = $BlockExit
@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var camera_anchor: Marker2D = $CameraAnchor

var data: RoomData
var template: RoomTemplate
var is_cleared: bool = false
var _alive: int = 0
var _doors_by_dir: Dictionary = {}
var _spawn_positions: Array[Vector2] = []
var _floor_cells: Array[Vector2i] = []
var _reward: Pickup
## Rejilla de búsqueda de caminos (A*) construida con las baldosas de la sala.
var _astar := AStarGrid2D.new()
var _boss_positions: Array[Vector2] = []
## Fase 7B: pared agrietada de esta sala (si la hay).
var secret_wall: CrackedWall


## Casillas que deben estar libres frente a cada puerta (las comprueba RoomTemplate).
static func door_clearance_cells() -> Array[Vector2i]:
	return [
		Vector2i(9, 1), Vector2i(10, 1), Vector2i(9, 2), Vector2i(10, 2),
		Vector2i(9, 7), Vector2i(10, 7), Vector2i(9, 8), Vector2i(10, 8),
		Vector2i(1, 4), Vector2i(1, 5), Vector2i(2, 4), Vector2i(2, 5),
		Vector2i(17, 4), Vector2i(17, 5), Vector2i(18, 4), Vector2i(18, 5),
	]


func _ready() -> void:
	block_exit.body_entered.connect(_on_block_exit_body_entered)
	_set_block_exit_active(false)


## Construye la sala. Llamar después de añadirla al árbol.
func build(p_data: RoomData, p_template: RoomTemplate) -> void:
	data = p_data
	template = p_template
	tiles.clear()
	_spawn_positions.clear()
	_floor_cells.clear()
	for y in RoomTemplate.HEIGHT:
		for x in RoomTemplate.WIDTH:
			var atlas := ATLAS_FLOOR
			match template.get_char(x, y):
				"#":
					atlas = ATLAS_WALL
				"D":
					atlas = ATLAS_DESK
				"E":
					_spawn_positions.append(Vector2((x + 0.5) * TILE, (y + 0.5) * TILE))
				"B":
					_boss_positions.append(Vector2((x + 0.5) * TILE, (y + 0.5) * TILE))
			tiles.set_cell(Vector2i(x, y), SOURCE_ID, atlas)
			if atlas == ATLAS_FLOOR:
				_floor_cells.append(Vector2i(x, y))
	for dir: Vector2i in data.connections:
		for cell: Vector2i in DOOR_GAP_CELLS[dir]:
			tiles.set_cell(cell, SOURCE_ID, ATLAS_DOOR_FLOOR)
		var door: Door = door_scene.instantiate()
		door.position = DOOR_POSITIONS[dir]
		door.rotation = DOOR_ROTATIONS[dir]
		doors.add_child(door)
		door.player_exited.connect(_on_door_player_exited.bind(dir))
		_doors_by_dir[dir] = door
	_add_decor()
	_build_navigation()


# --- Decoración de aula (Fase 8D) ---------------------------------------------

const BOARD_TEXTURE := preload("res://assets/sprites/props/pizarra.png")
const CLOCK_TEXTURE := preload("res://assets/sprites/props/reloj.png")
const WINDOW_TEXTURE := preload("res://assets/sprites/props/ventana.png")
const CHALK_FONT := preload("res://assets/fonts/GochiHand-Regular.ttf")
## Pizarra, reloj y ventana en la pared de arriba (lo leen las pruebas).
var decor: Node2D
var board_label: Label


## Pone la decoración en la pared de arriba, sin tapar el hueco de la puerta.
## Va dentro de Tiles para que tome el color de la materia.
func _add_decor() -> void:
	if decor:
		decor.queue_free()
	decor = Node2D.new()
	decor.name = "Decor"
	tiles.add_child(decor)
	if not _top_wall_free(2, 6):
		return
	var board := Sprite2D.new()
	board.texture = BOARD_TEXTURE
	board.centered = false
	board.position = Vector2(2 * TILE + 8, 3)
	decor.add_child(board)
	board_label = Label.new()
	board_label.add_theme_font_override("font", CHALK_FONT)
	board_label.add_theme_font_size_override("font_size", 13)
	board_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.9, 0.9))
	board_label.position = board.position + Vector2(6, 0)
	board_label.size = Vector2(148, 22)
	board_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	decor.add_child(board_label)
	if _top_wall_free(13, 13):
		var clock := Sprite2D.new()
		clock.texture = CLOCK_TEXTURE
		clock.position = Vector2(13.5 * TILE, 13)
		decor.add_child(clock)
	for tile_x in [15, 17]:
		if _top_wall_free(tile_x, tile_x):
			var window := Sprite2D.new()
			window.texture = WINDOW_TEXTURE
			window.position = Vector2((tile_x + 0.5) * TILE, 14)
			decor.add_child(window)


func _top_wall_free(from_x: int, to_x: int) -> bool:
	for x in range(from_x, to_x + 1):
		if template == null or template.get_char(x, 0) != "#":
			return false
	return true


# --- Salón de cada materia (correcciones 8D) ------------------------------------
## Objetos sobre los pupitres según la materia (tools/make_subject_props.py).
## La baldosa del pupitre y su colisión no cambian: solo se dibuja algo encima.
const THEME_DIR := "res://assets/sprites/props/aula/"
const FLOOR_REGION := Rect2(0, 0, 32, 32)
## materia: [objeto, fotogramas, ¿tapa el pupitre?, cada cuántos pupitres]
const THEMES := {
	"programacion": ["computador", 2, false, 1],
	"bases_de_datos": ["supercomputadora", 2, true, 1],
	"redes": ["servidor", 2, true, 1],
	"matematicas": ["calculadora", 1, false, 1],
	"fisica": ["bobina", 2, true, 2],
	"evaluacion_definitiva": ["", 0, false, 1],
}
var theme: String = ""
## Objetos puestos sobre los pupitres (lo leen las pruebas).
var theme_props: Array[Sprite2D] = []
var extra_board_label: Label


## Fila del cuadro del pupitre donde se apoyan los objetos (la tabla).
const DESK_SURFACE := 16.0


func set_theme(p_theme: String) -> void:
	theme = p_theme
	for prop in theme_props:
		prop.queue_free()
	theme_props.clear()
	if not THEMES.has(theme) or decor == null:
		return
	var info: Array = THEMES[theme]
	var texture: Texture2D = load(THEME_DIR + info[0] + ".png") if info[0] != "" else null
	var desk_index := 0
	for y in RoomTemplate.HEIGHT:
		for x in RoomTemplate.WIDTH:
			if texture == null or template.get_char(x, y) != "D":
				continue
			desk_index += 1
			if (desk_index - 1) % int(info[3]) != 0:
				continue
			var origin := Vector2(x * TILE, y * TILE)
			if info[2]:  # tapa el pupitre: primero suelo y encima el objeto
				var patch := Sprite2D.new()
				patch.texture = tiles.tile_set.get_source(SOURCE_ID).texture
				patch.region_enabled = true
				patch.region_rect = FLOOR_REGION
				patch.centered = false
				patch.position = origin
				decor.add_child(patch)
				theme_props.append(patch)
			var prop := FrameAnim.new()
			prop.texture = texture
			prop.hframes = int(info[1])
			prop.fps = 2.0 if int(info[1]) > 1 else 0.0
			prop.centered = false
			var h := float(texture.get_height())
			# 2.ª ronda 8D: lo que va sobre la mesa se apoya en la tabla (antes
			# quedaba abajo, tapando las patas, y se veía raro).
			prop.position = origin + Vector2(0, (TILE if info[2] else DESK_SURFACE) - h)
			prop.set_meta("prop", info[0])
			decor.add_child(prop)
			theme_props.append(prop)
	# Cartel de la materia en la pared de arriba (donde estaba la primera ventana)
	var poster_path := THEME_DIR + "cartel_%s.png" % theme
	if theme == "matematicas" and _top_wall_free(12, 16):
		_add_extra_board()
	elif ResourceLoader.exists(poster_path) and _top_wall_free(15, 15):
		for child in decor.get_children():
			if child is Sprite2D and (child as Sprite2D).texture == WINDOW_TEXTURE and child.position.x < 16 * TILE:
				child.queue_free()
		var poster := Sprite2D.new()
		poster.texture = load(poster_path)
		poster.position = Vector2(15.5 * TILE, 14)
		poster.set_meta("prop", "cartel")
		decor.add_child(poster)
		theme_props.append(poster)


## Matemáticas: un segundo pizarrón lleno de cuentas (en vez del reloj y la ventana).
func _add_extra_board() -> void:
	for child in decor.get_children():
		if child is Sprite2D and ((child as Sprite2D).texture == CLOCK_TEXTURE
				or ((child as Sprite2D).texture == WINDOW_TEXTURE and child.position.x < 16 * TILE)):
			child.queue_free()
	var board := Sprite2D.new()
	board.texture = BOARD_TEXTURE
	board.centered = false
	board.position = Vector2(11 * TILE + 8, 3)
	board.set_meta("prop", "pizarron")
	decor.add_child(board)
	theme_props.append(board)
	extra_board_label = Label.new()
	extra_board_label.add_theme_font_override("font", CHALK_FONT)
	extra_board_label.add_theme_font_size_override("font_size", 13)
	extra_board_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.9, 0.9))
	extra_board_label.position = board.position + Vector2(6, 0)
	extra_board_label.size = Vector2(148, 22)
	extra_board_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	extra_board_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	extra_board_label.text = "a² + b² = c²   (x+1)²"
	decor.add_child(extra_board_label)


## Lo que está escrito con tiza en la pizarra.
func set_board_text(text: String) -> void:
	if board_label:
		board_label.text = text


# --- Búsqueda de caminos ------------------------------------------------------

func _build_navigation() -> void:
	_astar.region = Rect2i(0, 0, RoomTemplate.WIDTH, RoomTemplate.HEIGHT)
	_astar.cell_size = Vector2(TILE, TILE)
	_astar.offset = Vector2(TILE / 2.0, TILE / 2.0)  # los puntos son el centro de cada baldosa
	# Diagonales solo si no hay obstáculos alrededor: evita "cortar" esquinas de pupitres.
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for y in RoomTemplate.HEIGHT:
		for x in RoomTemplate.WIDTH:
			var cell := Vector2i(x, y)
			_astar.set_point_solid(cell, tiles.get_cell_atlas_coords(cell) != ATLAS_FLOOR)


func is_walkable(local_pos: Vector2) -> bool:
	var cell := Vector2i(floori(local_pos.x / TILE), floori(local_pos.y / TILE))
	return _astar.is_in_boundsv(cell) and not _astar.is_point_solid(cell)


## Hacia dónde debe caminar algo de radio `radius` para ir de `from` a `to`
## (posiciones locales a la sala). Si hay línea libre, devuelve `to`; si no,
## el punto más lejano del camino A* que se ve directamente.
func get_next_waypoint(from: Vector2, to: Vector2, radius: float = 8.0) -> Vector2:
	if has_clear_line(from, to, radius):
		return to
	var start := Vector2i(floori(from.x / TILE), floori(from.y / TILE))
	var goal := Vector2i(floori(to.x / TILE), floori(to.y / TILE))
	if not _astar.is_in_boundsv(start) or not _astar.is_in_boundsv(goal):
		return to
	if _astar.is_point_solid(start) or _astar.is_point_solid(goal):
		return to
	var path := _astar.get_id_path(start, goal, true)
	if path.size() < 2:
		return to
	for i in range(path.size() - 1, 0, -1):
		var point := _astar.get_point_position(path[i])
		if has_clear_line(from, point, radius):
			return point
	return _astar.get_point_position(path[1])


## true si un círculo de radio `radius` puede ir en línea recta sin tocar paredes.
func has_clear_line(from: Vector2, to: Vector2, radius: float) -> bool:
	var length := from.distance_to(to)
	if length < 1.0:
		return is_walkable(from)
	var dir := (to - from) / length
	var side := dir.orthogonal() * radius
	var steps := ceili(length / 8.0)
	for i in steps + 1:
		var p := from + dir * (length * i / steps)
		if not (is_walkable(p) and is_walkable(p + side) and is_walkable(p - side)):
			return false
	return true


## Inicia la sala. enemy_scenes = qué enemigo aparece en cada punto 'E'
## (lo elige la partida). Si la sala ya estaba limpia, no aparece ninguno.
## boss_scene: si se indica, aparece solo el jefe en la casilla 'B' de la plantilla.
func start(target: Node2D, already_cleared: bool, enemy_scenes: Array[PackedScene] = [],
		rng: RandomNumberGenerator = null, boss_scene: PackedScene = null) -> void:
	if not already_cleared and boss_scene != null:
		if rng == null:
			rng = RandomNumberGenerator.new()
		is_cleared = false
		_set_doors_open(false)
		var boss: Enemy = boss_scene.instantiate()
		boss.position = _boss_positions[0] if not _boss_positions.is_empty() else Vector2(320, 96)
		boss.setup(target, self, rng)
		_register_enemy(boss, false)
		enemy_count_changed.emit(_alive)
		return
	if already_cleared or _spawn_positions.is_empty() or enemy_scenes.is_empty():
		is_cleared = true
		_alive = 0
		_set_doors_open(true)
		_set_block_exit_active(data.type == RoomData.Type.BOSS)
		enemy_count_changed.emit(0)
		return
	if rng == null:
		rng = RandomNumberGenerator.new()
	is_cleared = false
	_set_doors_open(false)
	for i in _spawn_positions.size():
		var enemy: Enemy = enemy_scenes[i % enemy_scenes.size()].instantiate()
		enemy.position = _spawn_positions[i]
		enemy.setup(target, self, rng)
		_register_enemy(enemy, false)
	enemy_count_changed.emit(_alive)


## Correcciones 8D: la sala del jefe vuelve a cerrarse para otro jefe (el
## reflejo del final verdadero), que aparece donde estaba el anterior.
func reopen_for_boss(boss: Boss, target: Node2D, rng: RandomNumberGenerator) -> void:
	is_cleared = false
	_set_doors_open(false)
	_set_block_exit_active(false)
	add_enemy(boss, _boss_positions[0] if not _boss_positions.is_empty() else CENTER, target, rng)


## Fase 8C: añade un enemigo más a una sala ya empezada (el Quiz).
func add_enemy(enemy: Enemy, at: Vector2, target: Node2D, rng: RandomNumberGenerator) -> void:
	enemy.position = at
	enemy.setup(target, self, rng)
	_register_enemy(enemy, false)
	enemy_count_changed.emit(_alive)


## Elimina a todos los enemigos menos `except` (por ejemplo, los invocados
## de un jefe cuando este muere). Sin efectos de muerte.
func kill_other_enemies(except: Node) -> void:
	for child in enemies.get_children():
		if child != except and child is Enemy and not child.health.is_dead:
			child.die(true)


## El jefe de la sala, si lo hay.
func get_boss() -> Boss:
	for child in enemies.get_children():
		if child is Boss:
			return child
	return null


## Borra proyectiles y peligros (rayos, raíces...) que queden en la sala.
func clear_effects(keep_reward: bool = true) -> void:
	for child in effects.get_children():
		if keep_reward and child == _reward:
			continue
		child.queue_free()


func get_spawn_count() -> int:
	return _spawn_positions.size()


## Coloca la recompensa de la sala en el centro.
func spawn_reward(kind: Pickup.Kind, amount: int, item: ItemData = null, position_override: Vector2 = CENTER) -> void:
	_reward = pickup_scene.instantiate()
	_reward.kind = kind
	_reward.amount = amount
	_reward.item = item
	_reward.position = position_override
	_reward.collected.connect(func() -> void: reward_collected.emit())
	effects.add_child.call_deferred(_reward)


## Producto o regalo de una sala especial (Biblioteca/Cafetería). Puede haber
## varios; no reemplaza la recompensa normal de la sala. Devuelve el Pickup.
func spawn_offer(kind: Pickup.Kind, amount: int, item: ItemData, price: int, at: Vector2) -> Pickup:
	var offer: Pickup = pickup_scene.instantiate()
	offer.kind = kind
	offer.amount = amount
	offer.item = item
	offer.price = price
	offer.position = at
	effects.add_child.call_deferred(offer)
	return offer


## Productos que siguen en el suelo (para pruebas).
func get_offers() -> Array[Pickup]:
	var result: Array[Pickup] = []
	for child in effects.get_children():
		if child is Pickup and child != _reward and not child.is_queued_for_deletion():
			result.append(child)
	return result


func has_reward() -> bool:
	return is_instance_valid(_reward) and not _reward.is_queued_for_deletion()


## Posición de suelo libre al azar (local a la sala), lejos de `avoid`.
## La usa, por ejemplo, el Compañero fantasma para reaparecer.
func get_random_floor_position(rng: RandomNumberGenerator, avoid: Vector2, min_distance: float) -> Vector2:
	var fallback := CENTER
	for attempt in 30:
		var cell: Vector2i = _floor_cells[rng.randi_range(0, _floor_cells.size() - 1)]
		if cell.x < 2 or cell.y < 2 or cell.x > RoomTemplate.WIDTH - 3 or cell.y > RoomTemplate.HEIGHT - 3:
			continue
		if not is_floor_cell(cell):
			continue  # un bloque de datos la ocupa ahora
		var pos := Vector2((cell.x + 0.5) * TILE, (cell.y + 0.5) * TILE)
		fallback = pos
		if pos.distance_to(avoid) >= min_distance:
			return pos
	return fallback


# --- Bloques dinámicos (Bases de Datos) ----------------------------------------

## Casillas que un jefe ha convertido en obstáculo durante el combate.
var dynamic_blocks: Array[Vector2i] = []


func cell_of(local_pos: Vector2) -> Vector2i:
	return Vector2i(floori(local_pos.x / TILE), floori(local_pos.y / TILE))


func cell_center(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * TILE, (cell.y + 0.5) * TILE)


func is_floor_cell(cell: Vector2i) -> bool:
	return tiles.get_cell_atlas_coords(cell) == ATLAS_FLOOR


## Convierte una casilla de suelo en obstáculo (o la devuelve a suelo).
## Actualiza la colisión y la búsqueda de caminos.
func set_dynamic_block(cell: Vector2i, solid: bool) -> void:
	if solid:
		if not is_floor_cell(cell):
			return
		tiles.set_cell(cell, SOURCE_ID, ATLAS_DESK)
		dynamic_blocks.append(cell)
	else:
		if not cell in dynamic_blocks:
			return
		tiles.set_cell(cell, SOURCE_ID, ATLAS_FLOOR)
		dynamic_blocks.erase(cell)
	_astar.set_point_solid(cell, solid)


func clear_dynamic_blocks() -> void:
	for cell in dynamic_blocks.duplicate():
		set_dynamic_block(cell, false)


## true si, al bloquear además las casillas `extra`, todo el suelo sigue
## conectado (nadie queda encerrado). Recorre el suelo en anchura desde `from`.
func floor_stays_connected(from: Vector2i, extra: Array[Vector2i]) -> bool:
	var free := {}
	for cell in _floor_cells:
		if is_floor_cell(cell) and not cell in extra:
			free[cell] = true
	if not free.has(from):
		return false
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if free.has(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return seen.size() == free.size()


# --- Secretos (Fase 7B) -----------------------------------------------------------

## Pone una pared agrietada en el lado `dir` (que no debe tener puerta).
## Distancia desde la pared hacia dentro: así los disparos la tocan antes que
## a la pared de baldosas.
## La pared agrietada ocupa las mismas 2 baldosas que el hueco de una puerta.
const SECRET_INSET := 0.0


func add_secret_wall(dir: Vector2i) -> CrackedWall:
	if dir in data.connections:
		return null
	secret_wall = CrackedWall.new()
	secret_wall.position = DOOR_POSITIONS[dir] - Vector2(dir) * SECRET_INSET
	secret_wall.rotation = DOOR_ROTATIONS[dir]
	secret_wall.broken.connect(open_secret_passage.bind(dir))
	effects.add_child(secret_wall)
	return secret_wall


## Abre el pasadizo: hueco en la pared y una puerta abierta hacia la sala secreta.
func open_secret_passage(dir: Vector2i) -> void:
	if _doors_by_dir.has(dir):
		return
	for cell: Vector2i in DOOR_GAP_CELLS[dir]:
		tiles.set_cell(cell, SOURCE_ID, ATLAS_DOOR_FLOOR)
	var door: Door = door_scene.instantiate()
	door.position = DOOR_POSITIONS[dir]
	door.rotation = DOOR_ROTATIONS[dir]
	# Corrección 8C: si aún quedan enemigos, el pasadizo nace cerrado (como las
	# demás puertas) y se abre al limpiar la sala. Antes nacía abierto: la puerta
	# no te llevaba a ningún lado y podías salir caminando del mapa.
	door.ready.connect(func() -> void: door.set_open(is_cleared))
	doors.add_child.call_deferred(door)
	door.player_exited.connect(_on_door_player_exited.bind(dir))
	door.modulate = Color(0.8, 0.6, 1.3)
	_doors_by_dir[dir] = door
	secret_opened.emit(dir)


func get_door(dir: Vector2i) -> Door:
	return _doors_by_dir.get(dir)


func get_alive_count() -> int:
	return _alive


func get_player_spawn_position() -> Vector2:
	return player_spawn.global_position


## Posición donde aparece el jugador al entrar por la puerta del lado `dir`.
func get_entry_position(dir: Vector2i) -> Vector2:
	return to_global(DOOR_POSITIONS[dir] - Vector2(dir) * ENTRY_DISTANCE)


func get_camera_position() -> Vector2:
	return camera_anchor.global_position


## Añade un enemigo a la sala y lo cuenta. deferred = true si se llama desde
## un callback de física (por ejemplo, un bug que se divide al recibir un disparo).
func _register_enemy(enemy: Enemy, deferred: bool) -> void:
	enemy.died.connect(_on_enemy_died)
	enemy.spawn_requested.connect(_on_spawn_requested)
	_alive += 1
	if deferred:
		enemies.add_child.call_deferred(enemy)
	else:
		enemies.add_child(enemy)


func _on_spawn_requested(node: Node2D) -> void:
	if node is Enemy:
		_register_enemy(node, true)
		enemy_count_changed.emit(_alive)
	else:
		effects.add_child.call_deferred(node)


func _on_enemy_died(_enemy: Enemy) -> void:
	_alive = maxi(_alive - 1, 0)
	enemy_count_changed.emit(_alive)
	if _alive == 0 and not is_cleared:
		is_cleared = true
		_set_doors_open(true)
		_set_block_exit_active(data.type == RoomData.Type.BOSS)
		cleared.emit()


func _set_doors_open(value: bool) -> void:
	for door: Door in doors.get_children():
		door.set_open(value)


## Color de identidad de la materia (GDD 13: cada materia tiene su identidad visual).
func set_tint(color: Color) -> void:
	tiles.modulate = color


func _set_block_exit_active(value: bool) -> void:
	block_exit.visible = value
	block_exit.set_deferred("monitoring", value)


func _on_door_player_exited(dir: Vector2i) -> void:
	if is_cleared:
		door_exited.emit(dir)


func _on_block_exit_body_entered(body: Node2D) -> void:
	if is_cleared and body is Player:
		block_exit_reached.emit()
