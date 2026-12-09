class_name EnergyBall
extends Node2D
## "Balón de energía" (El Guardián del Registro): rebota contra paredes y
## obstáculos de la sala. Aparece poco a poco (inofensivo durante el aviso)
## y siempre es más lento que el jugador.

@export var radius: float = 9.0
@export var warn_time: float = 0.5
@export var lifetime: float = 6.0
@export var damage: int = 1

var velocity: Vector2 = Vector2.ZERO
var target: Node2D
## La sala (para saber dónde hay paredes). Si es null, rebota en `bounds`.
var arena: Node2D
var bounds := Rect2(32, 32, 576, 256)
var bounces: int = 0
var hits: int = 0
var _time: float = 0.0


func is_dangerous() -> bool:
	return _time >= warn_time


func _physics_process(delta: float) -> void:
	_time += delta
	if _time >= lifetime:
		queue_free()
		return
	queue_redraw()
	if not is_dangerous():
		return
	_move_axis(Vector2(velocity.x * delta, 0.0))
	_move_axis(Vector2(0.0, velocity.y * delta))
	rotation += velocity.x * delta * 0.05
	if is_instance_valid(target) and target.has_method("take_hit"):
		if global_position.distance_to(target.global_position) <= radius + 9.0:
			if target.take_hit(damage, velocity.normalized()):
				hits += 1


## Avanza en un eje; si el borde del balón entraría en un obstáculo, rebota.
func _move_axis(step: Vector2) -> void:
	if step == Vector2.ZERO:
		return
	var next := position + step
	var edge := next + step.normalized() * radius
	if _blocked(edge):
		if step.x != 0.0:
			velocity.x = -velocity.x
		else:
			velocity.y = -velocity.y
		bounces += 1
		return
	position = next


func _blocked(p: Vector2) -> bool:
	if arena and arena.has_method("is_walkable"):
		return not arena.is_walkable(p)
	return not bounds.has_point(p)


func _draw() -> void:
	if not is_dangerous():
		var t := _time / warn_time
		draw_arc(Vector2.ZERO, radius * (2.0 - t), 0.0, TAU, 20, Color(0.5, 1.0, 0.6, 0.3 + 0.5 * t), 1.5)
		draw_circle(Vector2.ZERO, radius * t, Color(0.5, 1.0, 0.6, 0.35))
		return
	var fade := clampf((lifetime - _time) / 0.5, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius + 3.0, Color(0.6, 0.8, 1.0, 0.25 * fade))
	draw_circle(Vector2.ZERO, radius, Color(0.97, 0.97, 0.95, fade))
	# Parches del balón: un pentágono y cinco líneas.
	var pent := PackedVector2Array()
	for i in 5:
		pent.append(Vector2.RIGHT.rotated(TAU * i / 5.0 - PI / 2.0) * radius * 0.42)
	draw_colored_polygon(pent, Color(0.08, 0.08, 0.1, fade))
	for i in 5:
		var a := Vector2.RIGHT.rotated(TAU * i / 5.0 - PI / 2.0)
		draw_line(a * radius * 0.42, a * radius, Color(0.08, 0.08, 0.1, fade), 1.0)
