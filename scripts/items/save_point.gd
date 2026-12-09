class_name SavePoint
extends Area2D
## Fase 8C: punto de guardado que deja el Quiz al ser vencido. Al tocarlo se
## guarda el progreso: si pierdes, puedes continuar desde el inicio de esta
## materia con lo que llevabas en ese momento.

signal touched

var used: bool = false
var _time: float = 0.0

@onready var visual: Node2D = $Visual


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	visual.position.y = sin(_time * 3.0) * 2.0


func _on_body_entered(body: Node2D) -> void:
	if used or not body is Player:
		return
	used = true
	touched.emit()
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.6, 1.6), 0.25)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)
