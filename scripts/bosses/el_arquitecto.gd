class_name ElArquitecto
extends Boss
## El Arquitecto (Programación, GDD 6.2): inteligencia artificial que tomó el
## control del programa académico. "Aprende" mediante reglas y estados
## predefinidos (no es una IA real):
##   - Observa en qué tercio de la sala pasas más tiempo y, desde la fase 2,
##     pone el hueco del Barrido de código donde menos te gusta estar.
##   - Cada fase es una "optimización": ataques más rápidos y más grandes.
##
## Ataques (siempre con aviso; nunca repite el mismo dos veces seguidas):
##   - Invocar: hace aparecer robots de práctica y bugs (máximo 3 a la vez).
##   - Copia digital: un holograma tuyo que repite tu recorrido con retraso.
##   - Barrido de código: fila de proyectiles con un hueco SIEMPRE alcanzable.
##   - Ráfaga binaria: anillos de proyectiles.
##
## Reglas de justicia (petición tras la Fase 4):
##   - Mientras cruza un Barrido de código no lanza Ráfagas ni otro Barrido,
##     y mientras cruzan los anillos de una Ráfaga no lanza un Barrido.
##   - El hueco del Barrido se elige dentro de la distancia que puedes recorrer
##     antes de que llegue la fila (con un 30 % de margen).
##   - Las copias digitales nunca son más rápidas que tú.

const CODE_WALL := preload("res://scenes/bosses/el_arquitecto/code_wall.tscn")
const DIGITAL_ECHO := preload("res://scenes/bosses/el_arquitecto/digital_echo.tscn")
const ROBOT := preload("res://scenes/enemies/robot_de_practica.tscn")
const BUG := preload("res://scenes/enemies/bug.tscn")

const ATTACKS: Array[String] = ["invocar", "copia_digital", "barrido_de_codigo", "rafaga_binaria"]
const INNER := Rect2(32, 32, 576, 256)
## Velocidad del jugador que se usa para garantizar que el hueco es alcanzable.
const PLAYER_SPEED := 130.0
const MAX_MINIONS := 3

@export var attack_intervals: Array[float] = [2.4, 2.0, 1.7]
@export var wall_speeds: Array[float] = [55.0, 62.0, 70.0]

## Tiempo que el jugador pasó en cada tercio de la sala (izquierda, centro, derecha).
var zone_time: Array[float] = [0.0, 0.0, 0.0]
## Registro de cada Barrido: {"gap", "player_x", "max_dx", "direction"} (para pruebas).
var wall_log: Array[Dictionary] = []
var _attack_left: float = 1.2
var _wall_left: float = 0.0
## Tiempo durante el que los proyectiles de una Ráfaga siguen cruzando la sala.
var _ring_left: float = 0.0
var _last_attack: String = ""
var _goal: Vector2 = Vector2.ZERO
var _goal_left: float = 0.0
var _glitch_left: float = 0.0
var _walls_fired: int = 0

@onready var halo: Node2D = $Visual/Halo
@onready var code_labels: Node2D = $Visual/Code
@onready var core: Polygon2D = $Visual/Core


func _on_activated() -> void:
	_goal = position


func _desired_velocity(delta: float) -> Vector2:
	if is_transitioning:
		return Vector2.ZERO
	_goal_left -= delta
	if _goal_left <= 0.0:
		_goal_left = 3.0
		_goal = Vector2(rng.randf_range(140.0, 500.0), rng.randf_range(70.0, 110.0))
	return (_goal - position).limit_length(60.0)


func _boss_process(delta: float) -> void:
	halo.rotation += delta * (0.8 + 0.7 * phase)
	code_labels.rotation -= delta * 0.5 * phase
	_track_player(delta)
	_glitch(delta)
	_wall_left = maxf(_wall_left - delta, 0.0)
	_ring_left = maxf(_ring_left - delta, 0.0)
	_attack_left -= delta
	if _attack_left <= 0.0:
		if _choose_attack():
			_attack_left = attack_intervals[clampi(phase - 1, 0, attack_intervals.size() - 1)]
		else:
			_attack_left = 0.4  # nada permitido ahora: vuelve a intentarlo en un momento


func _on_phase_changed(new_phase: int) -> void:
	core.color = Color(0.2, 0.9, 1.0) if new_phase == 2 else Color(1.0, 0.35, 0.5)
	_attack_left = 1.0


func _on_death() -> void:
	super._on_death()  # Fase 8D: animación de derrota
	# Al caer el Arquitecto, sus invocados se apagan con él.
	if arena and arena.has_method("kill_other_enemies"):
		arena.kill_other_enemies.call_deferred(self)


## "Aprendizaje": cuánto tiempo pasa el jugador en cada tercio.
func _track_player(delta: float) -> void:
	var x := target_local().x
	var zone := clampi(int((x - INNER.position.x) / (INNER.size.x / 3.0)), 0, 2)
	zone_time[zone] += delta


func least_used_zone() -> int:
	var best := 0
	for i in 3:
		if zone_time[i] < zone_time[best]:
			best = i
	return best


func _glitch(delta: float) -> void:
	_glitch_left -= delta
	if _glitch_left <= 0.0:
		_glitch_left = rng.randf_range(0.15, 0.5)
		visual.position = Vector2(rng.randf_range(-2, 2) * phase, 0) if rng.randf() < 0.4 else Vector2.ZERO


## Devuelve false si ahora mismo ningún ataque cumple las reglas.
func _choose_attack() -> bool:
	var options := ATTACKS.duplicate()
	options.erase(_last_attack)
	if _wall_left > 0.0:  # justicia: nada de ráfagas ni otro barrido mientras cruza uno
		options.erase("barrido_de_codigo")
		options.erase("rafaga_binaria")
	if _ring_left > 0.0:  # ni barrido mientras cruzan los anillos
		options.erase("barrido_de_codigo")
	if minion_count() >= MAX_MINIONS:
		options.erase("invocar")
	if options.is_empty():
		return false
	var attack: String = options[rng.randi_range(0, options.size() - 1)]
	_last_attack = attack
	log_attack(attack)
	flash(Color(0.6, 2.0, 2.0), 0.3)
	match attack:
		"invocar":
			_summon()
		"copia_digital":
			_echo()
		"barrido_de_codigo":
			_code_sweep()
		"rafaga_binaria":
			_ring_left = 0.4 + 0.55 * (phase - 1) + 2.6
			schedule(0.4, _binary_burst.bind(0))
	return true


func minion_count() -> int:
	if arena == null or not arena.has_method("get_alive_count"):
		return 0
	return maxi(arena.get_alive_count() - 1, 0)


func _summon() -> void:
	var scenes: Array[PackedScene] = [ROBOT, ROBOT]
	if phase >= 2:
		scenes[1] = BUG
	var room_for := MAX_MINIONS - minion_count()
	for i in mini(scenes.size(), room_for):
		var minion: Enemy = scenes[i].instantiate()
		var pos := target_local()
		if arena:
			pos = arena.get_random_floor_position(rng, target_local(), 110.0)
		minion.position = pos
		minion.setup(target, arena, rng)
		spawn_requested.emit(minion)


func _echo() -> void:
	var delays: Array[float] = [0.9]
	if phase >= 3:
		delays.append(1.6)
	for d in delays:
		var echo: DigitalEcho = DIGITAL_ECHO.instantiate()
		echo.delay = d
		echo.lifetime = 4.5 + phase * 0.5
		echo.target = target
		if target is Player:
			echo.look_color = PlayerLook.body_color(target.look)
		echo.position = target_local()
		spawn_requested.emit(echo)


## Barrido de código con un hueco garantizado al alcance del jugador.
func _code_sweep() -> void:
	var wall: CodeWall = CODE_WALL.instantiate()
	var speed := wall_speeds[clampi(phase - 1, 0, wall_speeds.size() - 1)]
	wall.speed = speed
	wall.left = INNER.position.x + 8.0
	wall.right = INNER.end.x - 8.0
	wall.direction = 1.0 if (phase < 3 or _walls_fired % 2 == 0) else -1.0
	wall.start_y = INNER.position.y + 12.0 if wall.direction > 0.0 else INNER.end.y - 12.0
	wall.travel = INNER.size.y - 16.0
	var p := target_local()
	# Tiempo hasta que la fila llega a la altura del jugador (mínimo, el aviso).
	var time_available := wall.warn_time + absf(p.y - wall.start_y) / speed
	var max_dx := PLAYER_SPEED * maxf(time_available - 0.25, 0.3) * 0.7
	var wanted := p.x
	if phase >= 2:  # "aprendió": hueco en el tercio que menos usas
		wanted = INNER.position.x + (least_used_zone() + 0.5) * INNER.size.x / 3.0
	else:
		wanted = p.x + rng.randf_range(-max_dx, max_dx)
	var half := wall.gap_width / 2.0
	var gap := clampf(wanted, p.x - max_dx, p.x + max_dx)
	gap = clampf(gap, wall.left + half, wall.right - half)
	wall.gap_center = gap
	wall_log.append({"gap": gap, "player_x": p.x, "max_dx": max_dx, "direction": wall.direction,
			"gap_width": wall.gap_width})
	_walls_fired += 1
	_wall_left = wall.warn_time + wall.travel / speed
	spawn_requested.emit(wall)


## Ráfaga binaria: anillos de proyectiles. Fase 2: dos anillos; fase 3: tres.
func _binary_burst(ring: int) -> void:
	var count := 10 if phase == 1 else 12
	var offset := (PI / count) * ring
	for i in count:
		fire_projectile(Vector2.RIGHT.rotated(offset + TAU * i / count), 85.0 + 10.0 * phase)
	if ring + 1 < phase:
		schedule(0.55, _binary_burst.bind(ring + 1))
