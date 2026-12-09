extends SceneTree
## Prueba automática de la Fase 6 (parte C): Redes (El Nodo Maestro), la
## Evaluación definitiva (El Mariscal) y El de Rojo.
## Criterio del GDD (Fase 6): una partida completa permite aprobar todas las
## materias y llegar al jefe final.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase6c.gd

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


func _spawn_boss(a: Dictionary, scene: PackedScene, pos: Vector2, seed_value: int = 7) -> Boss:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var boss: Boss = scene.instantiate()
	boss.spawn_delay = 0.01
	boss.position = pos
	boss.setup(a.player, a.room, rng)
	a.room._register_enemy(boss, false)
	return boss


func _run() -> void:
	Pickup.require_interact = false  # Fase 7B: aquí los objetos se recogen al tocarlos, como antes
	print("\n=== Prueba Fase 6C: Redes, El Mariscal y El de Rojo ===")
	_test_data()
	_test_rename()
	await _test_semester_of_five()
	await _test_full_run_to_final()
	await _test_defeat_in_final()
	await _test_nodo_fight()
	await _test_nodo_details()
	await _test_mariscal_fight()
	await _test_mariscal_walls()
	await _test_el_de_rojo()
	await _test_rewards()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


# --- 1. Datos ---------------------------------------------------------------------------

func _test_data() -> void:
	print("\n1. Datos de Redes y de la Evaluación definitiva")
	var redes: SubjectData = load("res://resources/subjects/redes.tres")
	_check(redes.boss_name == "El Nodo Maestro" and redes.boss_quote.contains("Conexión rechazada"),
			"Redes: El Nodo Maestro con su frase del GDD")
	_check(redes.reward_item.id == &"ancho_de_banda" and not redes.reward_item.in_pool,
			"Recompensa: Ancho de banda (solo venciendo al jefe)")
	var fin: SubjectData = load("res://resources/subjects/evaluacion_definitiva.tres")
	_check(fin.boss_name == "El Mariscal" and fin.boss_quote.contains("mereces pasar de semestre"),
			"Evaluación definitiva: El Mariscal con la frase de entrada del GDD")
	var valid := redes.boss_template.validate().is_empty() and fin.boss_template.validate().is_empty()
	for t in redes.extra_templates:
		valid = valid and t.validate().is_empty()
	_check(valid, "El aula de Redes, el Laboratorio de redes y el Auditorio son plantillas válidas")
	var boss: Boss = fin.boss_scene.instantiate()
	var nodo: Boss = redes.boss_scene.instantiate()
	_check(boss.phase_thresholds.size() == 2 and fin.phase_messages.size() == 2 and nodo.phase_thresholds.size() == redes.phase_messages.size(),
			"El Mariscal tiene 3 fases (Evaluación inicial, Invierno académico, La Definitiva) con sus mensajes")
	boss.free()
	nodo.free()


## Nicolas pidió que el jefe final se llame El Mariscal: el nombre anterior
## no debe aparecer en ningún archivo del juego.
func _test_rename() -> void:
	print("\n2. Nombre del jefe final")
	var found := PackedStringArray()
	_scan("res://scripts", found)
	_scan("res://scenes", found)
	_scan("res://resources", found)
	_check(found.is_empty(), "Ningún archivo del juego usa el nombre anterior del jefe final %s" % str(found))


func _scan(path: String, found: PackedStringArray) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".gd") or f.ends_with(".tres") or f.ends_with(".tscn"):
			var text := FileAccess.get_file_as_string(path + "/" + f)
			if text.contains("Sovi") or text.contains("sovi"):
				found.append(f)
	for d in dir.get_directories():
		_scan(path + "/" + d, found)


# --- 3. Semestre de 5 materias ------------------------------------------------------------

func _test_semester_of_five() -> void:
	print("\n3. Semestre de 5 materias + Evaluación definitiva")
	var firsts := {}
	for seed_value in range(1, 40):
		var game: Game = load("res://scenes/main/game.tscn").instantiate()
		game.fixed_seed = seed_value
		root.add_child(game)
		await _frames(2)
		firsts[game.semester_order[0].display_name] = true
		if seed_value == 1:
			_check(game.semester_order.size() == 5 and game.hud.info_label.text.contains("(1/5)"),
					"El semestre tiene las 5 materias del GDD y el HUD muestra (1/5)")
			_check(game.semester_status_text().contains("Evaluación definitiva    —    PENDIENTE"),
					"La Evaluación definitiva aparece como PENDIENTE en el estado del semestre")
		game.queue_free()
		await _frames(1)
	_check(firsts.size() == 5, "Cualquiera de las 5 materias puede ir primero (%d distintas)" % firsts.size())


# --- 4. Partida completa ------------------------------------------------------------------

func _test_full_run_to_final() -> void:
	print("\n4. Partida completa: 5 materias y El Mariscal")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.profile = ProfileStore.new()
	game.fixed_seed = 8
	game.rojo_chance = 0.0
	root.add_child(game)
	await _frames(3)
	game.player.health.set_max_health(9999)
	for block in 5:
		await _clear_block(game)
		game.player.global_position = game.room.block_exit.global_position
		await _seconds(1.3)
	_check(game.state == Game.State.PLAYING and game.in_final, "Tras aprobar las 5 materias no termina: empieza la Evaluación definitiva")
	_check(game.hud.info_label.text.contains("EVALUACIÓN DEFINITIVA") and game.layout.room_count() == 2,
			"El HUD muestra «Evaluación definitiva» y el bloque es un pasillo + el auditorio")
	var path := game.layout.find_path(game.current_cell, game.layout.boss_cell)
	await _walk(game, path[1] - path[0])
	await _seconds(0.3)
	var boss: Boss = game.room.get_boss()
	_check(boss is ElMariscal and boss.health.max_health == 200, "En el auditorio espera El Mariscal (200 de vida, sin escalar)")
	_check(game.vs_screen.visible and game.vs_screen.boss_name == "EL MARISCAL", "Presentación VS: «… VS EL MARISCAL»")
	await _seconds(3.2)
	boss.is_transitioning = false
	boss.take_hit(99999, Vector2.ZERO)
	await _frames(8)
	game.player.global_position = game.room.block_exit.global_position
	await _frames(8)
	_check(game.state == Game.State.VICTORY and game.end_screen.title_label.text == "SEMESTRE APROBADO",
			"Al vencer a El Mariscal y tocar la salida: «SEMESTRE APROBADO»")
	var body := game.end_screen.body_label.text
	var all_ok := true
	for name in ["Matemáticas", "Programación", "Bases de Datos", "Física", "Redes", "Evaluación definitiva"]:
		all_ok = all_ok and body.contains(name + "    —    APROBADA")
	_check(all_ok, "La pantalla final lista las 5 materias y la Evaluación definitiva como APROBADAS")
	_check(game.end_screen.quote_label.text.contains("Bienvenido al nuevo semestre"), "Muestra el epílogo del GDD («Bienvenido al nuevo semestre…»)")
	_check(game.last_record["earned"] >= 18 and "Evaluación definitiva" in game.profile.data["approved_subjects"],
			"El perfil suma +3 por cada una de las 6 aprobadas (ganados: %d)" % game.last_record["earned"])
	game.queue_free()
	paused = false
	await _frames(2)


func _test_defeat_in_final() -> void:
	print("\n5. Perder contra El Mariscal")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.fixed_seed = 3
	game.debug_start_final = true
	game.rojo_chance = 0.0
	root.add_child(game)
	await _frames(3)
	_check(game.in_final and game.subject.boss_name == "El Mariscal", "«Empezar en la Evaluación definitiva» (prueba) lleva directo al jefe final")
	game.player.health._invulnerable_left = 0.0
	game.player.take_hit(99)
	await _frames(3)
	_check(game.state == Game.State.DEFEAT and game.end_screen.body_label.text.contains("Evaluación definitiva    —    REPROBADA"),
			"Si pierdes: la Evaluación definitiva queda REPROBADA")
	game.queue_free()
	paused = false
	await _frames(2)


# --- 6. El Nodo Maestro ---------------------------------------------------------------------

func _test_nodo_fight() -> void:
	print("\n6. El Nodo Maestro: ataques y reglas de justicia (pelea de 75 s)")
	var redes: SubjectData = load("res://resources/subjects/redes.tres")
	var a := _make_room(redes.boss_template.layout, RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.global_position = Vector2(320, 250)
	player.health.set_max_health(9999)
	# Semilla fija para el jefe: la pelea es igual en cada ejecución (antes era al azar
	# y algunas comprobaciones de «usa todos sus ataques» fallaban de vez en cuando).
	var boss_rng := RandomNumberGenerator.new()
	boss_rng.seed = 1234
	room.start(player, false, [], boss_rng, redes.boss_scene)
	var boss: NodoMaestro = room.get_boss()
	_check(boss != null and boss.health.max_health == 120, "Aparece El Nodo Maestro con 120 de vida")
	await _seconds(2.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var move_left := 0.0
	var overlap := 0
	var max_nodes := 0
	var phases := {1: true}
	for frame in int(75.0 * 60):
		await physics_frame
		move_left -= 1.0 / 60.0
		if move_left <= 0.0:
			move_left = 0.8
			player.global_position = room.get_random_floor_position(rng, Vector2.ZERO, 0.0)
		var beams := 0
		var zones := 0
		for c in room.effects.get_children():
			if c.is_queued_for_deletion():
				continue
			if c is LinkBeam:
				beams += 1
			elif c is DisconnectZone:
				zones += 1
		if beams > 0 and zones > 0:
			overlap += 1
		max_nodes = maxi(max_nodes, boss.get_nodes().size())
		if frame == 25 * 60:
			boss.health.take_damage(42)
		if frame == 50 * 60:
			boss.is_transitioning = false
			boss.health.take_damage(40)
		phases[boss.phase] = true
	var used := {}
	for n in boss.attack_log:
		used[n] = true
	_check(used.size() == 4, "Usa sus 4 ataques: %s" % str(used.keys()))
	var repeated := false
	for i in range(1, boss.attack_log.size()):
		repeated = repeated or boss.attack_log[i] == boss.attack_log[i - 1]
	_check(not repeated, "Nunca repite el mismo ataque dos veces seguidas")
	_check(phases.size() == 3, "Pasa por sus 3 fases")
	_check(overlap == 0, "Nunca hay rayos y zonas de desconexión a la vez")
	_check(max_nodes > 0 and max_nodes <= NodoMaestro.MAX_NODES, "Invoca nodos, nunca más de 4 (máx. visto: %d)" % max_nodes)
	# Al morir, sus nodos caen con él.
	boss._summon_nodes(2)
	await _frames(4)
	boss.is_transitioning = false
	boss.take_hit(99999, Vector2.ZERO)
	await _frames(6)
	_check(room.get_alive_count() == 0 and room.is_cleared, "Al vencerlo se apagan sus nodos y se abre la sala")
	a.world.queue_free()
	await _frames(2)


func _test_nodo_details() -> void:
	print("\n7. Nodo Maestro: cortafuegos, enlaces, paquetes y zonas")
	var redes: SubjectData = load("res://resources/subjects/redes.tres")
	var a := _make_room(_open_room(), RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.health.set_max_health(9999)
	player.global_position = Vector2(320, 250)
	var boss: NodoMaestro = _spawn_boss(a, redes.boss_scene, Vector2(320, 80))
	await _frames(3)
	boss._attack_left = 999.0
	boss._summon_nodes(2)
	await _seconds(1.0)
	var nodes := boss.get_nodes()
	var hp := boss.health.current_health
	boss.take_hit(10, Vector2.UP)
	_check(nodes.size() == 2 and boss.health.current_health == hp - 5, "Cortafuegos: con nodos en pie recibe la mitad de daño")
	var close := true
	for n in nodes:
		close = close and n.global_position.distance_to(player.global_position) >= 100.0
	_check(close, "Los nodos aparecen lejos de ti")
	# Destruir un nodo durante el aviso cancela sus enlaces.
	boss._attack_left = 999.0
	boss._beams()
	await _frames(3)
	var beams: Array[LinkBeam] = []
	for c in room.effects.get_children():
		if c is LinkBeam:
			beams.append(c)
	var doomed := nodes[0]
	doomed.take_hit(999, Vector2.UP)
	await _frames(4)
	var cancelled := 0
	for b in beams:
		if not is_instance_valid(b) or b.cancelled:
			cancelled += 1
	_check(beams.size() >= 2 and cancelled >= 1, "Si destruyes un nodo durante el aviso, sus enlaces se caen (%d de %d)" % [cancelled, beams.size()])
	await _seconds(1.5)
	# Paquetes: más lentos que tú, ruta visible.
	boss._transmission()
	await _frames(2)
	var route: PacketRoute = null
	for c in room.effects.get_children():
		if c is PacketRoute:
			route = c
	_check(route != null and route.speed < PLAYER_SPEED and route.warn_time > 0.0, "Los paquetes son más lentos que tú y su ruta se ve antes")
	await _seconds(4.0)
	# Zonas: un bot que sale del círculo marcado no recibe daño.
	# (Fase 7B: se apagan los disparos de los nodos y el latido del núcleo para
	# medir solo las zonas.)
	for n in boss.get_nodes():
		n.take_hit(999, Vector2.UP)
	boss.pulse_interval = 0.0
	await _frames(3)
	var hits := [0]
	player.health.damaged.connect(func(_n: int) -> void: hits[0] += 1)
	var zone_runs := 0
	for spot in [Vector2(320, 160), Vector2(100, 80), Vector2(540, 250)]:
		player.global_position = spot
		player.health._invulnerable_left = 0.0
		boss.phase = 3
		boss._zones(4)
		await _frames(2)
		var zones: Array[DisconnectZone] = []
		for c in room.effects.get_children():
			if c is DisconnectZone and not c.is_queued_for_deletion():
				zones.append(c)
		var safe := _nearest_outside(player.global_position, zones)
		for f in int(4.0 * 60):
			await physics_frame
			boss._attack_left = 999.0
			player.global_position = player.global_position.move_toward(safe, PLAYER_SPEED / 60.0)
		zone_runs += zones.size()
	_check(hits[0] == 0, "%d zonas de desconexión: 0 golpes si sales del círculo durante el aviso" % zone_runs)
	a.world.queue_free()
	await _frames(2)


func _nearest_outside(from: Vector2, zones: Array[DisconnectZone]) -> Vector2:
	for r in range(0, 200, 4):
		for k in 32:
			var p := from + Vector2.RIGHT.rotated(TAU * k / 32.0) * r
			if not Rect2(48, 48, 544, 224).has_point(p):
				continue
			var ok := true
			for z in zones:
				ok = ok and p.distance_to(z.position) > z.radius + 12.0
			if ok:
				return p
	return from


# --- 8. El Mariscal ---------------------------------------------------------------------------

func _test_mariscal_fight() -> void:
	print("\n8. El Mariscal: 3 fases y reglas de justicia (pelea de 100 s)")
	var fin: SubjectData = load("res://resources/subjects/evaluacion_definitiva.tres")
	var a := _make_room(fin.boss_template.layout, RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.global_position = Vector2(320, 250)
	player.health.set_max_health(9999)
	# Semilla fija para el jefe: la pelea es igual en cada ejecución (antes era al azar
	# y algunas comprobaciones de «usa todos sus ataques» fallaban de vez en cuando).
	var boss_rng := RandomNumberGenerator.new()
	boss_rng.seed = 1234
	room.start(player, false, [], boss_rng, fin.boss_scene)
	var boss: ElMariscal = room.get_boss()
	_check(boss != null and boss.health.max_health == 200, "Aparece El Mariscal con 200 de vida")
	var echo_overlap := [0]
	boss.attack_started.connect(func(attack: String) -> void:
		if attack.begins_with("eco_") and boss._busy_left > 0.0 and boss._last_attack != attack:
			echo_overlap[0] += 1)
	await _seconds(3.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var move_left := 0.0
	var phases := {1: true}
	var max_frozen := 0
	var opposite := 0
	var center_frozen := 0
	var phase1_intervals: Array[float] = []
	var by_phase := {1: {}, 2: {}, 3: {}}
	var last_count := 0
	for frame in int(100.0 * 60):
		await physics_frame
		move_left -= 1.0 / 60.0
		if move_left <= 0.0:
			move_left = 0.8
			player.global_position = room.get_random_floor_position(rng, Vector2.ZERO, 0.0)
		if boss.phase == 1 and boss.attack_log.size() != last_count:
			phase1_intervals.append(boss.current_interval())
		if boss.attack_log.size() != last_count:
			by_phase[boss.phase][boss.attack_log.back()] = true
			last_count = boss.attack_log.size()
		var sides := {}
		for c in room.effects.get_children():
			if c is FrostBand and c.is_frozen() and not c.is_queued_for_deletion():
				for side in ElMariscal.FROST_SIDES:
					if ElMariscal.FROST_SIDES[side] == c.rect:
						sides[side] = true
				if c.rect.has_point(Vector2(320, 160)):
					center_frozen += 1
		max_frozen = maxi(max_frozen, sides.size())
		if (sides.has("izquierda") and sides.has("derecha")) or (sides.has("arriba") and sides.has("abajo")):
			opposite += 1
		if frame == 30 * 60:
			boss.health.take_damage(70)
		if frame == 60 * 60:
			boss.is_transitioning = false
			boss.health.take_damage(70)
		phases[boss.phase] = true
	_check(phases.size() == 3, "Pasa por sus 3 fases")
	_check(by_phase[1].size() == 3, "Fase I (Evaluación inicial): disparos precisos, espiral y anillos %s" % str(by_phase[1].keys()))
	_check(phase1_intervals.size() >= 3 and phase1_intervals.back() < phase1_intervals[0], "Fase I: la presión sube (cada ataque llega antes: %.2f → %.2f s)" % [phase1_intervals[0], phase1_intervals.back()])
	_check(by_phase[2].has("congelar") and by_phase[2].has("tormenta"), "Fase II (Invierno académico): congela zonas y lanza tormentas")
	_check(max_frozen <= 2 and opposite == 0 and center_frozen == 0,
			"Nunca congela más de 2 lados, ni lados opuestos, ni el centro (máx. %d lados)" % max_frozen)
	_check(boss.echoes_used.size() == 5, "Fase III (La Definitiva): usa los ataques de los 5 guardianes %s" % str(boss.echoes_used.keys()))
	_check(echo_overlap[0] == 0, "En la fase III nunca lanza un eco mientras otro sigue activo")
	var frost_left := 0
	for c in room.effects.get_children():
		if c is FrostBand and not c.melting and not c.is_queued_for_deletion():
			frost_left += 1
	_check(frost_left == 0, "Al llegar a La Definitiva el hielo se derrite")
	boss.is_transitioning = false
	boss.take_hit(99999, Vector2.ZERO)
	await _frames(6)
	_check(room.is_cleared, "Al vencerlo se abre la sala")
	a.world.queue_free()
	await _frames(2)


## El barrido de código de La Definitiva: un bot que va al hueco no recibe daño.
func _test_mariscal_walls() -> void:
	print("\n9. La Definitiva: barrido de código y tormenta siempre esquivables")
	var fin: SubjectData = load("res://resources/subjects/evaluacion_definitiva.tres")
	var a := _make_room(_open_room(), RoomData.Type.BOSS)
	var player: Player = a.player
	player.health.set_max_health(9999)
	var boss: ElMariscal = _spawn_boss(a, fin.boss_scene, Vector2(320, 160))
	await _frames(3)
	boss._attack_left = 999.0
	boss.phase = 3
	var hits := [0]
	player.health.damaged.connect(func(_n: int) -> void: hits[0] += 1)
	var walls := 0
	for spot in [Vector2(48, 60), Vector2(592, 270), Vector2(48, 270), Vector2(592, 60), Vector2(320, 250), Vector2(150, 70)]:
		player.global_position = spot
		player.health._invulnerable_left = 0.0
		boss._echo_arquitecto()
		walls += 1
		var gap: float = boss.wall_log.back()["gap"]
		for f in int((1.0 + 256.0 / 65.0 + 0.4) * 60):
			await physics_frame
			boss._attack_left = 999.0
			var x := move_toward(player.global_position.x, gap, PLAYER_SPEED / 60.0)
			player.global_position = Vector2(x, player.global_position.y)
			player.health._invulnerable_left = 0.0
	_check(hits[0] == 0, "%d barridos desde esquinas y bordes: 0 golpes si vas al hueco" % walls)
	var storm: SnowStorm = load("res://scenes/bosses/mariscal/snow_storm.tscn").instantiate()
	_check(storm.spacing - 2.0 * 4.0 - 2.0 * 9.0 > 60.0, "Tormenta: entre copo y copo quedan más de 60 px libres (%.0f px)" % (storm.spacing - 26.0))
	storm.free()
	a.world.queue_free()
	await _frames(2)


# --- 10. El de Rojo ----------------------------------------------------------------------------

func _test_el_de_rojo() -> void:
	print("\n10. El de Rojo")
	# Frecuencia: con el valor por defecto aparece pocas veces.
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.fixed_seed = 1
	root.add_child(game)
	await _frames(2)
	var appear := 0
	for i in 300:
		game.seed_value = 1000 + i
		game._roll_rojo(0)
		if game.has_rojo:
			appear += 1
	_check(appear > 15 and appear < 90, "Con la probabilidad por defecto (15 %%) aparece en %d de 300 bloques: poco frecuente" % appear)
	game.queue_free()
	await _frames(2)
	# Encuentro: con probabilidad 1, aparece, habla, regala y se cuenta para el logro.
	var profile := ProfileStore.new()
	for run in 3:
		var g: Game = load("res://scenes/main/game.tscn").instantiate()
		g.profile = profile
		g.fixed_seed = 21 + run
		g.rojo_chance = 1.0
		root.add_child(g)
		await _frames(3)
		g.player.health.set_max_health(9999)
		var data := g.layout.get_room(g.rojo_cell)
		if run == 0:
			_check(g.has_rojo and (data.is_special() or data.has_connection(g.layout.boss_cell - g.rojo_cell)),
					"Aparece en la Cafetería, la Biblioteca o junto al Aula de parciales (%s)" % data.type_name())
		var path := g.layout.find_path(g.current_cell, g.rojo_cell)
		for i in range(1, path.size()):
			await _walk(g, path[i] - path[i - 1])
			if g.room.data.type == RoomData.Type.COMBAT:
				await _kill_all(g)
				await _frames(4)
		var npc := g.rojo
		_check(is_instance_valid(npc) and npc.get_parent() == g.room.effects, "Encuentro %d: El de Rojo está en la sala" % (run + 1))
		if not is_instance_valid(npc):
			g.queue_free()
			await _frames(2)
			continue
		var credits := g.player.credits
		var hp := g.player.health.current_health
		if run == 0:
			g.player.health.current_health = 3
			hp = 3
		g.player.global_position = npc.global_position
		await _frames(6)
		# Fase 8A: habla en la caja de diálogo, como Porti_lla.
		_check(npc.has_talked and g.dialog.is_open() and g.dialog.speaker == "Porti_lla" and npc.line.split("\n")[0] in g.dialog.lines,
				"Encuentro %d: conversa («%s»)" % [run + 1, npc.line])
		g.dialog.skip()
		await _frames(2)
		var gift_ok := true
		match npc.gift:
			ElDeRojo.Gift.COFFEE:
				gift_ok = g.player.health.current_health > hp or g.player.credits > credits
			ElDeRojo.Gift.CREDITS:
				gift_ok = g.player.credits == credits + ElDeRojo.CREDITS_GIFT
		_check(gift_ok, "Encuentro %d: el regalo se aplica (%s)" % [run + 1, ["nada", "café", "créditos"][npc.gift]])
		if run == 1:
			_check(npc.line in ElDeRojo.REMEMBER_LINES, "En otro semestre te recuerda: «%s»" % npc.line)
		g.queue_free()
		await _frames(2)
	_check(int(profile.data["rojo_semesters"]) == 3 and profile.has_achievement(ProfileStore.ACHIEVEMENT_ROJO),
			"Tras encontrarlo en 3 semestres: logro secreto «Todo el mundo lo conoce»")


# --- 11. Recompensas y sinergias --------------------------------------------------------------

func _test_rewards() -> void:
	print("\n11. Ancho de banda y sinergias del GDD")
	var a := _make_room(_open_room())
	var player: Player = a.player
	var rate := player.stats.get_value(&"fire_rate")
	player.add_item(load("res://resources/items/ancho_de_banda.tres"))
	_check(is_equal_approx(player.stats.get_value(&"fire_rate"), rate * 1.25), "Ancho de banda: +25 % de cadencia")
	player.add_item(load("res://resources/items/nucleo_neuronal.tres"))
	_check(player.stats.get_value(&"homing_shots") == 2.0, "Sinergia Red neuronal (Núcleo neuronal + Ancho de banda): 2 teledirigidos")
	player.add_item(load("res://resources/items/fotocopia_del_parcial.tres"))
	player.add_item(load("res://resources/items/particula_inestable.tres"))
	_check(is_equal_approx(player.stats.get_value(&"explode_chance"), 0.40), "Sinergia Reacción en cadena (Fotocopia + Partícula inestable): 40 % de explosión")
	player.add_item(load("res://resources/items/clave_primaria.tres"))
	player.add_item(load("res://resources/items/memoria_usb_infectada.tres"))
	_check(player.stats.get_value(&"pierce") == 2.0, "Sinergia Inyección SQL (Clave primaria + Memoria USB): atraviesa 2 enemigos")
	a.world.queue_free()
	await _frames(2)


# --- Utilidades -------------------------------------------------------------------------------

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


func _clear_block(game: Game) -> void:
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
	game.player.global_position = Game.BOSS_REWARD_POSITION
	await _frames(4)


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
