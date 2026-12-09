class_name CodeWall
extends Node2D
## "Barrido de código" (El Arquitecto): una fila de proyectiles que cruza la
## sala de arriba abajo (o de abajo arriba) con UN hueco, como una línea de
## código a la que le falta un punto y coma.
## Primero se ve el aviso: la fila en rojo tenue y el hueco en verde. Después
## salen los proyectiles. El jefe elige el hueco de forma que siempre puedas
## llegar a tiempo (ver ElArquitecto._code_sweep).

const ENEMY_PROJECTILE := preload("res://scenes/enemies/enemy_projectile.tscn")

@export var warn_time: float = 1.0
@export var speed: float = 60.0
@export var spacing: float = 20.0
@export var gap_width: float = 88.0

## Límites horizontales de la fila y altura de salida (local a la sala).
var left: float = 40.0
var right: float = 600.0
var start_y: float = 44.0
## +1 = baja, -1 = sube.
var direction: float = 1.0
var gap_center: float = 320.0
## Distancia que recorre la fila antes de desaparecer.
var travel: float = 250.0
var fired: bool = false
var _time: float = 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	if not fired and _time >= warn_time:
		fired = true
		_fire()
	if _time >= warn_time + travel / speed + 0.2:
		queue_free()
	queue_redraw()


func is_in_gap(x: float) -> bool:
	return absf(x - gap_center) <= gap_width / 2.0


func _fire() -> void:
	var x := left
	while x <= right:
		if not is_in_gap(x):
			var shot: Projectile = ENEMY_PROJECTILE.instantiate()
			shot.setup(Vector2(0, direction), speed, 1, travel)
			shot.position = Vector2(x, start_y)
			get_parent().add_child(shot)
		x += spacing


func _draw() -> void:
	if fired:
		return
	var pulse := 0.3 + 0.3 * sin(_time * 20.0)
	draw_line(Vector2(left, start_y), Vector2(gap_center - gap_width / 2.0, start_y), Color(1, 0.3, 0.45, pulse), 3.0)
	draw_line(Vector2(gap_center + gap_width / 2.0, start_y), Vector2(right, start_y), Color(1, 0.3, 0.45, pulse), 3.0)
	# El hueco: zona segura marcada en verde, con una flecha hacia donde avanza la fila.
	var gap_rect := Rect2(gap_center - gap_width / 2.0, start_y - 6.0, gap_width, 12.0)
	draw_rect(gap_rect, Color(0.3, 1.0, 0.55, 0.35))
	draw_rect(gap_rect, Color(0.3, 1.0, 0.55, 0.9), false, 1.0)
	var tip := Vector2(gap_center, start_y + direction * 18.0)
	draw_line(Vector2(gap_center, start_y), tip, Color(0.3, 1.0, 0.55, 0.9), 2.0)
