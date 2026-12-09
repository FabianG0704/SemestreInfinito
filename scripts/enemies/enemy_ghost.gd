class_name EnemyGhost
extends Enemy
## "Compañero fantasma": persigue un rato, se desvanece (intangible),
## reaparece en otro punto de la sala y avisa con un parpadeo antes de volver.
## Fase 7B (más amenaza): reaparece CERCA de ti (no encima) y, al
## materializarse, suelta un anillo de proyectiles lentos con huecos.

enum Phase { CHASE, FADE_OUT, FADE_IN }

@export var chase_time: float = 2.5
@export var fade_time: float = 0.4
@export var reappear_time: float = 0.6
@export var min_teleport_distance: float = 80.0
## Distancia máxima a la que reaparece de ti (cerca, para que sea un susto).
@export var max_teleport_distance: float = 150.0
## Proyectiles del anillo al reaparecer (0 = ninguno). Los huecos entre ellos
## miden más de 60 px a la distancia mínima de reaparición.
@export var burst_count: int = 6
@export var burst_speed: float = 75.0

var phase: Phase = Phase.CHASE
var teleport_count: int = 0
var _phase_left: float = 0.0


func _on_activated() -> void:
	_set_phase(Phase.CHASE, chase_time)


func _desired_velocity(delta: float) -> Vector2:
	if phase != Phase.CHASE:
		return Vector2.ZERO
	return super._desired_velocity(delta)


func _behaviour_process(delta: float) -> void:
	_phase_left -= delta
	match phase:
		Phase.FADE_OUT:
			visual.modulate.a = clampf(_phase_left / fade_time, 0.0, 1.0)
			if _phase_left <= 0.0:
				_teleport()
				_set_phase(Phase.FADE_IN, reappear_time)
		Phase.FADE_IN:
			visual.modulate.a = 0.2 if int(_phase_left * 14.0) % 2 == 0 else 0.6
			if _phase_left <= 0.0:
				visual.modulate.a = 1.0
				_set_phase(Phase.CHASE, chase_time)
				_burst()
		Phase.CHASE:
			if _phase_left <= 0.0:
				_set_phase(Phase.FADE_OUT, fade_time)


func _set_phase(new_phase: Phase, seconds: float) -> void:
	phase = new_phase
	_phase_left = seconds
	is_tangible = phase == Phase.CHASE


func _teleport() -> void:
	if arena and arena.has_method("get_random_floor_position"):
		var avoid := target.global_position if is_instance_valid(target) else global_position
		var local_target: Vector2 = arena.to_local(avoid)
		var best: Vector2 = arena.get_random_floor_position(rng, local_target, min_teleport_distance)
		for i in 20:  # buscar un sitio cerca de ti, pero nunca encima
			var p: Vector2 = arena.get_random_floor_position(rng, local_target, min_teleport_distance)
			if p.distance_to(local_target) <= max_teleport_distance:
				best = p
				break
		position = best
		teleport_count += 1


## Anillo de proyectiles al reaparecer, girado al azar.
func _burst() -> void:
	if burst_count <= 0:
		return
	var offset := rng.randf() * TAU
	for i in burst_count:
		fire_projectile(Vector2.RIGHT.rotated(offset + TAU * i / burst_count), burst_speed)
