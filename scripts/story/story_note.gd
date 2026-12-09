class_name StoryNote
extends Area2D
## Documento o apunte tirado en el suelo (Fase 7). Al tocarlo se lee y se
## guarda en el ARCHIVO del perfil. Brilla suave para que se vea en la sala.

signal picked(doc_id: String)

@export var doc_id: String = ""
## Los documentos clave (los que deja un jefe) brillan en dorado.
@export var is_key: bool = false

var taken: bool = false
var _time: float = 0.0

@onready var visual: Node2D = $Visual
@onready var glow: Polygon2D = $Visual/Glow


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if is_key:
		glow.color = Color(1.0, 0.85, 0.3, 0.45)


func _process(delta: float) -> void:
	_time += delta
	visual.position.y = sin(_time * 3.0) * 1.5
	glow.scale = Vector2.ONE * (1.0 + 0.12 * sin(_time * 4.0))


func _on_body_entered(body: Node2D) -> void:
	if taken or not body is Player:
		return
	taken = true
	picked.emit(doc_id)
	queue_free()
