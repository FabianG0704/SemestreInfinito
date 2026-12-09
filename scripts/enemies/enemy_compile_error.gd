class_name EnemyCompileError
extends Enemy
## "Error de compilación" (GDD 9, enemigo opcional): ventana de error que
## dispara de forma intermitente. Alterna dos estados:
##   COMPILANDO: quieto, gris, sin disparar (tu oportunidad para atacar).
##   ERROR: se pone roja (aviso), luego dispara 3 tiros seguidos hacia ti.
## Se mueve despacio y prefiere quedarse a media distancia.

enum State { COMPILING, WARNING, FIRING }

@export var compile_time: float = 1.8
@export var warning_time: float = 0.5
@export var shots: int = 3
@export var shot_interval: float = 0.28
@export var bullet_speed: float = 120.0

var state: State = State.COMPILING
var shots_fired_total: int = 0
var _left: float = 0.0
var _shots_left: int = 0

@onready var screen: Polygon2D = $Visual/Screen
@onready var mark: Label = $Visual/Mark


func _on_activated() -> void:
	_enter(State.COMPILING)
	_left = compile_time * rng.randf_range(0.4, 1.0)


func _desired_velocity(_delta: float) -> Vector2:
	if state != State.COMPILING:
		return Vector2.ZERO
	var dist := distance_to_target()
	if dist > 170.0:
		return path_to_target() * move_speed
	if dist < 90.0:
		return -direction_to_target() * move_speed
	return Vector2.ZERO


func _behaviour_process(delta: float) -> void:
	_left -= delta
	match state:
		State.COMPILING:
			if _left <= 0.0:
				_enter(State.WARNING)
		State.WARNING:
			if _left <= 0.0:
				_enter(State.FIRING)
		State.FIRING:
			if _left <= 0.0:
				fire_projectile(direction_to_target(), bullet_speed)
				shots_fired_total += 1
				_shots_left -= 1
				_left = shot_interval
				if _shots_left <= 0:
					_enter(State.COMPILING)


func _enter(new_state: State) -> void:
	state = new_state
	match state:
		State.COMPILING:
			_left = compile_time
			screen.color = Color(0.45, 0.45, 0.5)
			mark.text = "..."
			_set_art_frame(0)
		State.WARNING:
			_left = warning_time
			screen.color = Color(0.95, 0.25, 0.25)
			mark.text = "!"
			_set_art_frame(1)
		State.FIRING:
			_left = 0.0
			_shots_left = shots


## Fase 8B: fotograma 0 = pantalla gris, 1 = pantalla roja (aviso).
func _set_art_frame(index: int) -> void:
	var art := get_node_or_null("Visual/Art") as Sprite2D
	if art:
		art.frame = index
