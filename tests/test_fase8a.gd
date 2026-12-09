extends SceneTree
## Prueba automática de la Fase 8A: arreglos pedidos tras la 7B e interfaz
## (HUD, teclas dibujadas, cajas de diálogo, Porti_lla).
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase8a.gd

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


func _run() -> void:
	print("\n=== Prueba Fase 8A: arreglos e interfaz ===")
	Pickup.require_interact = true
	await _test_cracked_wall()
	await _test_lost_packet()
	await _test_hud()
	_test_keycaps()
	await _test_dialog_box()
	await _test_rojo()
	await _test_boss_line()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


func _new_game(seed_value: int, story: bool = true) -> Game:
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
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


func _make_room(layout_text: String) -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	var room: Room = load("res://scenes/rooms/room.tscn").instantiate()
	world.add_child(room)
	var data := RoomData.new()
	data.type = RoomData.Type.COMBAT
	var template := RoomTemplate.new()
	template.layout = layout_text
	room.build(data, template)
	room.start(null, true)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.projectile_container = world
	world.add_child(player)
	return {"world": world, "room": room, "player": player}


# --- 1. Grietas ----------------------------------------------------------------------------------

func _test_cracked_wall() -> void:
	print("1. Pared agrietada alineada con la pared")
	var game := _new_game(11)
	await _close_story(game)
	game._load_room(game.secret_cell, Vector2i.ZERO)
	await _frames(3)
	var wall := game.room.secret_wall
	var dir := game.secret_dir
	_check(wall != null and wall.position.is_equal_approx(Room.DOOR_POSITIONS[dir]),
			"Está justo sobre las 2 baldosas de pared donde iría una puerta (no flotando en el suelo)")
	var rect := Rect2(-CrackedWall.SIZE / 2.0, CrackedWall.SIZE)
	var inside := true
	for crack in [[Vector2(-30, -14), Vector2(29, -12), Vector2(7, 15)]]:
		for point: Vector2 in crack:
			inside = inside and rect.grow(0.5).has_point(point)
	_check(inside, "Las grietas se dibujan dentro de esas 2 baldosas (64 × 32)")
	var cells: Array = Room.DOOR_GAP_CELLS[dir]
	var all_walls := true
	for cell: Vector2i in cells:
		all_walls = all_walls and game.room.tiles.get_cell_atlas_coords(cell) == Room.ATLAS_WALL
	_check(all_walls, "Detrás sigue habiendo pared normal hasta que se rompe")
	game.queue_free()
	await _frames(2)


# --- 2. Paquete perdido ---------------------------------------------------------------------------

func _test_lost_packet() -> void:
	print("\n2. Paquete perdido (las «cartas» de Redes) ya no se atasca")
	# Sala con muchos pupitres entre el paquete y el jugador.
	var layout := "####################\n" \
		+ "#..................#\n" \
		+ "#..DD....DD....DD..#\n" \
		+ "#..DD....DD....DD..#\n" \
		+ "#..................#\n" \
		+ "#.....DD....DD.....#\n" \
		+ "#.....DD....DD.....#\n" \
		+ "#..DD....DD....DD..#\n" \
		+ "#..................#\n" \
		+ "####################"
	var total_dashes := 0
	var total_blocked := 0
	for seed_value in [1, 2, 3, 4, 5]:
		var a := _make_room(layout)
		var room: Room = a.room
		var player: Player = a.player
		player.set_physics_process(false)
		player.health.set_max_health(999)
		player.global_position = Vector2(560, 260)
		var packet: EnemyLostPacket = load("res://scenes/enemies/paquete_perdido.tscn").instantiate()
		packet.position = Vector2(60, 60)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		packet.setup(player, room, rng)
		room._register_enemy(packet, false)
		packet.health.set_max_health(9999)
		for f in int(12.0 * 60):
			await physics_frame
			if f % 120 == 0:  # el jugador se mueve por la sala
				player.global_position = Vector2(80 + (f * 37) % 480, 60 + (f * 53) % 220)
		total_dashes += packet.dashes
		total_blocked += packet.blocked_dashes
		a.world.queue_free()
		await _frames(2)
	# Cada salto tarda unos 2,2 s (reposo 0,9 + aviso 0,5 + carrera): ~5 por sala.
	_check(total_dashes >= 18, "Sigue saltando de un lado a otro (%d saltos en 5 salas de 12 s)" % total_dashes)
	_check(total_blocked <= total_dashes / 20, "Casi ningún salto acaba chocando contra un pupitre (%d de %d)" % [total_blocked, total_dashes])


# --- 3. HUD --------------------------------------------------------------------------------------

func _test_hud() -> void:
	print("\n3. HUD: solo lo necesario")
	var game := _new_game(5, false)
	await _frames(4)
	var hud := game.hud
	var text := hud.info_label.text
	_check(text.contains("(1/") and not text.contains("Intento") and not text.contains("Semilla") and not text.contains(game.player.get_display_name() + " "),
			"Arriba solo sale la materia y el bloque («%s»): sin intento, semilla ni nombre" % text)
	_check(not hud.has_node("TopBar/EnemiesLabel") and not hud.has_node("TopBar/StabilityTitle"),
			"Ya no se muestran «Enemigos: N» ni el título «ESTABILIDAD»")
	var player := game.player
	_check(hud.max_stability == player.health.max_health and hud.stability == player.health.current_health,
			"Un corazón por punto de estabilidad (%d/%d)" % [hud.stability, hud.max_stability])
	player.health._invulnerable_left = 0.0
	player.take_hit(1)
	await _frames(2)
	_check(hud.stability == player.health.current_health, "Al recibir daño se vacía un corazón")
	player.credits = 5
	player.credits_changed.emit(5)
	_check(hud.credits_label.text == "×05", "Créditos con icono y contador: «%s»" % hud.credits_label.text)
	player.add_item(load("res://resources/items/lapicero_prestado.tres"))
	_check(hud.bag.size() == 1 and hud.bag_size == 4, "El morral se ve como 4 casillas (1 ocupada)")
	player.remove_item(player.items[0])
	_check(hud.bag.is_empty(), "Al soltar un objeto, su casilla se vacía")
	# Cafetería con el morral lleno y sin dinero: ni pregunta ni cobra.
	for id in ["lapicero_prestado", "nucleo_neuronal", "cafe_recalentado", "ancho_de_banda"]:
		player.add_item(load("res://resources/items/%s.tres" % id))
	player.credits = 2
	var shop := game.room.spawn_offer(Pickup.Kind.ITEM, 1, load("res://resources/items/seguro_estudiantil.tres"), 8, Vector2(320, 200))
	player.global_position = shop.global_position
	await _frames(4)
	player.interact()
	await _frames(2)
	_check(not game.dialog.is_open() and player.credits == 2 and player.items.size() == 4 and is_instance_valid(shop),
			"Cafetería con el morral lleno y sin créditos: no abre la pregunta ni cobra")
	player.credits = 10
	player.interact()
	await _frames(2)
	game.dialog.choose(0)
	await _frames(3)
	_check(player.credits == 2 and player.has_item(&"seguro_estudiantil") and not player.has_item(&"lapicero_prestado"),
			"Con créditos: eliges qué dejar y entonces cobra (10 − 8 = 2)")
	game.open_pause()
	await _frames(2)
	_check(game.pause_menu._header.text.contains("Intento") and game.pause_menu._header.text.contains("Semilla %d" % game.seed_value),
			"El intento y la semilla siguen en la pausa")
	game._close_pause()
	game.queue_free()
	paused = false
	await _frames(2)


# --- 4. Teclas dibujadas --------------------------------------------------------------------------

func _test_keycaps() -> void:
	print("\n4. Teclas dibujadas como teclas")
	var all_ok := true
	for key in KeyCaps.NAMES:
		var tex := KeyCaps.texture(key)
		all_ok = all_ok and tex != null and tex.get_height() == 14
	_check(all_ok, "Existen las %d teclas (E, R, P, WASD, flechas, Esc, Enter, Espacio)" % KeyCaps.NAMES.size())
	var bb := KeyCaps.bbcode("{enter} continuar")
	_check(bb.contains("[img=center]res://assets/ui/keys/enter.png[/img]") and not bb.contains("{"), "«{enter} continuar» se convierte en el dibujo de la tecla")
	var overlay: StoryOverlay = load("res://scenes/ui/story_overlay.tscn").instantiate()
	root.add_child(overlay)
	overlay.play([{"style": "negro", "body": "a"}, {"style": "negro", "body": "b"}])
	_check(overlay.hint_text == "{enter} continuar   {esc} saltar", "Las escenas de historia muestran las teclas Enter y Esc dibujadas")
	_check(overlay._style_box.border_color == Color(1, 1, 1) and overlay._style_box.corner_radius_top_left == 0,
			"La narración va en caja negra con borde blanco")
	overlay.skip()
	overlay.queue_free()
	paused = false
	var end_screen: EndScreen = load("res://scenes/ui/end_screen.tscn").instantiate()
	root.add_child(end_screen)
	_check(end_screen.restart_button.icon == KeyCaps.texture("r") and end_screen.title_button.icon == KeyCaps.texture("esc")
			and not end_screen.restart_button.text.contains("(R)") and not end_screen.title_button.text.contains("(Esc)"),
			"Pantalla final: botones con las teclas R y Esc dibujadas")
	end_screen.queue_free()
	var sources := ""
	for path in ["res://scripts/ui/title_screen.gd", "res://scripts/ui/story_overlay.gd", "res://scripts/ui/pause_menu.gd",
			"res://scripts/player/player.gd", "res://scripts/secrets/cancel_window.gd", "res://scripts/ui/end_screen.gd"]:
		sources += FileAccess.get_file_as_string(path)
	var leftovers := 0
	for old in ["\"Enter: ", "Enter: aceptar", "Esc: volver", "(Esc)\"", "(R)\"", "\"[E] "]:
		leftovers += sources.count(old)
	_check(leftovers == 0, "No queda ningún «Enter:», «Esc:», «(R)» ni «[E]» escrito como texto en pantalla")


# --- 5. Caja de diálogo -----------------------------------------------------------------------------

func _test_dialog_box() -> void:
	print("\n5. Cajas de diálogo (estilo Omori)")
	var dialog := DialogBox.new()
	root.add_child(dialog)
	await _frames(1)
	var done := [0]
	dialog.finished.connect(func() -> void: done[0] += 1)
	dialog.say("Porti_lla", ["Hola.", "Segunda caja."])
	_check(dialog.is_open() and paused and dialog._name_label.text == "Porti_lla" and dialog._name_tag.visible,
			"Caja abajo con la etiqueta del nombre; el juego se pausa")
	_check(dialog._box.get_theme_stylebox("panel").border_color == Color(1, 1, 1), "Caja negra con borde blanco")
	_check(dialog.typing, "El texto aparece letra a letra")
	dialog.advance()
	_check(not dialog.typing and dialog.line_index == 0, "La primera tecla completa la frase")
	dialog.advance()
	_check(dialog.line_index == 1 and dialog.current_text() == "Segunda caja.", "La siguiente pasa a la caja 2")
	dialog.advance()
	dialog.advance()
	_check(not dialog.is_open() and not paused and done[0] == 1, "Al terminar se cierra y el juego sigue")
	var picked := [-1]
	dialog.chosen.connect(func(i: int) -> void: picked[0] = i)
	dialog.ask("Ventanilla", "¿Firmas?", ["Sí", "No"], ["Detalle sí", ""])
	_check(dialog._options_label.visible and dialog.options.size() == 2, "Las preguntas muestran opciones")
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	dialog._input(down)
	_check(dialog.option_index == 1, "Con abajo se cambia de opción")
	dialog.skip()
	_check(picked[0] == 1 and not paused, "Esc elige la última opción («no»)")
	dialog.queue_free()
	await _frames(1)


# --- 6. Porti_lla (El de Rojo) --------------------------------------------------------------------

func _test_rojo() -> void:
	print("\n6. El de Rojo se llama Porti_lla")
	_check(ElDeRojo.FULL_NAME == "Felipe Portilla" and ElDeRojo.DISPLAY_NAME == "Porti_lla", "Felipe Portilla, usuario Porti_lla")
	_check(StoryCatalog.get_doc("secreto_rojo")["text"].contains("Porti_lla"), "La lista de matriculados secreta lo nombra")
	var game := _new_game(21, false)
	await _frames(4)
	game.rojo_chance = 1.0
	game.player.health.set_max_health(999)
	game._roll_rojo(0)
	game._spawn_rojo()
	await _frames(2)
	var rojo := game.rojo
	_check(rojo.bubble.text == "Porti_lla", "Encima lleva su usuario")
	game.player.global_position = rojo.global_position
	await _frames(4)
	var dialog := game.dialog
	_check(dialog.is_open() and dialog.speaker == "Porti_lla" and dialog.lines[0] == ElDeRojo.INTRO_LINE,
			"Habla en la caja de diálogo y la primera vez se presenta")
	dialog.skip()
	await _frames(2)
	_check(not paused, "Al cerrar la caja el juego sigue")
	game.queue_free()
	await _frames(2)


# --- 7. Frase del jefe en la caja de diálogo ------------------------------------------------------

func _test_boss_line() -> void:
	print("\n7. Los jefes hablan en la caja de diálogo")
	var game := _new_game(5)
	await _close_story(game)
	game.player.health.set_max_health(999)
	game._load_room(game.layout.boss_cell, Vector2i.ZERO)
	await _frames(3)
	game.hud.hide_boss_bar()
	game._on_room_cleared()
	await _frames(2)
	var dialog := game.dialog
	_check(dialog.is_open() and dialog.speaker == game.subject.boss_name and dialog.lines[0] == game.subject.defeat_line,
			"Al vencer a %s, su frase sale en la caja con su nombre" % game.subject.boss_name)
	dialog.skip()
	game.queue_free()
	paused = false
	await _frames(2)
