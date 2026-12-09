extends SceneTree
## Prueba automática de la Fase 6 (parte B): Bases de Datos (El Guardián del
## Registro) y Física (El Experimentalista), en un semestre de 4 materias.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase6b.gd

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


## Crea un jefe en la sala sin aviso de aparición (para pruebas directas).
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
	print("\n=== Prueba Fase 6B: Bases de Datos y Física ===")
	_test_data()
	await _test_semester_of_four()
	await _test_full_semester()
	await _test_guardian_fight()
	await _test_guardian_goalkeeper()
	await _test_guardian_dash_escapable()
	await _test_guardian_cascade_escapable()
	await _test_guardian_blocks_and_death()
	await _test_experimentalista_fight()
	await _test_pushes_always_escapable()
	await _test_flasks_escapable()
	await _test_charged_shots()
	await _test_new_enemies()
	await _test_rewards()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


# --- 1. Datos ------------------------------------------------------------------------

func _test_data() -> void:
	print("\n1. Datos de Bases de Datos y Física")
	var bd: SubjectData = load("res://resources/subjects/bases_de_datos.tres")
	var fis: SubjectData = load("res://resources/subjects/fisica.tres")
	_check(bd.boss_name == "El Velocista" and bd.boss_quote.contains("¿Voy muy rápido?"),
			"Bases de Datos: El Velocista (antes El Guardián del Registro) con su frase")
	_check(fis.boss_name == "El Experimentalista" and fis.boss_quote.contains("estudiante"),
			"Física: El Experimentalista con su frase del GDD")
	_check(bd.reward_item.id == &"clave_primaria" and fis.reward_item.id == &"particula_inestable"
			and not bd.reward_item.in_pool and not fis.reward_item.in_pool,
			"Recompensas: Clave primaria y Partícula inestable (solo venciendo al jefe)")
	var valid := true
	for s in [bd, fis]:
		valid = valid and s.boss_template.validate().is_empty() and s.boss_template.layout.contains("B")
		for t in s.extra_templates:
			valid = valid and t.validate().is_empty()
	_check(valid, "Las aulas de los jefes, la Sala de servidores y el Laboratorio de física son plantillas válidas")
	var bd_boss: Boss = bd.boss_scene.instantiate()
	var fis_boss: Boss = fis.boss_scene.instantiate()
	_check(bd.phase_messages.size() == bd_boss.phase_thresholds.size() and fis.phase_messages.size() == fis_boss.phase_thresholds.size(),
			"Cada cambio de fase tiene su mensaje (Guardián: 2 fases; Experimentalista: 3)")
	bd_boss.free()
	fis_boss.free()


# --- 2. Semestre de 4 materias --------------------------------------------------------------

func _test_semester_of_four() -> void:
	print("\n2. Semestre de 4 materias")
	var firsts := {}
	var same := true
	for seed_value in range(1, 25):
		var game: Game = load("res://scenes/main/game.tscn").instantiate()
		_pin_6b(game)
		game.fixed_seed = seed_value
		root.add_child(game)
		await _frames(2)
		firsts[game.semester_order[0].display_name] = true
		var order_a := game.semester_order.duplicate()
		if seed_value <= 3:
			game.start_run()
			await _frames(2)
			same = same and order_a == game.semester_order
		if seed_value == 1:
			_check(game.semester_order.size() == 4 and game.hud.info_label.text.contains("(1/4)"),
					"El semestre tiene 4 materias y el HUD muestra el bloque (1/4)")
		game.queue_free()
		await _frames(1)
	_check(firsts.size() == 4, "Según la semilla, cualquiera de las 4 materias puede ir primero (%s)" % str(firsts.keys()))
	_check(same, "Misma semilla, mismo orden de materias")


# --- 3. Semestre completo -------------------------------------------------------------------

func _test_full_semester() -> void:
	print("\n3. Semestre completo: aprobar las 4 materias")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	_pin_6b(game)
	game.profile = ProfileStore.new()
	game.fixed_seed = 5
	root.add_child(game)
	await _frames(3)
	game.player.health.set_max_health(9999)
	var seen: Array[String] = []
	var boss_scaled := true
	for block in 4:
		seen.append(game.subject.display_name)
		var info := await _clear_block(game)
		boss_scaled = boss_scaled and info["boss_hp"] == ceili(info["boss_base"] * (1.0 + 0.15 * block))
		game.player.global_position = game.room.block_exit.global_position
		await _seconds(1.2)
		if block < 3:
			_check(game.block_index == block + 1 and game.hud.info_label.text.contains("(%d/4)" % (block + 2)),
					"Tras aprobar %s pasas al bloque %d/4" % [seen.back(), block + 2])
	_check(boss_scaled, "La vida del jefe sube +15 %% por bloque superado (bloque 4: ×1.45)")
	_check(game.state == Game.State.VICTORY and game.end_screen.title_label.text == "SEMESTRE APROBADO",
			"Tras aprobar las 4 materias: «SEMESTRE APROBADO»")
	var body := game.end_screen.body_label.text
	var all_ok := true
	for name in ["Matemáticas", "Programación", "Bases de Datos", "Física"]:
		all_ok = all_ok and body.contains(name + "    —    APROBADA")
	_check(all_ok, "La pantalla final lista las 4 materias como APROBADAS")
	var names := {}
	for item in game.player.items:
		names[item.id] = true
	_check(names.has(&"clave_primaria") and names.has(&"particula_inestable") and names.has(&"nucleo_neuronal") and names.has(&"raiz_del_conocimiento"),
			"El morral termina con las 4 recompensas de jefe")
	game.queue_free()
	paused = false  # la pantalla final pausa el árbol; en el juego lo quita el menú
	await _frames(2)


# --- 4. El Guardián del Registro --------------------------------------------------------------

func _test_guardian_fight() -> void:
	print("\n4. El Guardián del Registro: ataques y reglas de justicia (pelea de 70 s)")
	var bd: SubjectData = load("res://resources/subjects/bases_de_datos.tres")
	var a := _make_room(bd.boss_template.layout, RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.global_position = Vector2(320, 250)
	player.health.set_max_health(9999)
	# Semilla fija para el jefe: la pelea es igual en cada ejecución (antes era al azar
	# y algunas comprobaciones de «usa todos sus ataques» fallaban de vez en cuando).
	var boss_rng := RandomNumberGenerator.new()
	boss_rng.seed = 1234
	room.start(player, false, [], boss_rng, bd.boss_scene)
	var boss: GuardianDelRegistro = room.get_boss()
	_check(boss != null and boss.health.max_health == 110, "Aparece El Guardián del Registro con 110 de vida")
	var violations := [0]
	boss.attack_started.connect(func(_attack: String) -> void:
		if boss.cascade_active or boss.is_dashing or boss.is_shielding:
			violations[0] += 1)
	await _seconds(2.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var move_left := 0.0
	var max_balls := 0
	var max_blocks := 0
	var trapped := 0
	var on_player := 0
	var phases := {1: true}
	for frame in int(70.0 * 60):
		await physics_frame
		move_left -= 1.0 / 60.0
		if move_left <= 0.0:
			move_left = 0.9
			player.global_position = room.get_random_floor_position(rng, Vector2.ZERO, 0.0)
		max_balls = maxi(max_balls, boss.balls.size())
		max_blocks = maxi(max_blocks, room.dynamic_blocks.size())
		var pc := room.cell_of(player.global_position)
		if room.dynamic_blocks.has(pc):
			on_player += 1
		if frame % 30 == 0 and not room.floor_stays_connected(pc, []):
			trapped += 1
		if frame == 30 * 60:
			boss.take_hit(60, Vector2.ZERO)  # a la fase 2
		phases[boss.phase] = true
	var used := {}
	for n in boss.attack_log:
		used[n] = true
	_check(used.size() == 5, "Usa sus 4 ataques y la Eliminación en cascada: %s" % str(used.keys()))
	var repeated := false
	for i in range(1, boss.attack_log.size()):
		repeated = repeated or boss.attack_log[i] == boss.attack_log[i - 1]
	_check(not repeated, "Nunca repite el mismo ataque dos veces seguidas")
	_check(phases.size() == 2, "Pasa por sus 2 fases")
	_check(violations[0] == 0, "No empieza otro ataque durante una barrida, el escudo o la cascada")
	_check(max_balls <= GuardianDelRegistro.MAX_BALLS and max_balls > 0, "Lanza balones, nunca más de 3 a la vez (máx. visto: %d)" % max_balls)
	_check(max_blocks > 0 and max_blocks <= GuardianDelRegistro.MAX_BLOCKS, "Pone bloques de datos, nunca más de %d (máx. visto: %d)" % [GuardianDelRegistro.MAX_BLOCKS, max_blocks])
	_check(trapped == 0 and on_player == 0, "Ningún bloque aparece sobre ti ni deja una parte de la sala encerrada")
	a.world.queue_free()
	await _frames(2)


func _test_guardian_goalkeeper() -> void:
	print("\n5. Portero: ataja de frente, no por la espalda")
	var bd: SubjectData = load("res://resources/subjects/bases_de_datos.tres")
	var a := _make_room(_open_room(), RoomData.Type.BOSS)
	var player: Player = a.player
	player.global_position = Vector2(320, 250)
	var boss: GuardianDelRegistro = _spawn_boss(a, bd.boss_scene, Vector2(320, 120))
	await _frames(3)
	boss._attack_left = 999.0
	boss._start_shield()
	var hp := boss.health.current_health
	var front := boss.take_hit(3, Vector2.UP)  # disparo que viene desde abajo (de frente)
	_check(not front and boss.health.current_health == hp and boss.blocked_shots == 1, "Un disparo de frente queda atajado")
	var back := boss.take_hit(3, Vector2.DOWN)  # desde arriba (por la espalda)
	_check(back and boss.health.current_health == hp - 3, "Un disparo por la espalda sí le hace daño")
	# El escudo gira más lento que tú: si lo rodeas, llegas a su espalda.
	var radius := 80.0
	var start_angle := PI / 2.0
	var angle := start_angle
	for f in 108:
		angle += (PLAYER_SPEED / radius) / 60.0
		player.global_position = boss.global_position + Vector2.RIGHT.rotated(angle) * radius
		await physics_frame
	var to_player := boss.global_position.direction_to(player.global_position)
	_check(boss.shield_dir.dot(to_player) < 0.5, "El escudo gira más lento que tú: rodeándolo lo dejas atrás")
	a.world.queue_free()
	await _frames(2)


func _test_guardian_dash_escapable() -> void:
	print("\n6. Barrida: un bot que sale de la franja roja nunca recibe el golpe")
	var bd: SubjectData = load("res://resources/subjects/bases_de_datos.tres")
	var hits := [0]
	var dashes := 0
	var spots := [Vector2(320, 250), Vector2(80, 250), Vector2(560, 250), Vector2(560, 80), Vector2(80, 80), Vector2(320, 160)]
	for phase in [1, 2]:
		for spot: Vector2 in spots:
			var a := _make_room(_open_room(), RoomData.Type.BOSS)
			var player: Player = a.player
			player.health.set_max_health(9999)
			# Solo cuentan los golpes durante el aviso y la barrida (el ataque en sí).
			player.health.damaged.connect(func(_n: int) -> void:
				var b: GuardianDelRegistro = a.room.get_boss()
				if b and (b.dash_pending or b.is_dashing):
					hits[0] += 1)
			player.global_position = spot
			var boss_pos := Vector2(320, 64) if spot.distance_to(Vector2(320, 64)) > 120 else Vector2(320, 260)
			var boss: GuardianDelRegistro = _spawn_boss(a, bd.boss_scene, boss_pos)
			await _frames(3)
			boss._attack_left = 999.0
			boss.phase = phase
			boss._dashes_queued = phase
			boss._start_dash_warning()
			for f in int(3.0 * 60):
				await physics_frame
				boss._attack_left = 999.0
				# Bot: si está dentro de la franja de la barrida avisada, sale en perpendicular.
				if boss.dash_pending or boss.is_dashing:
					var d: Dictionary = boss.dash_log.back()
					var rel: Vector2 = player.global_position - d["origin"]
					var along: float = rel.dot(d["dir"])
					var side: float = rel.dot(d["dir"].orthogonal())
					if along > -30.0 and absf(side) < GuardianDelRegistro.DASH_WIDTH / 2.0 + 4.0:
						var away: Vector2 = d["dir"].orthogonal() * (1.0 if side >= 0.0 else -1.0)
						var next: Vector2 = player.global_position + away * PLAYER_SPEED / 60.0
						if not a.room.is_walkable(next + away * 8.0):
							away = -away
							next = player.global_position + away * PLAYER_SPEED / 60.0
						player.global_position = next
			dashes += boss.dash_log.size()
			a.world.queue_free()
			await _frames(2)
	_check(dashes >= 18 and hits[0] == 0, "%d barridas (fases 1 y 2, 6 posiciones): 0 golpes si sales de la franja (golpes: %d)" % [dashes, hits[0]])


func _test_guardian_cascade_escapable() -> void:
	print("\n7. Eliminación en cascada: siempre hay una franja segura a tu alcance")
	var bd: SubjectData = load("res://resources/subjects/bases_de_datos.tres")
	var hits_total := 0
	var runs := 0
	var max_move := 0.0
	var min_time := INF
	for spot in [Vector2(48, 60), Vector2(592, 270), Vector2(320, 160), Vector2(176, 200), Vector2(464, 100)]:
		var a := _make_room(_open_room(), RoomData.Type.BOSS)
		var player: Player = a.player
		player.health.set_max_health(9999)
		var hits := [0]
		player.health.damaged.connect(func(_n: int) -> void: hits[0] += 1)
		player.global_position = spot
		var boss: GuardianDelRegistro = _spawn_boss(a, bd.boss_scene, Vector2(320, 80))
		await _frames(3)
		boss._attack_left = 999.0
		boss.phase = 2
		boss._start_cascade()
		await _frames(1)
		var cascade: CascadeDelete = boss.cascade
		var period := cascade.wave_duration() + cascade.wave_gap
		var goal_x := player.global_position.x
		var last_wave := -1
		for f in int((cascade.total_duration() + 0.3) * 60):
			await physics_frame
			boss._attack_left = 999.0
			if not is_instance_valid(cascade):
				break
			var wave := int(cascade._time / period)
			if wave != last_wave and wave < cascade.waves:
				last_wave = wave
				# Bot: al ver el aviso, va a la franja segura más cercana.
				var doomed := cascade.wave_stripes(wave)
				var best := INF
				for i in cascade.stripe_count():
					if i in doomed:
						continue
					var r := cascade.stripe_rect(i)
					var cx := clampf(player.global_position.x, r.position.x + 10.0, r.end.x - 10.0)
					if absf(cx - player.global_position.x) < best:
						best = absf(cx - player.global_position.x)
						goal_x = cx
				max_move = maxf(max_move, best)
				min_time = minf(min_time, cascade.warn_time)
			player.global_position.x = move_toward(player.global_position.x, goal_x, PLAYER_SPEED / 60.0)
		hits_total += hits[0]
		runs += 1
		a.world.queue_free()
		await _frames(2)
	_check(hits_total == 0, "%d cascadas de 2 oleadas desde esquinas y centro: 0 golpes yendo a la franja segura" % runs)
	_check(max_move / PLAYER_SPEED < min_time, "La franja segura está a %.0f px como mucho: llegas en %.2f s y el aviso dura %.2f s" % [max_move, max_move / PLAYER_SPEED, min_time])


func _test_guardian_blocks_and_death() -> void:
	print("\n8. Bloques de datos, balones y final del combate")
	var bd: SubjectData = load("res://resources/subjects/bases_de_datos.tres")
	var a := _make_room(bd.boss_template.layout, RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.health.set_max_health(9999)
	player.global_position = Vector2(200, 200)
	var boss: GuardianDelRegistro = _spawn_boss(a, bd.boss_scene, Vector2(330, 112))
	await _frames(3)
	boss._attack_left = 999.0
	boss._drop_blocks(4)
	await _seconds(0.3)
	var warned := room.dynamic_blocks.is_empty()
	await _seconds(0.8)
	_check(warned and room.dynamic_blocks.size() > 0, "Los bloques se avisan antes y luego se vuelven obstáculos (%d)" % room.dynamic_blocks.size())
	var cell: Vector2i = room.dynamic_blocks[0]
	_check(not room.is_walkable(room.cell_center(cell)), "Un bloque es un obstáculo real (no se puede pisar)")
	# Si el jugador se pone encima durante el aviso, ese bloque no aparece.
	var drop: DataBlockDrop = load("res://scenes/bosses/guardian_del_registro/data_block_drop.tscn").instantiate()
	var target_cell := Vector2i(4, 6)
	var cells: Array[Vector2i] = [target_cell]
	drop.cells = cells
	drop.arena = room
	drop.is_cell_safe = boss.is_cell_safe
	room.effects.add_child(drop)
	player.global_position = room.cell_center(target_cell)
	await _seconds(1.1)
	_check(not room.dynamic_blocks.has(target_cell), "Si te pones donde iba a caer un bloque, ese bloque no aparece")
	# Balones: más lentos que tú y rebotan.
	boss._kick_balls(1)
	await _frames(2)
	var ball: EnergyBall = boss.balls[0]
	player.global_position = ball.global_position
	await _seconds(0.3)
	_check(ball.hits == 0 and not ball.is_dangerous(), "Un balón es inofensivo mientras aparece")
	player.global_position = Vector2(560, 260)
	await _seconds(4.0)
	_check(ball.velocity.length() < PLAYER_SPEED and ball.bounces > 0, "Los balones son más lentos que tú y rebotan (%d rebotes)" % ball.bounces)
	# Al morir: se borran bloques y balones, y la sala queda limpia.
	boss._kick_balls(2)
	await _frames(3)
	boss.take_hit(9999, Vector2.DOWN)
	await _frames(6)
	var balls_left := 0
	for c in room.effects.get_children():
		if c is EnergyBall and not c.is_queued_for_deletion():
			balls_left += 1
	_check(room.is_cleared and room.dynamic_blocks.is_empty() and balls_left == 0,
			"Al vencerlo desaparecen sus bloques y balones y se abre la sala")
	a.world.queue_free()
	await _frames(2)


# --- 9. El Experimentalista -------------------------------------------------------------------

func _test_experimentalista_fight() -> void:
	print("\n9. El Experimentalista: ataques y reglas de justicia (pelea de 75 s)")
	var fis: SubjectData = load("res://resources/subjects/fisica.tres")
	var a := _make_room(fis.boss_template.layout, RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.global_position = Vector2(320, 250)
	player.health.set_max_health(9999)
	# Semilla fija para el jefe: la pelea es igual en cada ejecución (antes era al azar
	# y algunas comprobaciones de «usa todos sus ataques» fallaban de vez en cuando).
	var boss_rng := RandomNumberGenerator.new()
	boss_rng.seed = 1234
	room.start(player, false, [], boss_rng, fis.boss_scene)
	var boss: ElExperimentalista = room.get_boss()
	_check(boss != null and boss.health.max_health == 100, "Aparece El Experimentalista con 100 de vida")
	await _seconds(2.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var move_left := 0.0
	var overlap := 0
	var max_wells := 0
	var max_push := 0.0
	var phases := {1: true}
	var inverted_seen := false
	for frame in int(75.0 * 60):
		await physics_frame
		move_left -= 1.0 / 60.0
		if move_left <= 0.0:
			move_left = 0.8
			player.global_position = room.get_random_floor_position(rng, Vector2.ZERO, 0.0)
		if boss.is_well_active() and boss.is_tilt_active():
			overlap += 1
		var wells := 0
		for c in room.effects.get_children():
			if c is GravityWell and not c.is_queued_for_deletion():
				wells += 1
				inverted_seen = inverted_seen or c.is_inverted()
		max_wells = maxi(max_wells, wells)
		max_push = maxf(max_push, player._push.length())
		player._push = Vector2.ZERO  # (el jugador de prueba no procesa física)
		if frame == 25 * 60:
			boss.take_hit(35, Vector2.ZERO)
		if frame == 50 * 60:
			boss.is_transitioning = false
			boss.take_hit(35, Vector2.ZERO)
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
	_check(overlap == 0 and max_wells <= 1, "Nunca hay un campo gravitacional y una inversión de la sala a la vez, ni dos campos")
	_check(max_push < PLAYER_SPEED * 0.6, "Ningún empuje llega a tu velocidad (máx. %.0f de %d px/s)" % [max_push, int(PLAYER_SPEED)])
	# Fase 3: el campo se invierte a mitad de efecto (inversión temporal).
	await _seconds(4.5)  # que termine lo que haya en curso
	boss._attack_left = 999.0
	boss._gravity_well()
	var w3 := boss.well
	await _seconds(w3.warn_time + 0.5)
	var pulls := not w3.is_inverted()
	await _seconds(1.3)
	_check(boss.phase == 3 and pulls and w3.is_inverted(), "En la fase 3 el campo gravitacional atrae y luego se invierte (inversión temporal)")
	# Golpe final de prueba: sin transición ni invulnerabilidad pendiente, para
	# que la comprobación mida la limpieza al morir y no el momento del golpe.
	var was_transitioning := boss.is_transitioning
	boss.is_transitioning = false
	boss.health._invulnerable_left = 0.0
	var killed := boss.take_hit(9999, Vector2.ZERO)
	await _frames(4)
	if not killed:
		print("    (aviso: el golpe final no entró; transición: %s)" % was_transitioning)
	var hazards := 0
	for c in room.effects.get_children():
		if (c is GravityWell or c is ArenaTilt) and not c.is_queued_for_deletion():
			hazards += 1
	var leftover: Array[String] = []
	for c in room.effects.get_children():
		if not c.is_queued_for_deletion():
			leftover.append(c.get_class() if c.get_script() == null else str(c.get_script().get_global_name()))
	_check(room.is_cleared and hazards == 0, "Al vencerlo se apagan sus campos y se abre la sala (sala abierta: %s, campos: %d, vivos: %d, efectos: %s)" % [room.is_cleared, hazards, room.get_alive_count(), str(leftover)])
	a.world.queue_free()
	await _frames(2)


## Con el jugador real (física e input simulados): caminando en contra de un
## empuje siempre avanzas.
func _test_pushes_always_escapable() -> void:
	print("\n10. Campos y gravedad: caminando en contra siempre escapas")
	var a := _make_room(_open_room())
	var player: Player = a.player
	player.health.set_max_health(9999)
	player.set_physics_process(true)
	var well: GravityWell = load("res://scenes/bosses/experimentalista/gravity_well.tscn").instantiate()
	well.target = player
	well.strength = 70.0
	well.position = Vector2(320, 160)
	a.room.effects.add_child(well)
	player.global_position = Vector2(290, 160)  # muy cerca del núcleo
	await _seconds(well.warn_time + 0.1)
	Input.action_press("move_left")
	await _seconds(1.0)
	Input.action_release("move_left")
	_check(player.global_position.x < 290.0 - 40.0, "Junto al núcleo, caminando hacia fuera te alejas (%.0f px en 1 s)" % (290.0 - player.global_position.x))
	well.queue_free()
	var tilt: ArenaTilt = load("res://scenes/bosses/experimentalista/arena_tilt.tscn").instantiate()
	tilt.direction = Vector2.RIGHT
	tilt.strength = 65.0
	tilt.target = player
	a.room.effects.add_child(tilt)
	player.global_position = Vector2(320, 160)
	await _seconds(tilt.warn_time + 0.1)
	Input.action_press("move_left")
	await _seconds(1.0)
	Input.action_release("move_left")
	_check(player.global_position.x < 320.0 - 30.0, "Con la sala inclinada a la derecha, caminando a la izquierda avanzas")
	# Aunque se sumaran varios empujes, el total se limita al 60 % de tu velocidad.
	player.add_push(Vector2(500, 0))
	player.add_push(Vector2(500, 0))
	_check(player.get_push().length() <= PLAYER_SPEED * Player.MAX_PUSH_RATIO + 0.01, "El empuje total se limita al 60 % de tu velocidad")
	a.world.queue_free()
	await _frames(2)


func _test_flasks_escapable() -> void:
	print("\n11. Matraces: la marca avisa dónde caen")
	var fis: SubjectData = load("res://resources/subjects/fisica.tres")
	var hits := [0]
	var launched := 0
	for phase in [1, 2, 3]:
		var a := _make_room(_open_room(), RoomData.Type.BOSS)
		var player: Player = a.player
		player.health.set_max_health(9999)
		player.health.damaged.connect(func(_n: int) -> void: hits[0] += 1)
		player.global_position = Vector2(320, 220)
		var boss: ElExperimentalista = _spawn_boss(a, fis.boss_scene, Vector2(320, 80))
		await _frames(3)
		boss._attack_left = 999.0
		boss.phase = phase
		for rep in 3:
			player.global_position = Vector2(200 + rep * 120, 220)
			var first := boss.flask_log.size()
			boss._flasks()
			var targets: Array[Vector2] = []
			for i in range(first, boss.flask_log.size()):
				targets.append(boss.flask_log[i]["to"])
			launched += targets.size()
			# Bot: busca el punto libre más cercano (fuera de todas las marcas) y va hacia él.
			var safe := _nearest_safe(player.global_position, targets, 28.0 + 6.0 + 4.0)
			var flight: float = boss.flask_log.back()["flight"]
			_check_reach(safe, player.global_position, flight)
			for f in int((flight + 0.5) * 60):
				await physics_frame
				boss._attack_left = 999.0
				player.global_position = player.global_position.move_toward(safe, PLAYER_SPEED / 60.0)
		a.world.queue_free()
		await _frames(2)
	_check(hits[0] == 0, "%d matraces (fases 1 a 3): 0 golpes si sales de las marcas" % launched)
	_check(_reach_ok, "En todos los casos el punto seguro se alcanza antes de que caigan")
	# Si te quedas quieto en la marca, sí hace daño.
	var a2 := _make_room(_open_room())
	var p2: Player = a2.player
	p2.global_position = Vector2(300, 200)
	var flask: FlaskLob = load("res://scenes/bosses/experimentalista/flask_lob.tscn").instantiate()
	flask.from = Vector2(320, 80)
	flask.to = Vector2(300, 200)
	flask.target = p2
	a2.room.effects.add_child(flask)
	var hp := p2.health.current_health
	await _seconds(1.3)
	_check(p2.health.current_health < hp, "Si te quedas en la marca, el matraz te alcanza")
	a2.world.queue_free()
	await _frames(2)


var _reach_ok := true


func _check_reach(safe: Vector2, from: Vector2, flight: float) -> void:
	if from.distance_to(safe) / PLAYER_SPEED > flight:
		_reach_ok = false


func _nearest_safe(from: Vector2, targets: Array[Vector2], clearance: float) -> Vector2:
	var best := from
	var best_d := INF
	for r in range(0, 140, 4):
		for k in 32:
			var p := from + Vector2.RIGHT.rotated(TAU * k / 32.0) * r
			if not Rect2(48, 48, 544, 224).has_point(p):
				continue
			var ok := true
			for t in targets:
				ok = ok and p.distance_to(t) > clearance
			if ok and r < best_d:
				best_d = r
				best = p
		if best_d < INF:
			break
	return best


func _test_charged_shots() -> void:
	print("\n12. Partículas cargadas: curvan y luego siguen rectas")
	var a := _make_room(_open_room())
	var shot_pos: ChargedShot = load("res://scenes/bosses/experimentalista/charged_shot.tscn").instantiate()
	shot_pos.charge = 1
	shot_pos.setup(Vector2.DOWN, 90.0, 1, 1000.0)
	shot_pos.position = Vector2(200, 60)
	var shot_neg: ChargedShot = load("res://scenes/bosses/experimentalista/charged_shot.tscn").instantiate()
	shot_neg.charge = -1
	shot_neg.setup(Vector2.DOWN, 90.0, 1, 1000.0)
	shot_neg.position = Vector2(400, 60)
	a.room.effects.add_child(shot_pos)
	a.room.effects.add_child(shot_neg)
	await _seconds(0.6)
	_check(shot_pos.direction.x < -0.1 and shot_neg.direction.x > 0.1, "Las positivas curvan hacia un lado y las negativas hacia el otro")
	await _seconds(0.8)
	var d1 := shot_pos.direction
	await _seconds(0.5)
	_check(d1.is_equal_approx(shot_pos.direction), "Pasado el tramo curvo, siguen en línea recta (no dan vueltas)")
	a.world.queue_free()
	await _frames(2)


# --- 13. Enemigos nuevos -------------------------------------------------------------------------

func _test_new_enemies() -> void:
	print("\n13. Enemigos nuevos")
	var a := _make_room(_open_room())
	var player: Player = a.player
	player.health.set_max_health(999)
	player.global_position = Vector2(100, 160)
	var data: EnemyCorruptData = load("res://scenes/enemies/dato_corrupto.tscn").instantiate()
	# Cerca de una esquina: cualquier diagonal choca con una pared antes de 8 s
	# (en el centro, si va y viene hacia ti, podía no tocar ninguna: prueba inestable).
	data.position = Vector2(590, 60)
	var data_rng := RandomNumberGenerator.new()
	data_rng.seed = 7
	data.setup(player, a.room, data_rng)
	a.room._register_enemy(data, false)
	var diagonal := true
	var glitched := false
	for f in int(8.0 * 60):
		await physics_frame
		if data.is_active and not data.is_glitching and data.velocity.length() > 10.0:
			diagonal = diagonal and absf(absf(data.velocity.x) - absf(data.velocity.y)) < 2.0
		glitched = glitched or data.is_glitching
	_check(data.bounces > 0 and diagonal, "Dato corrupto se mueve en diagonal y rebota en las paredes (%d rebotes)" % data.bounces)
	_check(glitched, "…y cada cierto tiempo se detiene a «corromperse» antes de cambiar de rumbo")
	data.die(true)
	var particle: EnemyChargedParticle = load("res://scenes/enemies/particula_cargada.tscn").instantiate()
	particle.position = Vector2(520, 160)
	particle.setup(player, a.room, RandomNumberGenerator.new())
	a.room._register_enemy(particle, false)
	await _seconds(0.9)
	var start_d := particle.global_position.distance_to(player.global_position)
	var curved := false
	for f in int(3.0 * 60):
		await physics_frame
		var to := particle.global_position.direction_to(player.global_position)
		if particle.velocity.length() > 10.0:
			curved = curved or absf(particle.velocity.normalized().dot(to)) < 0.8
	_check(curved and particle.flips >= 1, "Partícula cargada avanza en curva e invierte su carga (%d cambios)" % particle.flips)
	_check(particle.global_position.distance_to(player.global_position) < start_d - 60.0, "…y se acerca en espiral")
	a.world.queue_free()
	await _frames(2)


# --- 14. Recompensas -------------------------------------------------------------------------------

func _test_rewards() -> void:
	print("\n14. Clave primaria y Partícula inestable")
	var a := _make_room(_open_room())
	var player: Player = a.player
	player.global_position = Vector2(100, 160)
	var speed := player.stats.get_value(&"move_speed")
	player.add_item(load("res://resources/items/clave_primaria.tres"))
	_check(is_equal_approx(player.stats.get_value(&"move_speed"), speed + 15.0) and player.stats.get_value(&"pierce") == 1.0,
			"Clave primaria: +15 de velocidad y los disparos atraviesan 1 enemigo")
	var first := _still_enemy(a, Vector2(180, 160))
	var second := _still_enemy(a, Vector2(230, 160))
	await _seconds(1.0)
	var hp1 := first.health.current_health
	var hp2 := second.health.current_health
	player.shoot(Vector2.RIGHT)
	await _seconds(0.6)
	_check(first.health.current_health < hp1 and second.health.current_health < hp2, "Un disparo atraviesa al primero y daña también al segundo")
	first.die(true)
	second.die(true)
	await _frames(2)
	player.add_item(load("res://resources/items/particula_inestable.tres"))
	_check(is_equal_approx(player.stats.get_value(&"explode_chance"), 0.25), "Partícula inestable: 25 % de probabilidad de explotar al impactar")
	player.stats.add_modifier(&"prueba", &"explode_chance", 1.0)  # forzar la explosión en la prueba
	player.stats.add_modifier(&"prueba", &"pierce", -1.0)
	var main := _still_enemy(a, Vector2(200, 160))
	var near := _still_enemy(a, Vector2(205, 185))  # fuera de la línea de tiro, a menos de 36 px del impacto
	await _seconds(1.0)
	var hp_near := near.health.current_health
	player.shoot(Vector2.RIGHT)
	for c in a.world.get_children():  # forzar la explosión (la probabilidad máxima es 60 %)
		if c is Projectile and not c is HomingProjectile:
			c.explode_chance = 1.0
	await _seconds(0.5)
	_check(near.health.current_health < hp_near, "La explosión daña a un enemigo cercano que no estaba en la línea de tiro")
	a.world.queue_free()
	await _frames(2)


func _still_enemy(a: Dictionary, pos: Vector2) -> Enemy:
	var enemy: Enemy = load("res://scenes/enemies/trabajo_pendiente.tscn").instantiate()
	enemy.position = pos
	enemy.move_speed = 0.0
	enemy.knockback_force = 0.0
	enemy.setup(a.player, a.room, RandomNumberGenerator.new())
	a.room._register_enemy(enemy, false)
	return enemy


# --- Utilidades -------------------------------------------------------------------------------

## La parte 6B se prueba con su semestre de 4 materias, sin Redes ni la
## Evaluación definitiva (llegaron en la 6C).
func _pin_6b(game: Game) -> void:
	var list: Array[SubjectData] = []
	for n in ["matematicas", "programacion", "bases_de_datos", "fisica"]:
		list.append(load("res://resources/subjects/%s.tres" % n))
	game.subjects = list
	game.final_exam = null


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


## Llega al jefe del bloque actual, lo vence y recoge la recompensa.
## Devuelve la vida del jefe y la de su escena original.
func _clear_block(game: Game) -> Dictionary:
	var path := game.layout.find_path(game.current_cell, game.layout.boss_cell)
	for i in range(1, path.size()):
		await _walk(game, path[i] - path[i - 1])
		if game.room.data.type != RoomData.Type.BOSS:
			await _kill_all(game)
	await _seconds(2.8)
	var boss: Boss = game.room.get_boss()
	var base: int = (load(boss.scene_file_path) as PackedScene).instantiate().get_node("HealthComponent").max_health
	var info := {"boss_hp": boss.health.max_health, "boss_base": base}
	boss.is_transitioning = false
	boss.take_hit(99999, Vector2.ZERO)
	await _frames(6)
	game.player.global_position = Game.BOSS_REWARD_POSITION
	await _frames(4)
	return info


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
