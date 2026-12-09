class_name FlaskLob
extends Node2D
## "Proyectil parabólico" (El Experimentalista): un matraz vuela en arco
## desde el jefe hasta un punto marcado en el suelo y estalla al caer.
## La marca (círculo) aparece desde el lanzamiento: hay `flight_time`
## segundos para salir de ella. Solo daña al caer.

@export var radius: float = 28.0
@export var flight_time: float = 1.1
@export var peak: float = 70.0
@export var damage: int = 1

var from: Vector2 = Vector2.ZERO
var to: Vector2 = Vector2.ZERO
var target: Node2D
var landed: bool = false
var hit: bool = false
var _time: float = 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if not landed and _time >= flight_time:
		landed = true
		if is_instance_valid(target) and target.has_method("take_hit"):
			var p := (get_parent() as Node2D).to_local(target.global_position) if get_parent() is Node2D else target.global_position
			if p.distance_to(to) <= radius + 6.0:
				hit = target.take_hit(damage, Vector2.ZERO)
	if _time >= flight_time + 0.35:
		queue_free()


func _draw() -> void:
	var offset := -position  # dibujamos en coordenadas de la sala
	if not landed:
		var t := _time / flight_time
		draw_circle(offset + to, radius * (0.3 + 0.7 * t), Color(0.6, 1.0, 0.4, 0.12 + 0.18 * t))
		draw_arc(offset + to, radius, 0.0, TAU, 28, Color(0.6, 1.0, 0.4, 0.5 + 0.4 * t), 1.5)
		var p := from.lerp(to, t) + Vector2(0, -peak * 4.0 * t * (1.0 - t))
		var flask := PackedVector2Array([Vector2(-3, -6), Vector2(3, -6), Vector2(3, -2), Vector2(6, 5), Vector2(-6, 5), Vector2(-3, -2)])
		var xf := Transform2D(t * 8.0, offset + p)
		draw_colored_polygon(xf * flask, Color(0.75, 0.95, 1.0))
		draw_circle(offset + p + Vector2(0, 2).rotated(t * 8.0), 3.0, Color(0.5, 1.0, 0.35))
		return
	var k := clampf((_time - flight_time) / 0.35, 0.0, 1.0)
	draw_circle(offset + to, radius * (0.6 + 0.4 * k), Color(0.5, 1.0, 0.35, 0.6 * (1.0 - k)))
	draw_arc(offset + to, radius, 0.0, TAU, 28, Color(0.8, 1.0, 0.6, 1.0 - k), 2.0)
