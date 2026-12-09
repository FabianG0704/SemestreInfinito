class_name RoomData
extends RefCounted
## Datos lógicos de una sala del bloque (sin escenas ni nodos).
## El generador los produce; la partida los usa para crear la sala visible.

## LIBRARY = Biblioteca (objeto gratis), SHOP = Cafetería (tienda). Fase 5.
## SECRET = sala secreta (Fase 7B): no forma parte del mapa del generador.
enum Type { START, COMBAT, BOSS, LIBRARY, SHOP, SECRET }

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var cell: Vector2i = Vector2i.ZERO
var type: Type = Type.COMBAT
## Direcciones con puerta (Vector2i.UP, RIGHT, DOWN o LEFT).
var connections: Array[Vector2i] = []
## Índice de plantilla elegido por el generador (se aplica módulo al número de plantillas).
var variant: int = 0
## Distancia en salas desde el inicio (BFS).
var distance: int = 0


func _init(p_cell: Vector2i = Vector2i.ZERO) -> void:
	cell = p_cell


func has_connection(dir: Vector2i) -> bool:
	return dir in connections


func type_name() -> String:
	match type:
		Type.START:
			return "Salón inicial"
		Type.BOSS:
			return "Aula de parciales"
		Type.LIBRARY:
			return "Biblioteca"
		Type.SHOP:
			return "Cafetería"
		Type.SECRET:
			return "Sala secreta"
		_:
			return "Salón de clases"


## Salas sin combate que cuelgan del mapa como extremos (Biblioteca, Cafetería).
func is_special() -> bool:
	return type == Type.LIBRARY or type == Type.SHOP
