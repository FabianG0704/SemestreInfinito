class_name SineProjectile
extends Projectile
## Proyectil que avanza ondulando como una función seno
## (patrón de El Retoño de Zeus: "proyectiles sinusoidales").

@export var amplitude: float = 16.0
## Ondas por segundo.
@export var frequency: float = 1.5

var _time: float = 0.0
var _base: Vector2 = Vector2.ZERO
var _started: bool = false


func _physics_process(delta: float) -> void:
	if not _started:
		_started = true
		_base = position
	_time += delta
	var step := speed * delta
	_base += direction * step
	position = _base + direction.orthogonal() * sin(_time * frequency * TAU) * amplitude
	_distance_left -= step
	if _distance_left <= 0.0:
		queue_free()
