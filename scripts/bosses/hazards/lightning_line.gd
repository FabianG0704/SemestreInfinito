class_name LightningLine
extends Node2D
## Rayo en línea recta. Primero se ve una línea fina de aviso; después cae el
## rayo y daña al objetivo si está sobre la línea. Luego desaparece.

@export var warn_time: float = 0.9
@export var active_time: float = 0.25
@export var width: float = 10.0
@export var damage: int = 1

var from: Vector2 = Vector2.ZERO
var to: Vector2 = Vector2.ZERO
var target: Node2D
var has_hit: bool = false
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func is_active() -> bool:
	return _time >= warn_time and _time < warn_time + active_time


func _physics_process(delta: float) -> void:
	_time += delta
	if is_active() and not has_hit and is_instance_valid(target):
		var local := to_local(target.global_position)
		var closest := Geometry2D.get_closest_point_to_segment(local, from, to)
		if local.distance_to(closest) <= width / 2.0 + 8.0 and target.has_method("take_hit"):
			has_hit = target.take_hit(damage, Vector2.ZERO)
	if _time >= warn_time + active_time:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _time < warn_time:
		var pulse := 0.35 + 0.35 * sin(_time * 25.0)
		draw_line(from, to, Color(1.0, 0.95, 0.4, pulse), 1.0 + 2.0 * (_time / warn_time))
		return
	# Rayo: línea quebrada con pequeñas desviaciones
	var points := PackedVector2Array()
	var segments := maxi(4, int(from.distance_to(to) / 16.0))
	var normal := (to - from).orthogonal().normalized()
	for i in segments + 1:
		var p := from.lerp(to, float(i) / segments)
		if i > 0 and i < segments:
			p += normal * _rng.randf_range(-4.0, 4.0)
		points.append(p)
	draw_polyline(points, Color(0.55, 0.9, 1.0, 0.6), width)
	draw_polyline(points, Color(1, 1, 1, 1), width * 0.35)
