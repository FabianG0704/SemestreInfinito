class_name Hud
extends CanvasLayer
## HUD de combate. Solo muestra datos: la partida le pasa los valores.

## Fase 8A: HUD al estilo de los roguelites clásicos (dibujo propio): solo lo
## que necesitas en combate. Corazones de estabilidad, créditos, los objetos del
## morral y la materia actual. El intento, la semilla y tu nombre están en la
## pausa; ya no ocupan la pantalla.

const HEART_FULL := preload("res://assets/ui/hud/heart_full.png")
const HEART_EMPTY := preload("res://assets/ui/hud/heart_empty.png")
const CREDIT_ICON := preload("res://assets/ui/hud/credit.png")
const HEARTS_ORIGIN := Vector2(8, 7)
const HEARTS_PER_ROW := 13
const HEART_STEP := Vector2(11, 13)
const SLOTS_ORIGIN := Vector2(232, 7)
const SLOT_SIZE := 26.0
const SLOT_GAP := 4.0

@onready var band: Control = $TopBar/Band
@onready var info_label: Label = $TopBar/InfoLabel
@onready var credits_label: Label = $TopBar/CreditsLabel
@onready var message_label: Label = $MessageLabel
@onready var minimap: Minimap = $Minimap
@onready var boss_bar: Control = $BossBar
@onready var boss_bar_name: Label = $BossBar/Name
@onready var boss_bar_fill: ColorRect = $BossBar/Fill
@onready var boss_intro: Control = $BossIntro
@onready var boss_intro_subtitle: Label = $BossIntro/Box/Subtitle
@onready var boss_intro_name: Label = $BossIntro/Box/Name
@onready var boss_intro_quote: Label = $BossIntro/Box/Quote

var stability: int = 0
var max_stability: int = 0
var bag: Array[ItemData] = []
var bag_size: int = 4
## Fase 8C: un TextureRect por casilla. Dibujar los íconos con draw_texture en
## _draw los dejaba a veces como cuadros blancos (el ícono recién cargado no
## llegaba al primer dibujo); como nodos se pintan siempre bien.
var slot_icons: Array[TextureRect] = []
## Enemigos vivos (ya no se muestra; lo usa quien lo necesite).
var enemies_alive: int = 0

var _message_left: float = 0.0
var _intro_left: float = 0.0
const BOSS_BAR_WIDTH := 398.0


func _process(delta: float) -> void:
	if _intro_left > 0.0:
		_intro_left -= delta
		if _intro_left <= 0.0:
			boss_intro.hide()
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			message_label.text = ""


func _ready() -> void:
	band.draw.connect(_draw_band)


func set_stability(current: int, maximum: int) -> void:
	stability = current
	max_stability = maximum
	band.queue_redraw()


## Objetos del morral (casillas de arriba).
func set_bag(items: Array[ItemData], size: int) -> void:
	bag = items.duplicate()
	bag_size = size
	while slot_icons.size() < bag_size:
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = SLOTS_ORIGIN + Vector2(slot_icons.size() * (SLOT_SIZE + SLOT_GAP), 0)
		icon.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		band.add_child(icon)
		slot_icons.append(icon)
	for i in slot_icons.size():
		slot_icons[i].texture = bag[i].get_icon() if i < bag.size() and i < bag_size else null
	band.queue_redraw()


## Solo se muestra la materia (con su bloque). Los demás datos van a la pausa.
func set_run_info(_attempt: int, subject_name: String, _seed_value: int, _player_name: String = "") -> void:
	info_label.text = subject_name.to_upper()


func _draw_band() -> void:
	# Corazones: uno por punto de estabilidad (hasta 2 filas).
	# Con más de 2 filas de estabilidad se dibujan 2 filas y el resto como número.
	var shown := mini(max_stability, HEARTS_PER_ROW * 2)
	if shown < max_stability:
		var extra := Vector2(HEARTS_ORIGIN.x + HEARTS_PER_ROW * HEART_STEP.x + 2, HEARTS_ORIGIN.y + HEART_STEP.y + 9)
		band.draw_string(credits_label.get_theme_font("font"), extra, "+%d" % (max_stability - shown), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	for i in shown:
		var row := floori(float(i) / HEARTS_PER_ROW)
		var col := i % HEARTS_PER_ROW
		var pos := HEARTS_ORIGIN + Vector2(col * HEART_STEP.x, row * HEART_STEP.y)
		band.draw_texture(HEART_FULL if i < stability else HEART_EMPTY, pos)
	# Créditos: moneda y contador.
	band.draw_texture(CREDIT_ICON, Vector2(174, 16))
	# Morral: casillas con el color de cada objeto.
	for i in bag_size:
		var rect := Rect2(SLOTS_ORIGIN + Vector2(i * (SLOT_SIZE + SLOT_GAP), 0), Vector2(SLOT_SIZE, SLOT_SIZE))
		band.draw_rect(rect, Color(0.09, 0.08, 0.1))
		band.draw_rect(rect, Color(0.55, 0.53, 0.58), false, 1.0)
		if i < bag.size() and bag[i].get_icon() == null:  # objeto sin ícono: rombo de su color
			var c := rect.get_center()
			var r := 7.0
			var diamond := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
			band.draw_colored_polygon(diamond, bag[i].color)
			diamond.append(diamond[0])
			band.draw_polyline(diamond, Color(0.05, 0.04, 0.06), 1.0)


## Presentación del jefe (GDD 12: "introducción de jefe").
func show_boss_intro(subject_name: String, boss_name: String, quote: String, seconds: float) -> void:
	boss_intro_subtitle.text = "PARCIAL DE %s" % subject_name.to_upper()
	boss_intro_name.text = boss_name
	boss_intro_quote.text = quote
	boss_intro.show()
	_intro_left = seconds


## Fase 8D: una marca en la barra por cada cambio de fase real del jefe
## (thresholds = fracciones de vida, como Boss.phase_thresholds). Antes había
## siempre una sola marca en la mitad, aunque el jefe tuviera 3 fases.
## Sin cambios de fase (el Quiz), la barra no lleva marcas.
var phase_marks: Array[ColorRect] = []


func show_boss_bar(boss_name: String, thresholds: Array = []) -> void:
	boss_bar_name.text = boss_name
	boss_bar_fill.size.x = BOSS_BAR_WIDTH
	var old_mark := boss_bar.get_node_or_null("PhaseMark") as CanvasItem
	if old_mark:
		old_mark.visible = false
	for mark in phase_marks:
		mark.queue_free()
	phase_marks.clear()
	for fraction in thresholds:
		var mark := ColorRect.new()
		mark.color = Color(1, 1, 1, 0.8)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.position = Vector2(1.0 + BOSS_BAR_WIDTH * float(fraction) - 1.0, 15)
		mark.size = Vector2(2, 10)
		boss_bar.add_child(mark)
		phase_marks.append(mark)
	boss_bar.show()


func set_boss_health(current: int, maximum: int) -> void:
	boss_bar_fill.size.x = BOSS_BAR_WIDTH * clampf(float(current) / float(maximum), 0.0, 1.0)


func hide_boss_bar() -> void:
	boss_bar.hide()
	boss_intro.hide()


func set_credits(amount: int) -> void:
	credits_label.text = "×%02d" % amount


func set_enemies(count: int) -> void:
	enemies_alive = count


func show_message(text: String, seconds: float = 3.0) -> void:
	message_label.text = text
	_message_left = seconds
