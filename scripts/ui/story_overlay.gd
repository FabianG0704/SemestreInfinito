class_name StoryOverlay
extends CanvasLayer
## Escenas estáticas de la historia (GDD 2: «textos cortos, escenas estáticas y
## diálogos, sin cinemáticas complejas»). Muestra una serie de páginas y pausa
## el juego mientras se leen.
##
## Cada página es un Dictionary:
##   style: "negro", "horario", "telefono", "altavoz", "documento" o "creditos"
##   title: String   (opcional)
##   body:  String   (opcional)
##   rows:  Array de [texto, Color]  (opcional, p. ej. las filas del horario)
##   art:   String   (opcional, correcciones 8D) ilustración de assets/ui/escenas/
##          a pantalla completa, con fundido desde negro y un zoom lento.
## El estilo "escena" pone el texto en un cuadro abajo (sobre la ilustración)
## y lo escribe letra a letra (Enter lo completa; otro Enter pasa de página).
##
## Controles: Enter, Espacio o clic = continuar · Esc = saltar todo.

signal finished

## Tiempo mínimo antes de poder pasar de página (evita saltarla sin querer con
## la misma tecla que abrió la escena).
const MIN_PAGE_TIME := 0.35
const INK := Color(0.1, 0.1, 0.12)
const PAPER := Color(0.97, 0.95, 0.88)
const RED := Color(0.8, 0.12, 0.12)
const GREEN := Color(0.15, 0.55, 0.25)
## Fase 8B: los papeles (documentos y horario) se ven como una hoja de cuaderno
## y se escriben con una letra a mano (Patrick Hand, licencia OFL).
const HAND_FONT := preload("res://assets/fonts/PatrickHand-Regular.ttf")
const HAND_SIZE := 15
const PAPER_SHEET := Color(0.98, 0.97, 0.92)
const PAPER_LINE := Color(0.55, 0.7, 0.92, 0.75)
const PAPER_GRID := Color(0.6, 0.75, 0.9, 0.35)
const PAPER_MARGIN := Color(0.9, 0.35, 0.35, 0.8)
const PAPER_INK := Color(0.12, 0.16, 0.38)
## Dónde está escrita cada clase de papel: renglones (cuaderno) o cuadrícula.
const PAPER_KIND := {"documento": "renglones", "horario": "cuadricula"}

const STYLES := {
	# Fase 8A: la narración va en caja negra de borde blanco (estilo Omori).
	"negro": {"bg": Color(0, 0, 0, 1), "fg": Color(0.95, 0.95, 0.95), "border": Color(1, 1, 1), "title": Color(1, 1, 1), "full": true},
	"creditos": {"bg": Color(0, 0, 0, 1), "fg": Color(0.85, 0.85, 0.85), "border": Color(0, 0, 0, 0), "title": Color(1, 0.93, 0.6), "full": true},
	"horario": {"bg": PAPER, "fg": INK, "border": INK, "title": INK, "full": false},
	"documento": {"bg": Color(0.95, 0.92, 0.8), "fg": INK, "border": Color(0.55, 0.45, 0.3), "title": Color(0.3, 0.2, 0.1), "full": false},
	"telefono": {"bg": Color(0.08, 0.09, 0.13), "fg": Color(0.85, 0.9, 1.0), "border": Color(0.45, 0.5, 0.6), "title": Color(0.5, 0.8, 1.0), "full": false},
	# Fase 8D: el Altavoz habla en rojo, con su retrato, y la caja tiembla.
	"escena": {"bg": Color(0, 0, 0, 0.88), "fg": Color(0.95, 0.95, 0.95), "border": Color(1, 1, 1), "title": Color(1, 0.93, 0.6), "full": false},
	"altavoz": {"bg": Color(0.32, 0.03, 0.06), "fg": Color(1.0, 0.88, 0.85), "border": Color(1, 0.45, 0.45), "title": Color(1.0, 0.6, 0.55), "full": false},
}

var pages: Array = []
var index: int = 0
## true: al terminar, el juego sigue en pausa (lo decide quien llamó).
var keep_paused: bool = false
var _page_time: float = 0.0
## Texto de la ayuda de teclas (con {tecla}); lo leen las pruebas.
var hint_text: String = ""

var _dim: ColorRect
var _panel: PanelContainer
var _style_box: StyleBoxFlat
var _kind_label: Label
var _title_label: Label
var _rows: VBoxContainer
var _body_label: Label
var _hint_label: RichTextLabel
var _paper: Control
var _content: VBoxContainer
## "" (no es papel), "renglones" o "cuadricula". Lo leen las pruebas.
var paper_kind: String = ""
var _portrait: TextureRect
## Correcciones 8D: ilustración de la escena y fundido entre páginas.
const ART_DIR := "res://assets/ui/escenas/"
const FADE_TIME := 0.6
const TYPE_SPEED := 45.0
var _art: TextureRect
var _fade: ColorRect
## Nombre de la ilustración visible ("" si no hay). Lo leen las pruebas.
var art_name: String = ""
const ALTAVOZ_PORTRAIT := preload("res://assets/sprites/portraits/altavoz.png")


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()


func _build() -> void:
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0, 0, 0, 0.55)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_art = TextureRect.new()
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.size = Vector2(640, 360)
	_art.pivot_offset = Vector2(320, 180)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.visible = false
	add_child(_art)
	_paper = Control.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_draw_paper)
	add_child(_paper)
	_panel = PanelContainer.new()
	_style_box = StyleBoxFlat.new()
	_style_box.set_border_width_all(2)
	_style_box.set_corner_radius_all(0)
	_style_box.content_margin_left = 18
	_style_box.content_margin_right = 18
	_style_box.content_margin_top = 12
	_style_box.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", _style_box)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	_kind_label = _label(9, HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(_kind_label)
	_title_label = _label(15, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_title_label)
	# Filas y cuerpo van pegados (sin separación) para que en papel caigan
	# justo sobre los renglones.
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 0)
	box.add_child(_content)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 0)
	_content.add_child(_rows)
	_body_label = _label(11, HORIZONTAL_ALIGNMENT_LEFT)
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(_body_label)
	_portrait = TextureRect.new()
	_portrait.texture = ALTAVOZ_PORTRAIT
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.visible = false
	add_child(_portrait)
	# Fase 8A: las teclas se ven como teclas.
	_hint_label = RichTextLabel.new()
	_hint_label.bbcode_enabled = true
	_hint_label.fit_content = true
	_hint_label.scroll_active = false
	_hint_label.add_theme_font_size_override("normal_font_size", 8)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_hint_label)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = align
	return label


## Muestra `new_pages` y pausa el juego hasta que se lean (o se salten).
func play(new_pages: Array, stay_paused: bool = false) -> void:
	pages = new_pages
	keep_paused = stay_paused
	index = 0
	if pages.is_empty():
		finished.emit()
		return
	show()
	get_tree().paused = true
	_show_page()


func is_open() -> bool:
	return visible


func advance() -> void:
	if not visible:
		return
	index += 1
	if index >= pages.size():
		_close()
	else:
		_show_page()


func skip() -> void:
	if visible:
		_close()


func current_page() -> Dictionary:
	return pages[index] if visible and index < pages.size() else {}


func _close() -> void:
	hide()
	pages = []
	if not keep_paused:
		get_tree().paused = false
	finished.emit()


func _show_page() -> void:
	_page_time = 0.0
	var page: Dictionary = pages[index]
	var style: Dictionary = STYLES.get(page.get("style", "documento"), STYLES["documento"])
	var full: bool = style["full"]
	_dim.color = Color(0, 0, 0, 1.0 if full else 0.55)
	paper_kind = PAPER_KIND.get(page.get("style", ""), "")
	var on_paper := paper_kind != ""
	_style_box.bg_color = Color(0, 0, 0, 0) if on_paper else style["bg"]
	_style_box.border_color = Color(0, 0, 0, 0) if on_paper else style["border"]
	_style_box.content_margin_left = 44 if paper_kind == "renglones" else 18
	_style_box.content_margin_top = 16 if on_paper else 12
	_paper.visible = on_paper
	_portrait.visible = is_altavoz()
	art_name = str(page.get("art", ""))
	var art_path := ART_DIR + art_name + ".png"
	_art.visible = art_name != "" and ResourceLoader.exists(art_path)
	if _art.visible:
		_art.texture = load(art_path)
		_art.scale = Vector2.ONE
		_dim.color = Color(0, 0, 0, 1)
	# Fundido desde negro al cambiar de ilustración (o al entrar en una escena).
	var previous_art := str(pages[index - 1].get("art", "")) if index > 0 else ""
	_fade.color.a = 1.0 if _art.visible and art_name != previous_art else 0.0
	var width := 520.0 if full else 440.0
	if page.get("style") == "escena":
		width = 580.0
	_panel.custom_minimum_size = Vector2(width, 0)
	_body_label.custom_minimum_size = Vector2(width - (66 if paper_kind == "renglones" else 40), 0)
	_kind_label.text = str(page.get("kind", "")).to_upper()
	_kind_label.visible = _kind_label.text != ""
	_kind_label.add_theme_color_override("font_color", Color(style["fg"], 0.6))
	_title_label.text = str(page.get("title", ""))
	_title_label.visible = _title_label.text != ""
	_title_label.add_theme_color_override("font_color", style["title"])
	_title_label.add_theme_font_size_override("font_size", 22 if page.get("style") == "creditos" else (20 if on_paper else 15))
	_set_hand(_title_label, on_paper)
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for row: Array in page.get("rows", []):
		var label := _label(11, HORIZONTAL_ALIGNMENT_LEFT)
		label.text = str(row[0])
		label.add_theme_color_override("font_color", row[1] if row.size() > 1 else style["fg"])
		_set_hand(label, on_paper)
		_rows.add_child(label)
	_rows.visible = _rows.get_child_count() > 0
	_body_label.text = str(page.get("body", ""))
	_body_label.visible = _body_label.text != ""
	_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if full else HORIZONTAL_ALIGNMENT_LEFT
	_body_label.add_theme_color_override("font_color", PAPER_INK if on_paper else style["fg"])
	_set_hand(_body_label, on_paper)
	_hint_label.add_theme_color_override("default_color", Color(style["fg"], 0.6))
	hint_text = "{enter} continuar   {esc} saltar" if index < pages.size() - 1 else "{enter} cerrar"
	_hint_label.text = "[right]%s[/right]" % KeyCaps.bbcode(hint_text)
	# Centrar el panel (su alto depende del texto).
	_panel.size = Vector2(width, 0)
	_panel.reset_size()
	_recenter.call_deferred()


## Letra a mano en los papeles; la letra normal en el resto.
func _set_hand(label: Label, on: bool) -> void:
	if on:
		label.add_theme_font_override("font", HAND_FONT)
		label.add_theme_font_size_override("font_size", maxi(label.get_theme_font_size("font_size"), HAND_SIZE))
		label.add_theme_constant_override("line_spacing", 0)
	else:
		label.remove_theme_font_override("font")
		label.remove_theme_constant_override("line_spacing")


func is_altavoz() -> bool:
	return visible and index < pages.size() and pages[index].get("style", "") == "altavoz"


func _recenter() -> void:
	if is_instance_valid(_panel):
		_panel.position = ((Vector2(640, 360) - _panel.size) / 2.0).round()
		if _portrait.visible:
			# Retrato a la izquierda y temblor de «ruido fuerte».
			var amount := 1.5 if _page_time < 1.2 else 0.75
			var jitter := Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
			_panel.position += Vector2(34, 0) + jitter
			_portrait.position = _panel.position + Vector2(-70, 0) - jitter * 0.5
		if current_page().get("style", "") == "escena":
			_panel.position.y = 360 - _panel.size.y - 12  # cuadro de texto abajo
		_paper.position = _panel.position
		_paper.size = _panel.size
		_paper.queue_redraw()


## Alto de un renglón: el de una línea de la letra a mano.
func line_height() -> float:
	return HAND_FONT.get_height(HAND_SIZE)


## Dibuja la hoja: sombra, papel, renglones o cuadrícula, margen y agujeros.
func _draw_paper() -> void:
	if paper_kind == "":
		return
	var size := _paper.size
	_paper.draw_rect(Rect2(Vector2(4, 5), size), Color(0, 0, 0, 0.35))
	_paper.draw_rect(Rect2(Vector2.ZERO, size), PAPER_SHEET)
	_paper.draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.72, 0.62), false, 1.0)
	if paper_kind == "cuadricula":
		var step := 12.0
		var x := step
		while x < size.x:
			_paper.draw_line(Vector2(x, 0), Vector2(x, size.y), PAPER_GRID, 1.0)
			x += step
		var y := step
		while y < size.y:
			_paper.draw_line(Vector2(0, y), Vector2(size.x, y), PAPER_GRID, 1.0)
			y += step
		# Un trozo de cinta adhesiva arriba, como si estuviera pegado.
		_paper.draw_rect(Rect2(Vector2(size.x / 2.0 - 30, -6), Vector2(60, 14)), Color(1, 0.95, 0.7, 0.75))
		return
	# Renglones alineados con el texto: arrancan donde empiezan filas y cuerpo.
	var h := line_height()
	var first := _content.global_position.y - _paper.global_position.y
	var y0 := fmod(first + h - 3.0, h)
	var y := y0
	while y < size.y - 4:
		if y > 6:
			_paper.draw_line(Vector2(0, y), Vector2(size.x, y), PAPER_LINE, 1.0)
		y += h
	_paper.draw_line(Vector2(34, 0), Vector2(34, size.y), PAPER_MARGIN, 1.0)
	_paper.draw_line(Vector2(36, 0), Vector2(36, size.y), PAPER_MARGIN, 1.0)
	var hole := 22.0
	while hole < size.y - 10:
		_paper.draw_circle(Vector2(15, hole), 4.0, Color(0.22, 0.2, 0.25))
		hole += 36.0


func _process(delta: float) -> void:
	if visible:
		_page_time += delta
		if _art.visible:
			_art.scale = Vector2.ONE * (1.0 + 0.05 * minf(_page_time / 8.0, 1.0))
		if _fade.color.a > 0.0:
			_fade.color.a = maxf(0.0, 1.0 - _page_time / FADE_TIME)
		if is_typing():
			_body_label.visible_characters = int(_page_time * TYPE_SPEED)
		else:
			_body_label.visible_characters = -1
		_panel.reset_size()  # el alto depende del texto: se recalcula y se centra
		_recenter()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var accept: bool = event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	var cancel: bool = event.is_action_pressed("ui_cancel") or (InputMap.has_action("pause") and event.is_action_pressed("pause"))
	if accept or cancel or event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()  # que no llegue al juego ni a la pausa
	if _page_time < MIN_PAGE_TIME:
		return
	if cancel:
		skip()
	elif accept and is_typing():
		_page_time = 999.0  # completa el texto de la escena de una vez
	elif accept:
		advance()


## En las escenas el texto se escribe letra a letra.
func is_typing() -> bool:
	return visible and current_page().get("style", "") == "escena" \
			and _page_time * TYPE_SPEED < _body_label.text.length()
