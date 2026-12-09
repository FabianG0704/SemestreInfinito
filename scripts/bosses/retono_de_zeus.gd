class_name RetonoDeZeus
extends Boss
## El Retoño de Zeus (Matemáticas). Árbol mitológico que controla los números,
## la geometría y los rayos (GDD, sección 6.1).
##
## Fase 1 (100 %–50 %): alterna cuatro ataques, siempre con aviso previo:
##   - Onda senoidal: abanico de proyectiles que ondulan.
##   - Plano cartesiano: rayos sobre los ejes que pasan por el jugador.
##   - Triángulo: rayos que forman un triángulo alrededor del jugador.
##   - Raíces: brotan bajo el jugador y en otros puntos; quedan como obstáculos.
## Fase 2 (≤ 50 %) "Tormenta eléctrica": ataques más rápidos y más grandes
## (diagonales, estrella de dos triángulos, más raíces y proyectiles) y
## además caen rayos continuamente cerca del jugador.
##
## Regla de justicia (Fase 5): la tormenta NUNCA se solapa con los patrones de
## rayos en línea (plano cartesiano, triángulo y estrella). Mientras uno de esos
## patrones está avisando o activo, la tormenta se pausa; y si acaba de caer un
## rayo de tormenta, el patrón espera a que ese rayo termine. Así siempre existe
## una zona segura alcanzable: difícil, pero esquivable.

const SINE_SHOT := preload("res://scenes/bosses/retono_de_zeus/sine_projectile.tscn")
const LIGHTNING_LINE := preload("res://scenes/bosses/retono_de_zeus/lightning_line.tscn")
const LIGHTNING_STRIKE := preload("res://scenes/bosses/retono_de_zeus/lightning_strike.tscn")
const ROOT_SPIKE := preload("res://scenes/bosses/retono_de_zeus/root_spike.tscn")

const ATTACKS: Array[String] = ["onda_senoidal", "plano_cartesiano", "triangulo", "raices"]
## Límites del interior de la sala (dentro de las paredes).
const INNER := Rect2(32, 32, 576, 256)

@export var attack_interval: float = 2.1
@export var phase2_speed_multiplier: float = 0.65
@export var storm_interval: float = 0.85
@export var drift_distance: float = 110.0
## Margen extra (segundos) sin tormenta después de un patrón de rayos.
@export var storm_pause_margin: float = 0.5

## Duración total de un rayo de tormenta (aviso + impacto).
const STRIKE_DURATION := 0.75
## Duración del rayo en línea una vez cae (debe coincidir con LightningLine.active_time).
const LINE_ACTIVE_TIME := 0.25

var _attack_left: float = 1.5
var _storm_left: float = 1.0
var _last_attack: String = ""
var _time: float = 0.0
var _home: Vector2 = Vector2.ZERO
## Segundos que la tormenta debe seguir en pausa (patrón de rayos en curso).
var _storm_pause_left: float = 0.0
## Segundos desde el último rayo de tormenta.
var _since_strike: float = 99.0

@onready var canopy: Node2D = $Visual/Canopy
@onready var formulas: Node2D = $Visual/Formulas


func _on_activated() -> void:
	_home = position


func _desired_velocity(_delta: float) -> Vector2:
	if is_transitioning:
		return Vector2.ZERO
	# Se balancea de lado a lado, sin abandonar su sitio.
	var goal := Vector2(_home.x + sin(_time * 0.7) * drift_distance, _home.y)
	return (goal - position) * 2.0


func _boss_process(delta: float) -> void:
	_time += delta
	formulas.rotation += delta * (0.6 if phase == 1 else 1.8)
	_attack_left -= delta
	if _attack_left <= 0.0:
		_choose_attack()
		_attack_left = attack_interval * (phase2_speed_multiplier if phase >= 2 else 1.0)
	if phase >= 2:
		_since_strike += delta
		_storm_pause_left = maxf(_storm_pause_left - delta, 0.0)
		_storm_left -= delta
		if _storm_left <= 0.0 and _storm_pause_left <= 0.0:
			_storm_strike()
			_storm_left = storm_interval


func _on_phase_changed(new_phase: int) -> void:
	if new_phase >= 2:
		canopy.modulate = Color(0.7, 1.3, 1.6)
		_attack_left = 1.0
		_storm_left = 1.2


func _choose_attack() -> void:
	var options := ATTACKS.duplicate()
	options.erase(_last_attack)  # nunca el mismo ataque dos veces seguidas
	var attack: String = options[rng.randi_range(0, options.size() - 1)]
	_last_attack = attack
	log_attack(attack)
	flash(Color(2.0, 2.0, 0.6), 0.3)  # aviso: el árbol brilla antes de atacar
	match attack:
		"onda_senoidal":
			schedule(0.35, _sine_wave)
		"plano_cartesiano":
			_line_pattern(_cartesian, 0.9)
		"triangulo":
			_line_pattern(_triangle, 0.8)
		"raices":
			_roots()


## Lanza un patrón de rayos en línea sin solaparlo con la tormenta:
## 1. Pausa la tormenta desde ya hasta que el patrón termine (+ margen).
## 2. Si un rayo de tormenta sigue cayendo, espera a que termine antes de avisar.
func _line_pattern(pattern: Callable, warn: float) -> void:
	var wait := 0.0
	if phase >= 2:
		wait = maxf(STRIKE_DURATION - _since_strike, 0.0)
		_storm_pause_left = maxf(_storm_pause_left, wait + warn + LINE_ACTIVE_TIME + storm_pause_margin)
	if wait > 0.0:
		schedule(wait, pattern)
	else:
		pattern.call()


## true si la tormenta está en pausa por un patrón de rayos (lo usan las pruebas).
func is_storm_paused() -> bool:
	return _storm_pause_left > 0.0


func _sine_wave() -> void:
	var aim := position.direction_to(target_local())
	var count := 3 if phase == 1 else 5
	var spread := 0.3
	for i in count:
		var angle := (i - (count - 1) / 2.0) * spread
		var shot: SineProjectile = SINE_SHOT.instantiate()
		shot.setup(aim.rotated(angle), 95.0, 1, 520.0)
		shot.amplitude = 14.0 if phase == 1 else 20.0
		shot.position = position + aim * 24.0
		spawn_requested.emit(shot)


func _cartesian() -> void:
	var p := target_local()
	_line(Vector2(p.x, INNER.position.y), Vector2(p.x, INNER.end.y))
	_line(Vector2(INNER.position.x, p.y), Vector2(INNER.end.x, p.y))
	if phase >= 2:  # rectas y = x  e  y = -x  que pasan por el jugador
		for slope in [1.0, -1.0]:
			_line(p + Vector2(-300, -300 * slope), p + Vector2(300, 300 * slope))


func _triangle() -> void:
	var p := target_local()
	var radius := 70.0 if phase == 1 else 90.0
	var rotations := [rng.randf_range(0.0, TAU)]
	if phase >= 2:
		rotations.append(rotations[0] + PI)  # segundo triángulo invertido: estrella
	for r: float in rotations:
		var vertices: Array[Vector2] = []
		for i in 3:
			vertices.append(p + Vector2.RIGHT.rotated(r + TAU * i / 3.0) * radius)
		for i in 3:
			_line(vertices[i], vertices[(i + 1) % 3], 0.8)


func _roots() -> void:
	var p := target_local()
	var count := 3 if phase == 1 else 5
	var positions: Array[Vector2] = [p]
	for i in count - 1:
		positions.append(arena.get_random_floor_position(rng, position, 60.0) if arena else p)
	for pos in positions:
		var spike: RootSpike = ROOT_SPIKE.instantiate()
		spike.position = pos
		spike.target = target
		spike.lifetime = 4.5 if phase == 1 else 6.0
		spawn_requested.emit(spike)


func _storm_strike() -> void:
	_since_strike = 0.0
	var strike: LightningStrike = LIGHTNING_STRIKE.instantiate()
	strike.position = target_local() + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
	strike.target = target
	spawn_requested.emit(strike)


func _line(a: Vector2, b: Vector2, warn: float = 0.9) -> void:
	var clipped := clip_segment(a, b, INNER)
	if clipped.is_empty():
		return
	var line: LightningLine = LIGHTNING_LINE.instantiate()
	line.from = clipped[0]
	line.to = clipped[1]
	line.warn_time = warn
	line.target = target
	spawn_requested.emit(line)


## Recorta el segmento a-b al rectángulo (algoritmo de Liang-Barsky), para que
## los rayos no se dibujen sobre las paredes. Devuelve [] si queda fuera.
static func clip_segment(a: Vector2, b: Vector2, rect: Rect2) -> Array[Vector2]:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	var p := [-d.x, d.x, -d.y, d.y]
	var q := [a.x - rect.position.x, rect.end.x - a.x, a.y - rect.position.y, rect.end.y - a.y]
	for i in 4:
		if is_zero_approx(p[i]):
			if q[i] < 0.0:
				return []
			continue
		var t: float = q[i] / p[i]
		if p[i] < 0.0:
			t0 = maxf(t0, t)
		else:
			t1 = minf(t1, t)
	if t0 > t1:
		return []
	return [a + d * t0, a + d * t1]
