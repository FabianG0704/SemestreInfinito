class_name ArenaTilt
extends Node2D
## "Inversión del campo gravitacional" (El Experimentalista, GDD 6.4): la
## gravedad de toda la sala apunta hacia un lado y te arrastra; después se
## invierte. Flechas grandes avisan antes de cada tramo. El empuje siempre
## es menor que tu velocidad (y el jugador lo limita al 60 %).

signal finished

@export var strength: float = 55.0
@export var warn_time: float = 0.9
@export var hold_time: float = 2.4
@export var flip_warn: float = 0.6

var direction: Vector2 = Vector2.RIGHT
var target: Node2D
var area := Rect2(32, 32, 576, 256)
var _time: float = 0.0


func total_time() -> float:
	return warn_time + hold_time + flip_warn + hold_time


## Dirección actual del empuje (ZERO durante los avisos).
func current_push_dir() -> Vector2:
	if _time < warn_time:
		return Vector2.ZERO
	if _time < warn_time + hold_time:
		return direction
	if _time < warn_time + hold_time + flip_warn:
		return Vector2.ZERO
	if _time < total_time():
		return -direction
	return Vector2.ZERO


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var dir := current_push_dir()
	if dir != Vector2.ZERO and is_instance_valid(target) and target.has_method("add_push"):
		target.add_push(dir * strength)
	if _time >= total_time():
		finished.emit()
		queue_free()


func _draw() -> void:
	var dir := current_push_dir()
	var showing := dir
	var alpha := 0.35
	if dir == Vector2.ZERO:  # aviso: flechas parpadeando hacia donde empujará
		showing = direction if _time < warn_time else -direction
		alpha = 0.6 if int(_time * 8.0) % 2 == 0 else 0.2
	var col := Color(1.0, 0.75, 0.3, alpha)
	var shift := fmod(_time * 40.0, 64.0) if dir != Vector2.ZERO else 0.0
	for gx in range(0, 9):
		for gy in range(0, 4):
			var c := area.position + Vector2(32 + gx * 64, 32 + gy * 64) + showing * shift
			if not area.has_point(c):
				continue
			var side := showing.orthogonal() * 6.0
			draw_line(c - showing * 8.0, c + showing * 8.0, col, 2.0)
			draw_line(c + showing * 8.0, c + showing * 2.0 + side, col, 2.0)
			draw_line(c + showing * 8.0, c + showing * 2.0 - side, col, 2.0)
