class_name ItemData
extends Resource
## Definición de un objeto (solo datos, sin lógica de escena).
## Todos los efectos se expresan como modificadores de PlayerStats, así no se
## duplica lógica entre objetos (GDD 19: gestor de estadísticas acumulables).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var color: Color = Color.WHITE
@export_group("Efectos")
## Suma a estadísticas: {&"damage": 1.0, &"fire_rate": 0.5, ...} (ver PlayerStats.STAT_NAMES).
@export var add_stats: Dictionary = {}
## Multiplica estadísticas: {&"enemy_speed_mult": 0.8, ...}.
@export var mult_stats: Dictionary = {}
## Forma corta de un solo modificador (la usa la Raíz del conocimiento desde la Fase 4).
@export var stat: StringName = &""
@export var add: float = 0.0
@export var mult: float = 1.0
## Fase 7B: estabilidad que recupera al recogerlo.
@export var heal_on_pickup: int = 0
## Fase 7B: de un solo uso (no ocupa espacio en el morral).
@export var consumable: bool = false
@export_group("Economía y desbloqueo")
## Precio en créditos en la Cafetería.
@export var price: int = 7
## Créditos académicos (persistentes) necesarios para que aparezca. 0 = desde el inicio.
@export var unlock_credits: int = 0
## false = no aparece en Biblioteca ni Cafetería (por ejemplo, recompensas de jefe).
@export var in_pool: bool = true


func apply_to(stats: PlayerStats) -> void:
	if stat != &"":
		stats.add_modifier(id, stat, add, mult)
	for key in add_stats:
		stats.add_modifier(id, StringName(key), float(add_stats[key]), 1.0)
	for key in mult_stats:
		stats.add_modifier(id, StringName(key), 0.0, float(mult_stats[key]))


## Fase 8B: ícono de pixel art (assets/sprites/items/<id>.png).
func get_icon() -> Texture2D:
	var path := "res://assets/sprites/items/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


func is_unlocked(academic_credits: int) -> bool:
	return academic_credits >= unlock_credits
