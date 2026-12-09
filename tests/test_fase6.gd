extends SceneTree
## Prueba automática de la Fase 6 (parte A): semestre con varias materias en
## orden aleatorio y la materia Programación con El Arquitecto.
## Criterio del GDD (Fase 6): una partida completa permite aprobar todas las
## materias. En esta parte: Matemáticas + Programación.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase6.gd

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


func _run() -> void:
	Pickup.require_interact = false  # Fase 7B: aquí los objetos se recogen al tocarlos, como antes
	print("\n=== Prueba Fase 6A: semestre y Programación ===")
	_test_data()
	await _test_semester_order()
	await _test_full_semester()
	await _test_defeat_in_second_block()
	await _test_arquitecto_attacks()
	await _test_code_wall_always_escapable()
	await _test_echo()
	await _test_new_enemies()
	await _test_nucleo_neuronal()
	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


# --- 1. Datos ------------------------------------------------------------------------

func _test_data() -> void:
	print("\n1. Datos de Programación")
	var prog: SubjectData = load("res://resources/subjects/programacion.tres")
	_check(prog.display_name == "Programación" and prog.boss_name == "El Edificio" and prog.boss_quote.contains("sistemas"),
			"Programación: El Edificio (antes El Arquitecto) con su frase")
	_check(prog.reward_item.id == &"nucleo_neuronal" and not prog.reward_item.in_pool,
			"Recompensa: Núcleo neuronal (solo se obtiene venciendo al jefe)")
	var valid := prog.boss_template.validate().is_empty() and prog.boss_template.layout.contains("B")
	for t in prog.extra_templates:
		valid = valid and t.validate().is_empty()
	_check(valid, "El aula del jefe y el Laboratorio de cómputo son plantillas válidas")
	_check(prog.extra_enemies.size() == 1 and prog.phase_messages.size() == 2,
			"Tiene enemigo propio (Robot de práctica) y mensajes para sus 2 cambios de fase")


# --- 2. Orden del semestre ----------------------------------------------------------------

func _test_semester_order() -> void:
	print("\n2. Orden aleatorio de las materias")
	var firsts := {}
	var same := true
	for seed_value in [3, 11, 42, 77, 123, 999]:
		var game: Game = load("res://scenes/main/game.tscn").instantiate()
		game.subjects = _subjects_6a()
		game.final_exam = null  # la Evaluación definitiva llegó en la 6C
		game.fixed_seed = seed_value
		root.add_child(game)
		await _frames(2)
		firsts[game.semester_order[0].display_name] = true
		var order_a := [game.semester_order[0], game.semester_order[1]]
		game.start_run()
		await _frames(2)
		same = same and order_a == [game.semester_order[0], game.semester_order[1]]
		if seed_value == 42:
			_check(game.semester_order.size() == 2 and game.hud.info_label.text.contains("(1/2)"),
					"El semestre tiene 2 materias y el HUD muestra el bloque (1/2)")
		game.queue_free()
		await _frames(2)
	_check(firsts.size() == 2, "Según la semilla, a veces empieza Matemáticas y a veces Programación")
	_check(same, "Misma semilla, mismo orden de materias")


# --- 3. Semestre completo -------------------------------------------------------------------

func _test_full_semester() -> void:
	print("\n3. Semestre completo: aprobar las 2 materias")
	var profile := ProfileStore.new()
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.subjects = _subjects_6a()
	game.final_exam = null  # la Evaluación definitiva llegó en la 6C
	game.profile = profile
	game.fixed_seed = 42
	root.add_child(game)
	await _frames(3)
	var first := game.subject
	var first_layout := game.layout.to_ascii()
	await _clear_block(game)
	_check(game.subject_results[first.display_name] == "APROBADA", "Al vencer al primer jefe, %s queda APROBADA" % first.display_name)
	var reward := first.reward_item
	game.player.credits = 7
	var hp: int = game.player.health.current_health
	game.player.global_position = game.room.block_exit.global_position
	await _seconds(1.2)
	_check(game.state == Game.State.PLAYING and game.block_index == 1 and game.subject != first,
			"Tocar la salida lleva al bloque 2 (%s), no al final" % game.subject.display_name)
	_check(game.layout.to_ascii() != first_layout and game.current_cell == game.layout.start_cell,
			"El bloque 2 tiene un mapa nuevo y empiezas en su sala inicial")
	_check(game.player.items.has(reward) and game.player.credits == 7 and game.player.health.current_health == hp,
			"Se conservan el morral, los créditos y la estabilidad")
	_check(game.hud.info_label.text.contains("(2/2)"), "El HUD muestra el bloque 2/2")
	# Dificultad por posición: enemigos con más vida en el bloque 2.
	var path := game.layout.find_path(game.layout.start_cell, game.layout.boss_cell)
	await _walk(game, path[1] - path[0])
	var scaled := true
	for e: Enemy in game.room.enemies.get_children():
		var base: int = (load(e.scene_file_path) as PackedScene).instantiate().get_node("HealthComponent").max_health
		scaled = scaled and e.health.max_health == ceili(base * 1.25)
	_check(game.room.enemies.get_child_count() > 0 and scaled, "En el bloque 2 los enemigos tienen +25 % de vida")
	await _kill_all(game)
	await _clear_block(game, true)
	game.player.global_position = game.room.block_exit.global_position
	await _frames(6)
	_check(game.state == Game.State.VICTORY and game.end_screen.title_label.text == "SEMESTRE APROBADO",
			"Tras aprobar las 2 materias: «SEMESTRE APROBADO»")
	var body := game.end_screen.body_label.text
	_check(body.contains("Matemáticas    —    APROBADA") and body.contains("Programación    —    APROBADA"),
			"La pantalla final lista cada materia como APROBADA")
	var expected := ProfileStore.credits_for_run(game.rooms_done(), 2)
	_check(profile.get_academic_credits() == expected and "Programación" in profile.data["approved_subjects"]
			and "Matemáticas" in profile.data["approved_subjects"],
			"El perfil suma +3 créditos por materia (total %d) y guarda las 2 aprobadas" % expected)
	game.queue_free()
	await _frames(2)


# --- 4. Derrota en el bloque 2 ----------------------------------------------------------------

func _test_defeat_in_second_block() -> void:
	print("\n4. Perder en el bloque 2")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.subjects = _subjects_6a()
	game.final_exam = null  # la Evaluación definitiva llegó en la 6C
	game.fixed_seed = 42
	root.add_child(game)
	await _frames(3)
	var first := game.subject
	await _clear_block(game)
	game.player.global_position = game.room.block_exit.global_position
	await _seconds(1.2)
	var second := game.subject
	game.player.health._invulnerable_left = 0.0
	game.player.take_hit(99)
	await _frames(3)
	var body := game.end_screen.body_label.text
	_check(game.state == Game.State.DEFEAT and body.contains(first.display_name + "    —    APROBADA")
			and body.contains(second.display_name + "    —    REPROBADA"),
			"Pantalla final: %s APROBADA y %s REPROBADA" % [first.display_name, second.display_name])
	_check(game.last_record["earned"] >= 3, "La materia aprobada da +3 créditos académicos aunque pierdas después")
	game.end_screen.restart_requested.emit()
	await _frames(3)
	_check(game.block_index == 0 and game.player.items.is_empty() and game.subject_results.values().count("PENDIENTE") == 2,
			"Reiniciar vuelve al bloque 1 con todo PENDIENTE y el morral vacío")
	game.queue_free()
	await _frames(2)


# --- 5. El Arquitecto -------------------------------------------------------------------------

func _test_arquitecto_attacks() -> void:
	print("\n5. El Arquitecto: ataques, aprendizaje y reglas de justicia")
	var prog: SubjectData = load("res://resources/subjects/programacion.tres")
	var a := _make_room(prog.boss_template.layout, RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.global_position = Vector2(320, 250)
	player.health.set_max_health(9999)
	# Semilla fija para el jefe: la pelea es igual en cada ejecución (antes era al azar
	# y algunas comprobaciones de «usa todos sus ataques» fallaban de vez en cuando).
	var boss_rng := RandomNumberGenerator.new()
	boss_rng.seed = 1234
	room.start(player, false, [], boss_rng, prog.boss_scene)
	var boss: ElArquitecto = room.get_boss()
	_check(boss != null and boss.health.max_health == 100, "Aparece El Arquitecto con 100 de vida")
	var violations := [0]
	boss.attack_started.connect(func(attack: String) -> void:
		if attack == "rafaga_binaria" and boss._wall_left > 0.0:
			violations[0] += 1
		if attack == "barrido_de_codigo" and (boss._wall_left > 0.0 or boss._ring_left > 0.0):
			violations[0] += 1)
	await _seconds(2.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var max_minions := 0
	var move_left := 0.0
	var phases_seen := {1: true}
	for frame in int(75.0 * 60):
		await physics_frame
		move_left -= 1.0 / 60.0
		if move_left <= 0.0:
			move_left = 0.8
			player.global_position = room.get_random_floor_position(rng, Vector2.ZERO, 0.0)
		max_minions = maxi(max_minions, boss.minion_count())
		if frame == 25 * 60:
			boss.take_hit(35, Vector2.ZERO)  # a fase 2
		if frame == 50 * 60:
			boss.is_transitioning = false
			boss.take_hit(35, Vector2.ZERO)  # a fase 3
		phases_seen[boss.phase] = true
	var used := {}
	for name in boss.attack_log:
		used[name] = true
	_check(used.size() == 4, "Usa sus 4 ataques: %s" % str(used.keys()))
	var repeated := false
	for i in range(1, boss.attack_log.size()):
		repeated = repeated or boss.attack_log[i] == boss.attack_log[i - 1]
	_check(not repeated, "Nunca repite el mismo ataque dos veces seguidas")
	_check(phases_seen.size() == 3, "Pasa por sus 3 fases (optimización v1, v2 y v3)")
	_check(violations[0] == 0, "Nunca lanza Ráfaga durante un Barrido ni Barrido durante otro ataque de área")
	_check(max_minions <= ElArquitecto.MAX_MINIONS and max_minions > 0, "Invoca ayudantes, nunca más de 3 a la vez (máx. visto: %d)" % max_minions)
	var reachable := true
	for w in boss.wall_log:
		reachable = reachable and absf(w["gap"] - w["player_x"]) <= w["max_dx"] + 0.01
	_check(boss.wall_log.size() >= 3 and reachable, "Cada Barrido deja el hueco a tu alcance (%d barridos)" % boss.wall_log.size())
	# Aprendizaje: el hueco va al tercio que menos usas (fase 2+).
	boss.zone_time.assign([0.0, 40.0, 40.0])
	player.global_position = Vector2(320, 250)
	boss._wall_left = 0.0
	boss._code_sweep()
	_check(boss.wall_log.back()["gap"] < 32.0 + 576.0 / 3.0, "Aprende: si casi nunca vas a la izquierda, el hueco aparece a la izquierda")
	# Al morir se lleva a sus invocados y la sala queda limpia.
	boss._summon()
	await _frames(5)
	boss.is_transitioning = false
	boss.take_hit(9999, Vector2.ZERO)
	await _frames(6)
	_check(room.get_alive_count() == 0 and room.is_cleared, "Al vencerlo desaparecen sus invocados y se abre la sala")
	a.world.queue_free()
	await _frames(2)


## Un "jugador" que, al ver el aviso, va en línea recta hacia el hueco a 130 px/s.
func _test_code_wall_always_escapable() -> void:
	print("\n6. El Barrido de código siempre se puede esquivar (bot que va al hueco)")
	var prog: SubjectData = load("res://resources/subjects/programacion.tres")
	var a := _make_room(_open_room(), RoomData.Type.BOSS)
	var room: Room = a.room
	var player: Player = a.player
	player.health.set_max_health(9999)
	var boss: ElArquitecto = prog.boss_scene.instantiate()
	boss.spawn_delay = 9999.0
	boss.position = Vector2(320, 80)
	boss.setup(player, room, RandomNumberGenerator.new())
	room._register_enemy(boss, false)
	var hits := [0]
	player.health.damaged.connect(func(_n: int) -> void: hits[0] += 1)
	var spots := [Vector2(48, 60), Vector2(592, 270), Vector2(48, 270), Vector2(592, 60), Vector2(320, 160), Vector2(100, 200)]
	var walls := 0
	for phase in [1, 2, 3]:
		boss.phase = phase
		boss.zone_time.assign([0.0, 30.0, 60.0] if phase > 1 else [0.0, 0.0, 0.0])
		for spot: Vector2 in spots:
			player.global_position = spot
			player.health._invulnerable_left = 0.0
			boss._code_sweep()
			walls += 1
			var gap: float = boss.wall_log.back()["gap"]
			var wall_time: float = 1.0 + 256.0 / boss.wall_speeds[phase - 1]
			for f in int((wall_time + 0.4) * 60):
				await physics_frame
				var x := move_toward(player.global_position.x, gap, PLAYER_SPEED / 60.0)
				player.global_position = Vector2(x, player.global_position.y)
				player.health._invulnerable_left = 0.0
	_check(hits[0] == 0, "%d barridos desde esquinas y bordes, en las 3 fases: 0 golpes si vas al hueco (golpes: %d)" % [walls, hits[0]])
	a.world.queue_free()
	await _frames(2)


func _test_echo() -> void:
	print("\n7. Copia digital: repite tu recorrido con retraso")
	var a := _make_room(_open_room())
	var player: Player = a.player
	player.global_position = Vector2(200, 160)
	var echo: DigitalEcho = load("res://scenes/bosses/el_arquitecto/digital_echo.tscn").instantiate()
	echo.target = player
	echo.position = player.global_position
	a.room.effects.add_child(echo)
	var hp := player.health.current_health
	await _seconds(0.7)
	_check(player.health.current_health == hp, "Durante el aviso es inofensiva aunque estés encima")
	var max_step := 0.0
	var last := echo.global_position
	var ok_moving := true
	for f in 120:  # el jugador corre en línea recta a 130 px/s
		player.global_position.x += PLAYER_SPEED / 60.0
		await physics_frame
		max_step = maxf(max_step, echo.global_position.distance_to(last))
		last = echo.global_position
		ok_moving = ok_moving and player.health.current_health == hp
	_check(ok_moving, "Si sigues moviéndote, no te alcanza")
	_check(max_step <= 150.0 / 60.0 + 0.01, "Nunca va más rápido que tú (paso máximo %.2f px)" % max_step)
	await _seconds(1.2)  # quieto: te alcanza
	_check(player.health.current_health < hp, "Si te quedas quieto, te alcanza y hace daño")
	a.world.queue_free()
	await _frames(2)


# --- 8. Enemigos nuevos -------------------------------------------------------------------------

func _test_new_enemies() -> void:
	print("\n8. Enemigos nuevos")
	var a := _make_room(_open_room())
	var player: Player = a.player
	player.health.set_max_health(999)
	player.global_position = Vector2(150, 160)
	var err: EnemyCompileError = load("res://scenes/enemies/error_de_compilacion.tscn").instantiate()
	err.position = Vector2(300, 160)
	err.setup(player, a.room, RandomNumberGenerator.new())
	a.room._register_enemy(err, false)
	var states := {}
	for f in int(7.0 * 60):
		await physics_frame
		states[err.state] = true
	_check(states.size() == 3 and err.shots_fired_total >= 3, "Error de compilación alterna compilar / aviso / ráfaga (%d tiros)" % err.shots_fired_total)
	err.die(true)
	var robot: EnemyRobot = load("res://scenes/enemies/robot_de_practica.tscn").instantiate()
	robot.position = Vector2(500, 260)
	robot.setup(player, a.room, RandomNumberGenerator.new())
	a.room._register_enemy(robot, false)
	await _seconds(1.0)
	var diagonal := false
	var start_distance := robot.global_position.distance_to(player.global_position)
	for f in int(3.0 * 60):
		await physics_frame
		diagonal = diagonal or (absf(robot.velocity.x) > 1.0 and absf(robot.velocity.y) > 1.0)
	_check(not diagonal, "Robot de práctica solo se mueve en horizontal o vertical")
	_check(robot.global_position.distance_to(player.global_position) < start_distance - 60.0, "…y aun así se acerca al jugador")
	a.world.queue_free()
	await _frames(2)


func _test_nucleo_neuronal() -> void:
	print("\n9. Núcleo neuronal")
	var a := _make_room(_open_room())
	var player: Player = a.player
	player.global_position = Vector2(150, 160)
	player.add_item(load("res://resources/items/nucleo_neuronal.tres"))
	var enemy: Enemy = load("res://scenes/enemies/trabajo_pendiente.tscn").instantiate()
	enemy.position = Vector2(300, 260)  # fuera de la línea de disparo
	enemy.move_speed = 0.0
	enemy.setup(player, a.room, RandomNumberGenerator.new())
	a.room._register_enemy(enemy, false)
	await _seconds(1.0)
	var hp := enemy.health.current_health
	var before: int = a.world.get_child_count()
	player.shoot(Vector2.RIGHT)
	var homing := 0
	for c in a.world.get_children():
		if c is HomingProjectile:
			homing += 1
	_check(a.world.get_child_count() - before == 2 and homing == 1, "Cada disparo suma un proyectil teledirigido")
	await _seconds(2.0)
	_check(enemy.health.current_health < hp, "El teledirigido gira y alcanza a un enemigo fuera de la línea de tiro")
	a.world.queue_free()
	await _frames(2)


# --- Utilidades -------------------------------------------------------------------------------

## La parte 6A se prueba con su semestre de 2 materias (desde la 6B hay más).
func _subjects_6a() -> Array[SubjectData]:
	var list: Array[SubjectData] = [load("res://resources/subjects/matematicas.tres"), load("res://resources/subjects/programacion.tres")]
	return list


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
func _clear_block(game: Game, already_moving: bool = false) -> void:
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
