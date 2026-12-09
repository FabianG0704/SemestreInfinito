class_name EnemyRobot
extends Enemy
## "Robot de práctica": autómata de laboratorio que solo se mueve en línea
## recta horizontal o vertical (como en una cuadrícula), con un breve "tic"
## de recálculo cada vez que cambia de eje. Predecible pero insistente.

@export var turn_pause: float = 0.25

var _axis: Vector2 = Vector2.ZERO
var _pause_left: float = 0.0
var _decide_left: float = 0.0


func _desired_velocity(delta: float) -> Vector2:
	_decide_left -= delta
	if _pause_left > 0.0:
		_pause_left -= delta
		return Vector2.ZERO
	var wanted := path_to_target()
	if wanted == Vector2.ZERO:
		return Vector2.ZERO
	if _decide_left <= 0.0:
		_decide_left = 0.6
		var axis := Vector2(signf(wanted.x), 0.0) if absf(wanted.x) >= absf(wanted.y) else Vector2(0.0, signf(wanted.y))
		if axis != _axis:
			_axis = axis
			_pause_left = turn_pause  # "tic" de recálculo
			return Vector2.ZERO
	return _axis * move_speed
