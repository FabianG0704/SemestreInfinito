class_name EnemyHeavy
extends Enemy
## "Trabajo pendiente": lento y resistente. Cuanto más daño recibe, más rápido
## se mueve (el trabajo se acumula y se vuelve urgente). Su color se enrojece.

@export var max_speed: float = 85.0

var _base_speed: float = 0.0


func _ready() -> void:
	super._ready()
	_base_speed = move_speed
	health.health_changed.connect(_on_health_changed)


func _on_health_changed(current: int, maximum: int) -> void:
	var missing := 1.0 - float(current) / float(maximum)
	move_speed = lerpf(_base_speed, max_speed, missing)
	for part in visual.get_children():
		if part is CanvasItem:
			part.self_modulate = Color(1.0, 1.0 - 0.5 * missing, 1.0 - 0.5 * missing)
