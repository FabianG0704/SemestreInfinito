class_name RootSpike
extends StaticBody2D
## Raíz que brota del suelo: aviso (círculo marrón), brote (daña si estás
## encima) y después queda como obstáculo sólido unos segundos, limitando
## el movimiento. Si brota debajo del jugador, no se vuelve sólida hasta
## que el jugador se aparte (para no dejarlo atrapado).

@export var radius: float = 14.0
@export var warn_time: float = 0.8
@export var lifetime: float = 4.5
@export var damage: int = 1

var target: Node2D
var has_erupted: bool = false
var is_solid: bool = false
var _time: float = 0.0

@onready var shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	shape.disabled = true
	(shape.shape as CircleShape2D).radius = radius


func _physics_process(delta: float) -> void:
	_time += delta
	if not has_erupted and _time >= warn_time:
		has_erupted = true
		if _target_overlaps() and target.has_method("take_hit"):
			target.take_hit(damage, Vector2.ZERO)
	if has_erupted and not is_solid and not _target_overlaps():
		is_solid = true
		shape.set_deferred("disabled", false)
	if _time >= warn_time + lifetime:
		queue_free()
	queue_redraw()


func _target_overlaps() -> bool:
	return is_instance_valid(target) and global_position.distance_to(target.global_position) <= radius + 10.0


func _draw() -> void:
	if not has_erupted:
		var t := _time / warn_time
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, Color(0.6, 0.4, 0.2, 0.4 + 0.5 * t), 2.0)
		draw_circle(Vector2.ZERO, radius * t * 0.8, Color(0.35, 0.22, 0.1, 0.5))
		return
	var fade := clampf((warn_time + lifetime - _time) / 0.4, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.3, 0.18, 0.08, fade))
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var tip := Vector2.RIGHT.rotated(a) * (radius + 5.0)
		var l := Vector2.RIGHT.rotated(a - 0.35) * radius * 0.7
		var r := Vector2.RIGHT.rotated(a + 0.35) * radius * 0.7
		draw_colored_polygon(PackedVector2Array([l, tip, r]), Color(0.45, 0.28, 0.12, fade))
	draw_circle(Vector2.ZERO, radius * 0.5, Color(0.55, 0.35, 0.15, fade))
