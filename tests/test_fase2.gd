extends SceneTree
## Prueba automática de la Fase 2: generación procedural.
## Criterio del GDD: mapas conectados, reproducibles por semilla, sin salas obligatorias inaccesibles.
## Ejecutar desde la carpeta del proyecto:
##   godot --headless --path . -s res://tests/test_fase2.gd

const SEEDS_TO_TEST := 2000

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


func _new_generator() -> FloorGenerator:
	var gen := FloorGenerator.new()
	gen.min_rooms = 5
	gen.max_rooms = 8
	gen.combat_variants = 4
	return gen


func _run() -> void:
	Pickup.require_interact = false  # Fase 7B: aquí los objetos se recogen al tocarlos, como antes
	print("\n=== Prueba Fase 2: generación procedural ===")

	print("\n1. Plantillas de habitación")
	var game_scene: PackedScene = load("res://scenes/main/game.tscn")
	var probe: Game = game_scene.instantiate()
	var templates := probe.room_templates
	probe.free()
	_check(templates.size() == 8, "La partida tiene 8 plantillas asignadas (Fase 5: + Biblioteca y Cafetería)")
	var counts := {}
	for t: RoomTemplate in templates:
		counts[t.room_type] = counts.get(t.room_type, 0) + 1
		var errors := t.validate()
		_check(errors.is_empty(), "Plantilla válida: %s %s" % [t.display_name, "" if errors.is_empty() else str(errors)])
	_check(counts.get(RoomData.Type.START, 0) >= 1 and counts.get(RoomData.Type.COMBAT, 0) >= 1
			and counts.get(RoomData.Type.BOSS, 0) >= 1, "Hay plantillas de inicio, combate y jefe")

	print("\n2. Generador con %d semillas" % SEEDS_TO_TEST)
	var invalid := 0
	var fallbacks := 0
	var not_reproducible := 0
	var distinct := {}
	var size_hist := {}
	var min_boss_dist := 99
	for s in range(1, SEEDS_TO_TEST + 1):
		var layout := _new_generator().generate(s)
		var errors := layout.validate(5, 8)
		if not errors.is_empty():
			invalid += 1
			if invalid <= 3:
				print("    semilla %d: %s" % [s, errors])
		if layout.used_fallback:
			fallbacks += 1
		var again := _new_generator().generate(s)
		if again.to_ascii() != layout.to_ascii():
			not_reproducible += 1
		distinct[layout.to_ascii()] = true
		size_hist[layout.room_count()] = size_hist.get(layout.room_count(), 0) + 1
		min_boss_dist = mini(min_boss_dist, layout.compute_distances()[layout.boss_cell])
	_check(invalid == 0, "Todas las semillas producen mapas válidos (conectados, puertas bidireccionales, jefe en un extremo)")
	_check(not_reproducible == 0, "La misma semilla produce exactamente el mismo mapa")
	_check(distinct.size() > SEEDS_TO_TEST * 0.5,
			"Hay variedad: %d mapas distintos de %d semillas" % [distinct.size(), SEEDS_TO_TEST])
	_check(min_boss_dist >= 2, "La sala del jefe nunca está al lado del inicio (distancia mínima: %d)" % min_boss_dist)
	print("    Salas por bloque (cantidad: veces): ", size_hist)
	print("    Mapas que usaron la alternativa lineal: %d" % fallbacks)
	print("    Ejemplo, semilla 42:\n" + _new_generator().generate(42).to_ascii().indent("      "))

	print("\n3. Recorrido real dentro del juego (semilla 42)")
	var game: Game = game_scene.instantiate()
	game.fixed_seed = 42
	game.subjects = []  # Fase 6: semestre de una sola materia (Matemáticas), como en fases anteriores
	root.add_child(game)
	await _frames(3)
	var layout := game.layout
	_check(game.current_cell == layout.start_cell, "Se empieza en la sala inicial")
	_check(game.room.is_cleared and game.room.get_alive_count() == 0, "La sala inicial no tiene enemigos")
	var start_doors_ok := true
	for door: Door in game.room.doors.get_children():
		start_doors_ok = start_doors_ok and door.is_open
	_check(start_doors_ok and game.room.doors.get_child_count() == layout.get_room(layout.start_cell).connections.size(),
			"La sala inicial tiene una puerta abierta por cada conexión")
	_check(game.hud.minimap.get_known_cells().size() == 1 + layout.get_room(layout.start_cell).connections.size(),
			"El minimapa muestra la sala inicial y sus vecinas")

	var path := layout.find_path(layout.start_cell, layout.boss_cell)
	_check(path.size() >= 3, "Existe ruta del inicio al jefe (%d salas)" % path.size())
	var walk_ok := true
	var doors_closed_on_entry := true
	for i in range(1, path.size()):
		var dir: Vector2i = path[i] - path[i - 1]
		if not await _walk_through(game, dir):
			walk_ok = false
			break
		if game.current_cell != path[i]:
			walk_ok = false
			break
		if game.room.get_alive_count() > 0:
			for door: Door in game.room.doors.get_children():
				doors_closed_on_entry = doors_closed_on_entry and not door.is_open
			await _kill_all(game)
		if i == 1:
			# Volver atrás y regresar: la sala limpia no debe repoblarse.
			var first_cell := game.current_cell
			await _walk_through(game, -dir)
			await _walk_through(game, dir)
			_check(game.current_cell == first_cell and game.room.get_alive_count() == 0 and game.room.is_cleared,
					"Volver a una sala ya limpia no hace reaparecer enemigos")
	_check(walk_ok, "Se recorre la ruta cruzando puertas reales hasta el Aula de parciales")
	_check(doors_closed_on_entry, "Al entrar a una sala con enemigos, sus puertas se cierran")
	_check(game.room.data.type == RoomData.Type.BOSS, "La última sala es el Aula de parciales")
	_check(game.room.is_cleared and game.room.block_exit.visible, "Al limpiar el aula aparece la salida del bloque")
	game.player.global_position = game.room.block_exit.global_position
	await _frames(4)
	_check(game.state == Game.State.VICTORY and game.end_screen.visible, "Tocar la salida da 'BLOQUE APROBADO'")
	_check(game.hud.minimap.get_known_cells().size() >= path.size(), "El minimapa registra las salas visitadas")

	print("\n4. Reinicio con semilla fija = mismo mapa")
	var ascii_before := game.layout.to_ascii()
	game.end_screen.restart_requested.emit()
	await _frames(3)
	_check(game.attempt == 2 and game.layout.to_ascii() == ascii_before and game.cleared_cells.is_empty(),
			"Intento 2: mismo mapa y salas sin limpiar")

	print("\nResultado: %d/%d comprobaciones correctas" % [_checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)


## Coloca al jugador en la salida de la puerta indicada y espera la transición.
func _walk_through(game: Game, dir: Vector2i) -> bool:
	var door: Door = game.room.get_door(dir)
	if door == null or not door.is_open:
		return false
	game.player.global_position = door.to_global(Vector2(0, -6))
	await _frames(45)
	return not game.is_transitioning


func _kill_all(game: Game) -> void:
	# Varias pasadas: los bugs se dividen al morir.
	for pass_i in 5:
		for e: Enemy in game.room.enemies.get_children():
			e.is_active = true
			e.is_tangible = true
			e.take_hit(999, Vector2.RIGHT)
		await _frames(3)
		if game.room.get_alive_count() == 0:
			return
