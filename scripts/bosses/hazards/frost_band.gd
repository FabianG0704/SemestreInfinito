class_name FrostBand
extends Node2D
## "Invierno académico" (El Mariscal, fase 2): una franja junto a una pared
## se congela. Primero avisa (escarcha que crece); después queda helada hasta
## que el jefe la derrite, y hace daño a quien la pise. Reduce el espacio
## seguro, pero el jefe nunca congela más de dos lados.

@export var warn_time: float = 1.2
@export var damage: int = 1

## Zona en coordenadas de la sala.
var rect: Rect2 = Rect2(32, 32, 64, 256)
var target: Node2D
var hits: int = 0
var melting: bool = false
var _time: float = 0.0
var _melt_left: float = 0.0


func is_frozen() -> bool:
	return _time >= warn_time and not melting


func melt() -> void:
	melting = true
	_melt_left = 0.5


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if melting:
		_melt_left -= delta
		if _melt_left <= 0.0:
			queue_free()
		return
	if is_frozen() and is_instance_valid(target) and target.has_method("take_hit"):
		var p := (get_parent() as Node2D).to_local(target.global_position) if get_parent() is Node2D else target.global_position
		if rect.has_point(p) and target.take_hit(damage, rect.get_center().direction_to(p)):
			hits += 1


func _draw() -> void:
	var r := Rect2(rect.position - position, rect.size)
	if melting:
		draw_rect(r, Color(0.7, 0.9, 1.0, 0.4 * _melt_left / 0.5))
		return
	if _time < warn_time:
		var t := _time / warn_time
		draw_rect(r, Color(0.7, 0.9, 1.0, 0.08 + 0.15 * t))
		draw_rect(r, Color(0.8, 0.95, 1.0, 0.4 + 0.5 * t), false, 1.5)
		return
	draw_rect(r, Color(0.65, 0.85, 1.0, 0.55))
	draw_rect(r, Color(0.9, 0.98, 1.0, 0.9), false, 2.0)
	# Grietas del hielo.
	var step := 24.0
	var x := r.position.x + 6.0
	while x < r.end.x:
		var y := r.position.y + fmod(x * 7.0, step)
		while y < r.end.y - 8.0:
			draw_line(Vector2(x, y), Vector2(x + 6, y + 5), Color(1, 1, 1, 0.6), 1.0)
			y += step
		x += step
