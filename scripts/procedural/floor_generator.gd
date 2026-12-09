class_name FloorGenerator
extends RefCounted
## Genera el grafo de salas de un bloque académico a partir de una semilla.
## Misma semilla + mismos parámetros = mismo mapa (útil para depurar y probar).
##
## Estrategia (GDD, sección 19.4):
##   1. Ruta principal sin cruces desde el inicio; su última sala es la del jefe.
##   2. Ramas opcionales desde salas existentes hasta llegar a la cantidad objetivo.
##   3. Validar (conectividad, puertas bidireccionales, cantidad, jefe en un extremo).
##   4. Si falla, reintentar; tras MAX_ATTEMPTS usar un mapa lineal seguro.

const MAX_ATTEMPTS := 50

var min_rooms: int = 5
var max_rooms: int = 8
## Número de plantillas de combate disponibles (para elegir variantes).
var combat_variants: int = 1
## Salas especiales que se añaden como extremos (Fase 5): se alternan
## Biblioteca y Cafetería. No cuentan para min_rooms/max_rooms.
var special_rooms: int = 0

const SPECIAL_TYPES: Array[RoomData.Type] = [RoomData.Type.LIBRARY, RoomData.Type.SHOP]

var _rng := RandomNumberGenerator.new()


func generate(seed_value: int) -> FloorLayout:
	_rng.seed = seed_value
	for attempt in MAX_ATTEMPTS:
		var layout := _try_generate()
		if layout == null or not layout.validate(min_rooms, max_rooms).is_empty():
			continue
		if special_rooms > 0 and not _add_special_rooms(layout):
			continue
		if not layout.validate(min_rooms + special_rooms, max_rooms + special_rooms).is_empty():
			continue
		layout.seed_value = seed_value
		layout.attempts = attempt + 1
		return layout
	var fallback := _linear_fallback()
	if special_rooms > 0:
		_add_special_rooms(fallback)
	fallback.seed_value = seed_value
	fallback.attempts = MAX_ATTEMPTS
	fallback.used_fallback = true
	return fallback


func _try_generate() -> FloorLayout:
	var layout := FloorLayout.new()
	var order: Array[Vector2i] = []  # orden de creación (determinista)
	var target := _rng.randi_range(min_rooms, max_rooms)
	var main_length := clampi(ceili(target * 0.6), 3, target)

	_add_room(layout, order, Vector2i.ZERO)
	# 1. Ruta principal
	while order.size() < main_length:
		var current: Vector2i = order.back()
		var options: Array[Vector2i] = []
		for dir in RoomData.DIRECTIONS:
			if not layout.rooms.has(current + dir):
				options.append(dir)
		if options.is_empty():
			return null  # se encerró: reintentar
		var dir: Vector2i = options[_rng.randi_range(0, options.size() - 1)]
		_add_room(layout, order, current + dir)
		_connect(layout, current, current + dir)
	layout.start_cell = order[0]
	layout.boss_cell = order.back()

	# 2. Ramas opcionales (nunca desde la sala del jefe, que queda como extremo)
	var tries := 0
	while order.size() < target and tries < 200:
		tries += 1
		var from: Vector2i = order[_rng.randi_range(0, order.size() - 1)]
		if from == layout.boss_cell:
			continue
		var dir: Vector2i = RoomData.DIRECTIONS[_rng.randi_range(0, 3)]
		var to := from + dir
		if layout.rooms.has(to):
			continue
		_add_room(layout, order, to)
		_connect(layout, from, to)
	if order.size() < target:
		return null

	# 3. Tipos, variantes y distancias
	var dist := layout.compute_distances()
	for cell in order:
		var room: RoomData = layout.rooms[cell]
		room.distance = dist.get(cell, -1)
		if cell == layout.start_cell:
			room.type = RoomData.Type.START
		elif cell == layout.boss_cell:
			room.type = RoomData.Type.BOSS
		else:
			room.type = RoomData.Type.COMBAT
			room.variant = _rng.randi_range(0, maxi(combat_variants, 1) - 1)
	return layout


func _add_room(layout: FloorLayout, order: Array[Vector2i], cell: Vector2i) -> void:
	layout.rooms[cell] = RoomData.new(cell)
	order.append(cell)


func _connect(layout: FloorLayout, a: Vector2i, b: Vector2i) -> void:
	var dir := b - a
	layout.rooms[a].connections.append(dir)
	layout.rooms[b].connections.append(-dir)


## Cuelga las salas especiales de salas normales (nunca del jefe), en casillas
## libres, con una sola puerta. Devuelve false si no encontró sitio.
func _add_special_rooms(layout: FloorLayout) -> bool:
	var hosts: Array[Vector2i] = []
	for cell: Vector2i in layout.rooms:
		if cell != layout.boss_cell:
			hosts.append(cell)
	for i in special_rooms:
		var placed := false
		for tries in 100:
			var from: Vector2i = hosts[_rng.randi_range(0, hosts.size() - 1)]
			var dir: Vector2i = RoomData.DIRECTIONS[_rng.randi_range(0, 3)]
			var to := from + dir
			if layout.rooms.has(to):
				continue
			var room := RoomData.new(to)
			room.type = SPECIAL_TYPES[i % SPECIAL_TYPES.size()]
			room.distance = layout.rooms[from].distance + 1
			layout.rooms[to] = room
			_connect(layout, from, to)
			placed = true
			break
		if not placed:
			return false
	return true


## Alternativa segura: una línea recta hacia arriba.
func _linear_fallback() -> FloorLayout:
	var layout := FloorLayout.new()
	var order: Array[Vector2i] = []
	var count := maxi(min_rooms, 3)
	for i in count:
		_add_room(layout, order, Vector2i(0, -i))
		if i > 0:
			_connect(layout, Vector2i(0, -(i - 1)), Vector2i(0, -i))
	layout.start_cell = order[0]
	layout.boss_cell = order.back()
	var dist := layout.compute_distances()
	for cell in order:
		var room: RoomData = layout.rooms[cell]
		room.distance = dist[cell]
		room.type = RoomData.Type.COMBAT
	layout.rooms[layout.start_cell].type = RoomData.Type.START
	layout.rooms[layout.boss_cell].type = RoomData.Type.BOSS
	return layout
