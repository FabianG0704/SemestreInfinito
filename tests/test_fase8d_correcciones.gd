extends SceneTree
## Prueba automática de las correcciones de la Fase 8D (feedback de Nicolas):
## jefes nuevos (El Velocista, El Edificio), pelo del de Física, Mariscal más
## arriba, VS con el jefe más grande, Altavoz legible, audífonos, animación de
## recoger, ataque del gótico quieto, clon genérico, salones por materia,
## SEMESTRE REPROBADO con hoja, finales con escenas y el final verdadero.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase8d_correcciones.gd

const STUDENTS := ["nicolas", "morgan", "json", "python", "jonatan", "vale", "kevin", "yuleisy", "estudiante"]
const SUBJECTS := ["matematicas", "fisica", "programacion", "bases_de_datos", "redes", "evaluacion_definitiva"]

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


func _seconds(value: float) -> void:
	await _frames(int(value * 60.0))


func _run() -> void:
	print("\n=== Prueba de las correcciones de la Fase 8D ===")
	_test_bosses()
	await _test_vs()
	await _test_altavoz()
	_test_headphones()
	await _test_pickup()
	_test_goth_attack()
	await _test_clone()
	await _test_classrooms()
	await _test_defeat_sheet()
	await _test_ending_flow()
	await _test_true_ending()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


func _new_game(seed_value: int, story: bool = false, look: Dictionary = {}) -> Game:
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	if not look.is_empty():
		game.profile.set_look(look)
	game.fixed_seed = seed_value
	game.rojo_chance = 0.0
	game.story_enabled = story
	root.add_child(game)
	return game


func _close_story(game: Game) -> void:
	for i in 20:
		await _frames(2)
		if game.story_overlay.is_open():
			game.story_overlay.skip()
		elif i > 2:
			break


# --- 1. Jefes --------------------------------------------------------------------------------------
func _test_bosses() -> void:
	print("\n1. Jefes: El Velocista, El Edificio, El Experimentalista y El Mariscal")
	var bd: SubjectData = load("res://resources/subjects/bases_de_datos.tres")
	var prog: SubjectData = load("res://resources/subjects/programacion.tres")
	var fin: SubjectData = load("res://resources/subjects/evaluacion_definitiva.tres")
	_check(bd.boss_name == "El Velocista" and bd.phase_messages == ["¿Voy muy rápido?"]
			and bd.defeat_line == "No fui lo suficientemente veloz.",
			"Bases de Datos: El Velocista dice «¿Voy muy rápido?» y al perder «No fui lo suficientemente veloz.»")
	var velocista: Boss = bd.boss_scene.instantiate()
	_check(velocista.display_name == "El Velocista" and velocista.phase_thresholds.size() == bd.phase_messages.size(),
			"Tiene una frase por cada cambio de fase")
	velocista.free()
	_check(prog.boss_name == "El Edificio" and prog.boss_quote.contains("sistemas") and prog.phase_messages.size() == 2,
			"Programación: El Edificio, que mira por encima del hombro a los de sistemas")
	_check(fin.defeat_line == "Muy bien loco, pasaste.", "El Mariscal al perder: «Muy bien loco, pasaste.»")
	var mariscal: Boss = fin.boss_scene.instantiate()
	var art := mariscal.get_node("Visual/Art") as Sprite2D
	var feet := art.position.y + art.texture.get_height() / 2.0
	_check(art.position.y <= -10.0 and feet < 45.0, "El Mariscal se dibuja más arriba (pies a %d px del centro, antes 55)" % int(feet))
	mariscal.free()
	# Pelo del de Física: negro y largo (los píxeles a los lados de la cara son oscuros)
	var img := (load("res://assets/sprites/bosses/el_experimentalista.png") as Texture2D).get_image()
	var dark := 0
	for y in range(24, 40):
		for x in [18, 19, 35, 36]:
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.get_luminance() < 0.25:
				dark += 1
	_check(dark >= 40, "El Experimentalista tiene el pelo negro y largo hasta los hombros (%d píxeles oscuros)" % dark)
	var echo_png := load("res://assets/sprites/bosses/clon.png") as Texture2D
	_check(echo_png != null and echo_png.get_size() == Vector2(160, 48), "Existe el clon genérico (4 cuadros de 40×48)")


# --- 2. Presentación VS -------------------------------------------------------------------------------
func _test_vs() -> void:
	print("\n2. VS: el jefe se ve más grande que el estudiante")
	var game := _new_game(4)
	await _frames(3)
	var ok := true
	var sizes: Array = []
	for path in ["res://scenes/bosses/retono_de_zeus/retono_de_zeus.tscn", "res://scenes/bosses/nodo_maestro/nodo_maestro.tscn",
			"res://scenes/bosses/mariscal/el_mariscal.tscn", "res://scenes/bosses/el_arquitecto/el_arquitecto.tscn"]:
		var boss: Boss = load(path).instantiate()
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		root.add_child(boss)
		game.vs_screen.show_vs(game.player, boss, "X", "Y", "", 1.0)
		var b_art := game.vs_screen._boss_copy.get_node("Art") as Sprite2D
		var boss_h := b_art.texture.get_height() / float(b_art.vframes) * game.vs_screen._boss_copy.scale.y
		var player_h := 40.0 * game.vs_screen._player_copy.scale.y
		sizes.append([int(boss_h), int(player_h)])
		ok = ok and boss_h > player_h * 1.4
		game.vs_screen.hide()
		boss.queue_free()
	_check(ok, "En la presentación cada jefe mide bastante más que el estudiante [alto jefe, alto estudiante]: %s" % [sizes])
	game.queue_free()
	await _frames(2)


# --- 3. Altavoz más legible ---------------------------------------------------------------------------
func _test_altavoz() -> void:
	print("\n3. Altavoz más legible")
	var game := _new_game(5)
	await _frames(3)
	game.announcer.announce("Altavoz", "Prueba", null, "altavoz", 2.0)
	var text: String = game.announcer._label.text
	_check(text.contains("level=2") and not text.contains("level=7"), "Las letras tiemblan mucho menos (nivel 2 en vez de 7)")
	game.queue_free()
	await _frames(2)


# --- 4. Audífonos -------------------------------------------------------------------------------------
func _test_headphones() -> void:
	print("\n4. Audífonos de la estudiante")
	var img := (load("res://assets/sprites/students/estudiante/acc_audifonos_idle.png") as Texture2D).get_image()
	var connected := true
	for row in [0, 2, 4, 6]:
		connected = connected and _components(img, Rect2i(0, row * 48, 40, 48)) == 1
	_check(connected, "La diadema llega hasta los auriculares (una sola pieza, de frente, de lado y de espaldas)")


## Piezas separadas (componentes conectados) del dibujo dentro de `rect`.
func _components(img: Image, rect: Rect2i) -> int:
	var seen := {}
	var count := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if img.get_pixel(x, y).a < 0.1 or seen.has(Vector2i(x, y)):
				continue
			count += 1
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[Vector2i(x, y)] = true
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var q := p + Vector2i(dx, dy)
						if rect.has_point(q) and not seen.has(q) and img.get_pixel(q.x, q.y).a >= 0.1:
							seen[q] = true
							stack.append(q)
	return count


# --- 5. Animación de recoger --------------------------------------------------------------------------
func _test_pickup() -> void:
	print("\n5. Animación de recoger para todos")
	var missing: Array = []
	for id in STUDENTS:
		var tex := load("res://assets/sprites/students/%s/pickup.png" % id) as Texture2D
		if tex == null or tex.get_size() != Vector2(160, 384):
			missing.append(id)
	_check(missing.is_empty(), "Los 9 personajes tienen su hoja de recoger %s" % [missing])
	var game := _new_game(6, false, {"character": "json"})
	await _frames(3)
	var player := game.player
	player.add_item(load("res://resources/items/calculadora_cientifica.tres"))
	var cols: Array = []
	for i in 8:
		player._animate(0.05, Vector2.ZERO, Vector2.ZERO)
		cols.append(player.sheet.frame % 4)
	_check(player.sheet_anim == "pickup" and player.sheet.texture.resource_path.ends_with("json/pickup.png")
			and cols[0] == 0 and cols.has(1) and cols.has(2),
			"JSON se agacha, se estira y levanta el objeto (cuadros %s)" % [cols])
	_check(player.held_item.visible and player.held_item.position.y <= Player.HELD_ITEM_Y_PICKUP,
			"El objeto se ve entre sus manos, sobre la cabeza")
	player._animate(Player.PICKUP_TIME, Vector2.ZERO, Vector2.ZERO)
	player._animate(0.05, Vector2.ZERO, Vector2.ZERO)
	_check(player.sheet_anim == "idle" and not player.held_item.visible, "Después vuelve al reposo")
	game.queue_free()
	await _frames(2)


# --- 6. Ataque del gótico -----------------------------------------------------------------------------
func _test_goth_attack() -> void:
	print("\n6. El gótico no se mueve al disparar")
	var worst := 0.0
	for id in ["nicolas", "morgan"]:
		var idle := (load("res://assets/sprites/students/%s/idle.png" % id) as Texture2D).get_image()
		var attack := (load("res://assets/sprites/students/%s/attack.png" % id) as Texture2D).get_image()
		for row in 8:
			var ref := _head_center(idle, Rect2i(0, row * 48, 40, 48))
			for col in 4:
				var c := _head_center(attack, Rect2i(col * 40, row * 48, 40, 48))
				worst = maxf(worst, absf(c - ref))
	_check(worst <= 1.5, "La cabeza queda en su sitio en los 4 cuadros de ataque (máx. %.1f px)" % worst)


## Centro horizontal de las 10 primeras filas con dibujo (la cabeza).
func _head_center(img: Image, rect: Rect2i) -> float:
	var sum := 0.0
	var n := 0
	var rows := 0
	for y in range(rect.position.y, rect.end.y):
		var any := false
		for x in range(rect.position.x, rect.end.x):
			if img.get_pixel(x, y).a > 0.1:
				sum += x - rect.position.x
				n += 1
				any = true
		if any:
			rows += 1
			if rows >= 10:
				break
	return sum / maxf(n, 1)


# --- 7. Clon ----------------------------------------------------------------------------------------------
func _test_clone() -> void:
	print("\n7. Clon de El Edificio")
	var echo: DigitalEcho = load("res://scenes/bosses/el_arquitecto/digital_echo.tscn").instantiate()
	root.add_child(echo)
	await process_frame
	_check(DigitalEcho.CLONE_TEXTURE.get_size() == Vector2(160, 48) and DigitalEcho.CLONE_FRAME == Vector2(40, 48),
			"El clon usa el estudiante genérico del mismo tamaño que los personajes (no el dibujo viejo)")
	echo.queue_free()


# --- 8. Salones por materia ---------------------------------------------------------------------------
func _test_classrooms() -> void:
	print("\n8. Salones distintos por materia")
	var game := _new_game(7)
	await _frames(3)
	var room := game.room
	var desks := 0
	for y in RoomTemplate.HEIGHT:
		for x in RoomTemplate.WIDTH:
			if room.template.get_char(x, y) == "D":
				desks += 1
	var expected := {"programacion": "computador", "bases_de_datos": "supercomputadora", "redes": "servidor",
		"matematicas": "calculadora", "fisica": "bobina"}
	var report := {}
	var ok := desks > 0
	for theme: String in expected:
		room.set_theme(theme)
		var count := 0
		for prop in room.theme_props:
			if prop.get_meta("prop", "") == expected[theme]:
				count += 1
		report[theme] = count
		var want := desks if theme != "fisica" else ceili(desks / 2.0)
		ok = ok and count == want
	_check(ok, "Cada materia pone sus objetos en los pupitres (%d pupitres): %s" % [desks, report])
	room.set_theme("matematicas")
	var boards := room.theme_props.filter(func(p: Node) -> bool: return p.get_meta("prop", "") == "pizarron")
	_check(boards.size() == 1 or not room._top_wall_free(12, 16), "Matemáticas tiene un pizarrón extra con cuentas")
	room.set_theme("redes")
	var posters := room.theme_props.filter(func(p: Node) -> bool: return p.get_meta("prop", "") == "cartel")
	_check(posters.size() == 1 or not room._top_wall_free(15, 15), "Las demás tienen su cartel en la pared")
	var missing: Array = []
	for s in SUBJECTS:
		if not ResourceLoader.exists("res://assets/sprites/props/aula/cartel_%s.png" % s):
			missing.append(s)
	_check(missing.is_empty(), "Hay cartel para cada materia %s" % [missing])
	game.queue_free()
	await _frames(2)


# --- 9. SEMESTRE REPROBADO con hoja ------------------------------------------------------------------
func _test_defeat_sheet() -> void:
	print("\n9. SEMESTRE REPROBADO con la hoja de resultados")
	var game := _new_game(8)
	await _frames(3)
	game.player.add_item(load("res://resources/items/calculadora_cientifica.tres"))
	game.run_seconds = 125.0
	game.player.health.take_damage(99)
	await _frames(3)
	var screen := game.end_screen
	_check(screen.visible and screen.lost_label.text.replace("\n", " ") == "SEMESTRE REPROBADO" and screen.stamp_text == "REPROBADO",
			"Dice «SEMESTRE REPROBADO» y la hoja lleva el sello")
	_check(screen.sheet.visible and screen.body_label.get_parent() == screen.sheet_box
			and screen.body_label.text.contains("Tiempo: 2:0"), "Los datos van escritos en una hoja de cuaderno (con el tiempo)")
	var icons := screen.items_row.get_children().filter(func(c: Node) -> bool: return c is TextureRect)
	_check(screen.items_row.visible and icons.size() == 1, "Muestra los íconos del morral, como la nota de resultados de Isaac")
	game.queue_free()
	paused = false
	await _frames(2)


# --- 10. Finales: hoja primero, luego escenas -------------------------------------------------------
func _test_ending_flow() -> void:
	print("\n10. Finales: primero la hoja, luego las escenas")
	var game := _new_game(9, true)
	await _frames(3)
	await _close_story(game)
	game.state = Game.State.VICTORY
	game.end_screen.show_victory(1, 10, 12, 9, "Matemáticas    —    APROBADA\nRedes    —    APROBADA")
	game.profile.record_ending("principal")
	game._show_ending_sheet(StoryScenes.ending(), "Semestre aprobado")
	await _frames(2)
	var screen := game.end_screen
	_check(screen.visible and screen.ending_pending and screen.continue_button.visible
			and screen.continue_button.text.contains("VER EL FINAL") and not screen.restart_button.visible,
			"Primero sale la hoja de SEMESTRE APROBADO con [ VER EL FINAL ]")
	_check(screen.stamp_text == "APROBADO" and (screen.get_node("Panel") as ColorRect).color.s < 0.5,
			"La hoja lleva el sello APROBADO y el fondo es apagado (sin colores saturados)")
	screen._request_continue()
	await _frames(2)
	var overlay := game.story_overlay
	_check(overlay.is_open() and overlay.art_name == "auditorio" and overlay._art.visible and overlay._fade.color.a > 0.5,
			"Luego empiezan las escenas: el auditorio aparece desde negro")
	_check(overlay.is_typing(), "El texto de la escena se escribe letra a letra")
	await _seconds(0.9)
	_check(overlay._fade.color.a == 0.0 and overlay._art.scale.x > 1.0, "Termina el fundido y la imagen se acerca despacio")
	var arts: Array = []
	for page: Dictionary in overlay.pages:
		arts.append(page.get("art", page["style"]))
	_check(arts == ["auditorio", "auditorio", "habitacion", "habitacion", "negro", "creditos"],
			"Escenas del final principal: %s" % [arts])
	for i in overlay.pages.size():
		overlay._page_time = 99.0
		overlay.advance()
	await _frames(3)
	_check(screen.visible and not screen.ending_pending and screen.restart_button.visible
			and screen.quote_label.text.contains("Finales descubiertos"),
			"Al terminar vuelve la hoja con los botones y el final descubierto")
	var cancel := StoryScenes.cancellation()
	var truth := StoryScenes.true_ending()
	_check(cancel[0].get("art") == "ventanilla" and cancel[1].get("art") == "salida" and truth[0].get("art") == "reflejo"
			and str(truth[4]["body"]).contains("No dicen quién eres"),
			"La Cancelación y el final verdadero también tienen sus escenas")
	var missing: Array = []
	for art in ["auditorio", "habitacion", "ventanilla", "salida", "reflejo", "boletas", "amanecer"]:
		if not ResourceLoader.exists("res://assets/ui/escenas/%s.png" % art):
			missing.append(art)
	_check(missing.is_empty(), "Existen las 7 ilustraciones %s" % [missing])
	game.queue_free()
	paused = false
	await _frames(2)


# --- 11. Final verdadero -----------------------------------------------------------------------------
func _test_true_ending() -> void:
	print("\n11. Final verdadero: tu reflejo")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	game.profile.set_look({"character": "kevin"})
	game.fixed_seed = 3
	game.debug_start_final = true
	game.rojo_chance = 0.0
	game.story_enabled = true
	root.add_child(game)
	await _frames(3)
	await _close_story(game)
	_check(not game.true_ending_available(), "Con un perfil nuevo no se puede (hacen falta victorias y documentos secretos)")
	game.profile.data["victories"] = Game.TRUE_ENDING_VICTORIES
	for id: String in StoryCatalog.DOCS:
		if StoryCatalog.DOCS[id]["group"] == "secreto":
			game.profile.mark_document(id)
	_check(game.true_ending_available(), "Con %d victorias y los %d documentos secretos, sí" % [Game.TRUE_ENDING_VICTORIES, Game.TRUE_ENDING_SECRETS])
	game.player.health.set_max_health(999)
	if game.current_cell != game.layout.boss_cell:
		var path := game.layout.find_path(game.current_cell, game.layout.boss_cell)
		var dir: Vector2i = path[1] - path[0]
		game.player.global_position = game.room.get_door(dir).to_global(Vector2(0, -6))
		await _frames(45)
	await _close_story(game)
	await _seconds(3.4)
	var mariscal: Boss = game.room.get_boss()
	_check(mariscal is ElMariscal, "Empieza la pelea con El Mariscal")
	mariscal.is_transitioning = false
	mariscal.take_hit(99999, Vector2.ZERO)
	await _frames(8)
	_check(game.dialog.is_open() and game.dialog.current_text() == "Muy bien loco, pasaste.", "El Mariscal dice su frase")
	game.dialog.skip()
	await _frames(4)
	_check(game.story_overlay.is_open() and str(game.story_overlay.pages[0]["body"]).contains("Tiene tu cara"),
			"La salida no aparece: en el escenario hay alguien con tu cara")
	game.story_overlay.skip()
	await _frames(4)
	var boss: Boss = game.room.get_boss()
	_check(boss is ElReflejo and not game.room.is_cleared and not game.room.block_exit.visible,
			"Aparece tu reflejo y la sala se vuelve a cerrar")
	var art := boss.get_node("Visual/Art") as Sprite2D
	_check(art.texture.resource_path.contains("kevin") and game.vs_screen.boss_name == "TU REFLEJO",
			"Tiene el dibujo de tu personaje (Kevin), en sombras, y su presentación VS")
	# Se mueve al lado opuesto, sin acercarse demasiado
	var safe := true
	for p in [Vector2(320, 160), Vector2(100, 100), Vector2(560, 250)]:
		safe = safe and ElReflejo.mirror_goal(p).distance_to(p) >= ElReflejo.MIN_DISTANCE - 0.5
	_check(safe, "Se mueve como tu reflejo y nunca se pega a ti")
	await _seconds(3.0)
	var attacks := {}
	for i in 600:
		await physics_frame
		if not is_instance_valid(boss):
			break
		for a in boss.attack_log:
			attacks[a] = true
		if attacks.size() == 3:
			break
	_check(attacks.size() == 3, "Usa sus 3 ataques: %s" % [attacks.keys()])
	game.player.health.set_max_health(999)
	boss.is_transitioning = false
	boss.take_hit(99999, Vector2.ZERO)
	await _frames(8)
	_check(game.reflection_defeated and game.dialog.is_open() and game.dialog.current_text() == Game.REFLECTION_DEFEAT,
			"Al vencerlo dice: «%s»" % Game.REFLECTION_DEFEAT)
	game.dialog.skip()
	await _frames(4)
	game.player.global_position = game.room.block_exit.global_position
	await _frames(8)
	_check(game.state == Game.State.VICTORY and game.end_screen.visible and game.end_screen.ending_pending,
			"Al salir: la hoja de resumen primero")
	game.end_screen._request_continue()
	await _frames(2)
	_check(game.story_overlay.is_open() and game.story_overlay.art_name == "reflejo", "Y luego las escenas del final verdadero")
	_check(game.profile.has_ending("verdadero"), "El perfil guarda el final verdadero")
	game.queue_free()
	paused = false
	await _frames(2)
