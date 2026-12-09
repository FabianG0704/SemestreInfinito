class_name SynergyData
extends Resource
## Sinergia: si el morral contiene todos los objetos de `required`, se activa
## un efecto extra (una sola vez por intento). Solo datos.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var required: Array[StringName] = []
@export var add_stats: Dictionary = {}
@export var mult_stats: Dictionary = {}


func is_met(owned_ids: Array[StringName]) -> bool:
	for req in required:
		if not req in owned_ids:
			return false
	return not required.is_empty()


func apply_to(stats: PlayerStats) -> void:
	for key in add_stats:
		stats.add_modifier(id, StringName(key), float(add_stats[key]), 1.0)
	for key in mult_stats:
		stats.add_modifier(id, StringName(key), 0.0, float(mult_stats[key]))
