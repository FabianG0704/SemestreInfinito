class_name GravityWell
extends Node2D
## "Campo gravitacional" (El Experimentalista): tras un aviso, atrae al
## jugador hacia su centro; el núcleo hace daño. La atracción siempre es
## menor que tu velocidad (el jugador la limita además al 60 %), así que
## caminando en contra siempre escapas.
## Con `invert_at` > 0, a mitad de efecto la fuerza se invierte y empuja
## hacia fuera ("inversión temporal", fase 3), con un breve aviso.

@export var radius: float = 150.0
@export var core_radius: float = 14.0
@export var strength: float = 60.0
@export var warn_time: float = 0.8
@export var active_time: float = 3.2
@export var damage: int = 1
## Segundos tras activarse en los que la fuerza se invierte (0 = nunca).
var invert_at: float = 0.0
var target: Node2D
var hits: int = 0
var _time: float = 0.0


func is_active() -> bool:
	return _time >= warn_time and _time < warn_time + active_time


func is_inverted() -> bool:
	return invert_at > 0.0 and _time >= warn_time + invert_at


## Aviso de inversión: los 0.4 s antes de que cambie el sentido.
func is_warning_inversion() -> bool:
	return invert_at > 0.0 and not is_inverted() and _time >= warn_time + invert_at - 0.4


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= warn_time + active_time:
		queue_free()
		return
	if not is_active() or not is_instance_valid(target):
		return
	var to_center := target.global_position.direction_to(global_position)
	var d := target.global_position.distance_to(global_position)
	if d <= radius and target.has_method("add_push"):
		var falloff := clampf(1.0 - d / radius, 0.25, 1.0)
		var dir_sign := -1.0 if is_inverted() else 1.0
		target.add_push(to_center * strength * falloff * dir_sign)
	if d <= core_radius + 9.0 and target.has_method("take_hit"):
		if target.take_hit(damage, -to_center):
			hits += 1


func _draw() -> void:
	var t := fmod(_time, 1.0)
	var col := Color(0.75, 0.5, 1.0) if not is_inverted() else Color(1.0, 0.6, 0.3)
	if is_warning_inversion() and int(_time * 12.0) % 2 == 0:
		col = Color(1, 1, 1)
	if _time < warn_time:
		var w := _time / warn_time
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.2 + 0.3 * w), 1.0)
		draw_circle(Vector2.ZERO, core_radius * w, Color(col.r, col.g, col.b, 0.4))
		return
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.35), 1.0)
	# Anillos que se cierran (atracción) o se abren (repulsión).
	for i in 3:
		var k := fmod(t + i / 3.0, 1.0)
		var r := radius * ((1.0 - k) if not is_inverted() else k)
		draw_arc(Vector2.ZERO, maxf(r, core_radius), 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.25 + 0.3 * (1.0 - absf(k - 0.5) * 2.0)), 1.5)
	draw_circle(Vector2.ZERO, core_radius, Color(0.08, 0.02, 0.14))
	draw_arc(Vector2.ZERO, core_radius, 0.0, TAU, 24, col, 2.0)
