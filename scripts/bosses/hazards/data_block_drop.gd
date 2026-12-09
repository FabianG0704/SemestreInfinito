class_name DataBlockDrop
extends Node2D
## "Bloques de datos" (El Guardián del Registro): marca casillas durante el
## aviso y, al terminar, las convierte en obstáculos de la sala.
## Justo antes de solidificar vuelve a comprobar cada casilla: si el jugador
## (u otra cosa) está encima, o si bloquearla encerraría a alguien, la omite.

signal placed(cells: Array[Vector2i])

var cells: Array[Vector2i] = []
var warn_time: float = 0.9
## La sala y quién decide si una casilla sigue siendo segura.
var arena: Room
var is_cell_safe: Callable
var _time: float = 0.0
var _done: bool = false


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if not _done and _time >= warn_time:
		_done = true
		var final: Array[Vector2i] = []
		for cell in cells:
			if arena == null or not arena.is_floor_cell(cell):
				continue
			if is_cell_safe.is_valid() and not is_cell_safe.call(cell, final):
				continue
			arena.set_dynamic_block(cell, true)
			final.append(cell)
		placed.emit(final)
		queue_free()


func _draw() -> void:
	var t := clampf(_time / warn_time, 0.0, 1.0)
	for cell in cells:
		var rect := Rect2(Vector2(cell) * Room.TILE + Vector2(3, 3), Vector2(Room.TILE - 6, Room.TILE - 6))
		draw_rect(rect, Color(0.4, 1.0, 0.6, 0.15 + 0.25 * t))
		draw_rect(rect, Color(0.5, 1.0, 0.7, 0.9), false, 1.5)
		# El bloque "cae": un cuadrado que se encoge hacia su casilla.
		var grow := (1.0 - t) * 10.0
		draw_rect(rect.grow(grow), Color(0.5, 1.0, 0.7, 0.4 * (1.0 - t)), false, 1.0)
