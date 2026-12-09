class_name ElReflejo
extends Boss
## Correcciones 8D: jefe oculto del final verdadero (GDD 2, ampliación).
## «Una versión de sí mismo consumida por la obsesión de aprobar»: usa el
## dibujo del personaje que elegiste, en sombras y más grande.
##
## Se mueve como un reflejo: va al punto opuesto al tuyo respecto al centro de
## la sala, pero nunca a menos de MIN_DISTANCE de ti (no hay choque inevitable).
## Ataques (siempre con aviso; nunca el mismo dos veces seguidas):
##   - Lápices rojos: abanico de proyectiles hacia ti (más en la fase 2).
##   - Copia: deja una copia que repite tu recorrido (como la de El Edificio).
##   - Lluvia de notas: círculos de aviso cerca de ti y luego cae la nota.
## Fase 2 (≤ 50 %): ataca más seguido.

const LIGHTNING_STRIKE := preload("res://scenes/bosses/retono_de_zeus/lightning_strike.tscn")
const DIGITAL_ECHO := preload("res://scenes/bosses/el_arquitecto/digital_echo.tscn")
const ATTACKS: Array[String] = ["lapices_rojos", "copia", "lluvia_de_notas"]
const CENTER := Vector2(320, 160)
const INNER := Rect2(56, 56, 528, 208)
const MIN_DISTANCE := 110.0
const SHADOW := Color(0.42, 0.36, 0.55)
const SHADOW_ANGRY := Color(0.7, 0.3, 0.38)

@export var attack_intervals: Array[float] = [2.2, 1.6]

## Aspecto del jugador (se pone antes de añadirlo a la sala).
var look: Dictionary = PlayerLook.default_look()
var _attack_left: float = 1.6
var _last_attack: String = ""

@onready var art: FrameAnim = $Visual/Art


var _sheets: Dictionary = {}
var _anim: String = "idle"
var _anim_time: float = 0.0
var _attack_anim_left: float = 0.0
## Para pruebas: animaciones que ya usó.
var anims_used: Dictionary = {}

const ANIM_FPS := {"idle": 4.0, "walk": 8.0, "attack": 10.0}
const ATTACK_ANIM_TIME := 0.4


func _ready() -> void:
	super._ready()
	for anim in ANIM_FPS:
		_sheets[anim] = load(PlayerLook.sheet_path(look, anim))
	art.texture = _sheets["idle"]
	art.hframes = 4
	art.vframes = 8
	art.fps = 0.0  # los cuadros los elige _animate (dirección y movimiento)
	art.set_meta("feet_row", 45.0)
	art.material = PlayerLook.recolor_material(look)
	art.self_modulate = SHADOW


## Correcciones 8D (2.ª ronda): usa las animaciones del personaje (reposo,
## caminar y lanzar, en 8 direcciones), siempre mirándote.
func _process(delta: float) -> void:
	_animate(delta)


func _animate(delta: float) -> void:
	_attack_anim_left = maxf(_attack_anim_left - delta, 0.0)
	var anim := "idle"
	if _attack_anim_left > 0.0:
		anim = "attack"
	elif velocity.length() > 8.0:
		anim = "walk"
	if anim != _anim:
		_anim = anim
		_anim_time = 0.0
		art.texture = _sheets[anim]
	anims_used[anim] = true
	_anim_time += delta
	var col := int(_anim_time * ANIM_FPS[anim])
	col = mini(col, 3) if anim == "attack" else col % 4
	var row := 0
	if is_instance_valid(target):
		row = Player.dir_to_row8(position.direction_to(target_local()))
	art.frame = row * 4 + col


func _throw() -> void:
	_attack_anim_left = ATTACK_ANIM_TIME
	_anim_time = 0.0
	if _anim == "attack":
		return
	_anim = "attack"
	art.texture = _sheets["attack"]


## Retrato para la caja de diálogo: la cara del personaje, en sombras.
func get_portrait() -> Texture2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(PlayerLook.sheet_path(look, "idle"))
	atlas.region = Rect2(8, 2, 24, 24)
	return atlas


func _desired_velocity(_delta: float) -> Vector2:
	if is_transitioning or not is_instance_valid(target):
		return Vector2.ZERO
	return (mirror_goal(target_local()) - position).limit_length(move_speed * 1.5)


## Punto opuesto al jugador, dentro de la sala y a una distancia segura.
static func mirror_goal(player_pos: Vector2) -> Vector2:
	var goal := CENTER * 2.0 - player_pos
	goal = Vector2(clampf(goal.x, INNER.position.x, INNER.end.x), clampf(goal.y, INNER.position.y, INNER.end.y))
	if goal.distance_to(player_pos) >= MIN_DISTANCE:
		return goal
	# Demasiado cerca (estás en el centro): se aparta hacia donde quepa.
	var away := (goal - player_pos).normalized() if goal.distance_to(player_pos) > 1.0 else Vector2.UP
	for dir: Vector2 in [away, -away, away.orthogonal(), -away.orthogonal()]:
		var candidate := player_pos + dir * MIN_DISTANCE
		if INNER.has_point(candidate):
			return candidate
	# Último recurso: la esquina más lejana.
	var best := INNER.position
	for corner in [INNER.position, Vector2(INNER.end.x, INNER.position.y), INNER.end, Vector2(INNER.position.x, INNER.end.y)]:
		if corner.distance_to(player_pos) > best.distance_to(player_pos):
			best = corner
	return best


func _boss_process(delta: float) -> void:
	_attack_left -= delta
	if _attack_left <= 0.0:
		_choose_attack()
		_attack_left = attack_intervals[mini(phase - 1, attack_intervals.size() - 1)]


func _on_phase_changed(_new_phase: int) -> void:
	art.self_modulate = SHADOW_ANGRY
	_attack_left = 1.2


func _choose_attack() -> void:
	var options := ATTACKS.duplicate()
	options.erase(_last_attack)
	var attack: String = options[rng.randi_range(0, options.size() - 1)]
	_last_attack = attack
	log_attack(attack)
	flash(Color(2.2, 1.2, 1.2), 0.3)  # aviso antes de atacar
	_throw()
	match attack:
		"lapices_rojos":
			schedule(0.4, _red_pencils)
		"copia":
			schedule(0.3, _copy)
		"lluvia_de_notas":
			_grade_rain()


func _red_pencils() -> void:
	var aim := position.direction_to(target_local())
	var count := 5 if phase == 1 else 7
	for i in count:
		fire_projectile(aim.rotated((i - (count - 1) / 2.0) * 0.22), 105.0, 1, 520.0)


func _copy() -> void:
	for i in (1 if phase == 1 else 2):
		var echo: DigitalEcho = DIGITAL_ECHO.instantiate()
		echo.target = target
		echo.position = position
		echo.delay = 0.9 + i * 0.6
		echo.look_color = Color(1.0, 0.4, 0.45)
		spawn_requested.emit(echo)


func _grade_rain() -> void:
	var count := 3 if phase == 1 else 5
	var p := target_local()
	for i in count:
		var strike: LightningStrike = LIGHTNING_STRIKE.instantiate()
		var offset := Vector2.ZERO if i == 0 else Vector2(rng.randf_range(-70, 70), rng.randf_range(-50, 50))
		strike.position = p + offset
		strike.warn_time = 0.8
		strike.target = target
		strike.modulate = Color(1.0, 0.55, 0.55)
		spawn_requested.emit(strike)
