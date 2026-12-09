class_name NodoMaestro
extends Boss
## El Nodo Maestro (Redes, GDD 6.5): entidad que controla todas las
## conexiones de la universidad. Ninguna información entra o sale sin su
## autorización.
##
## Ataques (siempre con aviso; nunca repite el mismo dos veces seguidas):
##   - Invocar nodos: routers que se pueden destruir (máximo 4). Mientras
##     quede alguno, el jefe recibe la mitad de daño (cortafuegos).
##   - Rayos entre nodos: enlaces que parpadean y luego se electrifican.
##     Si destruyes un nodo durante el aviso, sus enlaces se caen.
##   - Transmisión: paquetes que recorren la ruta de nodo en nodo.
##   - Zonas de desconexión: círculos de «sin señal» que dañan al activarse.
##
## Fase 7B (era demasiado fácil):
##   - Ataca más seguido y se mueve más rápido.
##   - Sus nodos disparan (con aviso: se encienden en rojo antes).
##   - Desde la fase 2, su núcleo «late»: suelta anillos de proyectiles lentos.
##   - Más zonas de desconexión y más paquetes por transmisión.
##
## Reglas de justicia:
##   - Nunca hay rayos y zonas de desconexión al mismo tiempo.
##   - Los paquetes son más lentos que tú y su ruta se ve desde antes.
##   - Las zonas avisan 1 s; la más lejana del borde está a 34 px de salir.
##   - Los nodos aparecen lejos de ti y nunca hacen daño por contacto.

const NET_NODE := preload("res://scenes/enemies/nodo_de_red.tscn")
const LINK_BEAM := preload("res://scenes/bosses/nodo_maestro/link_beam.tscn")
const PACKET_ROUTE := preload("res://scenes/bosses/nodo_maestro/packet_route.tscn")
const DISCONNECT_ZONE := preload("res://scenes/bosses/nodo_maestro/disconnect_zone.tscn")

const ATTACKS: Array[String] = ["invocar_nodos", "rayos_entre_nodos", "transmision", "zonas_de_desconexion"]
const INNER := Rect2(32, 32, 576, 256)
const MAX_NODES := 4

@export var attack_intervals: Array[float] = [1.9, 1.6, 1.3]
## Latido del núcleo (fase 2+): segundos entre anillos. 0 = desactivado.
@export var pulse_interval: float = 2.8
@export var pulse_count: int = 10
@export var pulse_speed: float = 80.0
@export var move_speed_limit: float = 55.0
@export var packet_speed: float = 120.0

## Daño que el cortafuegos evitó (para pruebas).
var blocked_damage: int = 0
var _attack_left: float = 1.2
var _last_attack: String = ""
var _beams_left: float = 0.0
var _zones_left: float = 0.0
var _goal: Vector2 = Vector2.ZERO
var _goal_left: float = 0.0
var _pulse_left: float = 2.0

@onready var firewall: Line2D = $Firewall
@onready var core: Polygon2D = $Visual/Core
@onready var ring: Node2D = $Visual/Ring


func _ready() -> void:
	super._ready()
	var pts := PackedVector2Array()
	for i in 25:
		pts.append(Vector2.RIGHT.rotated(TAU * i / 24.0) * 34.0)
	firewall.points = pts


func _on_activated() -> void:
	_goal = position


func get_nodes() -> Array[EnemyNetNode]:
	var result: Array[EnemyNetNode] = []
	if arena == null:
		return result
	for child in arena.enemies.get_children():
		if child is EnemyNetNode and not child.health.is_dead and not child.is_queued_for_deletion():
			result.append(child)
	return result


func beams_active() -> bool:
	return _beams_left > 0.0


func zones_active() -> bool:
	return _zones_left > 0.0


func _desired_velocity(delta: float) -> Vector2:
	if is_transitioning:
		return Vector2.ZERO
	_goal_left -= delta
	if _goal_left <= 0.0:
		_goal_left = 3.2
		_goal = Vector2(rng.randf_range(200.0, 440.0), rng.randf_range(80.0, 110.0))
	return (_goal - position).limit_length(move_speed_limit)


func _boss_process(delta: float) -> void:
	ring.rotation += delta * (0.6 + 0.6 * phase)
	firewall.visible = not get_nodes().is_empty()
	firewall.rotation -= delta
	_beams_left = maxf(_beams_left - delta, 0.0)
	_zones_left = maxf(_zones_left - delta, 0.0)
	if phase >= 2 and pulse_interval > 0.0 and not is_transitioning:
		_pulse_left -= delta
		if _pulse_left <= 0.0:
			_pulse_left = pulse_interval
			_pulse()
	_attack_left -= delta
	if _attack_left <= 0.0:
		if _choose_attack():
			_attack_left = attack_intervals[clampi(phase - 1, 0, attack_intervals.size() - 1)]
		else:
			_attack_left = 0.4


func _on_phase_changed(new_phase: int) -> void:
	core.color = Color(1.0, 0.75, 0.3) if new_phase == 2 else Color(1.0, 0.3, 0.4)
	_attack_left = 1.0


## Cortafuegos: con nodos en pie, recibe la mitad de daño (mínimo 1).
func take_hit(amount: int, from_direction: Vector2 = Vector2.ZERO) -> bool:
	if amount > 1 and not get_nodes().is_empty():
		var reduced := maxi(1, amount / 2)
		blocked_damage += amount - reduced
		amount = reduced
	return super.take_hit(amount, from_direction)


func _on_death() -> void:
	super._on_death()  # Fase 8D: animación de derrota
	if arena and arena.has_method("kill_other_enemies"):
		arena.kill_other_enemies.call_deferred(self)


## Devuelve false si ahora mismo ningún ataque cumple las reglas.
func _choose_attack() -> bool:
	var options := ATTACKS.duplicate()
	options.erase(_last_attack)
	var node_count := get_nodes().size()
	if node_count >= MAX_NODES:
		options.erase("invocar_nodos")
	if node_count == 0:
		options.erase("rayos_entre_nodos")
		options.erase("transmision")
	if zones_active():  # justicia: nunca rayos y zonas a la vez
		options.erase("rayos_entre_nodos")
	if beams_active():
		options.erase("zonas_de_desconexion")
	if options.is_empty():
		return false
	var attack: String = options[rng.randi_range(0, options.size() - 1)]
	_last_attack = attack
	log_attack(attack)
	flash(Color(2.0, 1.2, 2.2), 0.3)
	match attack:
		"invocar_nodos":
			_summon_nodes(2 if phase < 3 else 3)
		"rayos_entre_nodos":
			_beams()
		"transmision":
			_transmission()
		"zonas_de_desconexion":
			_zones(2 + phase)
	return true


func _summon_nodes(count: int) -> void:
	var free_slots := MAX_NODES - get_nodes().size()
	for i in mini(count, free_slots):
		var node: Enemy = NET_NODE.instantiate()
		var pos := Vector2(320, 160)
		if arena:
			pos = arena.get_random_floor_position(rng, target_local(), 110.0)
		node.position = pos
		node.setup(target, arena, rng)
		spawn_requested.emit(node)


## La red: el jefe y sus nodos, ordenados por ángulo alrededor del centro.
func _network() -> Array[Node2D]:
	var list: Array[Node2D] = []
	for n in get_nodes():
		list.append(n)
	var center := Vector2(320, 160)
	list.sort_custom(func(x: Node2D, y: Node2D) -> bool:
		return (x.position - center).angle() < (y.position - center).angle())
	list.push_front(self)
	return list


func _beams() -> void:
	var net := _network()
	var pairs: Array = []
	for i in range(1, net.size()):
		pairs.append([net[i - 1], net[i]])
	if phase >= 2 and net.size() >= 3:
		pairs.append([net[net.size() - 1], net[0]])  # cierra el anillo
	var longest := 0.0
	for pair in pairs:
		var beam: LinkBeam = LINK_BEAM.instantiate()
		beam.a = pair[0].position
		beam.b = pair[1].position
		beam.a_node = pair[0] if pair[0] != self else null
		beam.b_node = pair[1] if pair[1] != self else null
		beam.target = target
		spawn_requested.emit(beam)
		longest = maxf(longest, beam.warn_time + beam.active_time)
	_beams_left = longest + 0.1


func _transmission() -> void:
	var net := _network()
	var points := PackedVector2Array()
	for n in net:
		points.append(n.position)
	points.append(position)  # vuelve al jefe
	var route: PacketRoute = PACKET_ROUTE.instantiate()
	route.points = points
	route.packets = phase + 1
	route.speed = packet_speed
	route.target = target
	spawn_requested.emit(route)


func _zones(count: int) -> void:
	var p := target_local()
	var centers: Array[Vector2] = [p.clamp(INNER.position + Vector2(34, 34), INNER.end - Vector2(34, 34))]
	for attempt in 40:
		if centers.size() >= count:
			break
		var c := Vector2(rng.randf_range(INNER.position.x + 34, INNER.end.x - 34), rng.randf_range(INNER.position.y + 34, INNER.end.y - 34))
		var ok := c.distance_to(p) > 90.0
		for other in centers:
			ok = ok and c.distance_to(other) > 80.0
		if ok:
			centers.append(c)
	var duration := 0.0
	for c in centers:
		var zone: DisconnectZone = DISCONNECT_ZONE.instantiate()
		zone.position = c
		zone.target = target
		spawn_requested.emit(zone)
		duration = zone.total_time()
	_zones_left = duration + 0.1


## Latido: anillo de proyectiles lentos, girado al azar (huecos de más de 60 px
## a 120 px del jefe con 10 proyectiles).
func _pulse() -> void:
	flash(Color(2.2, 1.0, 2.0), 0.15)
	var offset := rng.randf() * TAU
	for i in pulse_count:
		fire_projectile(Vector2.RIGHT.rotated(offset + TAU * i / pulse_count), pulse_speed)
