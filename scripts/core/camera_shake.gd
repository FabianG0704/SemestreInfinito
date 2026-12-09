class_name CameraShake
extends Camera2D
## Cámara fija por habitación (estilo cenital por salas) con sacudida breve.

var _shake_left: float = 0.0
var _shake_strength: float = 0.0


func shake(strength: float = 3.0, duration: float = 0.2) -> void:
	_shake_strength = strength
	_shake_left = duration


func _process(delta: float) -> void:
	if _shake_left > 0.0:
		_shake_left -= delta
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_strength
	else:
		offset = Vector2.ZERO
