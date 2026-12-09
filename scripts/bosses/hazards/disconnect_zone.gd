class_name DisconnectZone
extends Node2D
## "Zona de desconexión" (El Nodo Maestro): un círculo de «sin señal».
## Primero avisa (contorno discontinuo); luego, mientras dura, hace daño a
## quien esté dentro.

@export var radius: float = 34.0
@export var warn_time: float = 1.0
@export var active_time: float = 2.5
@export var damage: int = 1

var target: Node2D
var hits: int = 0
var _time: float = 0.0


func is_active() -> bool:
	return _time >= warn_time and _time < warn_time + active_time


func total_time() -> float:
	return warn_time + active_time


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= total_time():
		queue_free()
		return
	if is_active() and is_instance_valid(target) and target.has_method("take_hit"):
		if global_position.distance_to(target.global_position) <= radius + 4.0:
			if target.take_hit(damage, global_position.direction_to(target.global_position)):
				hits += 1


func _draw() -> void:
	if _time < warn_time:
		var t := _time / warn_time
		for i in 16:
			var a0 := TAU * i / 16.0 + _time
			draw_arc(Vector2.ZERO, radius, a0, a0 + TAU / 32.0, 4, Color(1.0, 0.4, 0.8, 0.4 + 0.5 * t), 2.0)
		draw_circle(Vector2.ZERO, radius * t, Color(1.0, 0.4, 0.8, 0.12))
		return
	draw_circle(Vector2.ZERO, radius, Color(0.35, 0.05, 0.3, 0.55))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(1.0, 0.45, 0.85), 2.0)
	# Icono de "sin señal": barras con una raya.
	for i in 3:
		var h := 4.0 + i * 4.0
		draw_rect(Rect2(Vector2(-9 + i * 7, 6 - h), Vector2(4, h)), Color(1.0, 0.6, 0.9, 0.8))
	draw_line(Vector2(-12, 8), Vector2(12, -10), Color(1.0, 0.85, 0.95), 2.0)
