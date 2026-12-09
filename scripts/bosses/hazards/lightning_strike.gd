class_name LightningStrike
extends Node2D
## Rayo que cae en un punto: círculo de aviso que se cierra y luego el impacto.

@export var radius: float = 22.0
@export var warn_time: float = 0.6
@export var active_time: float = 0.15
@export var damage: int = 1

var target: Node2D
var has_hit: bool = false
var _time: float = 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	if _time >= warn_time and not has_hit and is_instance_valid(target):
		if global_position.distance_to(target.global_position) <= radius + 8.0 and target.has_method("take_hit"):
			has_hit = target.take_hit(damage, Vector2.ZERO)
	if _time >= warn_time + active_time:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _time < warn_time:
		var t := _time / warn_time
		draw_arc(Vector2.ZERO, radius * (1.6 - 0.6 * t), 0.0, TAU, 24, Color(1, 0.95, 0.4, 0.4 + 0.5 * t), 1.5)
		draw_circle(Vector2.ZERO, radius * t, Color(1, 0.95, 0.4, 0.15))
		return
	draw_circle(Vector2.ZERO, radius, Color(0.7, 0.95, 1.0, 0.7))
	draw_line(Vector2(0, -400), Vector2.ZERO, Color(1, 1, 1), 4.0)
