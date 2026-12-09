class_name FloorLayout
extends RefCounted
## Resultado del generador: el grafo de salas de un bloque académico.

var seed_value: int = 0
var rooms: Dictionary = {}  # Vector2i -> RoomData
var start_cell: Vector2i = Vector2i.ZERO
var boss_cell: Vector2i = Vector2i.ZERO
## Cuántos intentos necesitó el generador (1 = a la primera).
var attempts: int = 0
var used_fallback: bool = false


func get_room(cell: Vector2i) -> RoomData:
	return rooms.get(cell)


func room_count() -> int:
	return rooms.size()


## Distancias BFS desde el inicio siguiendo solo puertas.
func compute_distances() -> Dictionary:
	var dist := {start_cell: 0}
	var queue: Array[Vector2i] = [start_cell]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		var room: RoomData = rooms[cell]
		for dir in room.connections:
			var next: Vector2i = cell + dir
			if rooms.has(next) and not dist.has(next):
				dist[next] = dist[cell] + 1
				queue.append(next)
	return dist


## Camino más corto (lista de celdas) entre dos salas, o vacío si no existe.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var previous := {from: from}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell == to:
			break
		for dir in rooms[cell].connections:
			var next: Vector2i = cell + dir
			if rooms.has(next) and not previous.has(next):
				previous[next] = cell
				queue.append(next)
	var path: Array[Vector2i] = []
	if not previous.has(to):
		return path
	var current := to
	while current != from:
		path.push_front(current)
		current = previous[current]
	path.push_front(from)
	return path


## Comprueba todas las reglas del GDD (sección 19.4, paso 4). Devuelve los errores encontrados.
func validate(min_rooms: int, max_rooms: int) -> PackedStringArray:
	var errors := PackedStringArray()
	if rooms.size() < min_rooms or rooms.size() > max_rooms:
		errors.append("Cantidad de salas fuera de rango: %d" % rooms.size())
	if not rooms.has(start_cell):
		errors.append("No existe la sala inicial")
		return errors
	if not rooms.has(boss_cell) or start_cell == boss_cell:
		errors.append("Sala del jefe inválida")
		return errors
	for cell: Vector2i in rooms:
		var room: RoomData = rooms[cell]
		for dir in room.connections:
			if not dir in RoomData.DIRECTIONS:
				errors.append("Dirección inválida en %s" % cell)
				continue
			var other: RoomData = rooms.get(cell + dir)
			if other == null:
				errors.append("Puerta de %s lleva a una sala inexistente" % cell)
			elif not other.has_connection(-dir):
				errors.append("Puerta de %s no es bidireccional" % cell)
	var dist := compute_distances()
	if dist.size() != rooms.size():
		errors.append("Hay salas inaccesibles (%d de %d alcanzables)" % [dist.size(), rooms.size()])
	if rooms[boss_cell].connections.size() != 1:
		errors.append("La sala del jefe debe tener una sola puerta")
	if dist.get(boss_cell, 0) < 2:
		errors.append("La sala del jefe está demasiado cerca del inicio")
	for cell: Vector2i in rooms:
		var room: RoomData = rooms[cell]
		if room.is_special() and room.connections.size() != 1:
			errors.append("La sala especial %s debe tener una sola puerta" % cell)
	return errors


## Cuántas salas de cada tipo hay (útil para pruebas y depuración).
func count_type(type: RoomData.Type) -> int:
	var total := 0
	for cell: Vector2i in rooms:
		if rooms[cell].type == type:
			total += 1
	return total


## Dibujo del mapa en texto, útil para la consola y las pruebas.
## S = inicio, B = jefe, C = combate, L = biblioteca, T = cafetería (tienda).
func to_ascii() -> String:
	var min_c := Vector2i(1 << 20, 1 << 20)
	var max_c := -min_c
	for cell: Vector2i in rooms:
		min_c = Vector2i(mini(min_c.x, cell.x), mini(min_c.y, cell.y))
		max_c = Vector2i(maxi(max_c.x, cell.x), maxi(max_c.y, cell.y))
	var lines := PackedStringArray()
	for y in range(min_c.y, max_c.y + 1):
		var row := ""
		var below := ""
		for x in range(min_c.x, max_c.x + 1):
			var room: RoomData = rooms.get(Vector2i(x, y))
			if room == null:
				row += "    "
				below += "    "
				continue
			var letter := "C"
			if room.type == RoomData.Type.START:
				letter = "S"
			elif room.type == RoomData.Type.BOSS:
				letter = "B"
			elif room.type == RoomData.Type.LIBRARY:
				letter = "L"
			elif room.type == RoomData.Type.SHOP:
				letter = "T"
			row += "[" + letter + "]"
			row += "-" if room.has_connection(Vector2i.RIGHT) else " "
			below += " | " if room.has_connection(Vector2i.DOWN) else "   "
			below += " "
		lines.append(row.rstrip(" "))
		if y < max_c.y:
			lines.append(below.rstrip(" "))
	return "\n".join(lines)
