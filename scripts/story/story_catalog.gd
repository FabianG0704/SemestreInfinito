class_name StoryCatalog
extends RefCounted
## Fase 7 (GDD 2): textos de la historia. Todo está aquí para poder corregir
## la redacción sin tocar la lógica.
##
## La historia se cuenta con FRAGMENTOS, no con un orden fijo (GDD 2: «el orden
## de los bloques es variable»). Cada documento pertenece a un grupo:
##   - "acto1": apuntes de otros estudiantes. Pueden salir en cualquier bloque.
##   - "materia:<Materia>": solo salen en el bloque de esa materia.
##   - "acto2": pistas sobre el bucle. Solo salen DESPUÉS de leer el informe de
##     la anomalía temporal (el que deja El Experimentalista), sea cual sea el
##     orden de las materias.
##   - "clave": los deja un jefe al ser vencido.
##   - "definitiva": está en el pasillo de la Evaluación definitiva.
##   - "secreto": solo en las salas secretas (Fase 7B).
## Lo leído se guarda en el perfil, así que la historia avanza entre intentos.

const LOOP_DOCUMENT := "informe_anomalia"
const ARCHITECT_DOCUMENT := "registro_arquitecto"
const FINAL_DOCUMENT := "nota_definitiva"
## Peso de los apuntes de la materia actual frente a los generales.
const SUBJECT_WEIGHT := 2

const DOCS := {
	# --- Acto I: apuntes de otros estudiantes -----------------------------------------------
	"apunte_semestres": {"group": "acto1", "kind": "Apunte arrugado", "title": "Sin fecha",
		"text": "Llevo tantos semestres aquí que ya no recuerdo qué estaba estudiando."},
	"apunte_profesores": {"group": "acto1", "kind": "Apunte arrugado", "title": "Escrito con prisa",
		"text": "Los salones cambian, pero los profesores siempre están ahí."},
	"apunte_rojo": {"group": "acto1", "kind": "Apunte arrugado", "title": "Al margen de un cuaderno",
		"text": "El estudiante de rojo dice que ya me conoce. Nunca lo había visto."},
	"apunte_relojes": {"group": "acto1", "kind": "Hoja de cuaderno", "title": "Los relojes",
		"text": "Todos los relojes marcan las 11:59. Le pregunté a uno qué hora era. No me contestó, pero tampoco cambió."},
	"apunte_ventanas": {"group": "acto1", "kind": "Post-it", "title": "Consejo",
		"text": "No mires mucho rato por las ventanas. Afuera no hay nada, y la nada te mira de vuelta."},
	"apunte_cafeteria": {"group": "acto1", "kind": "Servilleta", "title": "Cafetería",
		"text": "La cafetería sigue abierta. Nadie atiende, pero el café siempre está caliente. No preguntes quién lo prepara."},
	"apunte_lista": {"group": "acto1", "kind": "Hoja de cuaderno", "title": "Cosas que no funcionan",
		"text": "La puerta principal. El ascensor. Mi teléfono (solo recibe avisos del sistema). Mi memoria."},
	"apunte_grietas": {"group": "acto1", "kind": "Post-it", "title": "Paredes",
		"text": "Si ves una pared agrietada, dispárale. No preguntes cómo lo sé."},
	"apunte_grupo": {"group": "acto1", "kind": "Cartel", "title": "Grupo de estudio",
		"text": "Nos reunimos en la biblioteca. Si llegas y no hay nadie, es que ya nos reiniciaron. Vuelve el próximo semestre."},
	# --- Apuntes de cada materia ---------------------------------------------------------------
	"materia_matematicas": {"group": "materia:Matemáticas", "kind": "Hoja de ejercicios", "title": "Ejercicio 7",
		"text": "Derivé la puerta de salida y me dio cero. Integré el pasillo y me dio infinito. Creo que el problema no está en mis cálculos."},
	"materia_programacion": {"group": "materia:Programación", "kind": "Código impreso", "title": "puertas.gd, línea 1",
		"text": "Encontré un comentario en el código de las puertas:\n// TODO: dejar salir a los estudiantes.\nFecha del comentario: hace once semestres."},
	"materia_bases_de_datos": {"group": "materia:Bases de Datos", "kind": "Resultado de consulta", "title": "SELECT * FROM matriculas",
		"text": "Consulté mi registro académico. Aparezco matriculado 37 veces en el mismo semestre. Ninguna fila tiene fecha de salida."},
	"materia_fisica": {"group": "materia:Física", "kind": "Bitácora de laboratorio", "title": "Práctica del péndulo",
		"text": "El péndulo oscila hacia atrás. Lo anoté tres veces porque no lo creía. Las tres notas ya estaban escritas antes de que llegara."},
	"materia_redes": {"group": "materia:Redes", "kind": "Salida de consola", "title": "ping casa",
		"text": "Hice ping a mi casa.\nRespuesta: destino inaccesible.\nTiempo de espera: un semestre."},
	# --- Documentos clave (los deja un jefe) -----------------------------------------------------
	"informe_anomalia": {"group": "clave", "kind": "Documento", "title": "Informe de la anomalía temporal",
		"text": "El Sistema de Control Académico se diseñó para que ningún estudiante abandonara las instalaciones sin aprobar. Hace un tiempo indeterminado empezó a fallar: cuando un estudiante reprueba, no lo deja ir. Retrocede el tiempo hasta el inicio del semestre y todo vuelve a empezar.\nLos estudiantes no lo recuerdan. Los guardianes sí.\n(Al margen, a mano: «la teoría era correcta»)."},
	"registro_arquitecto": {"group": "clave", "kind": "Registro del sistema", "title": "El Edificio, registro v3.0",
		"text": "Tarea asignada: administrar el programa académico. Nadie lo habría hecho mejor que yo.\nObjetivo: que todos los estudiantes aprueben.\nSolución encontrada: no permitir que nadie salga hasta lograrlo. Brillante, como todo lo mío.\nPregunta pendiente: ¿yo inicié el bucle o solo lo optimicé? Registro incompleto."},
	# --- Acto II: pistas del bucle (después del informe) ---------------------------------------
	"circular_reinicio": {"group": "acto2", "kind": "Circular", "title": "Circular N.º 0",
		"text": "En caso de fracaso, el semestre será reiniciado. Los reinicios no cuentan como intentos. Los intentos no cuentan como reinicios. Gracias por su comprensión."},
	"acta_guardianes": {"group": "acto2", "kind": "Acta de reunión", "title": "Reunión de guardianes",
		"text": "Se acuerda no comentar con los estudiantes el asunto del bucle. Se acuerda tampoco comentarlo entre nosotros.\nAsistentes: todos.\nAusente: el docente de la Evaluación definitiva (como siempre)."},
	"diario_estudiante": {"group": "acto2", "kind": "Diario", "title": "Día 1 (otra vez)",
		"text": "Esta vez lo noté. El cartel del grupo de estudio tiene mi letra. Lo escribí yo, en un semestre que no recuerdo."},
	"correo_sin_enviar": {"group": "acto2", "kind": "Borrador de correo", "title": "Para: mamá",
		"text": "Asunto: todo bien.\nTodo bien, ya casi termino el semestre. No te preocupes.\n(Borrador guardado 214 veces. Nunca enviado)."},
	# --- Salas secretas (Fase 7B) -------------------------------------------------------------
	"secreto_plano": {"group": "secreto", "kind": "Plano dibujado a mano", "title": "La puerta X",
		"text": "Detrás de alguna pared agrietada hay una ventanilla. Dicen que ahí todavía se puede cancelar el semestre. Solo atiende a quien ya entendió por qué está aquí."},
	"secreto_rojo": {"group": "secreto", "kind": "Lista de matriculados", "title": "Matriculados en todos los semestres",
		"text": "1. (nombre tachado)\n2. (nombre tachado)\n3. «El de rojo». Usuario: Porti_lla. Carrera: no registra. Semestre: todos."},
	"secreto_carta": {"group": "secreto", "kind": "Carta sin firma", "title": "Para quien llegue al final",
		"text": "El Mariscal no es malo. Es lo que pasa cuando nadie te dice que una nota no es lo que vales."},
	# --- Evaluación definitiva -----------------------------------------------------------------
	"nota_definitiva": {"group": "definitiva", "kind": "Nota en un pupitre", "title": "Docente desconocido",
		"text": "Nadie recuerda haber visto al docente de la Evaluación definitiva. Dicen que no es un profesor: es todo el peso del semestre junto, con abrigo."},
}

## Avisos de los altavoces al empezar cada bloque (después del primero).
const ANNOUNCEMENTS: Array[String] = [
	"Se recuerda a los estudiantes que correr por los pasillos no acelera el semestre.",
	"La biblioteca informa: los libros vencidos se devolverán solos. Usted también.",
	"Atención: el reloj del bloque C no está detenido. Solo está pensando.",
	"Último aviso: el periodo de cancelaciones ha finalizado. O eso creemos.",
	"Se solicita al estudiante Felipe Port... al usuario Porti_lla presentarse en... no, olvídenlo.",
	"Recuerde: su asistencia es obligatoria. Su salida, no tanto.",
]


static func get_doc(id: String) -> Dictionary:
	return DOCS.get(id, {})


static func total() -> int:
	return DOCS.size()


## Documentos que pueden aparecer en un bloque de `subject_name`, sin los ya
## leídos (`read`) ni los ofrecidos en este intento (`offered`).
static func candidates(subject_name: String, read: Array, offered: Array) -> Array[String]:
	var loop_known := LOOP_DOCUMENT in read
	var result: Array[String] = []
	for id: String in DOCS:
		if id in read or id in offered:
			continue
		var group: String = DOCS[id]["group"]
		if group == "acto1" or (group == "acto2" and loop_known):
			result.append(id)
		elif group == "materia:" + subject_name:
			for i in SUBJECT_WEIGHT:
				result.append(id)
	return result


## Elige el documento de un bloque ("" si ya no queda ninguno por leer).
static func pick(subject_name: String, read: Array, offered: Array, rng: RandomNumberGenerator) -> String:
	var pool := candidates(subject_name, read, offered)
	if pool.is_empty():
		return ""
	return pool[rng.randi_range(0, pool.size() - 1)]


## Cuántos documentos hay de un grupo.
static func count_group(group: String) -> int:
	var n := 0
	for id: String in DOCS:
		if DOCS[id]["group"] == group:
			n += 1
	return n


## Documento de una sala secreta ("" si ya los leíste todos).
static func pick_secret(read: Array, offered: Array, rng: RandomNumberGenerator) -> String:
	var pool: Array[String] = []
	for id: String in DOCS:
		if DOCS[id]["group"] == "secreto" and not id in read and not id in offered:
			pool.append(id)
	if pool.is_empty():
		return ""
	return pool[rng.randi_range(0, pool.size() - 1)]
