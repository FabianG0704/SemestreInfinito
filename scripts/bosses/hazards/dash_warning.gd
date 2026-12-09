class_name DashWarning
extends Node2D
## Aviso de la Barrida: una franja roja que muestra por dónde pasará el
## Guardián. Solo es visual; desaparece sola.

var direction: Vector2 = Vector2.RIGHT
var length: float = 300.0
var width: float = 40.0
var warn_time: float = 0.75
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= warn_time:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := clampf(_time / warn_time, 0.0, 1.0)
	var side := direction.orthogonal() * width / 2.0
	var end := direction * length
	var poly := PackedVector2Array([side, end + side, end - side, -side])
	draw_colored_polygon(poly, Color(1.0, 0.3, 0.3, 0.12 + 0.2 * t))
	draw_line(side, end + side, Color(1.0, 0.35, 0.35, 0.8), 1.0)
	draw_line(-side, end - side, Color(1.0, 0.35, 0.35, 0.8), 1.0)
	# Flechas que avanzan por la franja.
	for i in 4:
		var p := direction * fmod(length * (i / 4.0 + t * 0.5), length)
		draw_line(p - direction * 8.0 + direction.orthogonal() * 6.0, p, Color(1, 0.5, 0.5, 0.9), 2.0)
		draw_line(p - direction * 8.0 - direction.orthogonal() * 6.0, p, Color(1, 0.5, 0.5, 0.9), 2.0)
