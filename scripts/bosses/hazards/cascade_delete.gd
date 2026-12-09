class_name CascadeDelete
extends Node2D
## "Eliminación en cascada" (El Guardián del Registro, GDD 6.3): la sala se
## divide en franjas verticales de 2 casillas. Una de cada dos franjas se
## "borra" en cascada (de un lado al otro) y luego le toca a las otras.
## Al borrarse, una franja daña a quien esté dentro y elimina los bloques de
## datos que tenga. Siempre hay franjas seguras a 1 casilla de distancia.

signal finished

@export var warn_time: float = 1.1
@export var step_time: float = 0.12
@export var active_time: float = 0.45
@export var wave_gap: float = 0.5
@export var damage: int = 1

## Franjas: [x_inicial_casilla, x_final_casilla] de la parte interior de la sala.
var first_col: int = 1
var last_col: int = 18
var top_row: int = 1
var bottom_row: int = 8
var stripe_width: int = 2
## Paridad de la primera oleada (0 o 1) y sentido de la cascada (+1 / -1).
var parity: int = 0
var sweep: int = 1
## Número de oleadas (la segunda borra las franjas que antes eran seguras).
var waves: int = 2
var target: Node2D
var arena: Room
var hits: int = 0
var _time: float = 0.0


func stripe_count() -> int:
	return ceili(float(last_col - first_col + 1) / stripe_width)


## Columnas (en casillas) de la franja i.
func stripe_cols(i: int) -> Vector2i:
	var a := first_col + i * stripe_width
	return Vector2i(a, mini(a + stripe_width - 1, last_col))


func stripe_rect(i: int) -> Rect2:
	var cols := stripe_cols(i)
	return Rect2(cols.x * Room.TILE, top_row * Room.TILE,
			(cols.y - cols.x + 1) * Room.TILE, (bottom_row - top_row + 1) * Room.TILE)


func wave_duration() -> float:
	return warn_time + step_time * (stripe_count() - 1) + active_time


func total_duration() -> float:
	return waves * wave_duration() + (waves - 1) * wave_gap


## Franjas que borra la oleada `wave`, en el orden de la cascada.
func wave_stripes(wave: int) -> Array[int]:
	var result: Array[int] = []
	var p := (parity + wave) % 2
	for i in stripe_count():
		if i % 2 == p:
			result.append(i)
	if sweep < 0:
		result.reverse()
	return result


## Momento (desde el inicio de su oleada) en que se borra la franja k-ésima.
func _activation(k: int) -> float:
	return warn_time + step_time * k


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var wave := int(_time / (wave_duration() + wave_gap))
	var local := _time - wave * (wave_duration() + wave_gap)
	if wave < waves:
		var stripes := wave_stripes(wave)
		for k in stripes.size():
			var start := _activation(k)
			if local >= start and local < start + active_time:
				_delete(stripes[k], local - start < delta)
	if _time >= total_duration():
		finished.emit()
		queue_free()


func _delete(stripe: int, first_frame: bool) -> void:
	var rect := stripe_rect(stripe)
	if first_frame and arena:
		var cols := stripe_cols(stripe)
		for cell in arena.dynamic_blocks.duplicate():
			if cell.x >= cols.x and cell.x <= cols.y:
				arena.set_dynamic_block(cell, false)
	if is_instance_valid(target) and target.has_method("take_hit"):
		var p := arena.to_local(target.global_position) if arena else target.global_position
		if rect.has_point(p) and target.take_hit(damage, Vector2.DOWN):
			hits += 1


func _draw() -> void:
	var wave := int(_time / (wave_duration() + wave_gap))
	if wave >= waves:
		return
	var local := _time - wave * (wave_duration() + wave_gap)
	if local > wave_duration():
		return
	var stripes := wave_stripes(wave)
	for k in stripes.size():
		var rect := stripe_rect(stripes[k])
		var start := _activation(k)
		if local < start:
			var t := clampf(local / warn_time, 0.0, 1.0)
			draw_rect(rect, Color(1.0, 0.25, 0.3, 0.08 + 0.12 * t))
			draw_rect(rect, Color(1.0, 0.35, 0.4, 0.5 + 0.4 * t), false, 1.0)
		elif local < start + active_time:
			draw_rect(rect, Color(1.0, 0.3, 0.35, 0.6))
			# Filas de "registros" que se borran.
			var y := rect.position.y + 6.0
			while y < rect.end.y:
				draw_line(Vector2(rect.position.x + 4, y), Vector2(rect.end.x - 4, y), Color(1, 0.85, 0.85, 0.8), 1.0)
				y += 10.0
