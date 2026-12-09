extends SceneTree
## Prueba automática de la Fase 5: sistemas roguelite.
## Criterio del GDD: los objetos modifican la partida; al perder se reinicia el
## intento sin borrar los desbloqueos persistentes. Incluye además los pedidos
## tras la Fase 4: jefe justo en fase 2, pantalla de inicio, presentación VS y
## personalización del protagonista.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase5.gd

const TEST_PROFILE := "user://perfil_prueba_fase5.json"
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
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.projectile_container = world
	player.set_physics_process(false)
	world.add_child(player)
	return {"world": world, "room": room, "player": player}


func _item(id: String) -> ItemData:
	return load("res://resources/items/%s.tres" % id)


func _delete_profile() -> void:
	for path in [TEST_PROFILE, TEST_PROFILE + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _run() -> void:
	Pickup.require_interact = false  # Fase 7B: aquí los objetos se recogen al tocarlos, como antes
	print("\n=== Prueba Fase 5: sistemas roguelite ===")
	_delete_profile()
	await _test_boss_fairness()
	await _test_items()
	await _test_synergies()
	_test_generator()
	await _test_special_rooms()
	await _test_profile_and_restart()
	await _test_pause()
	await _test_customization_title_and_vs()
	_delete_profile()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


# --- 1. Jefe: fase 2 difícil pero siempre esquivable ------------------------------

func _test_boss_fairness() -> void:
	print("\n1. Fase 2 del Retoño de Zeus: la tormenta no se solapa con la estrella ni los rayos")
	var subject: SubjectData = load("res://resources/subjects/matematicas.tres")
	var a := _make_room(subject.boss_template.layout, RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.global_position = Vector2(320, 250)
	player.health.set_max_health(9999)
	# Semilla fija para el jefe: la pelea es igual en cada ejecución (antes era al azar
	# y algunas comprobaciones de «usa todos sus ataques» fallaban de vez en cuando).
	var boss_rng := RandomNumberGenerator.new()
	boss_rng.seed = 1234
	room.start(player, false, [], boss_rng, subject.boss_scene)
	var boss: RetonoDeZeus = room.get_boss()
	await _seconds(2.7)
	boss.take_hit(46, Vector2.ZERO)
	await _seconds(1.6)
	_check(boss.phase == 2, "El jefe está en fase 2 (Tormenta eléctrica)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var overlaps := 0
	var patterns := 0
	var unfair := 0
	var strikes_seen := {}
	var lines_seen := {}
	var move_left := 0.0
	for frame in int(60.0 * 60):  # un minuto entero de fase 2
		await physics_frame
		move_left -= 1.0 / 60.0
		if move_left <= 0.0:  # el "jugador" cambia de sitio: incluye esquinas y bordes
			move_left = 0.7
			player.global_position = room.get_random_floor_position(rng, Vector2.ZERO, 0.0)
			player.global_position += Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12))
		var lines: Array[LightningLine] = []
		var strikes := 0
		var new_lines: Array[LightningLine] = []
		for c in room.effects.get_children():
			if c is LightningLine:
				lines.append(c)
				if not lines_seen.has(c.get_instance_id()):
					lines_seen[c.get_instance_id()] = true
					new_lines.append(c)
			elif c is LightningStrike:
				strikes += 1
				strikes_seen[c.get_instance_id()] = true
		if not lines.is_empty() and strikes > 0:
			overlaps += 1
		if not new_lines.is_empty():
			patterns += 1
			if not _has_safe_spot(room, player.global_position, lines, new_lines[0].warn_time):
				unfair += 1
	_check(overlaps == 0, "Nunca hay rayos de tormenta mientras hay rayos en línea (%d fotogramas con solape)" % overlaps)
	_check(patterns >= 8, "Siguen saliendo patrones de rayos en fase 2 (%d patrones)" % patterns)
	_check(unfair == 0, "Cada patrón deja una zona segura alcanzable a tiempo (%d patrones sin salida)" % unfair)
	_check(strikes_seen.size() >= 15, "La tormenta sigue cayendo entre patrones: sigue siendo difícil (%d rayos)" % strikes_seen.size())
	a.world.queue_free()
	await _frames(2)


## ¿Hay algún punto de suelo al que el jugador llegue en línea recta antes de
## que caigan los rayos (con un 20 % de margen) y que no toque ningún rayo?
func _has_safe_spot(room: Room, from: Vector2, lines: Array[LightningLine], warn: float) -> bool:
	var reach := PLAYER_SPEED * warn * 0.8
	var solid_roots: Array[RootSpike] = []
	for c in room.effects.get_children():
		if c is RootSpike and c.is_solid:
			solid_roots.append(c)
	var step := 8.0
	var radius := ceilf(reach / step)
	for ix in range(-radius, radius + 1):
		for iy in range(-radius, radius + 1):
			var p := from + Vector2(ix, iy) * step
			if from.distance_to(p) > reach or not room.has_clear_line(from, p, 9.0):
				continue
			var blocked := false
			for root_spike in solid_roots:
				var closest := Geometry2D.get_closest_point_to_segment(root_spike.global_position, from, p)
				if closest.distance_to(root_spike.global_position) < root_spike.radius + 9.0:
					blocked = true
					break
			if blocked:
				continue
			var safe := true
			for line in lines:
				var hit := Geometry2D.get_closest_point_to_segment(p, line.from, line.to)
				if p.distance_to(hit) <= line.width / 2.0 + 8.0 + 1.0:
					safe = false
					break
			if safe:
				return true
	return false


# --- 2. Objetos ------------------------------------------------------------------

func _test_items() -> void:
	print("\n2. Los 14 objetos del GDD modifican la partida")
	var ids := ["cafe_recalentado", "lapicero_prestado", "calculadora_cientifica", "fotocopia_del_parcial",
			"portatil_alto_rendimiento", "apuntes_del_companero", "beca_universitaria", "memoria_usb_infectada",
			"plazo_extendido", "excusa_medica", "trabajo_en_grupo", "codigo_stack_overflow", "trasnocho", "curva_de_notas"]
	var unique := {}
	var described := true
	for id in ids:
		var item := _item(id)
		unique[item.id] = true
		described = described and item.display_name != "" and item.description != "" and item.in_pool
	_check(unique.size() == 14 and described, "Existen los 14 objetos, con nombre, descripción e id únicos")
	var unlocked_at_start := 0
	for id in ids:
		if _item(id).unlock_credits == 0:
			unlocked_at_start += 1
	_check(unlocked_at_start >= 4 and unlocked_at_start < 14, "%d objetos disponibles desde el inicio; el resto se desbloquea" % unlocked_at_start)

	var a := _make_room(_open_room())
	var p: Player = a.player
	var s := p.stats
	s.crit_chance = 0.0
	p.add_item(_item("cafe_recalentado"))
	_check(is_equal_approx(s.get_value(&"fire_rate"), 3.75) and is_equal_approx(s.get_value(&"move_speed"), 140.0),
			"Café recalentado: cadencia 3 → 3,75 y velocidad 130 → 140")
	p.add_item(_item("lapicero_prestado"))
	_check(is_equal_approx(s.get_value(&"damage"), 2.0), "Lapicero prestado: daño 1 → 2")
	p.add_item(_item("calculadora_cientifica"))
	_check(is_equal_approx(s.get_value(&"crit_chance"), 0.15), "Calculadora científica: +15 % de crítico")
	p.add_item(_item("portatil_alto_rendimiento"))
	_check(is_equal_approx(s.get_value(&"fire_rate"), 4.75), "Portátil de alto rendimiento: +1 de cadencia")
	p.add_item(_item("apuntes_del_companero"))
	_check(is_equal_approx(s.get_value(&"shot_range"), 310.0) and is_equal_approx(s.get_value(&"shot_speed"), 300.0),
			"Apuntes del compañero: alcance 230 → 310 y velocidad de disparo 260 → 300")

	var before: int = a.world.get_child_count()
	p.shoot(Vector2.RIGHT)
	var one_shot: int = a.world.get_child_count() - before
	p.add_item(_item("fotocopia_del_parcial"))
	before = a.world.get_child_count()
	p.shoot(Vector2.RIGHT)
	var two_shots: int = a.world.get_child_count() - before
	_check(one_shot == 1 and two_shots == 2, "Fotocopia del parcial: 1 → 2 proyectiles por disparo (%d → %d)" % [one_shot, two_shots])

	var credits_pickup := Pickup.new()
	credits_pickup.kind = Pickup.Kind.CREDITS
	credits_pickup.amount = 2
	p.collect(credits_pickup)
	var without := p.credits
	p.add_item(_item("beca_universitaria"))
	p.collect(credits_pickup)
	_check(without == 2 and p.credits == 5, "Beca universitaria: recoger 2 créditos da 3")
	credits_pickup.free()

	p.add_item(_item("excusa_medica"))
	var hp := p.health.current_health
	var absorbed := p.take_hit(1)
	_check(absorbed and p.health.current_health == hp and p.shield_left == 0, "Excusa médica: el primer golpe se absorbe sin perder estabilidad")
	p.health._invulnerable_left = 0.0
	p.take_hit(1)
	_check(p.health.current_health == hp - 1, "Excusa médica: el segundo golpe sí hace daño")
	p.recharge_shield()
	_check(p.shield_left == 1, "Excusa médica: se recarga en cada sala")

	p.add_item(_item("trasnocho"))
	_check(p.health.max_health == 4 and is_equal_approx(s.get_value(&"damage"), 4.0),
			"Trasnocho: +2 de daño (2 → 4) y estabilidad máxima 6 → 4")

	p.add_item(_item("codigo_stack_overflow"))
	_check(is_equal_approx(s.get_value(&"damage"), 5.0) and s.get_value(&"spread") > 0.0,
			"Código de Stack Overflow: +1 de daño y los disparos se desvían")

	p.add_item(_item("curva_de_notas"))
	p.health.current_health = 3
	var normal: int = roundi(s.get_value(&"damage"))  # daño sin crítico
	p.health.current_health = 2
	var before_curve: int = a.world.get_child_count()
	p.shoot(Vector2.UP)
	await _frames(1)
	var shot: Projectile = a.world.get_child(a.world.get_child_count() - 1)
	_check(a.world.get_child_count() > before_curve and shot.damage >= normal + 2,
			"Curva de notas: con 2 de estabilidad el disparo hace +2 (%d → %d)" % [normal, shot.damage])
	a.world.queue_free()
	await _frames(2)

	# Veneno, ralentización y compañero, con un enemigo real.
	a = _make_room(_open_room())
	p = a.player
	var enemy: Enemy = load("res://scenes/enemies/trabajo_pendiente.tscn").instantiate()
	enemy.position = Vector2(400, 160)
	enemy.setup(p, a.room, RandomNumberGenerator.new())
	a.room._register_enemy(enemy, false)
	p.global_position = Vector2(200, 160)
	await _seconds(1.0)
	_check(is_equal_approx(enemy.get_speed_multiplier(), 1.0), "Sin objetos los enemigos van a velocidad normal")
	p.add_item(_item("plazo_extendido"))
	_check(is_equal_approx(enemy.get_speed_multiplier(), 0.8), "Plazo extendido: los enemigos van al 80 % de velocidad")
	p.add_item(_item("memoria_usb_infectada"))
	_check(is_equal_approx(p.stats.get_value(&"poison_chance"), 0.3), "Memoria USB infectada: 30 % de envenenar")
	var hp_enemy := enemy.health.current_health
	enemy.apply_poison(1, 3.0)
	await _seconds(3.3)
	_check(enemy.health.current_health == hp_enemy - 3 and not enemy.is_poisoned(),
			"El veneno hace 1 de daño por segundo durante 3 s (%d → %d)" % [hp_enemy, enemy.health.current_health])
	p.add_item(_item("trabajo_en_grupo"))
	await _frames(2)
	_check(p.get_companions().size() == 1, "Trabajo en grupo: aparece un compañero")
	enemy.global_position = Vector2(300, 160)
	var hp_c := enemy.health.current_health
	await _seconds(2.5)
	_check(enemy.health.current_health < hp_c, "El compañero dispara al enemigo más cercano y lo daña")
	a.world.queue_free()
	await _frames(2)


# --- 3. Sinergias -------------------------------------------------------------------

func _test_synergies() -> void:
	print("\n3. Sinergias entre objetos")
	var a := _make_room(_open_room())
	var p: Player = a.player
	_check(p.synergy_pool.size() == 7, "Hay 7 sinergias definidas como datos (4 de la Fase 5 + 3 del GDD en la 6C)")
	p.add_item(_item("cafe_recalentado"))
	_check(p.active_synergies.is_empty(), "Un solo objeto no activa sinergias")
	p.add_item(_item("trasnocho"))
	_check(p.active_synergies.size() == 1 and p.active_synergies[0].id == &"noche_de_entrega",
			"Café recalentado + Trasnocho activan «Noche de entrega»")
	_check(is_equal_approx(p.stats.get_value(&"fire_rate"), 4.75), "La sinergia suma su efecto (cadencia 3,75 → 4,75)")
	p.add_item(_item("cafe_recalentado"))
	_check(p.active_synergies.size() == 1, "Una sinergia no se activa dos veces")
	p.add_item(_item("fotocopia_del_parcial"))
	p.add_item(_item("codigo_stack_overflow"))
	_check(int(p.stats.get_value(&"projectile_count")) == 3, "Fotocopia + Stack Overflow («Copiar y pegar»): 3 proyectiles")
	p.add_item(load("res://resources/items/raiz_del_conocimiento.tres"))
	p.add_item(_item("calculadora_cientifica"))
	_check(is_equal_approx(p.stats.get_value(&"crit_multiplier"), 3.0), "Raíz + Calculadora («Cálculo avanzado»): críticos ×3")
	a.world.queue_free()
	await _frames(2)


# --- 4. Generador con salas especiales ---------------------------------------------

func _test_generator() -> void:
	print("\n4. Biblioteca y Cafetería en el mapa")
	var ok := true
	var leaves := true
	var same := true
	for seed_value in range(1, 201):
		var generator := FloorGenerator.new()
		generator.special_rooms = 2
		var layout := generator.generate(seed_value)
		ok = ok and layout.validate(7, 10).is_empty()
		ok = ok and layout.count_type(RoomData.Type.LIBRARY) == 1 and layout.count_type(RoomData.Type.SHOP) == 1
		for cell: Vector2i in layout.rooms:
			var data := layout.get_room(cell)
			if data.is_special():
				leaves = leaves and data.connections.size() == 1
				leaves = leaves and layout.get_room(cell + data.connections[0]).type != RoomData.Type.BOSS
		var again := FloorGenerator.new()
		again.special_rooms = 2
		same = same and again.generate(seed_value).to_ascii() == layout.to_ascii()
	_check(ok, "200 semillas: mapa válido con exactamente 1 Biblioteca y 1 Cafetería")
	_check(leaves, "Las salas especiales son extremos (1 puerta) y nunca cuelgan del jefe")
	_check(same, "Misma semilla, mismas salas especiales")
	var plain := FloorGenerator.new().generate(7)
	_check(plain.count_type(RoomData.Type.LIBRARY) + plain.count_type(RoomData.Type.SHOP) == 0,
			"Con special_rooms = 0 el generador funciona como en la Fase 2")


# --- 5. Biblioteca y Cafetería en una partida -------------------------------------------

func _test_special_rooms() -> void:
	print("\n5. Biblioteca (objeto gratis) y Cafetería (compras) en una partida real")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.fixed_seed = 42
	root.add_child(game)
	await _frames(3)
	var library := _find_cell(game, RoomData.Type.LIBRARY)
	var shop := _find_cell(game, RoomData.Type.SHOP)
	await _go_to(game, library)
	_check(game.room.data.type == RoomData.Type.LIBRARY and game.room.is_cleared, "La Biblioteca no tiene enemigos y sus puertas están abiertas")
	var offers := game.room.get_offers()
	_check(offers.size() == 1 and offers[0].kind == Pickup.Kind.ITEM and offers[0].price == 0, "La Biblioteca ofrece un objeto gratis")
	var offered: ItemData = offers[0].item if offers.size() > 0 else null
	_check(offered != null and offered.unlock_credits == 0, "Con 0 créditos académicos solo salen objetos ya desbloqueados")
	game.player.global_position = Room.CENTER
	await _frames(4)
	_check(game.player.items.size() == 1 and game.player.items[0] == offered, "Tocarlo lo mete en el morral")
	await _go_to(game, shop)
	offers = game.room.get_offers()
	var items_for_sale: Array[Pickup] = []
	var coffee: Pickup = null
	for o in offers:
		if o.kind == Pickup.Kind.ITEM:
			items_for_sale.append(o)
		elif o.kind == Pickup.Kind.COFFEE:
			coffee = o
	_check(items_for_sale.size() == 2 and coffee != null and coffee.price == 3, "La Cafetería vende 2 objetos y un café (3 créditos)")
	var repeated := false
	for o in items_for_sale:
		repeated = repeated or o.item == offered
	_check(not repeated, "No ofrece un objeto que ya tienes")
	game.player.credits = 0
	var target := items_for_sale[0]
	game.player.global_position = game.room.to_global(target.position)
	await _frames(4)
	_check(game.player.items.size() == 1 and is_instance_valid(target) and game.hud.message_label.text.contains("Te faltan créditos"),
			"Sin créditos no se puede comprar y se avisa")
	game.player.global_position = Room.CENTER + Vector2(0, 60)
	await _frames(2)
	game.player.credits = 20
	var price := target.price
	game.player.global_position = game.room.to_global(target.position)
	await _frames(4)
	_check(game.player.items.size() == 2 and game.player.credits == 20 - price, "Con créditos se compra: se paga %d" % price)
	# Al volver, lo comprado ya no está y lo demás sí.
	var path := game.layout.find_path(game.current_cell, game.layout.start_cell)
	await _walk(game, path[1] - path[0])
	await _walk(game, path[0] - path[1])
	_check(game.room.get_offers().size() == offers.size() - 1, "Al volver a la Cafetería, lo comprado no reaparece")
	game.queue_free()
	await _frames(2)


# --- 6. Perfil persistente y reinicio -----------------------------------------------------

func _test_profile_and_restart() -> void:
	print("\n6. Al perder se reinicia el intento sin borrar los desbloqueos persistentes")
	_check(ProfileStore.credits_for_run(7, false) == 2 and ProfileStore.credits_for_run(6, true) == 5,
			"Créditos académicos: 1 cada 3 salas + 3 por materia aprobada")
	var profile := ProfileStore.new(TEST_PROFILE)
	profile.load_profile()
	_check(profile.get_attempts() == 0 and profile.get_academic_credits() == 0, "Un perfil nuevo empieza vacío")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = profile
	game.fixed_seed = 42
	root.add_child(game)
	await _frames(3)
	_check(game.attempt == 1, "Primer intento: N.º 01")
	for cell: Vector2i in game.layout.rooms:  # limpiar todas las salas de combate
		if game.layout.get_room(cell).type == RoomData.Type.COMBAT:
			await _go_to(game, cell)
	var rooms_done := game.cleared_cells.size()
	game.player.add_item(_item("lapicero_prestado"))
	game.player.credits = 9
	game.player.health._invulnerable_left = 0.0
	game.player.take_hit(99)
	await _frames(3)
	_check(game.state == Game.State.DEFEAT, "Al quedarse sin estabilidad se reprueba el semestre")
	_check(game.end_screen.progress_label.visible and game.end_screen.progress_label.text.contains("Créditos académicos"),
			"La pantalla final muestra los créditos académicos ganados")
	var expected := ProfileStore.credits_for_run(rooms_done, false)
	_check(profile.get_academic_credits() == expected and profile.get_attempts() == 1,
			"El perfil guarda el intento y +%d créditos académicos (%d salas)" % [expected, rooms_done])
	var reloaded := ProfileStore.new(TEST_PROFILE)
	reloaded.load_profile()
	_check(reloaded.get_academic_credits() == expected and reloaded.data["history"].size() == 1
			and reloaded.data["history"][0]["result"] == "reprobado", "El guardado en disco se vuelve a leer igual (historial incluido)")
	# Reiniciar
	game.end_screen.restart_requested.emit()
	await _frames(3)
	_check(game.attempt == 2 and game.state == Game.State.PLAYING, "Reiniciar empieza el intento N.º 02")
	_check(game.player.items.is_empty() and game.player.credits == 0 and is_equal_approx(game.player.stats.get_value(&"damage"), 1.0),
			"El morral, los créditos y las mejoras del intento se pierden")
	_check(profile.get_academic_credits() == expected, "Los créditos académicos (persistentes) se conservan")
	game.queue_free()
	await _frames(2)
	# Desbloqueo por créditos y aviso
	profile.data["academic_credits"] = 1
	var pool: Array[ItemData] = [_item("beca_universitaria"), _item("lapicero_prestado")]
	var result := profile.record_run("reprobado", "Matemáticas", 3, false, [], 1, pool)
	_check(result["unlocked"].size() == 1 and result["unlocked"][0].id == &"beca_universitaria",
			"Al llegar a 2 créditos se desbloquea la Beca universitaria y se avisa")
	_check(profile.unlocked_items(pool).size() == 2, "Los objetos desbloqueados ya pueden aparecer")
	# Archivo dañado
	var file := FileAccess.open(TEST_PROFILE, FileAccess.WRITE)
	file.store_string("{esto no es json")
	file.close()
	var broken := ProfileStore.new(TEST_PROFILE)
	broken.load_profile()
	_check(broken.get_attempts() == 0 and broken.load_error != "" and FileAccess.file_exists(TEST_PROFILE + ".bak"),
			"Un guardado dañado no rompe el juego: perfil nuevo y copia .bak")


# --- 7. Pausa ----------------------------------------------------------------------------------

func _test_pause() -> void:
	print("\n7. Menú de pausa con morral y estadísticas")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.fixed_seed = 42
	root.add_child(game)
	await _frames(3)
	game.player.add_item(_item("cafe_recalentado"))
	game.player.add_item(_item("trasnocho"))
	game.open_pause()
	await process_frame
	_check(paused and game.pause_menu.visible, "Esc abre la pausa y detiene el juego")
	var text := ""
	for label in game.pause_menu.find_children("*", "Label", true, false):
		text += (label as Label).text + "\n"
	_check(text.contains("Café recalentado") and text.contains("Trasnocho") and text.contains("Noche de entrega"),
			"La pausa lista el morral y la sinergia activa")
	_check(text.contains("Cadencia") and text.contains("Daño"), "La pausa muestra las estadísticas")
	game.pause_menu.resume_requested.emit()
	await process_frame
	_check(not paused and not game.pause_menu.visible, "Continuar quita la pausa")
	var exited := [false]
	game.exit_to_title.connect(func() -> void: exited[0] = true)
	game.open_pause()
	game.pause_menu.title_requested.emit()
	await process_frame
	_check(exited[0] and not paused and game.profile.data["history"][0]["result"] == "abandonado",
			"Abandonar vuelve al menú y cuenta como intento abandonado")
	game.queue_free()
	await _frames(2)


# --- 8. Personalización, pantalla de inicio y VS -----------------------------------------------

func _test_customization_title_and_vs() -> void:
	print("\n8. Personalización, pantalla de inicio y presentación VS")
	_delete_profile()
	var app: App = load("res://scenes/main/main.tscn").instantiate()
	app.profile_path = TEST_PROFILE
	app.story_enabled = false  # Fase 7: sin escenas de historia en esta prueba
	root.add_child(app)
	await _frames(3)
	var title := app.current as TitleScreen
	_check(title != null and title.view == TitleScreen.View.MAIN, "La aplicación arranca en la pantalla de inicio")
	# Fase 7 añadió ARCHIVO (documentos de la historia) antes de SALIR.
	_check(TitleScreen.MAIN_OPTIONS.slice(0, 3) == ["MATRICULAR", "PERSONALIZAR", "HISTORIAL"] and TitleScreen.MAIN_OPTIONS.back() == "SALIR",
			"El menú tiene Matricular, Personalizar, Historial y Salir")
	title.choose(1)
	_check(title.view == TitleScreen.View.CUSTOMIZE and title._preview.visible, "PERSONALIZAR muestra la vista previa del personaje")
	# Fase 8C: fila 0 = PERSONAJE (la original es la última de la lista),
	# 2 = COLOR (por defecto «Original», el último) y 3 = ACCESORIO.
	title.change_custom(0, -1)  # Nicolas → Estudiante (la original)
	title.change_custom(2, 2)   # Original → Celeste → Rosado
	title.change_custom(3, 1)   # Ninguno → Gorra
	_check(PlayerLook.color_name(title.look) == "Rosado" and PlayerLook.accessory_name(title.look) == "Gorra",
			"Se puede elegir color rosado y gorra")
	var key := InputEventKey.new()
	key.pressed = true
	title.editing_name = true
	for i in 12:
		key.keycode = KEY_BACKSPACE
		key.unicode = 0
		title._edit_name_input(key)
	for c in "Nico":
		key.keycode = KEY_NONE
		key.unicode = c.unicode_at(0)
		title._edit_name_input(key)
	key.keycode = KEY_ENTER
	key.unicode = 0
	title._edit_name_input(key)
	_check(title.look["name"] == "Nico" and not title.editing_name, "Se puede escribir el nombre")
	title.close_subview()
	var saved := ProfileStore.new(TEST_PROFILE)
	saved.load_profile()
	_check(saved.get_look()["name"] == "Nico" and PlayerLook.color_name(saved.get_look()) == "Rosado",
			"La personalización se guarda en el perfil")
	title.choose(2)
	_check(title.view == TitleScreen.View.HISTORY, "HISTORIAL abre el historial académico")
	title.close_subview()
	title.choose(0)
	await _frames(3)
	var game := app.current as Game
	_check(game != null and game.profile == app.profile, "MATRICULAR empieza la partida con el perfil")
	# Corrección 8C: el color cambia la ropa con el shader y la gorra es una hoja encima.
	_check(game.player.sheet.material is ShaderMaterial
			and is_equal_approx(float(game.player.sheet.material.get_shader_parameter("target_hue")), PlayerLook.COLORS[1]["color"].h)
			and game.player.sheet_accessory.texture != null and game.player.sheet_accessory.texture.resource_path.contains("gorra"),
			"En la partida el protagonista es rosado y lleva gorra")
	game.open_pause()
	_check(game.pause_menu._header.text.contains("Nico"), "El nombre elegido se ve en la pausa (Fase 8A: ya no ocupa el HUD)")
	game._close_pause()
	# Ir al jefe y comprobar la presentación VS
	game.fixed_seed = 42
	game.subjects = []  # Fase 6: semestre de una sola materia (Matemáticas), como en fases anteriores
	game.start_run()
	await _frames(3)
	var path := game.layout.find_path(game.layout.start_cell, game.layout.boss_cell)
	for i in range(1, path.size()):
		await _walk(game, path[i] - path[i - 1])
		if game.room.data.type != RoomData.Type.BOSS:
			await _kill_all(game)
	_check(game.vs_screen.visible and game.vs_screen.player_name == "NICO" and game.vs_screen.boss_name == "EL RETOÑO DE ZEUS",
			"Al entrar al parcial aparece «NICO VS EL RETOÑO DE ZEUS»")
	_check(game.vs_screen._player_copy != null and (game.vs_screen._player_copy.get_node("Sheet") as Sprite2D).material is ShaderMaterial,
			"La presentación muestra al protagonista con su color")
	_check(not game.player.is_physics_processing(), "Durante la presentación el jugador no se mueve")
	await _seconds(2.8)
	_check(not game.vs_screen.visible and game.player.is_physics_processing() and game.room.get_boss().is_active,
			"Después, la presentación se cierra y empieza el combate")
	game.exit_to_title.emit()
	await _frames(3)
	_check(app.current is TitleScreen, "Desde la partida se puede volver a la pantalla de inicio")
	app.queue_free()
	await _frames(2)


# --- Utilidades ------------------------------------------------------------------------------

func _open_room() -> String:
	return """####################
#..................#
#..................#
#..................#
#..................#
#..................#
#..................#
#..................#
#..................#
####################"""


func _find_cell(game: Game, type: RoomData.Type) -> Vector2i:
	for cell: Vector2i in game.layout.rooms:
		if game.layout.get_room(cell).type == type:
			return cell
	return game.layout.start_cell


func _go_to(game: Game, cell: Vector2i) -> void:
	var path := game.layout.find_path(game.current_cell, cell)
	for i in range(1, path.size()):
		await _walk(game, path[i] - path[i - 1])
		if game.room.data.type == RoomData.Type.COMBAT:
			await _kill_all(game)


func _walk(game: Game, dir: Vector2i) -> void:
	game.player.global_position = game.room.get_door(dir).to_global(Vector2(0, -6))
	await _frames(45)


func _kill_all(game: Game) -> void:
	for pass_i in 5:
		for e: Enemy in game.room.enemies.get_children():
			e.is_active = true
			e.is_tangible = true
			e.take_hit(999, Vector2.RIGHT)
		await _frames(3)
		if game.room.get_alive_count() == 0:
			return
