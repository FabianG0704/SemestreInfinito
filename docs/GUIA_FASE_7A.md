# Semestre Infinito: guía de la Fase 7, parte A (historia y final principal)

**Criterio de aceptación de la Fase 7 (GDD, sección 15):** diálogos, documentos, acontecimientos, secretos y final principal. **La narrativa funciona con cualquier orden de materias.**
**Reparto:**
- **7A (esta):** prólogo, documentos, diálogos de los jefes, acontecimientos y **final principal**.
- **7B:** secretos (y los finales alternativos que elijas en la tarjeta que te dejé).

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase7.gd`: **65/65** | ✅ Verificado |
| Regresión de las fases 1 a 6C | ✅ Verificado (números en el mensaje de entrega) |
| La historia funciona con **cualquier orden**: partida completa con Física **primero** y con Física **al final** | ✅ Verificado por prueba automática |
| Capturas de todas las escenas, un documento en la sala y el ARCHIVO | ✅ En `docs/capturas/fase7/` |
| **Que los textos te gusten y el ritmo no canse** | ❓ **Lo juzgas tú.** Las pruebas comprueban que aparecen, no que estén bien escritos |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Fallos de fases anteriores que encontré y arreglé (honestidad)
En la 6C te conté que una prueba de la 6B fallaba de vez en cuando sin saber por qué. **Ya sé por qué:** las peleas de prueba de los jefes usaban una semilla al azar, así que cada ejecución era distinta. Ahora usan una semilla fija y cada fallo se repite igual, y así encontré dos fallos **reales del juego**:
- **El Experimentalista:** al vencerlo podía quedar un **campo gravitacional activo** en la sala. Solo limpiaba el último que había creado. Ahora borra todos los campos e inversiones de la sala al morir.
- **El Mariscal, fase III:** elegía los ecos al azar y a veces **nunca usaba** el barrido de El Arquitecto, que se bloquea mientras hay balones. Ahora hace **rondas**: usa los 5 ecos antes de repetir uno.

Lo comprobé con 3 semillas distintas (1234, 77 y 4242).

### Cambios en pruebas anteriores (y por qué)
- **Fases 4, 5, 6, 6B y 6C:** sus peleas de jefe usan una semilla fija (explicado arriba).
- **Fase 5:** el menú ahora tiene ARCHIVO, así que la prueba del menú acepta esa opción nueva. Además, su partida desde el menú desactiva la historia (`app.story_enabled = false`), porque el prólogo pausaría el juego en mitad de la prueba.

---

## 1. Cómo se activa
- **Jugando con F5** (desde el menú): la historia está **activada**.
- **Abriendo `game.tscn` sola con F6**, y en las pruebas antiguas: **desactivada**, para probar sin interrupciones.
- Para jugar sin historia desde el menú: en `main.tscn`, nodo **App**, desmarca **Story Enabled**.

**Controles de las escenas:** Enter, Espacio o clic para continuar. Esc salta la escena. Mientras lees, el juego está en pausa.

## 2. Prólogo y bucle
- **Primera vez:** 4 escenas.
  - la noche estudiando;
  - el **horario** con las materias **EN RIESGO**, en el orden real de tu semestre;
  - la **notificación** del Sistema de Control Académico;
  - los **altavoces**: «El periodo de cancelaciones ha finalizado…».
- **Siguientes intentos:** una escena corta del **reinicio**, «Intento N.º 02. Despiertas otra vez en el mismo salón…», y el horario con el orden nuevo.
- **Altavoces:** al empezar los bloques 2 a 5 sale un aviso absurdo abajo, por ejemplo «La biblioteca informa: los libros vencidos se devolverán solos. Usted también».

## 3. Documentos (20 en total)
- **Dónde salen:** cada bloque esconde **un documento en una sala de combate**. Aparece cuando la limpias (un papel con brillo celeste).
- **Al tocarlo:** se lee y se guarda en el **ARCHIVO** de tu perfil. Ese progreso **no se pierde al morir**.
- **Qué tipos hay:**

| Grupo | Cuántos | Cuándo salen |
|---|---|---|
| Apuntes de otros estudiantes (acto I) | 8 | En cualquier bloque. Incluyen los 3 fragmentos del GDD |
| Apunte de cada materia | 5 | Solo en el bloque de esa materia |
| **Documentos clave** (brillo dorado) | 2 | Los dejan **El Arquitecto** (su registro) y **El Experimentalista** (el **Informe de la anomalía temporal**, que explica el bucle) |
| Pistas del bucle (acto II) | 4 | **Solo después** de leer el informe de El Experimentalista |
| Nota de la Evaluación definitiva | 1 | En el pasillo antes de El Mariscal |

- **Por qué funciona con cualquier orden:**
  - nada depende de la posición de un bloque;
  - lo que desbloquea el acto II es **haber leído** el informe;
  - da igual si Física fue tu primera materia o la última, o en qué intento la venciste.
- **Nunca se repite** un documento en el mismo intento, y no vuelve a salir uno que ya leíste.
- **Cuánto tarda completarlo:** en una simulación de 200 jugadores con órdenes al azar, todos completaron el ARCHIVO. El que más tardó necesitó **29 intentos**, porque hay un documento por bloque y algunos intentos terminan pronto.

## 4. Diálogos de los jefes
Al vencerlos, cada jefe dice una frase. Por ejemplo, El Experimentalista: «La teoría era correcta. Lo que falla es el tiempo».

## 5. Acto III y final principal
- **Al aprobar las 5 materias:** el horario cambia. Las cinco salen **APROBADAS** y aparece **«EVALUACIÓN DEFINITIVA · Docente desconocido»**, una asignatura que nunca matriculaste.
- **Al vencer a El Mariscal y tocar la salida:** empieza el **final principal**, como en el GDD:
  1. el auditorio en silencio;
  2. despiertas en tu habitación;
  3. la notificación «Bienvenido al nuevo semestre»;
  4. los créditos.

  Después aparece la pantalla de «SEMESTRE APROBADO».
- **Créditos:** dicen «Un juego de Nicolas». Si quieres otro texto, cámbialo en `scripts/story/story_scenes.gd`, en `CREDITS_LINES`.

## 6. ARCHIVO (menú principal)
- **Qué hay:** una opción nueva en el menú con la lista de los 20 documentos. Los que no has encontrado salen como «? ? ?».
- **Cómo se usa:** arriba y abajo para elegir; el texto se ve a la derecha.
- **Arriba del todo:** cuántos llevas y si ya viste el final principal.

---

### Lista para comprobar la Fase 7A en tu PC
1. Descomprime `SemestreInfinito_fase7A.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **F5 → MATRICULAR.**
   - Prólogo: ¿se lee bien?
   - ¿El horario coincide con el «(1/5)» del HUD?
3. Limpia salas hasta encontrar un **papel brillante**. Tócalo, léelo y luego mira el **ARCHIVO** en el menú.
4. Vence a un jefe: ¿ves su frase?
5. Si vences a **El Experimentalista**, recoge el **documento dorado**.
6. Muere a propósito y vuelve a matricular: ¿sale la escena corta del reinicio?
7. Si llegas al final: horario con la Evaluación definitiva → El Mariscal → final con créditos → «SEMESTRE APROBADO».

**Atajo para ver el final:** en `game.tscn`, nodo Game, activa **Debug Start Final**. Ojo: con **F6** la historia está apagada. Para probar con historia, activa también **Story Enabled** en ese mismo nodo. Desactiva ambos después.

## 7. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase7.gd
```

## 8. Cómo está construido (lo nuevo)
```
scripts/story/story_catalog.gd     Todos los textos: documentos, grupos y avisos de altavoz
scripts/story/story_scenes.gd      Escenas fijas: prólogo, reinicio, horario final, final y créditos
scripts/story/story_note.gd        Papel en el suelo (escena scenes/story/story_note.tscn)
scripts/ui/story_overlay.gd        Muestra escenas y pausa el juego (scenes/ui/story_overlay.tscn)
scripts/core/game.gd               Dónde va cada documento, frases de jefes, final
scripts/progression/profile_store.gd   documents, prologue_seen, endings
scripts/ui/title_screen.gd         Vista ARCHIVO
resources/subjects/*.tres          defeat_line y story_document de cada jefe
```
**Para cambiar un texto:** edita `story_catalog.gd` o `story_scenes.gd`. No hace falta tocar nada más.

## 9. Limitaciones honestas
- **Secretos y finales alternativos:** son la 7B.
- **Las escenas son texto sobre paneles.** El GDD lo permite («textos cortos y escenas estáticas»), pero no hay ilustraciones; el arte llega en la Fase 8.
- **El de Rojo** ya tenía sus diálogos en la 6C; no los cambié.
- **Los textos son míos**, basados en tu GDD. Si quieres cambiar el tono o alguna frase, dímelo o edítalos directamente.

## 10. Siguiente paso
**No empiezo la 7B hasta que confirmes que esta funciona.** Cuéntame:
- si te gustan los textos;
- si las escenas interrumpen demasiado.
