extends SceneTree
## Prueba automática de la Fase 7 (parte B): secretos, final de Cancelación y
## los ajustes de jugabilidad pedidos tras la 7A.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase7b.gd

const PLAYER_SPEED := 130.0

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
	print("\n=== Prueba Fase 7B: secretos, Cancelación y ajustes de jugabilidad ===")
	Pickup.require_interact = true
	_test_credits()
	await _test_interact()
	await _test_bag_limit()
	await _test_rewards_and_damage()
	await _test_enemies()
	await _test_nodo()
	await _test_secret_rooms()
	await _test_cancellation()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


func _item(id: String) -> ItemData:
	return load("res://resources/items/%s.tres" % id)


func _open_room() -> String:
	return "####################\n" + "#..................#\n".repeat(8) + "####################"


func _make_room(layout_text: String, data_type: RoomData.Type = RoomData.Type.COMBAT) -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	var room: Room = load("res://scenes/rooms/room.tscn").instantiate()
	world.add_child(room)
	var data := RoomData.new()
	data.type = data_type
	var template := RoomTemplate.new()
	template.layout = layout_text
	room.build(data, template)
	room.start(null, true)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.projectile_container = world
	world.add_child(player)
	return {"world": world, "room": room, "player": player}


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


func _kill_all(game: Game) -> void:
	for pass_i in 5:
		for e: Enemy in game.room.enemies.get_children():
			e.is_active = true
			e.is_tangible = true
			e.take_hit(999, Vector2.RIGHT)
		await _frames(3)
		if game.room.get_alive_count() == 0:
			return


func _count_shots(container: Node) -> int:
	var n := 0
	for c in container.get_children():
		if c is Projectile and not c.is_queued_for_deletion():
			n += 1
	return n


# --- 1. Créditos -------------------------------------------------------------------------------

func _test_credits() -> void:
	print("1. Créditos")
	var text := "\n".join(StoryScenes.CREDITS_LINES)
	var all := true
	for name in ["Fabián García", "Paula Mendoza", "Deivid Peñaloza", "Daniel Castellanos"]:
		all = all and text.contains(name)
	_check(all, "Los créditos nombran a Fabián García, Paula Mendoza, Deivid Peñaloza y Daniel Castellanos")
	var n := StoryCatalog.total()
	var visible_ok := true
	for i in n:
		var first := TitleScreen.archive_first_row(i, n)
		visible_ok = visible_ok and first >= 0 and first + TitleScreen.ARCHIVE_ROWS <= n and i >= first and i < first + TitleScreen.ARCHIVE_ROWS
	_check(visible_ok, "ARCHIVO: con %d documentos la lista se desplaza y el elegido siempre se ve" % n)


# --- 2. Recoger con E ----------------------------------------------------------------------------

func _test_interact() -> void:
	print("\n2. Recoger objetos con E")
	var keys: Array = []
	for e in InputMap.action_get_events("interact"):
		if e is InputEventKey:
			keys.append(e.physical_keycode)
	_check(KEY_E in keys, "Existe la acción «interact» con la tecla E")
	var a := _make_room(_open_room())
	var room: Room = a.room
	var player: Player = a.player
	player.set_physics_process(false)
	player.global_position = Vector2(200, 160)
	var item := _item("lapicero_prestado")
	var pickup := room.spawn_offer(Pickup.Kind.ITEM, 1, item, 0, Vector2(200, 160))
	await _frames(4)
	_check(is_instance_valid(pickup) and player.items.is_empty(), "Pisar un objeto ya no lo recoge")
	_check(pickup._hint.visible and pickup.hint_text.begins_with("{e} Recoger"), "Encima aparece «[E] Recoger» (Fase 8A: con la tecla dibujada)")
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	player.set_physics_process(true)
	player._unhandled_input(e)
	await _frames(3)
	_check(player.has_item(&"lapicero_prestado") and not is_instance_valid(pickup), "Con E se recoge")
	# Créditos y café siguen siendo automáticos.
	room.spawn_reward(Pickup.Kind.CREDITS, 2, null, Vector2(260, 160))
	player.global_position = Vector2(260, 160)
	await _frames(4)
	_check(player.credits == 2, "Los créditos se siguen recogiendo al tocarlos")
	# Comprar con E.
	player.credits = 0
	var shop_item := room.spawn_offer(Pickup.Kind.ITEM, 1, _item("calculadora_cientifica"), 5, Vector2(340, 160))
	player.global_position = Vector2(340, 160)
	await _frames(4)
	var refused := [false]
	shop_item.purchase_refused.connect(func(_p: int) -> void: refused[0] = true)
	player.interact()
	await _frames(2)
	_check(refused[0] and is_instance_valid(shop_item) and shop_item.hint_text.begins_with("{e} Comprar"), "Sin créditos no se compra (y avisa)")
	player.credits = 7
	player.interact()
	await _frames(2)
	_check(player.has_item(&"calculadora_cientifica") and player.credits == 2, "Con créditos, E compra (7 − 5 = 2)")
	a.world.queue_free()
	await _frames(2)


# --- 3. Límite del morral ------------------------------------------------------------------------

func _test_bag_limit() -> void:
	print("\n3. Morral con límite")
	var game := _new_game(5, false)
	await _frames(4)
	var player := game.player
	_check(player.max_items == 4, "El morral tiene 4 espacios (Fase 8A; antes 6)")
	var base_homing := player.stats.get_value(&"homing_shots")
	var fill := ["nucleo_neuronal", "lapicero_prestado", "cafe_recalentado", "ancho_de_banda"]
	for id in fill:
		player.add_item(_item(id))
	_check(player.items.size() == 4 and player.stats.get_value(&"homing_shots") == base_homing + 2,
			"4 objetos: Núcleo neuronal + Ancho de banda activan la sinergia Red neuronal")
	var damage_before := player.stats.get_value(&"damage")
	player.global_position = Vector2(200, 160)
	var p := game.room.spawn_offer(Pickup.Kind.ITEM, 1, _item("portatil_alto_rendimiento"), 0, Vector2(200, 160))
	await _frames(4)
	_check(p.hint_text.begins_with("{e} Cambiar (morral 4/4)") and p.hint_text.contains(p.item.description),
			"Con el morral lleno avisa que hay que cambiar, y muestra la descripción del objeto")
	player.interact()
	await _frames(3)
	var dialog := game.dialog
	_check(dialog.is_open() and dialog.options.size() == 5 and dialog.options[0] == "Núcleo neuronal" and dialog.options[4].begins_with("Nada")
			and dialog.option_details[1].contains(_item("lapicero_prestado").description) and paused,
			"Se abre la caja «¿Qué dejas?» con tus 4 objetos (con descripción) y «Nada»; el juego se pausa")
	dialog.skip()
	await _frames(3)
	_check(not dialog.is_open() and not paused and is_instance_valid(p) and player.items.size() == 4 and player.has_item(&"nucleo_neuronal"),
			"Elegir «Nada» (o Esc) no cambia nada")
	player.interact()
	await _frames(3)
	dialog.option_index = 0
	dialog.choose(0)
	await _frames(4)
	_check(player.items.size() == 4 and player.has_item(&"portatil_alto_rendimiento") and not player.has_item(&"nucleo_neuronal"),
			"Eligiendo el Núcleo neuronal, se cambia ese (y no otro)")
	_check(player.stats.get_value(&"homing_shots") == base_homing and player.active_synergies.is_empty(),
			"Al soltar el Núcleo neuronal se pierden su efecto y la sinergia")
	_check(is_equal_approx(player.stats.get_value(&"damage"), damage_before), "Los demás objetos siguen funcionando")
	var dropped: Pickup = null
	for o in game.room.get_offers():
		if o.item and o.item.id == &"nucleo_neuronal":
			dropped = o
	_check(dropped != null and dropped.price == 0, "El objeto soltado queda en el suelo, gratis, para recuperarlo")
	game._load_room(game.layout.start_cell, Vector2i.ZERO)
	await _frames(4)
	var still := false
	for o in game.room.get_offers():
		still = still or (o.item and o.item.id == &"nucleo_neuronal")
	_check(still, "Si sales y vuelves, sigue ahí")
	var hp := player.health.max_health
	player.health.current_health = 1
	var lunch := game.room.spawn_offer(Pickup.Kind.ITEM, 1, _item("almuerzo_casero"), 0, Vector2(420, 160))
	player.global_position = Vector2(420, 160)
	await _frames(4)
	player.interact()
	await _frames(3)
	_check(player.items.size() == 4 and player.health.max_health == hp + 1 and player.health.current_health == hp + 1,
			"Almuerzo casero: de un solo uso, cura todo y +1 máx., sin ocupar espacio")
	game.queue_free()
	await _frames(2)


# --- 4. Recompensas de vida y daño en bloques avanzados -----------------------------------------

func _test_rewards_and_damage() -> void:
	print("\n4. Recompensas de vida y más daño en los bloques avanzados")
	var game := _new_game(5, false)
	await _frames(4)
	var counts := {0: 0, 1: 0}
	for block in [0, 1]:
		game.block_index = block
		for x in range(-10, 10):
			for y in range(-10, 10):
				if game.roll_reward(Vector2i(x, y))["kind"] == Pickup.Kind.STABILITY_UP:
					counts[block] += 1
	_check(counts[0] == 0 and counts[1] > 15 and counts[1] < 60,
			"Bono de estabilidad: nunca en el bloque 1; desde el 2, en %d de 400 salas (~8 %%)" % counts[1])
	var player := game.player
	var max_before := player.health.max_health
	game.room.spawn_reward(Pickup.Kind.STABILITY_UP, 1, null, Vector2(200, 160))
	player.global_position = Vector2(200, 160)
	await _frames(4)
	_check(player.health.max_health == max_before + 1, "El bono sube la estabilidad máxima en 1 (al tocarlo)")
	var pool_ids: Array = []
	for item in game.item_pool:
		pool_ids.append(item.id)
	_check(&"seguro_estudiantil" in pool_ids and &"almuerzo_casero" in pool_ids, "Objetos nuevos de vida en Biblioteca y Cafetería")
	var seguro := _item("seguro_estudiantil")
	_check(seguro.add_stats.get("max_stability") == 2.0, "Seguro estudiantil: +2 de estabilidad máxima")
	var bonus: Array = []
	for i in 5:
		game._start_block(i)
		bonus.append(player.damage_taken_bonus)
		if i == 3:
			_check(game.hud.message_label.text.contains("+1 de estabilidad"), "Al entrar al bloque 4 se avisa del daño extra")
	_check(bonus == [0, 0, 0, 1, 1], "Daño extra: +0 en los bloques 1 a 3 y +1 en los bloques 4 y 5 %s" % str(bonus))
	game._start_final_block()
	_check(player.damage_taken_bonus == 1, "También +1 en la Evaluación definitiva")
	player.health.set_max_health(10)
	player.health.current_health = 10
	player.health._invulnerable_left = 0.0
	player.take_hit(1)
	_check(player.health.current_health == 8, "Un golpe de 1 quita 2")
	game.queue_free()
	await _frames(2)


# --- 5. Enemigos más peligrosos ----------------------------------------------------------------

func _test_enemies() -> void:
	print("\n5. Compañero fantasma y Dato corrupto")
	var a := _make_room(_open_room())
	var room: Room = a.room
	var player: Player = a.player
	player.set_physics_process(false)
	player.health.set_max_health(999)
	player.global_position = Vector2(320, 160)
	var ghost: EnemyGhost = load("res://scenes/enemies/companero_fantasma.tscn").instantiate()
	ghost.position = Vector2(100, 80)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	ghost.setup(player, room, rng)
	room._register_enemy(ghost, false)
	var near := 0
	var far_ok := true
	var bursts := 0
	var last_teleports := 0
	var max_shots := 0
	for f in int(20.0 * 60):
		await physics_frame
		if ghost.teleport_count != last_teleports:
			last_teleports = ghost.teleport_count
			var d := ghost.global_position.distance_to(player.global_position)
			far_ok = far_ok and d >= 79.0
			if d <= 150.0:
				near += 1
		max_shots = maxi(max_shots, _count_shots(room.effects))
		if ghost.phase == EnemyGhost.Phase.CHASE and ghost._phase_left > ghost.chase_time - 0.02:
			bursts += 1
	_check(last_teleports >= 3 and far_ok, "El fantasma reaparece a 80 px o más de ti (nunca encima): %d reapariciones" % last_teleports)
	_check(near >= last_teleports - 1, "…y casi siempre cerca (a 150 px o menos): %d de %d" % [near, last_teleports])
	_check(max_shots >= 6, "Al reaparecer suelta un anillo de 6 proyectiles (máx. en pantalla: %d)" % max_shots)
	_check(TAU * 80.0 / 6.0 - 2.0 * (4.0 + 9.0) > 50.0, "Entre proyectiles del anillo quedan más de 50 px libres a 80 px")
	ghost.queue_free()
	await _frames(3)
	for c in room.effects.get_children():
		c.queue_free()
	await _frames(2)
	var data: EnemyCorruptData = load("res://scenes/enemies/dato_corrupto.tscn").instantiate()
	data.position = Vector2(500, 100)
	var drng := RandomNumberGenerator.new()
	drng.seed = 4
	data.setup(player, room, drng)
	room._register_enemy(data, false)
	_check(data.move_speed >= 90.0, "El Dato corrupto es más rápido (%d px/s)" % int(data.move_speed))
	var dirs := {}
	for f in int(4.5 * 60):
		await physics_frame
		for c in room.effects.get_children():
			if c is Projectile and not c.is_queued_for_deletion():
				dirs[Vector2i(signi(roundi(c.direction.x * 10)), signi(roundi(c.direction.y * 10)))] = true
	_check(dirs.size() == 4 and not dirs.has(Vector2i(0, 1)) and not dirs.has(Vector2i(1, 0)),
			"Al terminar de corromperse dispara 4 fragmentos en diagonal %s" % str(dirs.keys()))
	a.world.queue_free()
	await _frames(2)


# --- 6. El Nodo Maestro ---------------------------------------------------------------------------

func _test_nodo() -> void:
	print("\n6. El Nodo Maestro, más duro")
	var redes: SubjectData = load("res://resources/subjects/redes.tres")
	var a := _make_room(redes.boss_template.layout, RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.set_physics_process(false)
	player.health.set_max_health(9999)
	player.global_position = Vector2(320, 250)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	room.start(player, false, [], rng, redes.boss_scene)
	var boss: NodoMaestro = room.get_boss()
	_check(boss.attack_intervals[0] < 2.0 and boss.attack_intervals[2] <= 1.3, "Ataca más seguido (%s s)" % str(boss.attack_intervals))
	await _seconds(3.0)
	var start_count := boss.attack_log.size()
	await _seconds(20.0)
	var attacks := boss.attack_log.size() - start_count
	_check(attacks >= 9, "En 20 s de fase 1 lanza %d ataques (antes, como mucho 8)" % attacks)
	# Los nodos disparan, con aviso.
	boss._attack_left = 999.0
	boss._summon_nodes(1)
	await _frames(3)
	var node: EnemyNetNode = boss.get_nodes()[0]
	var warned := false
	var shots_before := node.shots_fired
	for f in int(4.0 * 60):
		await physics_frame
		if node.shots_fired == shots_before and node.lights.modulate.r > 1.5:
			warned = true
		if node.shots_fired > shots_before:
			break
	_check(node.shots_fired > shots_before and warned, "Los nodos disparan hacia ti, y antes se encienden en rojo (aviso)")
	# Latido del núcleo en fase 2.
	for c in room.effects.get_children():
		c.queue_free()
	await _frames(2)
	boss.phase = 2
	boss._pulse()
	await _frames(3)
	_check(_count_shots(room.effects) >= boss.pulse_count, "Fase 2: el núcleo late y suelta un anillo de %d proyectiles" % boss.pulse_count)
	_check(TAU * 120.0 / boss.pulse_count - 2.0 * (4.0 + 9.0) > 45.0 and boss.pulse_speed < PLAYER_SPEED,
			"El anillo deja huecos amplios y es más lento que tú")
	_check(boss.packet_speed < PLAYER_SPEED, "Los paquetes siguen siendo más lentos que tú (%d < %d)" % [int(boss.packet_speed), int(PLAYER_SPEED)])
	a.world.queue_free()
	await _frames(2)


# --- 7. Paredes agrietadas y salas secretas -------------------------------------------------------

func _test_secret_rooms() -> void:
	print("\n7. Paredes agrietadas y salas secretas")
	var probe := _new_game(11)
	await _close_story(probe)
	var all_blocks := true
	var valid := true
	for seed_value in range(1, 21):
		probe.seed_value = seed_value
		probe._build_semester()
		for i in 5:
			probe._start_block(i)
			var data := probe.layout.get_room(probe.secret_cell)
			all_blocks = all_blocks and probe.has_secret
			valid = valid and data.type == RoomData.Type.COMBAT and not data.has_connection(probe.secret_dir)
	_check(all_blocks, "Cada bloque (20 semestres × 5 bloques) esconde una sala secreta")
	_check(valid, "La pared agrietada está en una sala de combate, en un lado sin puerta")
	probe.queue_free()
	await _frames(2)
	var off := _new_game(11, false)
	await _frames(4)
	_check(not off.has_secret, "Con la historia desactivada (pruebas antiguas, F6) no hay secretos")
	off.queue_free()
	await _frames(2)

	var game := _new_game(11)
	await _close_story(game)
	var player := game.player
	player.health.set_max_health(999)
	game._load_room(game.secret_cell, Vector2i.ZERO)
	await _frames(3)
	await _kill_all(game)
	await _frames(3)
	var wall := game.room.secret_wall
	_check(wall != null and game.room.get_door(game.secret_dir) == null, "La sala tiene una pared agrietada y ese lado no tiene puerta")
	# Disparos reales del jugador contra la pared.
	var wall_pos := wall.global_position
	player.global_position = wall_pos - Vector2(game.secret_dir) * 90.0
	var shots := 0
	for f in int(5.0 * 60):
		await physics_frame
		if f % 24 == 0 and is_instance_valid(wall):
			player.global_position = wall_pos - Vector2(game.secret_dir) * 90.0
			player.shoot(Vector2(game.secret_dir))
			shots += 1
		if not is_instance_valid(wall):
			break
	await _frames(4)
	var door := game.room.get_door(game.secret_dir)
	_check(not is_instance_valid(wall) and door != null and door.is_open and game.secret_opened,
			"Tras %d disparos la pared se derrumba y se abre un pasadizo" % shots)
	_check(game.hud.message_label.text.contains("pasadizo secreto"), "Aviso: «%s»" % game.hud.message_label.text)
	player.global_position = door.to_global(Vector2(0, -6))
	await _frames(45)
	_check(game.in_secret and game.room.data.type == RoomData.Type.SECRET, "Por el pasadizo se llega a la sala secreta")
	var notes: Array = []
	var offer: Pickup = null
	for c in game.room.effects.get_children():
		if c is StoryNote:
			notes.append(c)
		if c is Pickup:
			offer = c
	_check(notes.size() == 1 and StoryCatalog.get_doc((notes[0] as StoryNote).doc_id)["group"] == "secreto",
			"Dentro hay un documento secreto")
	_check(offer != null and offer.price == 0 and offer.needs_interact(), "…y un objeto gratis (se recoge con E)")
	var window_found := false
	for c in game.room.effects.get_children():
		window_found = window_found or c is CancelWindow
	_check(not window_found, "Sin haber leído el informe del bucle, no hay ventanilla de cancelaciones")
	var secret_id := (notes[0] as StoryNote).doc_id
	player.global_position = (notes[0] as StoryNote).global_position
	await _frames(4)
	await _close_story(game)
	_check(game.profile.has_document(secret_id), "El documento secreto se guarda en el ARCHIVO")
	var back := game.room.get_door(-game.secret_dir)
	player.global_position = back.to_global(Vector2(0, -6))
	await _frames(45)
	_check(not game.in_secret and game.current_cell == game.secret_cell and game.room.get_door(game.secret_dir) != null,
			"Se vuelve a la sala de origen y el pasadizo sigue abierto")
	game.queue_free()
	await _frames(2)


# --- 8. Final de Cancelación ---------------------------------------------------------------------

func _test_cancellation() -> void:
	print("\n8. Final alternativo: Cancelación")
	var game := _new_game(11)
	await _close_story(game)
	game.profile.mark_document(StoryCatalog.LOOP_DOCUMENT)
	var player := game.player
	player.health.set_max_health(999)
	game.subject_results[game.semester_order[0].display_name] = "APROBADA"
	game._load_room(game.secret_cell, Vector2i.ZERO)
	await _frames(3)
	await _kill_all(game)
	game.room.secret_wall.take_hit(1)
	game.room.secret_wall.take_hit(1)
	game.room.secret_wall.take_hit(1)
	await _frames(4)
	player.global_position = game.room.get_door(game.secret_dir).to_global(Vector2(0, -6))
	await _frames(45)
	await _close_story(game)
	var window: CancelWindow = null
	for c in game.room.effects.get_children():
		if c is CancelWindow:
			window = c
	_check(window != null, "Con el informe del bucle leído, en la sala secreta hay una ventanilla de cancelaciones")
	player.global_position = window.global_position + Vector2(0, 8)
	await _frames(4)
	player.interact()
	await _frames(3)
	var dialog := game.dialog
	_check(window.asked and game.state == Game.State.PLAYING and dialog.is_open() and dialog.options[0].contains("Firmar"),
			"E abre la pregunta de la ventanilla; no cancela por accidente")
	dialog.choose(1)
	await _frames(3)
	_check(game.state == Game.State.PLAYING and not dialog.is_open(), "«Mejor no» no cancela")
	player.interact()
	await _frames(3)
	dialog.choose(0)
	await _frames(4)
	var overlay := game.story_overlay
	# Correcciones 8D: primero la hoja «SEMESTRE CANCELADO», luego las escenas.
	_check(game.state == Game.State.CANCELLED and game.end_screen.visible and game.end_screen.ending_pending
			and game.end_screen.title_label.text == "SEMESTRE CANCELADO",
			"«Firmar la cancelación»: sale la hoja «SEMESTRE CANCELADO» con [ VER EL FINAL ]")
	game.end_screen._request_continue()
	await _frames(3)
	_check(overlay.is_open() and overlay.pages.size() == 4, "Luego empiezan las escenas de la Cancelación")
	_check(str(overlay.pages[3].get("title", "")) == "Final: Cancelación" and str(overlay.pages[2]["body"]).contains("próximo semestre empieza mañana"),
			"Escapas, pero el bucle sigue (el próximo semestre empieza mañana)")
	for i in 4:
		overlay._page_time = 99.0
		overlay.advance()
	await _frames(3)
	_check(game.end_screen.visible and game.end_screen.title_label.text == "SEMESTRE CANCELADO" and game.end_screen.restart_button.visible,
			"Pantalla final: «SEMESTRE CANCELADO» con los botones")
	var body := game.end_screen.body_label.text
	_check(body.contains(game.semester_order[0].display_name + "    —    APROBADA") and body.contains("CANCELADA"),
			"Las materias aprobadas siguen APROBADAS y las demás quedan CANCELADAS")
	var d := game.profile.data
	_check(game.profile.has_ending("cancelacion") and int(d["cancellations"]) == 1 and int(d["defeats"]) == 0
			and d["history"][0]["result"] == "cancelado", "No cuenta como derrota: el perfil guarda el final y «cancelado»")
	game.queue_free()
	paused = false
	await _frames(2)
