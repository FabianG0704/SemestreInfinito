class_name Explosion
extends Node2D
## Efecto visual de explosión: un círculo que se expande y se desvanece.
## Solo es visual; el daño lo calcula quien explota.

@export var radius: float = 56.0
@export var duration: float = 0.3
@export var color: Color = Color(1.0, 0.55, 0.2)

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= duration:
		queue_free()


func _draw() -> void:
	var t := clampf(_time / duration, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * (0.4 + 0.6 * t), Color(color.r, color.g, color.b, 0.55 * (1.0 - t)))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color.lightened(0.4).r, color.lightened(0.4).g, color.lightened(0.4).b, 1.0 - t), 2.0)
