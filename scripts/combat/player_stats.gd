class_name PlayerStats
extends Node
## Estadísticas del jugador con modificadores acumulables.
## Valor final = (base + suma de "add") × producto de "mult".
## Cada modificador tiene un origen (por ejemplo "cafe_recalentado"), así un
## objeto puede quitar sus efectos sin tocar los de los demás. Todos los objetos
## y sinergias (Fase 5) usan add_modifier: ningún objeto toca variables del jugador.

signal changed

@export var max_stability: float = 6.0
@export var damage: float = 1.0
## Disparos por segundo.
@export var fire_rate: float = 3.0
## Distancia máxima del disparo en píxeles.
@export var shot_range: float = 230.0
@export var shot_speed: float = 260.0
@export var move_speed: float = 130.0
## Probabilidad de crítico entre 0 y 1.
@export var crit_chance: float = 0.05
@export var crit_multiplier: float = 2.0
@export_group("Efectos especiales (objetos)")
## Proyectiles por disparo (Fotocopia del parcial).
@export var projectile_count: float = 1.0
## Imprecisión en radianes: desvío aleatorio de cada disparo (Código de Stack Overflow).
@export var spread: float = 0.0
## Probabilidad de envenenar al impactar (Memoria USB infectada).
@export var poison_chance: float = 0.0
## Multiplicador de la velocidad de los enemigos (Plazo extendido).
@export var enemy_speed_mult: float = 1.0
## Créditos extra por cada recogida de créditos (Beca universitaria).
@export var credit_bonus: float = 0.0
## Golpes que se absorben por sala (Excusa médica).
@export var shield_charges: float = 0.0
## Compañeros que disparan contigo (Trabajo en grupo).
@export var companions: float = 0.0
## Daño extra con 2 o menos de estabilidad (Curva de notas).
@export var low_hp_damage: float = 0.0
## Proyectiles pequeños teledirigidos extra por disparo (Núcleo neuronal).
@export var homing_shots: float = 0.0
## Enemigos que atraviesa cada disparo antes de desaparecer (Clave primaria).
@export var pierce: float = 0.0
## Probabilidad de una pequeña explosión al impactar (Partícula inestable).
@export var explode_chance: float = 0.0

const STAT_NAMES: Array[StringName] = [
	&"max_stability", &"damage", &"fire_rate", &"shot_range",
	&"shot_speed", &"move_speed", &"crit_chance", &"crit_multiplier",
	&"projectile_count", &"spread", &"poison_chance", &"enemy_speed_mult",
	&"credit_bonus", &"shield_charges", &"companions", &"low_hp_damage",
	&"homing_shots", &"pierce", &"explode_chance",
]
const MINIMUMS := {
	&"max_stability": 1.0, &"damage": 0.5, &"fire_rate": 0.5, &"shot_range": 40.0,
	&"shot_speed": 60.0, &"move_speed": 40.0, &"crit_chance": 0.0, &"crit_multiplier": 1.0,
	&"projectile_count": 1.0, &"spread": 0.0, &"poison_chance": 0.0, &"enemy_speed_mult": 0.4,
	&"credit_bonus": 0.0, &"shield_charges": 0.0, &"companions": 0.0, &"low_hp_damage": 0.0,
	&"homing_shots": 0.0, &"pierce": 0.0, &"explode_chance": 0.0,
}
## Límites superiores (reglas de acumulación, GDD 10: "definir límites").
const MAXIMUMS := {
	&"crit_chance": 1.0, &"poison_chance": 1.0, &"fire_rate": 10.0,
	&"projectile_count": 5.0, &"spread": 0.6, &"companions": 3.0, &"homing_shots": 3.0,
	&"pierce": 3.0, &"explode_chance": 0.6,
}

## source -> { stat -> {"add": float, "mult": float} }
var _modifiers: Dictionary = {}


func add_modifier(source: StringName, stat: StringName, add: float = 0.0, mult: float = 1.0) -> void:
	assert(stat in STAT_NAMES, "Estadística desconocida: %s" % stat)
	if not _modifiers.has(source):
		_modifiers[source] = {}
	var current: Dictionary = _modifiers[source].get(stat, {"add": 0.0, "mult": 1.0})
	current["add"] += add
	current["mult"] *= mult
	_modifiers[source][stat] = current
	changed.emit()


func remove_modifiers(source: StringName) -> void:
	if _modifiers.erase(source):
		changed.emit()


func get_value(stat: StringName) -> float:
	var total_add := 0.0
	var total_mult := 1.0
	for source: StringName in _modifiers:
		var mod: Dictionary = _modifiers[source].get(stat, {})
		total_add += mod.get("add", 0.0)
		total_mult *= mod.get("mult", 1.0)
	var value: float = (float(get(stat)) + total_add) * total_mult
	value = maxf(value, MINIMUMS.get(stat, 0.0))
	if MAXIMUMS.has(stat):
		value = minf(value, MAXIMUMS[stat])
	return value


## Lista de [nombre visible, valor] para el menú de pausa.
func describe() -> Array:
	return [
		["Estabilidad máx.", "%d" % int(get_value(&"max_stability"))],
		["Daño", "%.1f" % get_value(&"damage")],
		["Cadencia", "%.2f/s" % get_value(&"fire_rate")],
		["Alcance", "%d" % int(get_value(&"shot_range"))],
		["Velocidad", "%d" % int(get_value(&"move_speed"))],
		["Crítico", "%d %%" % roundi(get_value(&"crit_chance") * 100.0)],
		["Proyectiles", "%d" % int(get_value(&"projectile_count"))],
	]


## Daño de un disparo: entero, con crítico aleatorio. Devuelve [daño, es_crítico].
## bonus = daño extra situacional (por ejemplo, Curva de notas).
func roll_damage(rng: RandomNumberGenerator, bonus: float = 0.0) -> Array:
	var base := get_value(&"damage") + bonus
	var is_crit := rng.randf() < get_value(&"crit_chance")
	if is_crit:
		base *= get_value(&"crit_multiplier")
	return [maxi(1, roundi(base)), is_crit]
