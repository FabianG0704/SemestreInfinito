class_name SubjectData
extends Resource
## Definición de una materia (bloque académico): nombre, jefe, arena,
## identidad visual y recompensa. Las 5 materias del GDD son 5 archivos .tres.
## Fase 6: enemigos, plantillas y mensajes de fase propios de cada materia.

@export var display_name: String = "Matemáticas"
@export var boss_name: String = "El Retoño de Zeus"
@export_multiline var boss_quote: String = ""
@export var boss_scene: PackedScene
## Plantilla del Aula de parciales de esta materia (debe tener una 'B').
@export var boss_template: RoomTemplate
## Tinte de las baldosas para dar identidad a la materia.
@export var tint: Color = Color.WHITE
@export var reward_item: ItemData
## Enemigos propios de esta materia (se suman a los comunes en sus bloques).
@export var extra_enemies: Array[EnemyEntry] = []
## Plantillas de combate propias de esta materia (se suman a las comunes).
@export var extra_templates: Array[RoomTemplate] = []
## Mensaje al entrar en cada fase del jefe (índice 0 = fase 2).
@export var phase_messages: Array[String] = []
## Fase 7: lo que dice el jefe al ser vencido.
@export_multiline var defeat_line: String = ""
## Fase 7: documento clave (id de StoryCatalog) que deja el jefe al ser vencido.
@export var story_document: String = ""


## Fase 8D: retrato del jefe para la caja de diálogo (null si no hay).
func get_boss_portrait() -> Texture2D:
	if boss_scene == null:
		return null
	var path := "res://assets/sprites/portraits/%s.png" % boss_scene.resource_path.get_file().get_basename()
	return load(path) if ResourceLoader.exists(path) else null
