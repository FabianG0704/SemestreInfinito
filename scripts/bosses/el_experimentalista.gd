class_name ElExperimentalista
extends Boss
## El Experimentalista (Física, GDD 6.4): científico loco que lleva
## incontables semestres intentando explicar el bucle. Sus experimentos
## alteran las leyes de la realidad.
##
## Ataques (siempre con aviso; nunca repite el mismo dos veces seguidas):
##   - Campo gravitacional: un pozo que te atrae; su núcleo hace daño.
##     En la fase 3 se invierte a mitad de efecto y empuja hacia fuera.
##   - Partículas cargadas: abanico de proyectiles + y − que curvan en
##     sentidos opuestos durante un momento y luego siguen rectos.
##   - Matraces: proyectiles parabólicos que caen donde marca el círculo.
##   - Inversión gravitacional (fase 2+): la gravedad de la sala te arrastra
##     hacia un lado y luego hacia el contrario.
##
## Reglas de justicia:
##   - Nunca hay un campo gravitacional y una inversión de la sala a la vez
##     (los empujes no se suman), y nunca hay dos campos a la vez.
##   - Todo empuje es menor que tu velocidad; además el jugador lo limita
##     al 60 % de su velocidad. Caminando en contra siempre avanzas.
##   - Los matraces marcan su punto de caída desde el lanzamiento.

const GRAVITY_WELL := preload("res://scenes/bosses/experimentalista/gravity_well.tscn")
const CHARGED_SHOT := preload("res://scenes/bosses/experimentalista/charged_shot.tscn")
const FLASK := preload("res://scenes/bosses/experimentalista/flask_lob.tscn")
const ARENA_TILT := preload("res://scenes/bosses/experimentalista/arena_tilt.tscn")

const ATTACKS: Array[String] = ["campo_gravitacional", "particulas_cargadas", "matraces", "inversion_gravitacional"]
const INNER := Rect2(32, 32, 576, 256)

@export var attack_intervals: Array[float] = [2.3, 2.0, 1.7]
@export var flask_flight: Array[float] = [1.1, 1.0, 0.95]

var well: GravityWell
var tilt: ArenaTilt
## Registro de matraces: {"to", "player", "flight"} (para pruebas).
var flask_log: Array[Dictionary] = []
var _attack_left: float = 1.3
var _last_attack: String = ""
var _goal: Vector2 = Vector2.ZERO
var _goal_left: float = 0.0
var _bob: float = 0.0

@onready var hair: Polygon2D = $Visual/Hair
@onready var goggles: Polygon2D = $Visual/Goggles
@onready var orbit: Node2D = $Visual/Orbit


func _on_activated() -> void:
	_goal = position


func _desired_velocity(delta: float) -> Vector2:
	if is_transitioning:
		return Vector2.ZERO
	_goal_left -= delta
	if _goal_left <= 0.0:
		_goal_left = 2.6
		_goal = Vector2(rng.randf_range(130.0, 510.0), rng.randf_range(70.0, 130.0))
	return (_goal - position).limit_length(55.0)


func _boss_process(delta: float) -> void:
	_bob += delta
	orbit.rotation += delta * (1.5 + phase)
	hair.position.y = sin(_bob * 6.0) * 0.8
	_attack_left -= delta
	if _attack_left <= 0.0:
		if _choose_attack():
			_attack_left = attack_intervals[clampi(phase - 1, 0, attack_intervals.size() - 1)]
		else:
			_attack_left = 0.4


func _on_phase_changed(new_phase: int) -> void:
	goggles.color = Color(1.0, 0.75, 0.3) if new_phase == 2 else Color(1.0, 0.35, 0.4)
	_attack_left = 1.0


func _on_death() -> void:
	super._on_death()  # Fase 8D: animación de derrota
	if is_instance_valid(well):
		well.queue_free()
	if is_instance_valid(tilt):
		tilt.queue_free()
	# Por si quedó otro campo o inversión en la sala (p. ej. uno anterior que
	# aún no había terminado): al vencerlo no debe quedar ningún empuje.
	var room := arena as Room
	if room and is_instance_valid(room) and room.effects:
		for child in room.effects.get_children():
			if child is GravityWell or child is ArenaTilt:
				child.queue_free()


func is_well_active() -> bool:
	return is_instance_valid(well) and not well.is_queued_for_deletion()


func is_tilt_active() -> bool:
	return is_instance_valid(tilt) and not tilt.is_queued_for_deletion()


## Devuelve false si ahora mismo ningún ataque cumple las reglas.
func _choose_attack() -> bool:
	var options := ATTACKS.duplicate()
	options.erase(_last_attack)
	if phase < 2:
		options.erase("inversion_gravitacional")
	# Justicia: nunca dos empujes a la vez.
	if is_well_active() or is_tilt_active():
		options.erase("campo_gravitacional")
		options.erase("inversion_gravitacional")
	if options.is_empty():
		return false
	var attack: String = options[rng.randi_range(0, options.size() - 1)]
	_last_attack = attack
	log_attack(attack)
	flash(Color(1.6, 1.2, 2.2), 0.3)
	match attack:
		"campo_gravitacional":
			_gravity_well()
		"particulas_cargadas":
			_charged_particles()
		"matraces":
			_flasks()
		"inversion_gravitacional":
			_arena_tilt()
	return true


func _gravity_well() -> void:
	well = GRAVITY_WELL.instantiate()
	well.target = target
	# Cerca de ti, pero nunca encima: el núcleo aparece a 70-110 px.
	var p := target_local()
	var pos := p
	for attempt in 12:
		pos = p + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(70.0, 110.0)
		if INNER.grow(-24.0).has_point(pos):
			break
	well.position = pos.clamp(INNER.position + Vector2(24, 24), INNER.end - Vector2(24, 24))
	well.strength = 55.0 + 5.0 * phase
	if phase >= 3:
		well.invert_at = 1.6
	spawn_requested.emit(well)


func _charged_particles() -> void:
	var count := 4 + 2 * phase
	var aim := position.direction_to(target_local())
	if aim == Vector2.ZERO:
		aim = Vector2.DOWN
	for i in count:
		var charge := 1 if i % 2 == 0 else -1
		# Cada partícula sale desviada al lado contrario de su curva, así el
		# abanico se cruza sobre tu posición en lugar de encerrarte.
		var angle := (i / 2 - (count / 2 - 1) / 2.0) * 0.22 - charge * 0.45
		var shot: ChargedShot = CHARGED_SHOT.instantiate()
		shot.charge = charge
		shot.setup(aim.rotated(angle), 85.0 + 8.0 * phase, 1, 420.0)
		shot.position = position + aim * 16.0
		spawn_requested.emit(shot)


func _flasks() -> void:
	var count: int = [1, 3, 4][clampi(phase - 1, 0, 2)]
	var p := target_local()
	var flight: float = flask_flight[clampi(phase - 1, 0, flask_flight.size() - 1)]
	for i in count:
		var to := p
		if i > 0:
			to = p + Vector2.RIGHT.rotated(TAU * i / count + rng.randf_range(-0.3, 0.3)) * rng.randf_range(60.0, 90.0)
		to = to.clamp(INNER.position + Vector2(12, 12), INNER.end - Vector2(12, 12))
		var flask: FlaskLob = FLASK.instantiate()
		flask.from = position
		flask.to = to
		flask.flight_time = flight
		flask.target = target
		flask_log.append({"to": to, "player": p, "flight": flight})
		spawn_requested.emit(flask)


func _arena_tilt() -> void:
	tilt = ARENA_TILT.instantiate()
	var dirs: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
	tilt.direction = dirs[rng.randi_range(0, 3)]
	tilt.target = target
	tilt.strength = 50.0 + 5.0 * phase
	spawn_requested.emit(tilt)
