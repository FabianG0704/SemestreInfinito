class_name TitleScreen
extends Control
## Pantalla de inicio: papel blanco, trazos negros a lápiz que "hierven" y un
## menú en un recuadro negro. Inspirada en el estilo de menús dibujados a mano;
## el logo, la figura, los textos y la composición son propios del proyecto.
##
## Vistas: menú principal, PERSONALIZAR (color, nombre y accesorio, con
## vista previa del sprite real), HISTORIAL (perfil persistente) y ARCHIVO
## (Fase 7: documentos de la historia que has encontrado).

signal start_requested
signal quit_requested
## 2.ª ronda 8D: se eligió otro perfil (la App guarda la referencia).
signal profile_changed(new_profile: ProfileStore)

enum View { MAIN, CUSTOMIZE, HISTORY, ARCHIVE, PROFILES }

const INK := Color(0.07, 0.07, 0.08)
const PAPER := Color(0.98, 0.98, 0.96)
const GREY := Color(0.55, 0.55, 0.55)
const BOIL_TIME := 0.12
const VERSION_TEXT := "v0.9 · Fase 8E"
const MAIN_OPTIONS: Array[String] = ["MATRICULAR", "PERSONALIZAR", "HISTORIAL", "ARCHIVO", "PERFILES", "SALIR"]
## Fase 8C: PERSONAJE elige entre los 8 estudiantes del equipo y la original.
const CUSTOM_ROWS: Array[String] = ["PERSONAJE", "NOMBRE", "COLOR", "ACCESORIO", "PELO", "LISTO"]
const ROW_NAME := 1
const ROW_DONE := 5
const MENU_RECT := Rect2(24, 292, 592, 46)
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var profile: ProfileStore
## Ruta base de los perfiles ("" = sin guardar, como en las pruebas).
var profile_base: String = ""
## PERFILES: fila elegida y perfil marcado para borrar (-1 = ninguno).
var profile_index: int = 0
var confirm_delete: int = -1
## Objetos del juego (para mostrar desbloqueos en el historial).
var item_pool: Array[ItemData] = []
var view: View = View.MAIN
var selected: int = 0
var custom_row: int = 0
var editing_name: bool = false
## ARCHIVO: documento seleccionado (índice en StoryCatalog.DOCS).
var archive_index: int = 0
## Filas que caben en la lista del ARCHIVO.
const ARCHIVE_ROWS := 20
var look: Dictionary = PlayerLook.default_look()

var _time: float = 0.0
var _boil_seed: int = 0
var _font: Font
var _preview: Node2D
## Corrección 8C: el personaje elegido, sentado en el pupitre del menú principal.
var _menu_figure: Node2D
var _desk: Node2D
const DESK_Y := 232.0
const MENU_FIGURE_POS := Vector2(320, 220)
var _option_rects: Array[Rect2] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # el ratón llega a _unhandled_input
	_font = ThemeDB.fallback_font
	if profile == null:
		profile = ProfileStore.new()
	look = profile.get_look()
	Audio.music(self, "menu")  # Fase 8E
	_build_preview()
	_update_preview()


func _build_preview() -> void:
	# Vista previa con el MISMO nodo visual del jugador del juego.
	var player := PLAYER_SCENE.instantiate()
	_preview = player.get_node("Visual").duplicate() as Node2D
	player.free()
	_preview.scale = Vector2(3, 3)
	_preview.position = Vector2(170, 214)
	add_child(_preview)
	_menu_figure = _preview.duplicate() as Node2D
	_menu_figure.scale = Vector2(3, 3)
	_menu_figure.position = MENU_FIGURE_POS
	add_child(_menu_figure)
	# El pupitre va delante del personaje (tapa de la cintura para abajo).
	_desk = Node2D.new()
	_desk.name = "Desk"
	_desk.draw.connect(_draw_desk)
	add_child(_desk)


func _update_preview() -> void:
	PlayerLook.apply(_preview, look)
	_preview.scale = Vector2(3, 3)
	_preview.position = Vector2(170, 214)
	_preview.visible = view == View.CUSTOMIZE
	# Corrección 8C: el menú principal muestra el personaje elegido, en su pupitre.
	PlayerLook.apply(_menu_figure, look)
	_menu_figure.visible = view == View.MAIN
	_desk.visible = view == View.MAIN
	_desk.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for figure in [_preview, _menu_figure]:
		var sheet := (figure as Node2D).get_node_or_null("Sheet") as Sprite2D if figure else null
		if sheet and sheet.visible:
			sheet.frame = int(_time * 4.0) % 4  # respira (animación de reposo)
			var accessory := sheet.get_node_or_null("Accessory") as Sprite2D
			if accessory and accessory.texture:
				accessory.frame = sheet.frame
	var seed_now := int(_time / BOIL_TIME)
	if seed_now != _boil_seed:
		_boil_seed = seed_now
		queue_redraw()
		if _desk:
			_desk.queue_redraw()


# --- Entrada -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if editing_name:
		_edit_name_input(event)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_click(event.position)
		return
	if event is InputEventMouseMotion and view == View.MAIN:
		for i in _option_rects.size():
			if _option_rects[i].has_point(event.position) and selected != i:
				selected = i
				queue_redraw()
		return
	var dir := 0
	if _pressed(event, ["ui_left", "move_left"]):
		dir = -1
	elif _pressed(event, ["ui_right", "move_right"]):
		dir = 1
	var vertical := 0
	if _pressed(event, ["ui_up", "move_up"]):
		vertical = -1
	elif _pressed(event, ["ui_down", "move_down"]):
		vertical = 1
	var accept := _pressed(event, ["ui_accept"])
	var cancel := _pressed(event, ["ui_cancel", "pause"])
	if view == View.PROFILES and event is InputEventKey and event.pressed and not event.echo \
			and ((event as InputEventKey).keycode == KEY_DELETE or (event as InputEventKey).keycode == KEY_X):
		get_viewport().set_input_as_handled()
		request_delete(profile_index)
		queue_redraw()
		return
	if dir == 0 and vertical == 0 and not accept and not cancel:
		return
	get_viewport().set_input_as_handled()
	Audio.sfx(self, "menu_aceptar" if accept else ("menu_volver" if cancel else "menu_mover"))
	match view:
		View.MAIN:
			if dir != 0 or vertical != 0:
				selected = wrapi(selected + dir + vertical, 0, MAIN_OPTIONS.size())
			elif accept:
				choose(selected)
		View.CUSTOMIZE:
			if vertical != 0:
				custom_row = wrapi(custom_row + vertical, 0, CUSTOM_ROWS.size())
			elif dir != 0:
				change_custom(custom_row, dir)
			elif accept:
				if custom_row == ROW_NAME:
					editing_name = true
				elif custom_row == ROW_DONE:
					close_subview()
				else:
					change_custom(custom_row, 1)
			elif cancel:
				close_subview()
		View.HISTORY:
			if accept or cancel:
				close_subview()
		View.PROFILES:
			if vertical != 0:
				profile_index = wrapi(profile_index + vertical, 0, ProfileStore.SLOTS)
				confirm_delete = -1
			elif accept:
				select_profile(profile_index)
				close_subview()
			elif cancel:
				close_subview()
		View.ARCHIVE:
			if vertical != 0 or dir != 0:
				archive_index = wrapi(archive_index + vertical + dir * 10, 0, StoryCatalog.total())
			elif cancel:
				close_subview()
	queue_redraw()


func _pressed(event: InputEvent, actions: Array) -> bool:
	for action in actions:
		if InputMap.has_action(action) and event.is_action_pressed(action, true):
			return true
	return false


func _on_click(pos: Vector2) -> void:
	if view != View.MAIN:
		close_subview()
		return
	for i in _option_rects.size():
		if _option_rects[i].has_point(pos):
			selected = i
			choose(i)
			return


func _edit_name_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	var current_name: String = look["name"]
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_ESCAPE:
		editing_name = false
		look = PlayerLook.sanitize(look)
		profile.set_look(look)
	elif key.keycode == KEY_BACKSPACE:
		look["name"] = current_name.left(current_name.length() - 1)
	elif key.unicode >= 32 and current_name.length() < PlayerLook.MAX_NAME_LENGTH:
		look["name"] = current_name + char(key.unicode)
	queue_redraw()


# --- Acciones (públicas: las usan también las pruebas) ----------------------------

func choose(index: int) -> void:
	match MAIN_OPTIONS[index]:
		"MATRICULAR":
			start_requested.emit()
		"PERSONALIZAR":
			view = View.CUSTOMIZE
			custom_row = 0
		"HISTORIAL":
			view = View.HISTORY
		"ARCHIVO":
			view = View.ARCHIVE
			archive_index = 0
		"PERFILES":
			view = View.PROFILES
			profile_index = active_slot()
			confirm_delete = -1
		"SALIR":
			quit_requested.emit()
	_update_preview()
	queue_redraw()


func change_custom(row: int, dir: int) -> void:
	match row:
		0:
			var index := PlayerLook.character_index(str(look.get("character", PlayerLook.DEFAULT_CHARACTER)))
			look["character"] = PlayerLook.CHARACTERS[wrapi(index + dir, 0, PlayerLook.CHARACTERS.size())]["id"]
		2:
			look["color"] = wrapi(int(look["color"]) + dir, 0, PlayerLook.COLORS.size())
		3:
			if PlayerLook.has_accessories(look):  # los accesorios son de la estudiante original
				look["accessory"] = wrapi(int(look["accessory"]) + dir, 0, PlayerLook.ACCESSORIES.size())
		4:
			if PlayerLook.has_accessories(look):  # el peinado también es solo de la original
				look["hair"] = wrapi(int(look.get("hair", 0)) + dir, 0, PlayerLook.HAIRS.size())
	profile.set_look(look)
	_update_preview()


## Perfil en uso (0, 1 o 2).
func active_slot() -> int:
	return ProfileStore.read_active_slot(profile_base)


## Cambia al perfil `slot` (lo crea vacío si no existe).
func select_profile(slot: int) -> void:
	ProfileStore.write_active_slot(profile_base, slot)
	profile = ProfileStore.new(ProfileStore.slot_path(profile_base, slot))
	profile.load_profile()
	profile.save()
	look = profile.get_look()
	confirm_delete = -1
	profile_changed.emit(profile)
	_update_preview()
	queue_redraw()


## {x}: la primera vez pregunta, la segunda borra.
func request_delete(slot: int) -> void:
	if confirm_delete != slot:
		confirm_delete = slot
		return
	confirm_delete = -1
	ProfileStore.delete_slot(profile_base, slot)
	if slot == active_slot():
		select_profile(slot)  # el perfil en uso vuelve a empezar de cero


func close_subview() -> void:
	view = View.MAIN
	editing_name = false
	look = PlayerLook.sanitize(look)
	profile.set_look(look)
	_update_preview()
	queue_redraw()


# --- Dibujo --------------------------------------------------------------------

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _boil_seed * 104729 + 3
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	SketchDraw.text(self, _font, Vector2(8, 14), VERSION_TEXT, 9, GREY, rng, 0.3, false, false)
	match view:
		View.MAIN:
			_draw_main(rng)
		View.CUSTOMIZE:
			_draw_customize(rng)
		View.HISTORY:
			_draw_history(rng)
		View.ARCHIVE:
			_draw_archive(rng)
		View.PROFILES:
			_draw_profiles(rng)
	if view == View.MAIN:
		SketchDraw.text(self, _font, Vector2(8, 28), "Perfil %d · %s    ·    M: sonido" % [active_slot() + 1, str(look.get("name", ""))], 9, GREY, rng, 0.3, false, false)


func _draw_main(rng: RandomNumberGenerator) -> void:
	var keys_hint := "{left}{right} elegir   {enter} aceptar"
	KeyCaps.draw_line_with_keys(self, _font, Vector2(size.x - 8 - KeyCaps.width(_font, keys_hint, 9), 16), keys_hint, 9, GREY)
	# Logo
	SketchDraw.text(self, _font, Vector2(size.x / 2.0, 62), "SEMESTRE", 38, INK, rng, 1.6)
	SketchDraw.text(self, _font, Vector2(size.x / 2.0 + 18, 104), "INFINITO", 30, INK, rng, 1.6)
	_draw_infinity(Vector2(size.x / 2.0 - 104, 94), 20.0, rng)
	SketchDraw.line(self, Vector2(200, 114), Vector2(470, 112), INK, 2.0, rng, 1.5)
	# El personaje elegido (nodo _menu_figure) y su pupitre (nodo _desk) van encima.
	# Menú en recuadro negro
	SketchDraw.box(self, MENU_RECT, INK, INK, 3.0, rng, 1.5)
	SketchDraw.path(self, PackedVector2Array([MENU_RECT.position + Vector2(4, 4), Vector2(MENU_RECT.end.x - 4, MENU_RECT.position.y + 4),
			MENU_RECT.end - Vector2(4, 4), Vector2(MENU_RECT.position.x + 4, MENU_RECT.end.y - 4)]), PAPER, 1.5, rng, 0.8, true)
	_option_rects.clear()
	var slot := MENU_RECT.size.x / MAIN_OPTIONS.size()
	for i in MAIN_OPTIONS.size():
		var center := Vector2(MENU_RECT.position.x + slot * (i + 0.5) + 6, MENU_RECT.get_center().y + 5)
		SketchDraw.text(self, _font, center, MAIN_OPTIONS[i], 12, PAPER, rng, 0.6 if i == selected else 0.3, true, i == selected)
		var width := SketchDraw.text_width(_font, MAIN_OPTIONS[i], 12)
		_option_rects.append(Rect2(center.x - width / 2.0 - 14, MENU_RECT.position.y, width + 20, MENU_RECT.size.y))
		if i == selected:
			_draw_pencil(Vector2(center.x - width / 2.0 - 8, center.y - 4), rng)


func _draw_customize(rng: RandomNumberGenerator) -> void:
	SketchDraw.text(self, _font, Vector2(size.x / 2.0, 44), "PERSONALIZAR", 26, INK, rng, 1.4)
	SketchDraw.filled_ellipse(self, Vector2(170, 258), Vector2(70, 12), Color(0.85, 0.85, 0.82), rng, 1.0)
	var box := Rect2(300, 74, 300, 222)
	SketchDraw.box(self, box, INK, INK, 3.0, rng, 1.5)
	var values := [
		"<  %s  >" % PlayerLook.character_label(look),
		str(look["name"]) + ("_" if editing_name and int(_time * 3.0) % 2 == 0 else ""),
		"<  %s  >" % PlayerLook.color_name(look),
		"<  %s  >" % PlayerLook.accessory_name(look) if PlayerLook.has_accessories(look) else PlayerLook.accessory_name(look),
		"<  %s  >" % PlayerLook.hair_name(look) if PlayerLook.has_accessories(look) else PlayerLook.hair_name(look),
		"",
	]
	for i in CUSTOM_ROWS.size():
		var y := box.position.y + 30 + i * 34
		var active := i == custom_row
		SketchDraw.text(self, _font, Vector2(box.position.x + 36, y), CUSTOM_ROWS[i], 12, PAPER, rng, 0.5 if active else 0.3, false, active)
		SketchDraw.text(self, _font, Vector2(box.position.x + 200, y), values[i], 12, PAPER, rng, 0.4, true, false)
		if i == 2:  # muestra del color
			SketchDraw.filled_ellipse(self, Vector2(box.end.x - 22, y - 4), Vector2(8, 8), PlayerLook.body_color(look), rng, 0.6)
		if active:
			_draw_pencil(Vector2(box.position.x + 26, y - 4), rng)
	SketchDraw.text(self, _font, Vector2(170, 290), "Lanza: %s" % PlayerLook.shot_name(look), 10, INK, rng, 0.3, true, false)
	var hint := "Escribe tu nombre y pulsa {enter}" if editing_name else "{up}{down} fila   {left}{right} cambiar   {enter} en NOMBRE: escribir"
	KeyCaps.draw_line_with_keys(self, _font, Vector2(size.x / 2.0, 332), hint, 9, GREY, true)


func _draw_history(rng: RandomNumberGenerator) -> void:
	SketchDraw.text(self, _font, Vector2(size.x / 2.0, 44), "HISTORIAL ACADÉMICO", 24, INK, rng, 1.4)
	var box := Rect2(30, 62, 580, 262)
	SketchDraw.box(self, box, INK, INK, 3.0, rng, 1.5)
	var d := profile.data
	var lines: Array[String] = [
		"Intentos: %d    Aprobados: %d    Reprobados/abandonados: %d" % [d["attempts"], d["victories"], d["defeats"]],
		"Salas completadas en total: %d    Mejor intento: %d salas" % [d["rooms_cleared"], d["best_rooms"]],
		"Créditos académicos: %d" % profile.get_academic_credits(),
	]
	var y := box.position.y + 22
	for line in lines:
		SketchDraw.text(self, _font, Vector2(box.position.x + 16, y), line, 10, PAPER, rng, 0.25, false, false)
		y += 15
	y += 4
	SketchDraw.text(self, _font, Vector2(box.position.x + 16, y), "ÚLTIMOS INTENTOS", 10, Color(1, 0.93, 0.6), rng, 0.25, false, false)
	y += 14
	var history: Array = d["history"]
	if history.is_empty():
		SketchDraw.text(self, _font, Vector2(box.position.x + 16, y), "Todavía no hay intentos. ¡Matricula tu primer semestre!", 9, PAPER, rng, 0.2, false, false)
	for i in mini(history.size(), 6):
		var run: Dictionary = history[i]
		var text := "N.º %02d  %-10s  %s  ·  %d salas  ·  +%d créditos" % [int(run["attempt"]), str(run["result"]).to_upper(),
				run["subject"], int(run["rooms"]), int(run["credits"])]
		SketchDraw.text(self, _font, Vector2(box.position.x + 16, y), text, 9, PAPER, rng, 0.2, false, false)
		y += 12
	# Desbloqueos (columna derecha)
	var x := box.position.x + 380
	var uy := box.position.y + 80
	SketchDraw.text(self, _font, Vector2(x, uy), "OBJETOS", 10, Color(1, 0.93, 0.6), rng, 0.25, false, false)
	uy += 13
	for item in item_pool:
		if not item.in_pool:
			continue
		var unlocked := item.is_unlocked(profile.get_academic_credits())
		var label := ("[x] " if unlocked else "[ ] ") + item.display_name
		if not unlocked:
			label += " (%d)" % item.unlock_credits
		SketchDraw.text(self, _font, Vector2(x, uy), label, 8, PAPER if unlocked else GREY, rng, 0.15, false, false)
		uy += 11
	KeyCaps.draw_line_with_keys(self, _font, Vector2(size.x / 2.0, 346), "{enter} o {esc} volver", 9, GREY, true)


func _draw_profiles(rng: RandomNumberGenerator) -> void:
	SketchDraw.text(self, _font, Vector2(size.x / 2.0, 44), "PERFILES", 26, INK, rng, 1.4)
	var box := Rect2(60, 70, 520, 220)
	SketchDraw.box(self, box, INK, INK, 3.0, rng, 1.5)
	var active := active_slot()
	for i in ProfileStore.SLOTS:
		var y := box.position.y + 44 + i * 64
		var sel := i == profile_index
		var info := ProfileStore.slot_summary(profile_base, i)
		var title := "PERFIL %d" % (i + 1) + ("   (en uso)" if i == active else "")
		SketchDraw.text(self, _font, Vector2(box.position.x + 46, y), title, 13, Color(1, 0.93, 0.6) if sel else PAPER, rng, 0.5 if sel else 0.3, false, sel)
		var detail := "Vacío: empieza de cero"
		if not info.is_empty():
			detail = "%s (%s)  ·  %d intentos  ·  %d aprobados  ·  finales %d/3" % [info["name"], info["character"],
					info["attempts"], info["victories"], info["endings"]]
		if confirm_delete == i:
			detail = "¿Borrar este perfil? Pulsa {x} otra vez (no se puede deshacer)"
		KeyCaps.draw_line_with_keys(self, _font, Vector2(box.position.x + 46, y + 18), detail, 10,
				Color(1, 0.55, 0.55) if confirm_delete == i else (PAPER if sel else GREY))
		if sel:
			_draw_pencil(Vector2(box.position.x + 36, y - 4), rng)
	KeyCaps.draw_line_with_keys(self, _font, Vector2(size.x / 2.0, 332),
			"{up}{down} elegir   {enter} usar   {x} borrar   {esc} volver", 9, GREY, true)


## Texto del documento seleccionado en el ARCHIVO ("" si no lo has encontrado).
func archive_text(index: int) -> String:
	var id: String = StoryCatalog.DOCS.keys()[index]
	if not profile.has_document(id):
		return ""
	var doc := StoryCatalog.get_doc(id)
	return "%s\n%s" % [doc["title"], doc["text"]]


## Primera fila visible del ARCHIVO: la lista se desplaza para que el
## documento elegido siempre se vea (hay más documentos que filas).
static func archive_first_row(index: int, total: int) -> int:
	if total <= ARCHIVE_ROWS:
		return 0
	return clampi(index - int(ARCHIVE_ROWS / 2.0), 0, total - ARCHIVE_ROWS)


func _draw_archive(rng: RandomNumberGenerator) -> void:
	SketchDraw.text(self, _font, Vector2(size.x / 2.0, 40), "ARCHIVO", 24, INK, rng, 1.4)
	var endings := "Finales: principal %s · cancelación %s · verdadero %s" % ["[x]" if profile.has_ending("principal") else "[ ]",
			"[x]" if profile.has_ending("cancelacion") else "[ ]", "[x]" if profile.has_ending("verdadero") else "[ ]"]
	SketchDraw.text(self, _font, Vector2(size.x / 2.0, 56), "Documentos encontrados: %d/%d    ·    %s" % [
			profile.document_count(), StoryCatalog.total(), endings], 9, GREY, rng, 0.2, true, false)
	var list_box := Rect2(20, 64, 210, 268)
	var text_box := Rect2(240, 64, 380, 268)
	SketchDraw.box(self, list_box, INK, INK, 3.0, rng, 1.5)
	SketchDraw.box(self, text_box, INK, INK, 3.0, rng, 1.5)
	var ids: Array = StoryCatalog.DOCS.keys()
	var first := archive_first_row(archive_index, ids.size())
	var last: int = mini(first + ARCHIVE_ROWS, ids.size())
	if first > 0:
		SketchDraw.text(self, _font, Vector2(list_box.end.x - 14, list_box.position.y + 12), "▲", 8, GREY, rng, 0.1, false, false)
	if last < ids.size():
		SketchDraw.text(self, _font, Vector2(list_box.end.x - 14, list_box.end.y - 6), "▼", 8, GREY, rng, 0.1, false, false)
	for i in range(first, last):
		var found := profile.has_document(ids[i])
		var label: String = StoryCatalog.get_doc(ids[i])["title"] if found else "? ? ?"
		if label.length() > 28:
			label = label.left(27) + "…"
		var y := list_box.position.y + 16 + (i - first) * 12.6
		var color := PAPER if found else GREY
		SketchDraw.text(self, _font, Vector2(list_box.position.x + 22, y), label, 8, color, rng, 0.12, false, i == archive_index)
		if i == archive_index:
			SketchDraw.text(self, _font, Vector2(list_box.position.x + 8, y), ">", 9, Color(1, 0.93, 0.6), rng, 0.2, false, true)
	var text := archive_text(archive_index)
	var ty := text_box.position.y + 22
	if text == "":
		SketchDraw.text(self, _font, Vector2(text_box.get_center().x, text_box.get_center().y), "Todavía no encontraste este documento.", 10, GREY, rng, 0.2, true, false)
	else:
		var doc := StoryCatalog.get_doc(ids[archive_index])
		SketchDraw.text(self, _font, Vector2(text_box.position.x + 16, ty), str(doc["kind"]).to_upper(), 8, GREY, rng, 0.1, false, false)
		ty += 16
		SketchDraw.text(self, _font, Vector2(text_box.position.x + 16, ty), doc["title"], 12, Color(1, 0.93, 0.6), rng, 0.3, false, true)
		ty += 20
		for line in wrap_text(doc["text"], text_box.size.x - 32, 10):
			SketchDraw.text(self, _font, Vector2(text_box.position.x + 16, ty), line, 10, PAPER, rng, 0.1, false, false)
			ty += 14
	KeyCaps.draw_line_with_keys(self, _font, Vector2(size.x / 2.0, 350), "{up}{down} elegir   {esc} volver", 9, GREY, true)


## Parte un texto en líneas que caben en `width` píxeles.
func wrap_text(value: String, width: float, font_size: int) -> Array[String]:
	var lines: Array[String] = []
	for paragraph in value.split("\n"):
		var current := ""
		for word in paragraph.split(" "):
			var attempt := word if current == "" else current + " " + word
			if current != "" and SketchDraw.text_width(_font, attempt, font_size) > width:
				lines.append(current)
				current = word
			else:
				current = attempt
		lines.append(current)
	return lines


## Lemniscata (símbolo de infinito) trazada a mano.
func _draw_infinity(center: Vector2, scale_size: float, rng: RandomNumberGenerator) -> void:
	var points := PackedVector2Array()
	for i in 41:
		var t := TAU * i / 40.0
		var denom := 1.0 + sin(t) * sin(t)
		points.append(center + Vector2(cos(t) / denom, sin(t) * cos(t) / denom) * scale_size * 1.6
				+ Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8)))
	draw_polyline(points, INK, 2.5)


## Pupitre a lápiz delante del personaje del menú principal, con la hoja de examen.
func _draw_desk() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _boil_seed * 7919 + 11
	var base := Vector2(size.x / 2.0, DESK_Y)
	# Frente del pupitre (opaco): tapa al personaje de la cintura para abajo.
	_desk.draw_colored_polygon(PackedVector2Array([base + Vector2(-60, -5), base + Vector2(60, -7),
			base + Vector2(60, 46), base + Vector2(-60, 46)]), PAPER)
	SketchDraw.line(_desk, base + Vector2(-60, -4), base + Vector2(60, -6), INK, 2.5, rng, 1.0)
	SketchDraw.line(_desk, base + Vector2(-60, 4), base + Vector2(60, 2), INK, 1.5, rng, 1.0)
	SketchDraw.line(_desk, base + Vector2(-52, 2), base + Vector2(-54, 40), INK, 2.0, rng, 1.0)
	SketchDraw.line(_desk, base + Vector2(52, 0), base + Vector2(54, 40), INK, 2.0, rng, 1.0)
	# Hoja de examen con garabatos
	SketchDraw.path(_desk, PackedVector2Array([base + Vector2(-34, -10), base + Vector2(-6, -12),
			base + Vector2(-4, -4), base + Vector2(-32, -2)]), INK, 1.2, rng, 0.6, true)
	SketchDraw.text(_desk, _font, base + Vector2(-18, -4), "?", 9, INK, rng, 0.8, true, false)


## Lápiz como cursor del menú.
func _draw_pencil(tip: Vector2, rng: RandomNumberGenerator) -> void:
	var wobble := sin(_time * 6.0) * 1.5
	var t := tip + Vector2(wobble, 0)
	var body := PackedVector2Array([t + Vector2(-22, -4), t + Vector2(-6, -4), t, t + Vector2(-6, 4), t + Vector2(-22, 4)])
	draw_colored_polygon(body, Color(1, 0.84, 0.3))
	SketchDraw.path(self, body, PAPER, 1.0, rng, 0.4, true)
	SketchDraw.line(self, t + Vector2(-26, -4), t + Vector2(-26, 4), Color(0.95, 0.55, 0.6), 4.0, rng, 0.3)
