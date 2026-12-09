extends SceneTree
## Prueba automática de la Fase 4: primer jefe (Matemáticas, El Retoño de Zeus).
## Criterio del GDD: es posible completar un bloque desde la sala inicial hasta
## la aprobación de la materia. Incluye también la búsqueda de caminos y los
## cambios de comportamiento pedidos tras la Fase 3.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase4.gd

## Muro de pupitres con un solo hueco abajo: en línea recta, el enemigo se atasca.
const WALL_LAYOUT := """####################
#.........D........#
#.........D........#
#.........D........#
#.........D........#
#.........D........#
#.........D........#
#.........D........#
#..................#
####################"""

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


func _spawn(room: Room, player: Player, path: String, pos: Vector2) -> Enemy:
	var enemy: Enemy = load(path).instantiate()
	enemy.position = pos
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	enemy.setup(player, room, rng)
	room._register_enemy(enemy, false)
	return enemy


func _cell_center(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) * 32, (y + 0.5) * 32)


func _run() -> void:
	Pickup.require_interact = false  # Fase 7B: aquí los objetos se recogen al tocarlos, como antes
	print("\n=== Prueba Fase 4: primer jefe ===")

	print("\n1. Búsqueda de caminos (los enemigos rodean obstáculos)")
	var a := _make_room(WALL_LAYOUT)
	var room: Room = a.room
	var player: Player = a.player
	var from := _cell_center(5, 2)
	var to := _cell_center(15, 2)
	player.global_position = to
	_check(not room.has_clear_line(from, to, 9.0), "El muro de pupitres bloquea la línea recta")
	var wp := room.get_next_waypoint(from, to, 9.0)
	_check(wp != to and room.has_clear_line(from, wp, 9.0) and wp.y > from.y,
			"El siguiente punto del camino rodea el muro por el hueco de abajo")
	var chaser := _spawn(room, player, "res://scenes/enemies/parcial_sorpresa.tscn", from)
	chaser.move_speed = 140.0
	chaser.contact_damage = 0
	var closest := INF
	for k in int(7.0 * 60):
		await physics_frame
		closest = minf(closest, chaser.global_position.distance_to(to))
	_check(closest < 25.0, "Con búsqueda de caminos rodea el muro y llega hasta el jugador")
	a.world.queue_free()
	a = _make_room(WALL_LAYOUT)
	a.player.global_position = to
	var dumb := _spawn(a.room, a.player, "res://scenes/enemies/parcial_sorpresa.tscn", from)
	dumb.move_speed = 140.0
	dumb.contact_damage = 0
	dumb.use_pathfinding = false
	var dumb_closest := INF
	for k in int(7.0 * 60):
		await physics_frame
		dumb_closest = minf(dumb_closest, dumb.global_position.distance_to(to))
	_check(dumb_closest > 150.0, "Sin búsqueda de caminos se queda atascado (comparación)")
	a.world.queue_free()

	print("\n2. Enemigos más diferenciados")
	a = _make_room(WALL_LAYOUT.replace("D", "."))
	a.player.global_position = Vector2(300, 160)
	var lunger: EnemyLunger = _spawn(a.room, a.player, "res://scenes/enemies/parcial_sorpresa.tscn", Vector2(200, 160))
	lunger.contact_damage = 0
	var saw_windup := false
	var max_speed := 0.0
	for i in 150:
		await physics_frame
		saw_windup = saw_windup or lunger.phase == EnemyLunger.Phase.WINDUP
		max_speed = maxf(max_speed, lunger.velocity.length())
	_check(saw_windup and lunger.lunges >= 1, "Parcial sorpresa se prepara (tiembla en rojo) y se lanza")
	_check(max_speed > 200.0, "Durante la embestida va mucho más rápido (%.0f px/s)" % max_speed)
	var heavy: EnemyHeavy = _spawn(a.room, a.player, "res://scenes/enemies/trabajo_pendiente.tscn", Vector2(500, 100))
	await _seconds(1.0)
	var slow := heavy.move_speed
	heavy.take_hit(6, Vector2.LEFT)
	_check(heavy.move_speed > slow + 30.0, "Trabajo pendiente se acelera al recibir daño (%.0f → %.0f)" % [slow, heavy.move_speed])
	a.world.queue_free()

	print("\n3. Datos de Matemáticas")
	var subject: SubjectData = load("res://resources/subjects/matematicas.tres")
	_check(subject.display_name == "Matemáticas" and subject.boss_name == "El Retoño de Zeus", "Materia y jefe con los nombres del GDD")
	_check(subject.boss_template.validate().is_empty(), "La plantilla del Aula de parciales es válida")
	_check(subject.reward_item.display_name == "Raíz del conocimiento" and subject.reward_item.stat == &"damage",
			"La recompensa es la Raíz del conocimiento (+daño)")
	var clipped := RetonoDeZeus.clip_segment(Vector2(0, 100), Vector2(700, 100), Rect2(32, 32, 576, 256))
	_check(clipped.size() == 2 and clipped[0] == Vector2(32, 100) and clipped[1] == Vector2(608, 100),
			"Los rayos se recortan al interior de la sala")

	print("\n4. Peligros del jefe")
	a = _make_room(WALL_LAYOUT.replace("D", "."))
	a.player.global_position = Vector2(200, 104)
	var line: LightningLine = load("res://scenes/bosses/retono_de_zeus/lightning_line.tscn").instantiate()
	line.from = Vector2(100, 100)
	line.to = Vector2(300, 100)
	line.target = a.player
	a.room.effects.add_child(line)
	var line2: LightningLine = load("res://scenes/bosses/retono_de_zeus/lightning_line.tscn").instantiate()
	line2.from = Vector2(100, 200)
	line2.to = Vector2(300, 200)
	line2.target = a.player
	a.room.effects.add_child(line2)
	await _seconds(0.5)
	_check(a.player.health.current_health == 6, "Durante el aviso el rayo no hace daño")
	await _seconds(0.6)
	_check(line.has_hit and not line2.has_hit and a.player.health.current_health == 5,
			"El rayo daña solo si estás sobre la línea")
	a.player.health._invulnerable_left = 0.0
	var spike: RootSpike = load("res://scenes/bosses/retono_de_zeus/root_spike.tscn").instantiate()
	spike.position = a.player.global_position
	spike.target = a.player
	a.room.effects.add_child(spike)
	var far_spike: RootSpike = load("res://scenes/bosses/retono_de_zeus/root_spike.tscn").instantiate()
	far_spike.position = Vector2(500, 200)
	far_spike.target = a.player
	a.room.effects.add_child(far_spike)
	await _seconds(1.0)
	_check(spike.has_erupted and a.player.health.current_health == 4, "La raíz daña al brotar debajo del jugador")
	_check(not spike.is_solid, "No se vuelve sólida mientras el jugador está encima (no lo atrapa)")
	_check(far_spike.is_solid, "Lejos del jugador, la raíz queda como obstáculo sólido")
	a.player.global_position = Vector2(400, 260)
	await _frames(3)
	_check(spike.is_solid, "Cuando el jugador se aparta, la raíz se vuelve sólida")
	a.world.queue_free()

	print("\n5. El Retoño de Zeus en combate")
	a = _make_room(subject.boss_template.layout, RoomData.Type.BOSS)
	player = a.player
	room = a.room
	player.global_position = Vector2(320, 250)
	player.health.set_max_health(999)  # para observar todos los ataques sin morir
	# Semilla fija para el jefe: la pelea es igual en cada ejecución (antes era al azar
	# y algunas comprobaciones de «usa todos sus ataques» fallaban de vez en cuando).
	var boss_rng := RandomNumberGenerator.new()
	boss_rng.seed = 1234
	room.start(player, false, [], boss_rng, subject.boss_scene)
	var boss: RetonoDeZeus = room.get_boss()
	_check(boss != null and boss.health.max_health == 90, "Aparece el jefe con 90 de vida")
	await _seconds(1.0)
	_check(not boss.is_active and not boss.take_hit(1), "Durante su presentación no recibe daño")
	var seen := {}
	var hp_start := player.health.current_health
	for i in int(24.0 * 60):
		await physics_frame
		for c in room.effects.get_children():
			seen[c.get_script().get_global_name()] = true
	var attacks := {}
	for name in boss.attack_log:
		attacks[name] = true
	_check(attacks.size() == 4, "Usa sus 4 ataques en fase 1: %s" % str(attacks.keys()))
	var repeated := false
	for i in range(1, boss.attack_log.size()):
		repeated = repeated or boss.attack_log[i] == boss.attack_log[i - 1]
	_check(not repeated, "Nunca repite el mismo ataque dos veces seguidas")
	_check(seen.has("SineProjectile") and seen.has("LightningLine") and seen.has("RootSpike"),
			"Crea proyectiles senoidales, rayos y raíces")
	_check(player.health.current_health < hp_start, "Sus ataques dañan al jugador quieto (%d golpes)" % (hp_start - player.health.current_health))
	_check(boss.phase == 1, "Sigue en fase 1 con la vida completa")
	boss.take_hit(46, Vector2.ZERO)
	await _frames(2)
	_check(boss.phase == 2 and boss.is_transitioning, "Al 50 % pasa a la fase 2 (Tormenta eléctrica)")
	_check(not boss.take_hit(1), "Es invulnerable durante la transición")
	var storm_seen := false
	for i in int(6.0 * 60):  # Fase 5: la tormenta se pausa durante los patrones de rayos
		await physics_frame
		for c in room.effects.get_children():
			storm_seen = storm_seen or c is LightningStrike
	_check(storm_seen, "En fase 2 caen rayos continuamente cerca del jugador")
	a.world.queue_free()
	await _frames(2)

	print("\n6. Bloque completo: de la sala inicial a «Materia aprobada» (semilla 42)")
	var game: Game = load("res://scenes/main/game.tscn").instantiate()
	game.fixed_seed = 42
	game.subjects = []  # Fase 6: semestre de una sola materia (Matemáticas), como en fases anteriores
	root.add_child(game)
	await _frames(3)
	_check(game.hud.info_label.text.contains("MATEMÁTICAS"), "El HUD muestra la materia (Fase 8A: solo la materia)")
	var route := game.layout.find_path(game.layout.start_cell, game.layout.boss_cell)
	for i in range(1, route.size()):
		await _walk(game, route[i] - route[i - 1])
		if game.room.data.type != RoomData.Type.BOSS:
			await _kill_all(game)
	_check(game.room.data.type == RoomData.Type.BOSS and game.room.get_boss() is RetonoDeZeus,
			"En el Aula de parciales está El Retoño de Zeus")
	_check(game.vs_screen.visible and game.vs_screen.boss_name == "EL RETOÑO DE ZEUS",
			"Se muestra la presentación «VS» del jefe con su nombre (Fase 5)")
	_check(game.hud.boss_bar.visible, "Se muestra la barra de vida del jefe")
	var closed := true
	for door: Door in game.room.doors.get_children():
		closed = closed and not door.is_open
	_check(closed, "La puerta se cierra durante el parcial")
	await _seconds(2.7)
	var zeus: Boss = game.room.get_boss()
	_check(zeus.is_active, "Tras la presentación el jefe empieza a atacar")
	zeus.take_hit(30, Vector2.ZERO)
	await _frames(2)
	_check(is_equal_approx(game.hud.boss_bar_fill.size.x, game.hud.BOSS_BAR_WIDTH * 60.0 / 90.0),
			"La barra de vida baja con el daño")
	game.player.health.set_max_health(999)
	await _seconds(2.0)
	zeus.is_transitioning = false
	zeus.take_hit(999, Vector2.ZERO)
	await _frames(4)
	_check(game.room.is_cleared and game.subject_approved, "Al derrotarlo se aprueba la materia")
	_check(not game.hud.boss_bar.visible, "Se oculta la barra del jefe")
	var hazards_left := 0
	for c in game.room.effects.get_children():
		if not c is Pickup:
			hazards_left += 1
	_check(hazards_left == 0, "Desaparecen los rayos, raíces y proyectiles")
	_check(game.room.has_reward() and game.room.block_exit.visible, "Aparecen la recompensa y la salida")
	game.player.global_position = Game.BOSS_REWARD_POSITION
	await _frames(4)
	_check(game.player.items.size() == 1 and game.player.stats.get_value(&"damage") == 2.0,
			"La Raíz del conocimiento entra al morral y sube el daño a 2")
	game.player.global_position = game.room.block_exit.global_position
	await _frames(4)
	_check(game.state == Game.State.VICTORY and game.end_screen.title_label.text == "MATERIA APROBADA",
			"Tocar la salida muestra «MATERIA APROBADA»")
	_check(game.end_screen.body_label.text.contains("Matemáticas") and game.end_screen.body_label.text.contains("Raíz del conocimiento"),
			"El historial muestra la materia y la recompensa")

	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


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
