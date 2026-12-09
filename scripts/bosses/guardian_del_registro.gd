class_name GuardianDelRegistro
extends Boss
## El Guardián del Registro (Bases de Datos, GDD 6.3): custodio de los
## registros académicos con alma de portero.
##
## Ataques (siempre con aviso; nunca repite el mismo dos veces seguidas):
##   - Balones de energía: rebotan contra paredes y bloques (máximo 3 a la vez).
##   - Barrida: una franja roja marca su recorrido y luego embiste en línea recta.
##     En la fase 2 encadena dos barridas.
##   - Bloques de datos: convierte casillas en obstáculos (con aviso verde).
##   - Portero: levanta un escudo frontal que ataja tus disparos y gira
##     lentamente hacia ti. Rodéalo para dispararle por la espalda. Al terminar,
##     despeja un balón hacia ti.
##   - Eliminación en cascada (fase 2): la sala se borra por franjas, en
##     cascada, y te obliga a cambiar de franja. Borra también los bloques.
##
## Reglas de justicia:
##   - Los balones y el giro del escudo son más lentos que tú.
##   - La franja de aviso de la barrida cubre todo su golpe: fuera de ella,
##     la barrida no te toca. Después se queda quieto medio segundo.
##   - Un bloque nunca aparece sobre ti ni a tu lado, ni encierra a nadie:
##     el suelo de la sala siempre queda conectado.
##   - Durante la Eliminación en cascada no lanza ningún otro ataque y los
##     balones en juego se borran; siempre hay una franja segura a 1 casilla.

const ENERGY_BALL := preload("res://scenes/bosses/guardian_del_registro/energy_ball.tscn")
const DASH_WARNING := preload("res://scenes/bosses/guardian_del_registro/dash_warning.tscn")
const DATA_BLOCK_DROP := preload("res://scenes/bosses/guardian_del_registro/data_block_drop.tscn")
const CASCADE := preload("res://scenes/bosses/guardian_del_registro/cascade_delete.tscn")

const ATTACKS: Array[String] = ["balones", "barrida", "bloques_de_datos", "portero"]
const SPECIAL := "eliminacion_en_cascada"
const MAX_BALLS := 3
const MAX_BLOCKS := 10
const DASH_SPEED := 290.0
const DASH_WARN := 0.75
## Ancho de la franja de aviso: (radio de su golpe 20 + radio del jugador 9) × 2,
## más un pequeño margen. Fuera de la franja, la barrida no te toca.
const DASH_WIDTH := 62.0
## Tras cada barrida se queda quieto un momento (recupera el equilibrio).
const DASH_RECOVERY := 0.5
## Cono frontal del escudo: ataja disparos que llegan a menos de 60° de su frente.
const SHIELD_CONE := 0.5
## Casillas donde nunca pone bloques: el centro (salida del bloque) y la recompensa.
const PROTECTED_CELLS: Array[Vector2i] = [
	Vector2i(9, 4), Vector2i(10, 4), Vector2i(9, 5), Vector2i(10, 5),
	Vector2i(9, 6), Vector2i(10, 6), Vector2i(9, 7), Vector2i(10, 7),
]

@export var attack_intervals: Array[float] = [2.3, 1.8]
@export var ball_speeds: Array[float] = [100.0, 115.0]
@export var shield_time: float = 2.4
## Velocidad de giro del escudo (rad/s) por fase: si lo rodeas, lo superas.
@export var shield_turn: Array[float] = [0.7, 0.9]
@export var cascade_cooldown: float = 10.0

var balls: Array[EnergyBall] = []
var is_shielding: bool = false
var shield_dir: Vector2 = Vector2.DOWN
var blocked_shots: int = 0
var is_dashing: bool = false
var dash_pending: bool = false
## Registro de barridas: {"origin", "dir", "length"} (para pruebas).
var dash_log: Array[Dictionary] = []
var cascade_active: bool = false
var cascade: CascadeDelete
var _attack_left: float = 1.4
var _last_attack: String = ""
var _shield_left: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_left: float = 0.0
var _dashes_queued: int = 0
var _cascade_cd: float = 0.0
var _home: Vector2 = Vector2.ZERO
var _blocks_view: Node2D

@onready var shield_arc: Line2D = $ShieldArc
@onready var gloves: Node2D = $Visual/Gloves


func _ready() -> void:
	super._ready()
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(Vector2.RIGHT.rotated(lerpf(-acos(SHIELD_CONE), acos(SHIELD_CONE), i / 12.0)) * 30.0)
	shield_arc.points = pts
	shield_arc.visible = false


func _on_activated() -> void:
	_home = position
	_blocks_view = DataBlocksView.new()
	_blocks_view.arena = arena
	spawn_requested.emit(_blocks_view)


# --- Movimiento ----------------------------------------------------------------

func _desired_velocity(delta: float) -> Vector2:
	if is_transitioning:
		return Vector2.ZERO
	if is_dashing:
		_dash_left -= delta
		if _dash_left <= 0.0 or (get_slide_collision_count() > 0 and _dash_left < _dash_total() - 0.1):
			_end_dash()
			return Vector2.ZERO
		return _dash_dir * DASH_SPEED
	if dash_pending or is_shielding or cascade_active or _recover_left > 0.0:
		_recover_left -= delta
		return Vector2.ZERO
	# Como un portero: cubre la línea de gol siguiendo tu posición horizontal.
	var goal := Vector2(clampf(target_local().x, 120.0, 520.0), _home.y)
	return steer_towards(arena.to_global(goal) if arena else goal) * minf(45.0, position.distance_to(goal) * 3.0)


var _dash_length: float = 0.0
var _recover_left: float = 0.0


func _dash_total() -> float:
	return _dash_length / DASH_SPEED + 0.05


func _boss_process(delta: float) -> void:
	_cascade_cd = maxf(_cascade_cd - delta, 0.0)
	for i in range(balls.size() - 1, -1, -1):
		if not is_instance_valid(balls[i]):
			balls.remove_at(i)
	if is_shielding:
		_process_shield(delta)
	gloves.rotation = sin(Time.get_ticks_msec() / 300.0) * 0.08
	_attack_left -= delta
	if _attack_left <= 0.0:
		if _choose_attack():
			_attack_left = attack_intervals[clampi(phase - 1, 0, attack_intervals.size() - 1)]
		else:
			_attack_left = 0.4


func _on_phase_changed(_new_phase: int) -> void:
	_end_dash()
	dash_pending = false
	_dashes_queued = 0
	_stop_shield()
	_cascade_cd = 0.5  # su ataque especial llega enseguida
	_attack_left = 1.0
	$Visual/Visor.color = Color(1.0, 0.35, 0.35)


func take_hit(amount: int, from_direction: Vector2 = Vector2.ZERO) -> bool:
	# Portero: ataja los disparos que llegan por delante.
	if is_shielding and from_direction != Vector2.ZERO and from_direction.normalized().dot(shield_dir) < -SHIELD_CONE:
		blocked_shots += 1
		flash(Color(0.6, 1.6, 2.0), 0.08)
		return false
	return super.take_hit(amount, from_direction)


func _on_death() -> void:
	super._on_death()  # Fase 8D: animación de derrota
	for ball in balls:
		if is_instance_valid(ball):
			ball.queue_free()
	if is_instance_valid(cascade):
		cascade.queue_free()
	if arena and arena.has_method("clear_dynamic_blocks"):
		arena.clear_dynamic_blocks.call_deferred()


# --- Elección de ataque ------------------------------------------------------------

## Devuelve false si ahora mismo ningún ataque cumple las reglas.
func _choose_attack() -> bool:
	if cascade_active or is_dashing or dash_pending or is_shielding:
		return false
	var attack := ""
	if phase >= 2 and _cascade_cd <= 0.0:
		attack = SPECIAL
	else:
		var options := ATTACKS.duplicate()
		options.erase(_last_attack)
		if balls.size() >= MAX_BALLS:
			options.erase("balones")
		if arena == null or arena.dynamic_blocks.size() > MAX_BLOCKS - 3:
			options.erase("bloques_de_datos")
		if options.is_empty():
			return false
		attack = options[rng.randi_range(0, options.size() - 1)]
	_last_attack = attack
	log_attack(attack)
	flash(Color(0.6, 2.0, 0.8), 0.3)
	match attack:
		"balones":
			_kick_balls(1 if phase == 1 else 2)
		"barrida":
			_dashes_queued = phase
			_start_dash_warning()
		"bloques_de_datos":
			_drop_blocks(3 if phase == 1 else 4)
		"portero":
			_start_shield()
		SPECIAL:
			_start_cascade()
	return true


# --- Balones -----------------------------------------------------------------------

func _kick_balls(count: int) -> void:
	for i in mini(count, MAX_BALLS - balls.size()):
		var dir := position.direction_to(target_local())
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		dir = dir.rotated(rng.randf_range(-0.5, 0.5) + (i - (count - 1) / 2.0) * 0.6)
		var ball: EnergyBall = ENERGY_BALL.instantiate()
		ball.velocity = dir * ball_speeds[clampi(phase - 1, 0, ball_speeds.size() - 1)]
		ball.target = target
		ball.arena = arena
		ball.position = position + dir * 26.0
		balls.append(ball)
		spawn_requested.emit(ball)


# --- Barrida -----------------------------------------------------------------------

func _start_dash_warning() -> void:
	_dashes_queued -= 1
	_dash_dir = position.direction_to(target_local())
	if _dash_dir == Vector2.ZERO:
		_dash_dir = Vector2.DOWN
	_dash_length = _free_distance(_dash_dir)
	var warning: DashWarning = DASH_WARNING.instantiate()
	warning.direction = _dash_dir
	warning.length = _dash_length
	warning.width = DASH_WIDTH
	warning.warn_time = DASH_WARN
	warning.position = position
	spawn_requested.emit(warning)
	dash_log.append({"origin": position, "dir": _dash_dir, "length": _dash_length})
	dash_pending = true
	schedule(DASH_WARN, _begin_dash)


func _begin_dash() -> void:
	dash_pending = false
	is_dashing = true
	_dash_left = _dash_total()


func _end_dash() -> void:
	if not is_dashing:
		return
	is_dashing = false
	_recover_left = DASH_RECOVERY
	if _dashes_queued > 0:
		dash_pending = true
		schedule(0.45, _start_dash_warning)


## Distancia en línea recta hasta un obstáculo (con el radio de su cuerpo).
func _free_distance(dir: Vector2) -> float:
	var d := 0.0
	while d < 420.0:
		var p := position + dir * (d + 20.0)
		if arena and not arena.is_walkable(p):
			break
		d += 4.0
	return maxf(d, 0.0)


# --- Bloques de datos --------------------------------------------------------------

func _drop_blocks(count: int) -> void:
	var chosen: Array[Vector2i] = []
	for attempt in 60:
		if chosen.size() >= count:
			break
		var cell := Vector2i(rng.randi_range(2, 17), rng.randi_range(2, 7))
		if cell in chosen or not is_cell_safe(cell, chosen):
			continue
		chosen.append(cell)
	if chosen.is_empty():
		return
	var drop: DataBlockDrop = DATA_BLOCK_DROP.instantiate()
	drop.cells = chosen
	drop.arena = arena
	drop.is_cell_safe = is_cell_safe
	spawn_requested.emit(drop)


## Una casilla puede volverse bloque si no está junto al jugador, ni junto al
## jefe, ni sobre un balón, ni es una casilla protegida, y si al bloquearla
## (junto con `others`) el suelo sigue conectado.
func is_cell_safe(cell: Vector2i, others: Array[Vector2i]) -> bool:
	if arena == null or not arena.is_floor_cell(cell):
		return false
	if cell in PROTECTED_CELLS or cell in Room.door_clearance_cells():
		return false
	var player_cell: Vector2i = arena.cell_of(target_local())
	if absi(cell.x - player_cell.x) <= 1 and absi(cell.y - player_cell.y) <= 1:
		return false
	var my_cell: Vector2i = arena.cell_of(position)
	if absi(cell.x - my_cell.x) <= 1 and absi(cell.y - my_cell.y) <= 1:
		return false
	for ball in balls:
		if is_instance_valid(ball) and arena.cell_of(ball.position).distance_to(cell) < 1.5:
			return false
	var extra: Array[Vector2i] = []
	extra.assign(others)
	extra.append(cell)
	return arena.floor_stays_connected(player_cell, extra)


# --- Portero -----------------------------------------------------------------------

func _start_shield() -> void:
	is_shielding = true
	_shield_left = shield_time
	shield_dir = position.direction_to(target_local())
	if shield_dir == Vector2.ZERO:
		shield_dir = Vector2.DOWN
	shield_arc.visible = true
	shield_arc.rotation = shield_dir.angle()


func _process_shield(delta: float) -> void:
	_shield_left -= delta
	var wanted := position.direction_to(target_local())
	if wanted != Vector2.ZERO:
		var turn := shield_turn[clampi(phase - 1, 0, shield_turn.size() - 1)] * delta
		shield_dir = shield_dir.rotated(clampf(shield_dir.angle_to(wanted), -turn, turn))
	shield_arc.rotation = shield_dir.angle()
	shield_arc.default_color.a = 0.6 + 0.3 * sin(_shield_left * 18.0)
	if _shield_left <= 0.0:
		_stop_shield()
		if balls.size() < MAX_BALLS:
			_kick_balls(1)  # despeje


func _stop_shield() -> void:
	is_shielding = false
	shield_arc.visible = false


# --- Eliminación en cascada --------------------------------------------------------

func _start_cascade() -> void:
	cascade_active = true
	for ball in balls:
		if is_instance_valid(ball):
			ball.queue_free()
	balls.clear()
	cascade = CASCADE.instantiate()
	cascade.target = target
	cascade.arena = arena
	var player_stripe := int((arena.cell_of(target_local()).x - cascade.first_col) / cascade.stripe_width) if arena else 0
	cascade.parity = player_stripe % 2  # tu franja se borra primero: hay que moverse
	cascade.sweep = 1 if position.x < 320.0 else -1
	cascade.finished.connect(_on_cascade_finished)
	spawn_requested.emit(cascade)


func _on_cascade_finished() -> void:
	cascade_active = false
	_cascade_cd = cascade_cooldown
	_attack_left = 0.8


## Dibuja los bloques de datos por encima de las baldosas (servidores verdes).
class DataBlocksView extends Node2D:
	var arena: Room

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if arena == null:
			return
		var blink := int(Time.get_ticks_msec() / 250) % 2
		for cell in arena.dynamic_blocks:
			var rect := Rect2(Vector2(cell) * Room.TILE + Vector2(2, 2), Vector2(Room.TILE - 4, Room.TILE - 4))
			draw_rect(rect, Color(0.08, 0.2, 0.14))
			draw_rect(rect, Color(0.4, 1.0, 0.6), false, 1.5)
			for row in 3:
				var y := rect.position.y + 7.0 + row * 8.0
				draw_line(Vector2(rect.position.x + 4, y), Vector2(rect.end.x - 10, y), Color(0.35, 0.8, 0.5, 0.8), 1.0)
				var lit := (row + blink + cell.x) % 2 == 0
				draw_circle(Vector2(rect.end.x - 6, y), 1.5, Color(0.5, 1.0, 0.6) if lit else Color(0.15, 0.4, 0.25))
