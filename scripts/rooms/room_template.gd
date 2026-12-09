class_name RoomTemplate
extends Resource
## Plantilla de habitación diseñada a mano como texto (20 columnas × 10 filas).
## Se edita en el Inspector. Leyenda:
##   #  pared        .  suelo        D  pupitre (obstáculo)
##   E  aparición de enemigo (suelo). Qué enemigo sale lo decide la partida según la distancia.
##   B  posición del jefe (solo en plantillas de Aula de parciales)
## Las puertas se abren solas en el centro de cada lado si la sala tiene conexión;
## por eso el borde debe ser pared y las casillas frente a las puertas, suelo.

const WIDTH := 20
const HEIGHT := 10

@export var display_name: String = "Salón de clases"
@export var room_type: RoomData.Type = RoomData.Type.COMBAT
@export_multiline var layout: String = ""


func get_rows() -> PackedStringArray:
	var rows := PackedStringArray()
	for line in layout.strip_edges().split("\n"):
		rows.append(line.strip_edges())
	return rows


func get_char(x: int, y: int) -> String:
	var rows := get_rows()
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return "#"
	return rows[y][x]


## Devuelve los errores de la plantilla (vacío = correcta).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var rows := get_rows()
	if rows.size() != HEIGHT:
		errors.append("%s: tiene %d filas (deben ser %d)" % [resource_path, rows.size(), HEIGHT])
		return errors
	for y in HEIGHT:
		if rows[y].length() != WIDTH:
			errors.append("%s: la fila %d tiene %d columnas (deben ser %d)" % [resource_path, y, rows[y].length(), WIDTH])
	if not errors.is_empty():
		return errors
	for y in HEIGHT:
		for x in WIDTH:
			var c := rows[y][x]
			if not c in ["#", ".", "D", "E", "B"]:
				errors.append("%s: carácter desconocido '%s' en (%d, %d)" % [resource_path, c, x, y])
			var border := x == 0 or y == 0 or x == WIDTH - 1 or y == HEIGHT - 1
			if border and c != "#":
				errors.append("%s: el borde debe ser pared en (%d, %d)" % [resource_path, x, y])
	# Casillas que deben quedar libres frente a cada puerta (entrada del jugador).
	for cell in Room.door_clearance_cells():
		if rows[cell.y][cell.x] != ".":
			errors.append("%s: la casilla (%d, %d) frente a una puerta debe ser '.'" % [resource_path, cell.x, cell.y])
	# El centro queda libre para la recompensa y la salida del bloque.
	for cell in [Vector2i(9, 4), Vector2i(10, 4), Vector2i(9, 5), Vector2i(10, 5)]:
		if rows[cell.y][cell.x] != ".":
			errors.append("%s: el centro (%d, %d) debe ser '.' (ahí aparece la recompensa)" % [resource_path, cell.x, cell.y])
	return errors
