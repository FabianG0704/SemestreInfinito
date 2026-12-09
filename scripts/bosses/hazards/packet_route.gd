class_name PacketRoute
extends Node2D
## "Transmisión" (El Nodo Maestro): la ruta se ilumina y luego uno o varios
## paquetes la recorren de nodo en nodo. Tocar un paquete hace daño.
## La ruta es visible desde el principio y los paquetes son más lentos que tú.

@export var warn_time: float = 0.6
@export var speed: float = 110.0
@export var packet_radius: float = 7.0
@export var damage: int = 1
## Separación (en segundos) entre paquetes consecutivos.
@export var spacing: float = 0.7

var points: PackedVector2Array = PackedVector2Array()
var packets: int = 1
var target: Node2D
var hits: int = 0
var _time: float = 0.0


func route_length() -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total


func total_time() -> float:
	return warn_time + route_length() / speed + spacing * (packets - 1)


## Posición del paquete k (o null si no está en la ruta ahora).
func packet_position(k: int) -> Variant:
	var travelled := (_time - warn_time - spacing * k) * speed
	if travelled < 0.0 or travelled > route_length():
		return null
	for i in range(1, points.size()):
		var seg := points[i - 1].distance_to(points[i])
		if travelled <= seg:
			return points[i - 1].lerp(points[i], travelled / maxf(seg, 0.001))
		travelled -= seg
	return points[points.size() - 1]


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= total_time():
		queue_free()
		return
	if not is_instance_valid(target) or not target.has_method("take_hit"):
		return
	var p := (get_parent() as Node2D).to_local(target.global_position) if get_parent() is Node2D else target.global_position
	for k in packets:
		var pos: Variant = packet_position(k)
		if pos != null and p.distance_to(pos) <= packet_radius + 9.0:
			if target.take_hit(damage, p - pos):
				hits += 1


func _draw() -> void:
	var off := -position
	var alpha := 0.25 + 0.35 * clampf(_time / warn_time, 0.0, 1.0)
	for i in range(1, points.size()):
		draw_dashed_line(off + points[i - 1], off + points[i], Color(0.4, 1.0, 0.95, alpha), 1.5, 6.0)
	for k in packets:
		var pos: Variant = packet_position(k)
		if pos == null:
			continue
		var c: Vector2 = off + pos
		draw_rect(Rect2(c - Vector2(packet_radius, packet_radius * 0.7), Vector2(packet_radius * 2, packet_radius * 1.4)), Color(0.35, 1.0, 0.9))
		draw_rect(Rect2(c - Vector2(packet_radius, packet_radius * 0.7), Vector2(packet_radius * 2, packet_radius * 1.4)), Color(0.05, 0.25, 0.25), false, 1.0)
		draw_line(c + Vector2(-packet_radius, -packet_radius * 0.7), c, Color(0.05, 0.25, 0.25), 1.0)
		draw_line(c + Vector2(packet_radius, -packet_radius * 0.7), c, Color(0.05, 0.25, 0.25), 1.0)
