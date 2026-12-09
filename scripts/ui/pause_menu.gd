class_name PauseMenu
extends CanvasLayer
## Menú de pausa (Esc / P / botón Back del mando). Funciona con el juego en
## pausa (process_mode = Always). La interfaz se arma por código.
##
## Fase 8B: el morral es una mochila abierta con 4 bolsillos. Cada bolsillo
## muestra el ícono y el nombre del objeto; con WASD o las flechas se elige uno
## y a la derecha se lee su descripción. Bajando desde la última fila se llega
## a los botones (Enter los pulsa).

signal resume_requested
signal title_requested

const BAG_TEXTURE := preload("res://assets/ui/pause/mochila.png")
const BAG_POS := Vector2(24, 52)
const BAG_SCALE := 2.0
## Zona del forro (en píxeles de la imagen de la mochila, antes de escalar).
const LINING := Rect2(14, 22, 92, 70)
const SLOT_COLUMNS := 2
const SLOT_SIZE := 40.0
const SELECT_COLOR := Color(1, 0.86, 0.35)
## Selección: 0..3 = bolsillos; RESUME y QUIT = botones.
const RESUME := 4
const QUIT := 5

var selected: int = 0
var items: Array = []
var max_items: int = 4

var _header: Label
var _bag: Control
var _slot_names: Array[Label] = []
var _slot_icons: Array[TextureRect] = []
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_text: Label
var _synergy_box: VBoxContainer
var _stats_box: GridContainer
var _resume_button: Button
var _title_button: Button
var _button_style: StyleBoxFlat
var _button_selected_style: StyleBoxFlat


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 9
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.05, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_header = _label("PAUSA", 11, Color(1, 0.93, 0.6))
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.position = Vector2(16, 10)
	_header.size = Vector2(608, 16)
	bg.add_child(_header)
	var title := _label("MOCHILA", 12, Color(0.75, 0.7, 0.85))
	title.position = Vector2(BAG_POS.x, 32)
	bg.add_child(title)
	# La mochila se dibuja a mano (imagen + bolsillos) en un solo Control.
	_bag = Control.new()
	_bag.position = BAG_POS
	_bag.size = Vector2(BAG_TEXTURE.get_size()) * BAG_SCALE
	_bag.mouse_filter = Control.MOUSE_FILTER_STOP
	_bag.draw.connect(_draw_bag)
	_bag.gui_input.connect(_on_bag_input)
	bg.add_child(_bag)
	for i in 4:
		var name_label := _label("", 8, Color(0.92, 0.9, 0.95), _cell_size().x - 4)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.size = Vector2(_cell_size().x - 4, 20)
		name_label.position = _slot_rect(i).position + Vector2(SLOT_SIZE / 2.0 - name_label.size.x / 2.0, SLOT_SIZE + 1)
		name_label.add_theme_constant_override("line_spacing", -2)
		_bag.add_child(name_label)
		_slot_names.append(name_label)
		var slot_icon := TextureRect.new()
		slot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot_icon.stretch_mode = TextureRect.STRETCH_SCALE
		slot_icon.position = _slot_rect(i).position + Vector2(4, 4)
		slot_icon.size = Vector2(32, 32)
		slot_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bag.add_child(slot_icon)
		_slot_icons.append(slot_icon)
	# Ficha del objeto elegido, a la derecha.
	var right := VBoxContainer.new()
	right.position = Vector2(292, 52)
	right.custom_minimum_size = Vector2(324, 0)
	right.add_theme_constant_override("separation", 8)
	bg.add_child(right)
	var card := PanelContainer.new()
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0, 0, 0, 1)
	card_style.border_color = Color(1, 1, 1)
	card_style.set_border_width_all(2)
	card_style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", card_style)
	card.custom_minimum_size = Vector2(324, 88)
	right.add_child(card)
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 10)
	card.add_child(card_row)
	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(64, 64)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card_row.add_child(_detail_icon)
	var card_text := VBoxContainer.new()
	card_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_row.add_child(card_text)
	_detail_name = _label("", 13, SELECT_COLOR, 226)
	card_text.add_child(_detail_name)
	_detail_text = _label("", 10, Color(0.92, 0.92, 0.95), 226)
	card_text.add_child(_detail_text)
	# Sinergias y estadísticas debajo de la ficha.
	_synergy_box = VBoxContainer.new()
	_synergy_box.add_theme_constant_override("separation", 0)
	right.add_child(_synergy_box)
	_stats_box = GridContainer.new()
	_stats_box.columns = 2
	_stats_box.add_theme_constant_override("h_separation", 24)
	_stats_box.add_theme_constant_override("v_separation", 0)
	right.add_child(_stats_box)
	# Botones (se eligen con las mismas teclas; el ratón también sirve).
	_button_style = StyleBoxFlat.new()
	_button_style.bg_color = Color(0, 0, 0, 1)
	_button_style.border_color = Color(0.55, 0.55, 0.6)
	_button_style.set_border_width_all(1)
	_button_style.set_content_margin_all(4)
	_button_selected_style = _button_style.duplicate()
	_button_selected_style.border_color = SELECT_COLOR
	_button_selected_style.set_border_width_all(2)
	_resume_button = _button("CONTINUAR", 292)
	_resume_button.icon = KeyCaps.texture("esc")
	_resume_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_resume_button.pressed.connect(func() -> void: resume_requested.emit())
	bg.add_child(_resume_button)
	_title_button = _button("ABANDONAR Y VOLVER AL MENÚ", 420)
	_title_button.pressed.connect(func() -> void: title_requested.emit())
	bg.add_child(_title_button)
	var hint := RichTextLabel.new()
	hint.bbcode_enabled = true
	hint.fit_content = true
	hint.scroll_active = false
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("normal_font_size", 8)
	hint.add_theme_color_override("default_color", Color(0.65, 0.65, 0.72))
	hint.text = KeyCaps.bbcode("{w}{a}{s}{d} elegir   {enter} pulsar   {esc} continuar")
	hint.position = Vector2(BAG_POS.x, 334)
	hint.size = Vector2(300, 16)
	bg.add_child(hint)
	hide()


func open(player: Player, subject_name: String, attempt: int, seed_value: int = 0) -> void:
	_header.text = "PAUSA   ·   %s   ·   %s   ·   Intento N.º %02d" % [player.get_display_name(), subject_name, attempt]
	if seed_value != 0:
		_header.text += "   ·   Semilla %d" % seed_value
	items = player.items.duplicate()
	max_items = player.max_items
	for i in _slot_names.size():
		_slot_names[i].text = items[i].display_name if i < items.size() else ""
		_slot_icons[i].texture = items[i].get_icon() if i < items.size() else null
	for child in _synergy_box.get_children():
		child.queue_free()
	for child in _stats_box.get_children():
		child.queue_free()
	if player.active_synergies.is_empty():
		_synergy_box.add_child(_label("Sin sinergias activas", 9, Color(0.55, 0.55, 0.62)))
	for synergy in player.active_synergies:
		_synergy_box.add_child(_label("★ Sinergia %s: %s" % [synergy.display_name, synergy.description], 9, Color(1, 0.85, 0.3), 324))
	for pair in player.stats.describe():
		_stats_box.add_child(_label("%s:  %s" % [pair[0], pair[1]], 9, Color.WHITE))
	_stats_box.add_child(_label("Créditos:  %d" % player.credits, 9, Color(1, 0.82, 0.25)))
	if player.shield_left > 0:
		_stats_box.add_child(_label("Excusa médica lista", 9, Color(0.85, 0.95, 1)))
	select(0)
	show()


## Marca el bolsillo o botón `index` y actualiza la ficha.
func select(index: int) -> void:
	selected = clampi(index, 0, QUIT)
	_resume_button.add_theme_stylebox_override("normal", _button_selected_style if selected == RESUME else _button_style)
	_title_button.add_theme_stylebox_override("normal", _button_selected_style if selected == QUIT else _button_style)
	var item: ItemData = items[selected] if selected < items.size() else null
	if item:
		_detail_icon.texture = item.get_icon()
		_detail_name.text = item.display_name
		_detail_text.text = item.description
	elif selected < 4:
		_detail_icon.texture = null
		_detail_name.text = "Bolsillo vacío"
		_detail_text.text = "%d/%d objetos. Busca la Biblioteca o la Cafetería para llenar la mochila." % [items.size(), max_items]
	_bag.queue_redraw()


## Mueve la selección como en una cuadrícula: 2×2 bolsillos y debajo los 2 botones.
func move_selection(dir: Vector2i) -> void:
	var col := selected % SLOT_COLUMNS
	var row := floori(selected / float(SLOT_COLUMNS))  # fila 2 = botones
	col = clampi(col + dir.x, 0, SLOT_COLUMNS - 1)
	row = clampi(row + dir.y, 0, 2)
	select(row * SLOT_COLUMNS + col)


## Lo que se ve escrito en la ficha (para las pruebas).
func detail_text() -> String:
	return _detail_name.text + "\n" + _detail_text.text


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var dir := Vector2i.ZERO
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		dir = Vector2i.UP
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		dir = Vector2i.DOWN
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		dir = Vector2i.LEFT
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		dir = Vector2i.RIGHT
	if dir != Vector2i.ZERO:
		get_viewport().set_input_as_handled()
		move_selection(dir)
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if selected == RESUME:
			resume_requested.emit()
		elif selected == QUIT:
			title_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func _cell_size() -> Vector2:
	return LINING.size * BAG_SCALE / Vector2(SLOT_COLUMNS, 2)


## Rectángulo del bolsillo `i` (en coordenadas de la mochila ya escalada).
func _slot_rect(i: int) -> Rect2:
	var cell := _cell_size()
	var origin := LINING.position * BAG_SCALE + Vector2(i % SLOT_COLUMNS, floori(i / float(SLOT_COLUMNS))) * cell
	return Rect2(origin + Vector2((cell.x - SLOT_SIZE) / 2.0, 8), Vector2(SLOT_SIZE, SLOT_SIZE))


func _draw_bag() -> void:
	_bag.draw_texture_rect(BAG_TEXTURE, Rect2(Vector2.ZERO, _bag.size), false)
	for i in 4:
		var rect := _slot_rect(i)
		# Bolsillo de tela: un poco más claro que el forro, con costura.
		_bag.draw_rect(rect, Color(0.32, 0.22, 0.34) if i < items.size() else Color(0.22, 0.15, 0.24))
		_bag.draw_rect(rect.grow(-3), Color(0.55, 0.42, 0.56, 0.6), false, 1.0)
	if selected < 4:
		_bag.draw_rect(_slot_rect(selected).grow(2), SELECT_COLOR, false, 2.0)


func _on_bag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 4:
			if _slot_rect(i).grow(4).has_point(event.position):
				select(i)


func _button(text: String, x: float) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_stylebox_override("normal", _button_style)
	button.add_theme_stylebox_override("hover", _button_selected_style)
	button.add_theme_stylebox_override("pressed", _button_selected_style)
	button.position = Vector2(x, 300)
	return button


## `wrap_width` > 0: el texto se parte en líneas de ese ancho.
func _label(text: String, size: int, color: Color, wrap_width: float = 0.0) -> Label:
	var label := Label.new()
	label.text = text
	if wrap_width > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wrap_width
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
