class_name Minimap
extends Control
## "Horario académico": minimapa del bloque. Muestra las salas visitadas y las
## salas vecinas descubiertas (a las que lleva una puerta de una sala visitada).

const COLOR_BG := Color(0.04, 0.04, 0.08, 0.75)
const COLOR_CURRENT := Color(0.95, 0.95, 1.0)
const COLOR_VISITED := Color(0.5, 0.53, 0.66)
const COLOR_KNOWN := Color(0.22, 0.24, 0.32)
const COLOR_BOSS := Color(0.86, 0.22, 0.27)
const COLOR_LINK := Color(0.4, 0.42, 0.52)
const COLOR_LIBRARY := Color(0.38, 0.6, 1.0)
const COLOR_SHOP := Color(1.0, 0.62, 0.25)
const MAX_STEP := 16.0

var _layout: FloorLayout
var _visited: Dictionary = {}
var _current: Vector2i = Vector2i.ZERO


func show_floor(layout: FloorLayout, visited: Dictionary, current: Vector2i) -> void:
	_layout = layout
	_visited = visited
	_current = current
	queue_redraw()


## Salas que el jugador conoce: visitadas + vecinas conectadas.
func get_known_cells() -> Array[Vector2i]:
	var known: Array[Vector2i] = []
	if _layout == null:
		return known
	for cell: Vector2i in _visited:
		if not cell in known:
			known.append(cell)
		for dir in _layout.get_room(cell).connections:
			if not (cell + dir) in known:
				known.append(cell + dir)
	return known


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BG)
	var known := get_known_cells()
	if known.is_empty():
		return
	var min_c := known[0]
	var max_c := known[0]
	for cell in known:
		min_c = Vector2i(mini(min_c.x, cell.x), mini(min_c.y, cell.y))
		max_c = Vector2i(maxi(max_c.x, cell.x), maxi(max_c.y, cell.y))
	var cols := max_c.x - min_c.x + 1
	var rows := max_c.y - min_c.y + 1
	var step := minf(MAX_STEP, minf((size.x - 8.0) / cols, (size.y - 8.0) / rows))
	var cell_size := Vector2(step * 0.75, step * 0.55)
	var origin := (size - Vector2(cols, rows) * step) / 2.0

	var centers := {}
	for cell in known:
		centers[cell] = origin + (Vector2(cell - min_c) + Vector2(0.5, 0.5)) * step
	# Pasillos entre salas visitadas y sus vecinas
	for cell: Vector2i in _visited:
		for dir in _layout.get_room(cell).connections:
			draw_line(centers[cell], centers[cell + dir], COLOR_LINK, 1.0)
	for cell in known:
		var color := COLOR_KNOWN
		if cell == _current:
			color = COLOR_CURRENT
		elif _visited.has(cell):
			color = COLOR_VISITED
		var rect := Rect2(centers[cell] - cell_size / 2.0, cell_size)
		draw_rect(rect, color)
		var room_type := _layout.get_room(cell).type
		if room_type == RoomData.Type.LIBRARY or room_type == RoomData.Type.SHOP:
			var mark := COLOR_LIBRARY if room_type == RoomData.Type.LIBRARY else COLOR_SHOP
			draw_rect(rect.grow(-2.0), mark if cell != _current else COLOR_CURRENT)
			draw_rect(rect, mark, false, 1.0)
		if room_type == RoomData.Type.BOSS:
			draw_rect(rect.grow(-1.0), COLOR_BOSS if cell != _current else COLOR_CURRENT)
			draw_rect(rect, COLOR_BOSS, false, 1.0)
