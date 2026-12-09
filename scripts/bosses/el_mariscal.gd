class_name ElMariscal
extends Boss
## El Mariscal (Evaluación definitiva, GDD 7): guardián final del sistema.
## Nadie recuerda haberlo derrotado. Representa la presión académica
## acumulada. Estética invernal, sin símbolos políticos ni personas reales.
##
## Fase I — Evaluación inicial: disparos precisos, espiral y anillos con
##   huecos. La presión sube: cada ataque llega un poco antes que el anterior.
## Fase II — Invierno académico: congela franjas junto a las paredes (como
##   máximo dos lados) y lanza tormentas de copos con huecos amplios.
## Fase III — La Definitiva: el hielo se derrite y se transforma. Usa
##   versiones de los ataques de los cinco guardianes, uno cada vez:
##   rayos (Matemáticas), barrido de código (Programación), balones (Bases de
##   Datos), campo gravitacional (Física) y rayos entre puntos (Redes).
##
## Reglas de justicia:
##   - En la fase 3 nunca hay dos ecos a la vez: espera a que termine uno.
##   - El barrido de código deja el hueco a tu alcance (misma regla que El
##     Arquitecto) y nunca sale con balones o un campo gravitacional activos.
##   - Nunca congela más de dos lados; el centro de la sala siempre queda libre.
##   - Los copos dejan más de 60 px de hueco entre ellos.

const LIGHTNING_STRIKE := preload("res://scenes/bosses/retono_de_zeus/lightning_strike.tscn")
const CODE_WALL := preload("res://scenes/bosses/el_arquitecto/code_wall.tscn")
const ENERGY_BALL := preload("res://scenes/bosses/guardian_del_registro/energy_ball.tscn")
const GRAVITY_WELL := preload("res://scenes/bosses/experimentalista/gravity_well.tscn")
const LINK_BEAM := preload("res://scenes/bosses/nodo_maestro/link_beam.tscn")
const FROST_BAND := preload("res://scenes/bosses/mariscal/frost_band.tscn")
const SNOW_STORM := preload("res://scenes/bosses/mariscal/snow_storm.tscn")

const PHASE_ATTACKS := {
	1: ["disparo_preciso", "espiral", "anillos"],
	2: ["disparo_preciso", "congelar", "tormenta"],
	3: ["eco_zeus", "eco_arquitecto", "eco_guardian", "eco_experimentalista", "eco_nodo"],
}
const INNER := Rect2(32, 32, 576, 256)
const PLAYER_SPEED := 130.0
const MAX_FROZEN_SIDES := 2
const FROST_SIDES := {
	"izquierda": Rect2(32, 32, 64, 256),
	"derecha": Rect2(544, 32, 64, 256),
	"arriba": Rect2(32, 32, 576, 48),
	"abajo": Rect2(32, 240, 576, 48),
}

@export var base_intervals: Array[float] = [2.3, 2.0, 1.2]
## Presión progresiva (fase 1): cuánto se acorta el intervalo por ataque.
@export var pressure_step: float = 0.08
@export var min_interval: float = 1.4

var frozen: Dictionary = {}  # lado -> FrostBand
var wall_log: Array[Dictionary] = []
## Registro de ecos usados en la fase 3.
var echoes_used: Dictionary = {}
var _attack_left: float = 1.5
var _last_attack: String = ""
var _attacks_in_phase: int = 0
## Fase 3: segundos hasta que termine el eco actual.
var _busy_left: float = 0.0
var _spiral_left: float = 0.0
var _spiral_angle: float = 0.0
var _spiral_tick: float = 0.0
var _balls: Array[EnergyBall] = []
var _well: GravityWell
## Fase 3: ecos ya usados en esta ronda. Usa los 5 antes de repetir.
var _echo_cycle: Dictionary = {}
var _goal: Vector2 = Vector2.ZERO
var _goal_left: float = 0.0
var _time: float = 0.0

@onready var docs: Node2D = $Visual/Docs
@onready var eyes: Node2D = $Visual/Eyes
@onready var definitiva: Node2D = $Visual/Definitiva
@onready var coat: Polygon2D = $Visual/Coat


func _on_activated() -> void:
	_goal = position
	definitiva.visible = false


func is_busy() -> bool:
	return _busy_left > 0.0


func current_interval() -> float:
	var base: float = base_intervals[clampi(phase - 1, 0, base_intervals.size() - 1)]
	if phase == 1:
		return maxf(min_interval, base - pressure_step * _attacks_in_phase)
	return base


func _desired_velocity(delta: float) -> Vector2:
	if is_transitioning:
		return Vector2.ZERO
	_goal_left -= delta
	if _goal_left <= 0.0:
		_goal_left = 2.8
		_goal = Vector2(rng.randf_range(200.0, 440.0), rng.randf_range(100.0, 140.0))
	return (_goal - position).limit_length(40.0)


func _boss_process(delta: float) -> void:
	_time += delta
	docs.rotation += delta * (0.5 + 0.5 * phase)
	definitiva.rotation -= delta * 0.8
	_busy_left = maxf(_busy_left - delta, 0.0)
	_process_spiral(delta)
	for i in range(_balls.size() - 1, -1, -1):
		if not is_instance_valid(_balls[i]):
			_balls.remove_at(i)
	_attack_left -= delta
	if _attack_left <= 0.0:
		if _choose_attack():
			_attack_left = current_interval()
		else:
			_attack_left = 0.3


func _on_phase_changed(new_phase: int) -> void:
	_attacks_in_phase = 0
	_spiral_left = 0.0
	_attack_left = 1.2
	if new_phase == 2:
		eyes.modulate = Color(0.6, 0.95, 1.0)
	elif new_phase == 3:
		# La Definitiva: el hielo se derrite y el jefe se transforma.
		for side in frozen:
			if is_instance_valid(frozen[side]):
				frozen[side].melt()
		frozen.clear()
		definitiva.visible = true
		coat.color = Color(0.85, 0.82, 0.72)
		eyes.modulate = Color(1.0, 0.3, 0.3)


func _on_death() -> void:
	super._on_death()  # Fase 8D: animación de derrota
	for side in frozen:
		if is_instance_valid(frozen[side]):
			frozen[side].melt()
	for ball in _balls:
		if is_instance_valid(ball):
			ball.queue_free()
	if is_instance_valid(_well):
		_well.queue_free()


func frozen_sides() -> int:
	var count := 0
	for side in frozen:
		if is_instance_valid(frozen[side]):
			count += 1
	return count


## Devuelve false si ahora mismo ningún ataque cumple las reglas.
func _choose_attack() -> bool:
	if phase == 3 and is_busy():
		return false
	if _spiral_left > 0.0:
		return false
	var options: Array = PHASE_ATTACKS[phase].duplicate()
	options.erase(_last_attack)
	if frozen_sides() >= MAX_FROZEN_SIDES:
		options.erase("congelar")
	if phase == 3:
		# El barrido de código solo sin balones ni campo (hueco siempre alcanzable).
		if not _balls.is_empty() or (is_instance_valid(_well) and not _well.is_queued_for_deletion()):
			options.erase("eco_arquitecto")
		# Ronda: primero los ecos que aún no salieron en esta ronda, para que
		# siempre se vean los 5 guardianes y no se repita siempre el mismo.
		if _echo_cycle.size() >= PHASE_ATTACKS[3].size():
			_echo_cycle.clear()
		var fresh: Array = options.filter(func(a: String) -> bool: return not _echo_cycle.has(a))
		if fresh.is_empty() and not _echo_cycle.has("eco_arquitecto"):
			# Solo falta el barrido y está bloqueado por los balones: no lances
			# más balones, así el barrido puede salir pronto.
			fresh = options.filter(func(a: String) -> bool: return a != "eco_guardian")
		if not fresh.is_empty():
			options = fresh
	if options.is_empty():
		return false
	var attack: String = options[rng.randi_range(0, options.size() - 1)]
	_last_attack = attack
	_attacks_in_phase += 1
	log_attack(attack)
	flash(Color(1.4, 1.8, 2.4), 0.3)
	match attack:
		"disparo_preciso":
			for k in 3:
				schedule(0.35 * k + 0.3, _aimed_burst)
		"espiral":
			_spiral_left = 2.4
		"anillos":
			_rings()
		"congelar":
			_freeze()
		"tormenta":
			_storm()
		"eco_zeus":
			_echo_zeus()
		"eco_arquitecto":
			_echo_arquitecto()
		"eco_guardian":
			_echo_guardian()
		"eco_experimentalista":
			_echo_experimentalista()
		"eco_nodo":
			_echo_nodo()
	if attack.begins_with("eco_"):
		echoes_used[attack] = true
		_echo_cycle[attack] = true
	return true


# --- Fase I ----------------------------------------------------------------------

func _aimed_burst() -> void:
	var aim := position.direction_to(target_local())
	if aim == Vector2.ZERO:
		aim = Vector2.DOWN
	for i in 3:
		fire_projectile(aim.rotated((i - 1) * 0.14), 140.0)


func _process_spiral(delta: float) -> void:
	if _spiral_left <= 0.0:
		return
	_spiral_left -= delta
	_spiral_angle += delta * 2.2
	_spiral_tick -= delta
	if _spiral_tick <= 0.0:
		_spiral_tick = 0.11
		for arm in 2:
			fire_projectile(Vector2.RIGHT.rotated(_spiral_angle + PI * arm), 90.0)


## Dos anillos con huecos: el hueco del segundo está girado respecto al primero.
func _rings() -> void:
	for ring in 2:
		schedule(0.5 * ring + 0.2, _ring.bind(ring))


func _ring(ring: int) -> void:
	var count := 20
	var gap_at := position.direction_to(target_local()).angle() + (PI * 0.5 if ring == 1 else 0.0)
	for i in count:
		var angle := TAU * i / count
		if absf(angle_difference(angle, gap_at)) < 0.5 or absf(angle_difference(angle, gap_at + PI)) < 0.5:
			continue  # dos huecos opuestos de ~57°
		fire_projectile(Vector2.RIGHT.rotated(angle), 95.0)


# --- Fase II ---------------------------------------------------------------------

func _freeze() -> void:
	var p := target_local()
	var options: Array[String] = []
	for side: String in FROST_SIDES:
		if not frozen.has(side) or not is_instance_valid(frozen[side]):
			# Nunca congela dos lados opuestos a la vez (el centro queda amplio).
			var opposite: String = {"izquierda": "derecha", "derecha": "izquierda", "arriba": "abajo", "abajo": "arriba"}[side]
			if frozen.has(opposite) and is_instance_valid(frozen[opposite]):
				continue
			options.append(side)
	if options.is_empty():
		return
	# Prefiere el lado donde estás: te obliga a moverte (con aviso).
	options.sort_custom(func(a: String, b: String) -> bool:
		return FROST_SIDES[a].get_center().distance_to(p) < FROST_SIDES[b].get_center().distance_to(p))
	var side: String = options[0]
	var band: FrostBand = FROST_BAND.instantiate()
	band.rect = FROST_SIDES[side]
	band.target = target
	frozen[side] = band
	spawn_requested.emit(band)


func _storm() -> void:
	var storm: SnowStorm = SNOW_STORM.instantiate()
	storm.set_seed(rng.randi())
	storm.wind = 0.25 if rng.randf() < 0.5 else -0.25
	spawn_requested.emit(storm)


# --- Fase III: La Definitiva -----------------------------------------------------

func _echo_zeus() -> void:
	var p := target_local()
	var spots: Array[Vector2] = [p]
	for attempt in 30:
		if spots.size() >= 4:
			break
		var s := Vector2(rng.randf_range(INNER.position.x + 24, INNER.end.x - 24), rng.randf_range(INNER.position.y + 24, INNER.end.y - 24))
		if s.distance_to(p) > 70.0:
			spots.append(s)
	for i in spots.size():
		schedule(0.15 * i, _strike_at.bind(spots[i]))
	_busy_left = 0.15 * spots.size() + 0.8


func _strike_at(pos: Vector2) -> void:
	var strike: LightningStrike = LIGHTNING_STRIKE.instantiate()
	strike.position = pos
	strike.target = target
	spawn_requested.emit(strike)


func _echo_arquitecto() -> void:
	var wall: CodeWall = CODE_WALL.instantiate()
	var speed := 65.0
	wall.speed = speed
	wall.left = INNER.position.x + 8.0
	wall.right = INNER.end.x - 8.0
	var p := target_local()
	# Sale del lado más lejano a ti, para darte el máximo tiempo.
	wall.direction = 1.0 if p.y > INNER.get_center().y else -1.0
	wall.start_y = INNER.position.y + 12.0 if wall.direction > 0.0 else INNER.end.y - 12.0
	wall.travel = INNER.size.y - 16.0
	var time_available := wall.warn_time + absf(p.y - wall.start_y) / speed
	var max_dx := PLAYER_SPEED * maxf(time_available - 0.25, 0.3) * 0.7
	var half := wall.gap_width / 2.0
	var gap := clampf(p.x + rng.randf_range(-max_dx, max_dx), p.x - max_dx, p.x + max_dx)
	gap = clampf(gap, wall.left + half, wall.right - half)
	wall.gap_center = gap
	wall_log.append({"gap": gap, "player_x": p.x, "max_dx": max_dx})
	spawn_requested.emit(wall)
	_busy_left = wall.warn_time + wall.travel / speed + 0.2


func _echo_guardian() -> void:
	for i in 2:
		var dir := position.direction_to(target_local()).rotated((i - 0.5) * 0.9)
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		var ball: EnergyBall = ENERGY_BALL.instantiate()
		ball.velocity = dir * 105.0
		ball.lifetime = 4.5
		ball.target = target
		ball.arena = arena
		ball.position = position + dir * 26.0
		_balls.append(ball)
		spawn_requested.emit(ball)
	_busy_left = 1.6


func _echo_experimentalista() -> void:
	_well = GRAVITY_WELL.instantiate()
	var p := target_local()
	var pos := p + Vector2.RIGHT.rotated(rng.randf() * TAU) * 90.0
	_well.position = pos.clamp(INNER.position + Vector2(30, 30), INNER.end - Vector2(30, 30))
	_well.strength = 60.0
	_well.active_time = 2.6
	_well.target = target
	spawn_requested.emit(_well)
	_busy_left = _well.warn_time + _well.active_time + 0.2


func _echo_nodo() -> void:
	var p := target_local()
	var longest := 0.0
	for i in 3:
		# Enlaces que cruzan la sala cerca de ti, de pared a pared.
		var angle := rng.randf() * PI
		var dir := Vector2.RIGHT.rotated(angle)
		var center := p + dir.orthogonal() * rng.randf_range(-70.0, 70.0)
		var beam: LinkBeam = LINK_BEAM.instantiate()
		beam.a = _clip_to_inner(center, -dir)
		beam.b = _clip_to_inner(center, dir)
		beam.target = target
		spawn_requested.emit(beam)
		longest = maxf(longest, beam.warn_time + beam.active_time)
	_busy_left = longest + 0.3


func _clip_to_inner(from: Vector2, dir: Vector2) -> Vector2:
	var p := from.clamp(INNER.position, INNER.end)
	for i in 80:
		var next := p + dir * 8.0
		if not INNER.has_point(next):
			break
		p = next
	return p
