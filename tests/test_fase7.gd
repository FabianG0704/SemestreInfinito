extends SceneTree
## Prueba automática de la Fase 7 (parte A): historia.
## Criterio del GDD (Fase 7): la narrativa funciona con cualquier orden de materias.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase7.gd

const TEST_PROFILE := "user://perfil_prueba_fase7.json"
const SUBJECTS := ["Matemáticas", "Programación", "Bases de Datos", "Física", "Redes"]

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("  [OK]    ", description)
	else:
		_failures += 1
		print("  [FALLA] ", description)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _seconds(s: float) -> void:
	await _frames(int(s * 60.0))


func _run() -> void:
	Pickup.require_interact = false  # Fase 7B: aquí los objetos se recogen al tocarlos, como antes
	print("\n=== Prueba Fase 7A: historia ===")
	_test_catalog()
	_test_any_order()
	await _test_prologue()
	await _test_overlay_input()
	await _test_note_in_room()
	await _test_full_story_run()
	await _test_story_disabled()
	await _test_archive()
	_delete_profile()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


func _delete_profile() -> void:
	for p in [TEST_PROFILE, TEST_PROFILE + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _new_game(seed_value: int, story: bool = true) -> Game:
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	game.fixed_seed = seed_value
	game.rojo_chance = 0.0
	game.story_enabled = story
	root.add_child(game)
	return game


## Cierra cualquier escena de historia abierta (como si el jugador pulsara Esc).
func _close_story(game: Game) -> int:
	var closed := 0
	for i in 20:
		await _frames(2)
		if game.story_overlay.is_open():
			game.story_overlay.skip()
			closed += 1
		elif i > 2:
			break
	return closed


func _walk(game: Game, dir: Vector2i) -> void:
	game.player.global_position = game.room.get_door(dir).to_global(Vector2(0, -6))
	for i in 45:
		await physics_frame
		if game.story_overlay.is_open():
			game.story_overlay.skip()


func _kill_all(game: Game) -> void:
	for pass_i in 5:
		for e: Enemy in game.room.enemies.get_children():
			e.is_active = true
			e.is_tangible = true
			e.take_hit(999, Vector2.RIGHT)
		await _frames(3)
		if game.room.get_alive_count() == 0:
			return


# --- 1. Catálogo ----------------------------------------------------------------------------

func _test_catalog() -> void:
	print("1. Textos de la historia")
	# Fase 7B añadió 1 apunte (las grietas) y 3 documentos de salas secretas.
	_check(StoryCatalog.total() == 24, "Hay 24 documentos (%d)" % StoryCatalog.total())
	var groups := {}
	var empty := 0
	for id: String in StoryCatalog.DOCS:
		var doc: Dictionary = StoryCatalog.DOCS[id]
		groups[doc["group"]] = groups.get(doc["group"], 0) + 1
		if str(doc["text"]).strip_edges() == "" or str(doc["title"]).strip_edges() == "" or str(doc["kind"]) == "":
			empty += 1
	_check(empty == 0, "Todos tienen tipo, título y texto")
	var per_subject := true
	for name in SUBJECTS:
		per_subject = per_subject and groups.get("materia:" + name, 0) == 1
	_check(per_subject, "Cada una de las 5 materias tiene su apunte propio")
	_check(groups.get("acto1", 0) == 9 and groups.get("acto2", 0) == 4 and groups.get("clave", 0) == 2 and groups.get("definitiva", 0) == 1
			and groups.get("secreto", 0) == 3,
			"Reparto: 9 apuntes del acto I, 4 pistas del acto II, 2 clave, 1 en la Evaluación definitiva y 3 secretos %s" % str(groups))
	var fis: SubjectData = load("res://resources/subjects/fisica.tres")
	var prog: SubjectData = load("res://resources/subjects/programacion.tres")
	_check(fis.story_document == StoryCatalog.LOOP_DOCUMENT and prog.story_document == StoryCatalog.ARCHITECT_DOCUMENT,
			"El Experimentalista deja el informe del bucle y El Arquitecto su registro (GDD 2, acto II)")
	var lines_ok := true
	for f in ["matematicas", "programacion", "bases_de_datos", "fisica", "redes", "evaluacion_definitiva"]:
		var s: SubjectData = load("res://resources/subjects/%s.tres" % f)
		lines_ok = lines_ok and s.defeat_line.strip_edges() != ""
	_check(lines_ok, "Los 6 jefes dicen algo al ser vencidos")
	var gdd_lines := 0
	for id in ["apunte_semestres", "apunte_profesores", "apunte_rojo"]:
		if StoryCatalog.get_doc(id)["text"] in ["Llevo tantos semestres aquí que ya no recuerdo qué estaba estudiando.",
				"Los salones cambian, pero los profesores siempre están ahí.", "El estudiante de rojo dice que ya me conoce. Nunca lo había visto."]:
			gdd_lines += 1
	_check(gdd_lines == 3, "Los 3 fragmentos de ejemplo del GDD están en el juego")
	var pro := StoryScenes.prologue([], true, 1)
	var notification := ""
	for page: Dictionary in pro:
		notification += str(page.get("body", ""))
	_check(notification.contains("No podrá abandonar las instalaciones") and notification.contains("periodo de cancelaciones ha finalizado"),
			"El prólogo usa la notificación y el aviso de los altavoces del GDD")


# --- 2. Cualquier orden ------------------------------------------------------------------------

func _test_any_order() -> void:
	print("\n2. La historia funciona con cualquier orden de materias (simulación de 200 estudiantes)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var duplicates := 0
	var early_act2 := 0
	var wrong_subject := 0
	var max_runs := 0
	var all_done := 0
	var loop_runs: Array[int] = []
	# Los documentos secretos se prueban aparte (salen en las salas secretas).
	var normal_total := StoryCatalog.total() - StoryCatalog.count_group("secreto")
	for student in 200:
		var read: Array = []
		var runs := 0
		var got_loop_at := -1
		while read.size() < normal_total and runs < 60:
			runs += 1
			var order: Array = SUBJECTS.duplicate()
			for i in range(order.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = order[i]
				order[i] = order[j]
				order[j] = tmp
			# Algunos intentos se pierden a mitad de semestre.
			var blocks_reached := rng.randi_range(1, 5)
			var offered: Array[String] = []
			for b in blocks_reached:
				var subject_name: String = order[b]
				var id := StoryCatalog.pick(subject_name, read, offered, rng)
				if id != "":
					if id in offered:
						duplicates += 1
					var group: String = StoryCatalog.get_doc(id)["group"]
					if group == "acto2" and not StoryCatalog.LOOP_DOCUMENT in read:
						early_act2 += 1
					if group.begins_with("materia:") and group != "materia:" + subject_name:
						wrong_subject += 1
					offered.append(id)
					read.append(id)
				# Vencer al jefe: Programación y Física dejan su documento clave.
				if subject_name == "Física" and not StoryCatalog.LOOP_DOCUMENT in read:
					read.append(StoryCatalog.LOOP_DOCUMENT)
					got_loop_at = runs
				if subject_name == "Programación" and not StoryCatalog.ARCHITECT_DOCUMENT in read:
					read.append(StoryCatalog.ARCHITECT_DOCUMENT)
			if blocks_reached == 5 and not StoryCatalog.FINAL_DOCUMENT in read:
				read.append(StoryCatalog.FINAL_DOCUMENT)
		if read.size() == normal_total:
			all_done += 1
		max_runs = maxi(max_runs, runs)
		loop_runs.append(got_loop_at)
	_check(duplicates == 0, "Nunca se ofrece el mismo documento dos veces en un intento")
	_check(early_act2 == 0, "Las pistas del acto II solo salen después de leer el informe del bucle (sea cual sea el orden)")
	_check(wrong_subject == 0, "El apunte de cada materia solo sale en el bloque de esa materia")
	_check(all_done == 200, "Los 200 estudiantes encuentran los %d documentos de las salas normales, sin importar el orden (máx. %d intentos)" % [normal_total, max_runs])
	var never_blocked := true
	for subject_name in SUBJECTS:
		var pool := StoryCatalog.candidates(subject_name, [], [])
		never_blocked = never_blocked and not pool.is_empty()
	_check(never_blocked, "En el primer intento siempre hay algo que leer, empiece por la materia que empiece")


# --- 3. Prólogo y reinicio ------------------------------------------------------------------------

func _test_prologue() -> void:
	print("\n3. Prólogo y reinicio del bucle")
	var game := _new_game(8)
	await _frames(4)
	var overlay := game.story_overlay
	_check(overlay.is_open() and paused, "Al matricular se abre el prólogo y el juego queda en pausa")
	_check(overlay.pages.size() == 4 and overlay.current_page()["style"] == "negro", "Primera vez: prólogo completo de 4 escenas")
	overlay._page_time = 1.0
	overlay.advance()
	var rows: Array = overlay.current_page().get("rows", [])
	var in_order := rows.size() == game.semester_order.size()
	for i in rows.size():
		in_order = in_order and str(rows[i][0]).contains(game.semester_order[i].display_name) and str(rows[i][0]).contains("EN RIESGO")
	_check(overlay.current_page()["style"] == "horario" and in_order,
			"El horario muestra las 5 materias EN RIESGO en el orden real de este semestre")
	overlay.advance()
	_check(overlay.current_page()["style"] == "telefono" and str(overlay.current_page()["body"]).contains("Materias pendientes: 5"),
			"Notificación del Sistema de Control Académico: «Materias pendientes: 5»")
	overlay.advance()
	overlay.advance()
	await _frames(2)
	_check(not overlay.is_open() and not paused and game.player.is_physics_processing(), "Al terminar, el juego continúa")
	_check(game.profile.data["prologue_seen"], "El perfil recuerda que ya viste el prólogo")
	game.start_run()
	await _frames(4)
	_check(overlay.is_open() and overlay.pages.size() == 2 and str(overlay.current_page()["title"]).contains("Intento N.º 02"),
			"En el siguiente intento: escena corta del reinicio («Intento N.º 02») y el horario")
	overlay.skip()
	await _frames(2)
	_check(not overlay.is_open() and not paused, "Esc salta la escena")
	game.queue_free()
	await _frames(2)


func _test_overlay_input() -> void:
	print("\n4. Controles de las escenas")
	var game := _new_game(8)
	await _frames(4)
	var overlay := game.story_overlay
	var enter := InputEventAction.new()
	enter.action = "ui_accept"
	enter.pressed = true
	overlay._page_time = 0.0
	overlay._input(enter)
	_check(overlay.index == 0, "Un Enter inmediato no salta la página (evita saltarla sin querer)")
	await _seconds(0.5)
	_check(paused and overlay._page_time >= StoryOverlay.MIN_PAGE_TIME, "El tiempo de la escena corre aunque el juego esté en pausa")
	overlay._input(enter)
	_check(overlay.index == 1, "Después, Enter pasa a la siguiente página")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	await _seconds(0.5)
	overlay._input(esc)
	await _frames(2)
	_check(not overlay.is_open() and not game.pause_menu.visible, "Esc cierra la escena sin abrir el menú de pausa")
	game.queue_free()
	await _frames(2)


# --- 5. Documento en una sala ------------------------------------------------------------------

func _test_note_in_room() -> void:
	print("\n5. Documentos en las salas")
	var game := _new_game(8)
	await _close_story(game)
	var note_cells: Array = game.notes.keys()
	_check(note_cells.size() == 1, "El bloque tiene un documento escondido en una sala de combate")
	var cell: Vector2i = note_cells[0]
	var doc_id: String = game.notes[cell]["id"]
	_check(game.layout.get_room(cell).type == RoomData.Type.COMBAT, "Está en una sala de combate (%s)" % doc_id)
	game._load_room(cell, Vector2i.ZERO)
	await _frames(3)
	var before := _notes_in_room(game)
	await _kill_all(game)
	await _frames(4)
	var notes := _notes_in_room(game)
	_check(before.is_empty() and notes.size() == 1, "Aparece cuando limpias la sala, no antes")
	var note: StoryNote = notes[0]
	_check(note.position.distance_to(Room.CENTER) >= 60.0, "No cae encima de la recompensa del centro")
	game.player.global_position = note.global_position
	await _frames(4)
	_check(game.story_overlay.is_open() and game.story_overlay.current_page()["title"] == StoryCatalog.get_doc(doc_id)["title"],
			"Al tocarlo se lee («%s»)" % StoryCatalog.get_doc(doc_id)["title"])
	_check(game.profile.has_document(doc_id) and game.hud.message_label.text.contains("ARCHIVO (1/24)"),
			"Se guarda en el ARCHIVO del perfil: «%s»" % game.hud.message_label.text)
	await _close_story(game)
	var other: Vector2i = game.layout.start_cell
	game._load_room(other, Vector2i.ZERO)
	await _frames(3)
	game._load_room(cell, Vector2i.ZERO)
	await _frames(3)
	_check(_notes_in_room(game).is_empty(), "Si vuelves a la sala, el documento ya no está")
	# En el siguiente intento no vuelve a salir uno ya leído.
	game.start_run()
	await _close_story(game)
	var again := false
	for c: Vector2i in game.notes:
		again = again or game.notes[c]["id"] == doc_id
	_check(not again, "En el siguiente intento no se ofrece un documento ya leído")
	game.queue_free()
	await _frames(2)


func _notes_in_room(game: Game) -> Array:
	var result: Array = []
	for child in game.room.effects.get_children():
		if child is StoryNote and not child.is_queued_for_deletion():
			result.append(child)
	return result


# --- 6. Partida completa con historia ------------------------------------------------------------

## Semilla cuyo semestre tiene Física en la posición `position` (0 = primera).
func _seed_with_physics_at(position: int) -> int:
	var probe := _new_game(1, false)
	var found := 0
	for s in range(1, 400):
		probe.seed_value = s
		probe._build_semester()
		if probe.semester_order[position].display_name == "Física":
			found = s
			break
	probe.queue_free()
	return found


func _test_full_story_run() -> void:
	print("\n6. Partidas completas con historia: Física primero y Física al final")
	var first := _seed_with_physics_at(0)
	var last := _seed_with_physics_at(4)
	await _frames(2)
	_check(first > 0 and last > 0, "Hay semillas con Física primero (%d) y al final (%d)" % [first, last])
	for seed_value in [first, last]:
		await _full_run(seed_value)


func _full_run(seed_value: int) -> void:
	var game := _new_game(seed_value)
	await _close_story(game)
	game.player.health.set_max_health(9999)
	var physics_at := -1
	var loop_read_block := -1
	var act2_offered_after := false
	var act2_offered_before := false
	var architect_read := false
	var defeat_lines := 0
	var announcements := 0
	for block in 5:
		# Fase 8D: el Altavoz ya no va en el HUD, sino en su caja roja.
		if block > 0 and game.announcer.is_showing() and game.announcer.speaker == "Altavoz" and game.announcer.style_name == "altavoz":
			announcements += 1
		for c: Vector2i in game.notes:
			var group: String = StoryCatalog.get_doc(game.notes[c]["id"])["group"]
			if group == "acto2":
				if game.profile.has_document(StoryCatalog.LOOP_DOCUMENT):
					act2_offered_after = true
				else:
					act2_offered_before = true
		var path := game.layout.find_path(game.current_cell, game.layout.boss_cell)
		for i in range(1, path.size()):
			await _walk(game, path[i] - path[i - 1])
			if game.room.data.type != RoomData.Type.BOSS:
				await _kill_all(game)
		await _seconds(2.8)
		var boss: Boss = game.room.get_boss()
		boss.is_transitioning = false
		boss.take_hit(99999, Vector2.ZERO)
		await _frames(6)
		# Fase 8A: la frase sale en la caja de diálogo (con el nombre del jefe).
		if game.dialog.is_open() and game.dialog.speaker == game.subject.boss_name and game.dialog.current_text() == game.subject.defeat_line:
			defeat_lines += 1
		game.dialog.skip()
		await _frames(2)
		if game.subject.story_document != "":
			var key_notes := _notes_in_room(game)
			if key_notes.size() == 1 and (key_notes[0] as StoryNote).is_key:
				game.player.global_position = key_notes[0].global_position
				await _frames(4)
				var title: String = game.story_overlay.current_page().get("title", "")
				if game.subject.display_name == "Física" and title == StoryCatalog.get_doc(StoryCatalog.LOOP_DOCUMENT)["title"]:
					physics_at = block
					loop_read_block = block
				if game.subject.display_name == "Programación" and title == StoryCatalog.get_doc(StoryCatalog.ARCHITECT_DOCUMENT)["title"]:
					architect_read = true
				await _close_story(game)
		game.player.global_position = Game.BOSS_REWARD_POSITION
		await _frames(4)
		game.player.global_position = game.room.block_exit.global_position
		await _seconds(1.3)
	var label := "semilla %d, Física en el bloque %d" % [seed_value, physics_at + 1]
	_check(loop_read_block >= 0 and game.profile.has_document(StoryCatalog.LOOP_DOCUMENT),
			"[%s] Al vencer a El Experimentalista deja el informe del bucle y se lee" % label)
	_check(architect_read, "[%s] El Arquitecto deja su registro" % label)
	_check(not act2_offered_before, "[%s] Ninguna pista del acto II antes del informe" % label)
	_check(defeat_lines == 5, "[%s] Los 5 jefes dicen su frase al ser vencidos (%d)" % [label, defeat_lines])
	_check(announcements == 4, "[%s] Los altavoces hablan al empezar los bloques 2 a 5 (%d)" % [label, announcements])
	# Acto III: la Evaluación definitiva
	await _frames(4)
	var overlay := game.story_overlay
	var rows: Array = overlay.current_page().get("rows", [])
	_check(game.in_final and overlay.is_open() and rows.size() == 6 and str(rows[5][0]).contains("EVALUACIÓN DEFINITIVA")
			and str(rows[5][0]).contains("Docente desconocido") and str(rows[0][0]).contains("APROBADA"),
			"[%s] Al llegar a la final, el horario muestra las 5 APROBADAS y «EVALUACIÓN DEFINITIVA, Docente desconocido»" % label)
	await _close_story(game)
	var corridor := _notes_in_room(game)
	_check(corridor.size() == 1 and (corridor[0] as StoryNote).doc_id == StoryCatalog.FINAL_DOCUMENT,
			"[%s] En el pasillo hay una nota sobre el docente desconocido" % label)
	var path := game.layout.find_path(game.current_cell, game.layout.boss_cell)
	await _walk(game, path[1] - path[0])
	await _seconds(3.2)
	var boss: Boss = game.room.get_boss()
	boss.is_transitioning = false
	boss.take_hit(99999, Vector2.ZERO)
	await _frames(8)
	game.dialog.skip()  # frase de El Mariscal (Fase 8A)
	await _frames(2)
	game.player.global_position = game.room.block_exit.global_position
	await _frames(10)
	# Correcciones 8D: primero la hoja «SEMESTRE APROBADO», luego las escenas.
	_check(game.end_screen.visible and game.end_screen.title_label.text == "SEMESTRE APROBADO" and game.end_screen.ending_pending
			and not overlay.is_open() and paused,
			"[%s] Al salir del auditorio sale primero la hoja «SEMESTRE APROBADO» (con [ VER EL FINAL ])" % label)
	game.end_screen._request_continue()
	await _frames(3)
	var styles: Array = []
	for page: Dictionary in overlay.pages:
		styles.append(page["style"])
	_check(overlay.is_open() and styles == ["escena", "escena", "escena", "telefono", "negro", "creditos"]
			and str(overlay.pages[3]["body"]).contains("Bienvenido al nuevo semestre"),
			"[%s] Escenas: auditorio, habitación, notificación «Bienvenido al nuevo semestre» y créditos" % label)
	for i in overlay.pages.size():
		overlay._page_time = 99.0
		overlay.advance()
	await _frames(3)
	_check(game.end_screen.visible and game.end_screen.restart_button.visible and paused,
			"[%s] Después vuelve la hoja con los botones" % label)
	_check(game.profile.has_ending("principal"), "[%s] El perfil guarda el final principal" % label)
	game.queue_free()
	paused = false
	await _frames(2)


# --- 7. Sin historia (pruebas antiguas y F6) -------------------------------------------------------

func _test_story_disabled() -> void:
	print("\n7. Con la historia desactivada")
	var game := _new_game(8, false)
	await _frames(4)
	_check(not game.story_overlay.is_open() and not paused, "No hay escenas")
	_check(game.notes.is_empty(), "No hay documentos en las salas")
	game.queue_free()
	await _frames(2)
	var app: App = load("res://scenes/main/main.tscn").instantiate()
	_check(app.story_enabled, "Jugando desde el menú (F5), la historia está activada")
	app.free()


# --- 8. ARCHIVO en el menú ------------------------------------------------------------------------

func _test_archive() -> void:
	print("\n8. ARCHIVO en la pantalla de inicio")
	_delete_profile()
	var profile := ProfileStore.new(TEST_PROFILE)
	profile.mark_document("apunte_relojes")
	profile.mark_document(StoryCatalog.LOOP_DOCUMENT)
	profile.record_ending("principal")
	var reloaded := ProfileStore.new(TEST_PROFILE)
	reloaded.load_profile()
	_check(reloaded.document_count() == 2 and reloaded.has_ending("principal"), "Los documentos y el final se guardan en el disco")
	var app: App = load("res://scenes/main/main.tscn").instantiate()
	app.profile_path = TEST_PROFILE
	root.add_child(app)
	await _frames(3)
	var title := app.current as TitleScreen
	var index := TitleScreen.MAIN_OPTIONS.find("ARCHIVO")
	_check(index == 3 and TitleScreen.MAIN_OPTIONS.size() == 6, "El menú tiene ARCHIVO")
	title.choose(index)
	_check(title.view == TitleScreen.View.ARCHIVE, "ARCHIVO abre la lista de documentos")
	var ids: Array = StoryCatalog.DOCS.keys()
	var found_index := ids.find("apunte_relojes")
	var hidden_index := ids.find("apunte_grupo")
	_check(title.archive_text(found_index).contains("11:59") and title.archive_text(hidden_index) == "",
			"Muestra los documentos encontrados y oculta los demás")
	var lines := title.wrap_text(StoryCatalog.get_doc(StoryCatalog.LOOP_DOCUMENT)["text"], 348.0, 10)
	var fits := true
	for line in lines:
		fits = fits and SketchDraw.text_width(ThemeDB.fallback_font, line, 10) <= 348.0
	_check(fits and lines.size() <= 15, "El texto más largo cabe en el recuadro (%d líneas)" % lines.size())
	title.close_subview()
	_check(title.view == TitleScreen.View.MAIN, "Esc vuelve al menú")
	app.queue_free()
	await _frames(2)
