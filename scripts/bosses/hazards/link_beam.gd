class_name LinkBeam
extends Node2D
## "Rayo entre nodos" (El Nodo Maestro): una línea parpadeante avisa del
## enlace y luego se vuelve un rayo eléctrico que daña a quien lo toque.
## Si uno de los extremos es un nodo y lo destruyes durante el aviso, el
## enlace se cae y el rayo no llega a dispararse.

@export var warn_time: float = 0.9
@export var active_time: float = 0.5
@export var width: float = 8.0
@export var damage: int = 1

## Extremos en coordenadas de la sala.
var a: Vector2 = Vector2.ZERO
var b: Vector2 = Vector2.ZERO
## Nodos opcionales que sostienen el enlace (si mueren antes del rayo, se cancela).
var a_node: Node2D
var b_node: Node2D
var target: Node2D
var hits: int = 0
var cancelled: bool = false
var _time: float = 0.0
var _has_anchor_a := false
var _has_anchor_b := false


func _ready() -> void:
	_has_anchor_a = a_node != null
	_has_anchor_b = b_node != null


func is_active() -> bool:
	return _time >= warn_time and _time < warn_time + active_time


func distance_to_beam(p: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)


func _anchors_alive() -> bool:
	if _has_anchor_a and (not is_instance_valid(a_node) or a_node.is_queued_for_deletion()):
		return false
	if _has_anchor_b and (not is_instance_valid(b_node) or b_node.is_queued_for_deletion()):
		return false
	return true


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time < warn_time and not _anchors_alive():
		cancelled = true
		queue_free()
		return
	if _time >= warn_time + active_time:
		queue_free()
		return
	if is_active() and is_instance_valid(target) and target.has_method("take_hit"):
		var p := (get_parent() as Node2D).to_local(target.global_position) if get_parent() is Node2D else target.global_position
		if distance_to_beam(p) <= width / 2.0 + 9.0 and target.take_hit(damage, (b - a).orthogonal().normalized()):
			hits += 1


func _draw() -> void:
	var off := -position
	if _time < warn_time:
		var t := _time / warn_time
		var on := int(_time * 14.0) % 2 == 0
		draw_line(off + a, off + b, Color(1.0, 0.85, 0.3, (0.25 + 0.5 * t) if on else 0.15), 1.0 + t)
		return
	# Rayo: una línea quebrada que cambia cada fotograma.
	var pts := PackedVector2Array()
	var n := maxi(int(a.distance_to(b) / 14.0), 2)
	var normal := (b - a).orthogonal().normalized()
	for i in n + 1:
		var k := float(i) / n
		var jitter := 0.0 if i == 0 or i == n else randf_range(-4.0, 4.0)
		pts.append(off + a.lerp(b, k) + normal * jitter)
	draw_line(off + a, off + b, Color(1.0, 0.9, 0.4, 0.35), width)
	draw_polyline(pts, Color(1.0, 1.0, 0.85), 2.0)
