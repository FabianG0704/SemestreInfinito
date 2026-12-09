class_name EnemyLunger
extends Enemy
## "Parcial sorpresa": te persigue y, cuando está cerca, se prepara (tiembla y
## se pone rojo) y se lanza en línea recta. Si fallas el esquive, te golpea;
## si esquivas, queda expuesto un momento.

enum Phase { CHASE, WINDUP, DASH, RECOVER }

@export var lunge_distance: float = 110.0
@export var windup_time: float = 0.35
@export var dash_speed: float = 260.0
@export var dash_time: float = 0.3
@export var recover_time: float = 0.5
@export var lunge_cooldown: float = 1.4

var phase: Phase = Phase.CHASE
var lunges: int = 0
var _phase_left: float = 0.0
var _cooldown_left: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO


func _desired_velocity(delta: float) -> Vector2:
	match phase:
		Phase.WINDUP, Phase.RECOVER:
			return Vector2.ZERO
		Phase.DASH:
			return _dash_dir * dash_speed
	return super._desired_velocity(delta)


func _behaviour_process(delta: float) -> void:
	_cooldown_left -= delta
	_phase_left -= delta
	match phase:
		Phase.CHASE:
			var clear := true
			if arena and arena.has_method("has_clear_line") and is_instance_valid(target):
				clear = arena.has_clear_line(position, arena.to_local(target.global_position), _body_radius)
			if _cooldown_left <= 0.0 and distance_to_target() <= lunge_distance and clear:
				_start(Phase.WINDUP, windup_time)
		Phase.WINDUP:
			visual.position = Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
			visual.modulate = Color(2.0, 0.6, 0.6, visual.modulate.a)
			if _phase_left <= 0.0:
				visual.position = Vector2.ZERO
				visual.modulate = Color.WHITE
				_dash_dir = direction_to_target()
				lunges += 1
				_start(Phase.DASH, dash_time)
		Phase.DASH:
			if _phase_left <= 0.0 or get_slide_collision_count() > 0:
				_start(Phase.RECOVER, recover_time)
		Phase.RECOVER:
			if _phase_left <= 0.0:
				_cooldown_left = lunge_cooldown
				_start(Phase.CHASE, 0.0)


func _start(new_phase: Phase, seconds: float) -> void:
	phase = new_phase
	_phase_left = seconds
