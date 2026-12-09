class_name DigitalEcho
extends Node2D
## "Copia digital" (El Edificio, antes El Arquitecto): un holograma del jugador que repite su
## recorrido con `delay` segundos de retraso. Aparece donde estás y, durante
## el aviso (igual al retraso), es translúcido e inofensivo. Si te quedas
## quieto, te alcanza; si te mueves, va siempre detrás de ti.
## Nunca va más rápido que `max_speed` (por si el jugador se teletransporta).

@export var delay: float = 0.9
@export var lifetime: float = 5.0
@export var radius: float = 9.0
@export var damage: int = 1
@export var max_speed: float = 150.0

var target: Node2D
var look_color: Color = Color(0.36, 0.72, 0.98)
var hits: int = 0
var _time: float = 0.0
var _trail: Array = []  # [tiempo, posición global]


func is_dangerous() -> bool:
	return _time >= delay


func _physics_process(delta: float) -> void:
	_time += delta
	if is_instance_valid(target):
		_trail.append([_time, target.global_position])
	# Posición = la del jugador hace `delay` segundos.
	while _trail.size() > 1 and _trail[1][0] <= _time - delay:
		_trail.pop_front()
	if is_dangerous() and not _trail.is_empty():
		var goal: Vector2 = _trail[0][1]
		global_position = global_position.move_toward(goal, max_speed * delta)
		if is_instance_valid(target) and global_position.distance_to(target.global_position) <= radius + 8.0:
			if target.has_method("take_hit") and target.take_hit(damage, Vector2.ZERO):
				hits += 1
	if _time >= lifetime:
		queue_free()
	queue_redraw()


## Correcciones 8D: un estudiante genérico en holograma (tools/make_clone.py),
## con la misma forma y tamaño que los personajes nuevos (cuadro de 40×48).
const CLONE_TEXTURE := preload("res://assets/sprites/bosses/clon.png")
const CLONE_FRAME := Vector2(40, 48)
const CLONE_ORIGIN := Vector2(-20, -33)  # igual que la hoja del jugador (offset 0,-9)


func _draw() -> void:
	var alpha := 0.25 + 0.15 * sin(_time * 30.0) if not is_dangerous() else 0.8
	var frame := int(_time * 8.0) % 4 if is_dangerous() else 0
	var tint := Color(1, 1, 1, alpha).lerp(Color(look_color, alpha), 0.15)
	tint.a = alpha
	draw_texture_rect_region(CLONE_TEXTURE, Rect2(CLONE_ORIGIN, CLONE_FRAME),
			Rect2(Vector2(frame * CLONE_FRAME.x, 0), CLONE_FRAME), tint)
	if not is_dangerous():
		draw_arc(Vector2.ZERO, 16.0 - 6.0 * (_time / delay), 0.0, TAU, 20, Color(0.4, 1, 0.95, 0.7), 1.5)
