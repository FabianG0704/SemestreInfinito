class_name ProfileStore
extends RefCounted
## Perfil persistente del jugador (GDD 11 y 19: separar el estado temporal del
## intento de los datos persistentes). Se guarda como JSON en user:// con
## número de versión y valores por defecto.
##
## Lo que SOBREVIVE a la derrota: créditos académicos, objetos desbloqueados,
## historial académico, estadísticas totales y personalización.
## Lo que NO sobrevive: morral, créditos gastables, mejoras y mapa del intento.

const VERSION := 1
const DEFAULT_PATH := "user://perfil.json"
const MAX_HISTORY := 12
## Créditos académicos: 1 por cada 3 salas completadas + 3 por materia aprobada.
const ROOMS_PER_CREDIT := 3
const CREDITS_PER_SUBJECT := 3

## "" = perfil solo en memoria (no toca el disco). Lo usan las pruebas y
## game.tscn cuando se ejecuta sola, sin la pantalla de inicio.
var path: String = ""
var data: Dictionary = {}
## Último error de carga (vacío si todo fue bien). Útil para depurar.
var load_error: String = ""


func _init(p_path: String = "") -> void:
	path = p_path
	data = defaults()


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"attempts": 0,
		"victories": 0,
		"defeats": 0,
		"rooms_cleared": 0,
		"academic_credits": 0,
		"best_rooms": 0,
		"approved_subjects": [],
		"history": [],
		"look": PlayerLook.default_look(),
		## Semestres (intentos) en los que hablaste con El de Rojo, y logros.
		"rojo_semesters": 0,
		"achievements": [],
		## Fase 7: historia. Documentos leídos (ids de StoryCatalog), si ya se
		## vio el prólogo completo y qué finales se han visto.
		"documents": [],
		"prologue_seen": false,
		"endings": [],
		## Fase 7B: semestres cancelados (final alternativo, no cuenta como derrota).
		"cancellations": 0,
		## Fase 8C: último punto de guardado (lo suelta el Quiz). Vacío = ninguno.
		"checkpoint": {},
	}


## Carga el perfil. Si no existe o está dañado, empieza con valores por defecto
## (y guarda una copia del archivo dañado como .bak para no perderlo).
func load_profile() -> void:
	data = defaults()
	load_error = ""
	if path == "" or not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		load_error = "Perfil dañado: se empezó uno nuevo (copia en .bak)"
		push_warning(load_error)
		var backup := FileAccess.open(path + ".bak", FileAccess.WRITE)
		if backup:
			backup.store_string(text)
		return
	for key in data:
		if parsed.has(key) and typeof(parsed[key]) == typeof(data[key]):
			data[key] = parsed[key]
		elif parsed.has(key) and (typeof(parsed[key]) == TYPE_FLOAT and typeof(data[key]) == TYPE_INT):
			data[key] = int(parsed[key])  # JSON guarda los números como float
	data["version"] = VERSION
	data["look"] = PlayerLook.sanitize(data["look"])


func save() -> bool:
	if path == "":
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo guardar el perfil en %s (error %d)" % [path, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true


# --- Varios perfiles (2.ª ronda 8D) ---------------------------------------------
## Hay SLOTS perfiles. El 1 usa la ruta de siempre (perfil.json, así no se
## pierde el progreso que ya tenías); el 2 y el 3, perfil_2.json y perfil_3.json.
## El perfil en uso se recuerda en perfil_activo.txt.
const SLOTS := 3


static func slot_path(base: String, slot: int) -> String:
	if base == "" or slot <= 0:
		return base
	return "%s_%d.json" % [base.get_basename(), slot + 1]


static func active_slot_path(base: String) -> String:
	return "%s_activo.txt" % base.get_basename()


static func read_active_slot(base: String) -> int:
	if base == "" or not FileAccess.file_exists(active_slot_path(base)):
		return 0
	return clampi(FileAccess.get_file_as_string(active_slot_path(base)).strip_edges().to_int(), 0, SLOTS - 1)


static func write_active_slot(base: String, slot: int) -> void:
	if base == "":
		return
	var file := FileAccess.open(active_slot_path(base), FileAccess.WRITE)
	if file:
		file.store_string(str(slot))


## Resumen de un perfil para el menú: {} si está vacío.
static func slot_summary(base: String, slot: int) -> Dictionary:
	var file_path := slot_path(base, slot)
	if file_path == "" or not FileAccess.file_exists(file_path):
		return {}
	var store := ProfileStore.new(file_path)
	store.load_profile()
	var look: Dictionary = store.data["look"]
	return {"name": str(look.get("name", PlayerLook.DEFAULT_NAME)), "character": PlayerLook.character_label(look),
		"attempts": int(store.data["attempts"]), "victories": int(store.data["victories"]),
		"endings": (store.data["endings"] as Array).size()}


## Borra el archivo de un perfil (y su copia .bak).
static func delete_slot(base: String, slot: int) -> void:
	var file_path := slot_path(base, slot)
	if file_path == "":
		return
	for p in [file_path, file_path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func get_academic_credits() -> int:
	return int(data["academic_credits"])


func get_attempts() -> int:
	return int(data["attempts"])


const ACHIEVEMENT_ROJO := "Todo el mundo lo conoce"


## Cuenta un semestre en el que encontraste a El de Rojo. Devuelve el nombre
## del logro si se acaba de desbloquear (3 semestres distintos), o "".
func record_rojo_semester() -> String:
	data["rojo_semesters"] = int(data["rojo_semesters"]) + 1
	var unlocked := ""
	if int(data["rojo_semesters"]) >= 3 and not ACHIEVEMENT_ROJO in data["achievements"]:
		data["achievements"].append(ACHIEVEMENT_ROJO)
		unlocked = ACHIEVEMENT_ROJO
	save()
	return unlocked


# --- Historia (Fase 7) ------------------------------------------------------------------

## Guarda un documento leído. Devuelve true si es nuevo.
func mark_document(doc_id: String) -> bool:
	if doc_id in data["documents"]:
		return false
	data["documents"].append(doc_id)
	save()
	return true


func has_document(doc_id: String) -> bool:
	return doc_id in data["documents"]


func document_count() -> int:
	return data["documents"].size()


func mark_prologue_seen() -> void:
	if not data["prologue_seen"]:
		data["prologue_seen"] = true
		save()


## Guarda un final visto ("principal"). Devuelve true si es la primera vez.
func record_ending(ending: String) -> bool:
	if ending in data["endings"]:
		return false
	data["endings"].append(ending)
	save()
	return true


func has_ending(ending: String) -> bool:
	return ending in data["endings"]


func has_achievement(name: String) -> bool:
	return name in data["achievements"]


## Fase 8C: punto de guardado del semestre en curso.
func set_checkpoint(checkpoint: Dictionary) -> void:
	data["checkpoint"] = checkpoint.duplicate(true)
	save()


func get_checkpoint() -> Dictionary:
	return data.get("checkpoint", {})


func has_checkpoint() -> bool:
	return not get_checkpoint().is_empty()


func clear_checkpoint() -> void:
	if has_checkpoint():
		data["checkpoint"] = {}
		save()


func get_look() -> Dictionary:
	return PlayerLook.sanitize(data["look"])


func set_look(look: Dictionary) -> void:
	data["look"] = PlayerLook.sanitize(look)
	save()


## Objetos de `pool` que ya están desbloqueados con los créditos actuales.
func unlocked_items(pool: Array[ItemData]) -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item in pool:
		if item.is_unlocked(get_academic_credits()):
			result.append(item)
	return result


## approved: bool o número de materias aprobadas.
static func credits_for_run(rooms_cleared: int, approved: Variant) -> int:
	return floori(rooms_cleared / float(ROOMS_PER_CREDIT)) + CREDITS_PER_SUBJECT * int(approved)


## Registra un intento terminado. result: "aprobado", "reprobado" o "abandonado".
## Devuelve {"earned": int, "total": int, "unlocked": Array[ItemData]}.
## approved: bool (una materia) o int (cuántas materias se aprobaron).
## approved_names: materias aprobadas en este intento (para el perfil).
func record_run(result: String, subject_name: String, rooms_cleared: int, approved: Variant,
		item_names: Array, seed_value: int, item_pool: Array[ItemData] = [],
		approved_names: Array = []) -> Dictionary:
	var before := get_academic_credits()
	var earned := credits_for_run(rooms_cleared, int(approved))
	data["attempts"] = get_attempts() + 1
	data["rooms_cleared"] = int(data["rooms_cleared"]) + rooms_cleared
	data["best_rooms"] = maxi(int(data["best_rooms"]), rooms_cleared)
	data["academic_credits"] = before + earned
	for name in approved_names:
		if not name in data["approved_subjects"]:
			data["approved_subjects"].append(name)
	if result == "aprobado":
		data["victories"] = int(data["victories"]) + 1
		if approved_names.is_empty() and not subject_name in data["approved_subjects"]:
			data["approved_subjects"].append(subject_name)
	elif result == "cancelado":
		data["cancellations"] = int(data["cancellations"]) + 1
	else:
		data["defeats"] = int(data["defeats"]) + 1
	var history: Array = data["history"]
	history.push_front({
		"attempt": get_attempts(),
		"result": result,
		"subject": subject_name,
		"rooms": rooms_cleared,
		"credits": earned,
		"items": item_names,
		"seed": seed_value,
		"date": Time.get_date_string_from_system(),
	})
	while history.size() > MAX_HISTORY:
		history.pop_back()
	var newly: Array[ItemData] = []
	for item in item_pool:
		if not item.is_unlocked(before) and item.is_unlocked(get_academic_credits()):
			newly.append(item)
	save()
	return {"earned": earned, "total": get_academic_credits(), "unlocked": newly}
