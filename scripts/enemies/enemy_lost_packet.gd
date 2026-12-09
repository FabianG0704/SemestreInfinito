class_name EnemyLostPacket
extends Enemy
## "Paquete perdido" (Redes, GDD 9): salta de un punto a otro como si buscara
## su destino. Antes de cada salto marca la ruta con una línea; después corre
## en línea recta y se detiene a «reenviar» un momento.

@export var aim_time: float = 0.5
@export var dash_speed: float = 190.0
@export var rest_time: float = 0.9

enum Phase { RESTING, AIMING, DASHING }

var phase: Phase = Phase.RESTING
var dashes: int = 0
## Saltos que terminaron chocando con algo (Fase 8A: debería ser casi 0).
var blocked_dashes: int = 0
var destination: Vector2 = Vector2.ZERO
var _left: float = 0.6
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_left: float = 0.0

@onready var route: Line2D = $Route


func _ready() -> void:
	super._ready()
	route.top_level = true
	route.visible = false


func _desired_velocity(delta: float) -> Vector2:
	_left -= delta
	match phase:
		Phase.RESTING:
			if _left <= 0.0:
				_choose_destination()
			return Vector2.ZERO
		Phase.AIMING:
			if _left <= 0.0:
				phase = Phase.DASHING
				route.visible = false
				_dash_dir = global_position.direction_to(destination)
				_dash_left = global_position.distance_to(destination) / dash_speed
			return Vector2.ZERO
		_:
			_dash_left -= delta
			if _dash_left <= 0.0 or get_slide_collision_count() > 0:
				if _dash_left > 0.0:
					blocked_dashes += 1
				phase = Phase.RESTING
				_left = rest_time
				dashes += 1
				return Vector2.ZERO
			return _dash_dir * dash_speed


## Fase 8A: antes solo miraba si el destino era suelo, así que podía lanzarse
## contra un pupitre que tenía en medio y quedarse pegado intento tras intento.
## Ahora prueba varios destinos y elige uno con el camino LIBRE para su cuerpo.
const DESTINATION_TRIES := 12


func _choose_destination() -> void:
	var best := Vector2.ZERO
	var found := false
	for i in DESTINATION_TRIES:
		var goal := global_position
		if is_instance_valid(target) and i < DESTINATION_TRIES - 4:
			# Busca "su destino" cerca de ti, pero no exactamente encima.
			goal = target.global_position + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(30.0, 70.0)
		elif arena and arena.has_method("get_random_floor_position"):
			goal = arena.to_global(arena.get_random_floor_position(rng, arena.to_local(global_position), 60.0))
		var step := global_position.distance_to(goal)
		if step < 12.0:
			continue
		var candidate := global_position + global_position.direction_to(goal) * minf(step, 160.0)
		if path_is_clear(candidate):
			best = candidate
			found = true
			break
	if not found:
		# Rodeado: espera un poco y vuelve a intentarlo, sin lanzarse contra nada.
		phase = Phase.RESTING
		_left = rest_time * 0.5
		return
	destination = best
	phase = Phase.AIMING
	_left = aim_time
	route.points = PackedVector2Array([global_position, destination])
	route.visible = true


## true si su cuerpo puede ir en línea recta hasta `point` sin chocar.
func path_is_clear(point: Vector2) -> bool:
	return not test_move(global_transform, point - global_position)


func _on_death() -> void:
	route.visible = false
