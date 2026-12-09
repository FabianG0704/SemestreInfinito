class_name EnemyChargedParticle
extends Enemy
## "Partícula cargada" (Física, GDD 9): se acerca en trayectoria curva,
## girando alrededor de ti. Cada cierto tiempo invierte su carga (+ / −) y
## con ella el sentido de la curva. Rápida pero frágil.

@export var flip_every: float = 2.0

## +1 = positiva (gira en un sentido), -1 = negativa (en el otro).
var charge: int = 1
var flips: int = 0
var _flip_left: float = 0.0

@onready var sign_label: Label = $Visual/Sign
@onready var core: Polygon2D = $Visual/Core


func _on_activated() -> void:
	charge = 1 if rng.randf() < 0.5 else -1
	_flip_left = flip_every
	_update_look()


func _desired_velocity(delta: float) -> Vector2:
	_flip_left -= delta
	if _flip_left <= 0.0:
		_flip_left = flip_every + rng.randf_range(-0.4, 0.4)
		charge = -charge
		flips += 1
		_update_look()
	var to := path_to_target()
	if to == Vector2.ZERO:
		return Vector2.ZERO
	# Mitad hacia ti, mitad en órbita: resulta una espiral que se cierra.
	return (to * 0.55 + to.orthogonal() * charge * 0.85).normalized() * move_speed


func _update_look() -> void:
	sign_label.text = "+" if charge > 0 else "−"
	core.color = Color(1.0, 0.4, 0.35) if charge > 0 else Color(0.35, 0.6, 1.0)
	var art := get_node_or_null("Visual/Art") as CanvasItem
	if art:
		art.self_modulate = core.color.lightened(0.15)  # Fase 8B: la esfera toma el color de su carga
