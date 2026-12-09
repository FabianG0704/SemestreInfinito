class_name SnowStorm
extends Node2D
## "Tormenta de proyectiles" (El Mariscal, fase 2): filas de copos que caen
## desde arriba con viento. Entre copo y copo siempre queda un hueco amplio
## (más de 60 px), así que se esquiva moviéndose entre ellos.

const ENEMY_PROJECTILE := preload("res://scenes/enemies/enemy_projectile.tscn")

@export var duration: float = 3.0
@export var row_every: float = 0.45
@export var spacing: float = 88.0
@export var speed: float = 80.0

var left: float = 44.0
var right: float = 596.0
var top: float = 44.0
var wind: float = 0.25
var rows: int = 0
var _time: float = 0.0
var _row_left: float = 0.0
var _rng := RandomNumberGenerator.new()


func set_seed(value: int) -> void:
	_rng.seed = value


func _physics_process(delta: float) -> void:
	_time += delta
	_row_left -= delta
	if _time < duration and _row_left <= 0.0:
		_row_left = row_every
		_spawn_row()
	if _time >= duration:
		queue_free()


func _spawn_row() -> void:
	rows += 1
	var x := left + _rng.randf_range(0.0, spacing)
	var dir := Vector2(wind, 1.0).normalized()
	while x <= right:
		var flake: Projectile = ENEMY_PROJECTILE.instantiate()
		flake.setup(dir, speed, 1, 300.0)
		flake.position = Vector2(x, top)
		flake.modulate = Color(0.85, 0.95, 1.6)
		get_parent().add_child(flake)
		x += spacing
