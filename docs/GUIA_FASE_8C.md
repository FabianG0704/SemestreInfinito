# Semestre Infinito: guía de la Fase 8, parte C (los 8 estudiantes y los Quices)

**Reparto de la Fase 8 (actualizado con tu pedido tras la 8B):**
- **8A y 8B (listas):** interfaz; protagonista, enemigos, objetos y papeles.
- **8C (esta):** tus **8 estudiantes** como personajes jugables, lo que lanza cada grupo, el minijefe **Quiz** y los **puntos de guardado**.
- **8D (siguiente):** jefes rediseñados con animación al vencerlos y retrato al hablar, Altavoz en caja roja que tiembla, pantalla **PERDISTE** y salones tipo aula.
- **8E:** música, sonido y ejecutable de Windows.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores de script | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase8c.gd`: **46/46** | ✅ Verificado |
| Regresión de las fases 1 a 8B | ✅ Verificado (números en el mensaje de entrega) |
| Capturas de todo lo nuevo | ✅ En `docs/capturas/fase8c/` |
| **Que el tamaño y los colores te gusten** | ❓ **Lo juzgas tú** |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Honestidad
- **Los sprites son los tuyos, tal cual.** No los redibujé: uso las 3 hojas de cada uno (reposo, caminar y ataque) en las 8 direcciones.
- **El tamaño:**
  - cada cuadro mide 32×48 y el personaje ocupa unos **40 píxeles de alto**, 1,5 veces más que la estudiante de la 8B;
  - en la sala mide algo más de una baldosa, como en la captura `juego_disparos.png`;
  - **si aún te parece pequeño**, dímelo: se puede acercar la cámara, aunque entonces no se ve la sala entera.
- **Todos los personajes tienen las mismas estadísticas.** Lo que cambia es la apariencia y lo que lanzan (y cómo se ve el crítico). Si quieres que, por ejemplo, las laptops pesen más o los billetes vayan más rápido, dímelo y lo equilibro.
- **El color de la ropa** se cambia con un shader que busca los colores de la ropa de cada personaje. Funciona bien en la mayoría, pero:
  - **los góticos** visten de negro: el color se nota poco y también tiñe un poco su pelo oscuro;
  - **Python** tiene la chaqueta caqui, parecida a la piel, así que el cambio es más suave.
  - El color **«Original»** deja a cada uno como lo dibujaron (es el de por defecto).
- **Los accesorios** (gorra, lentes y audífonos) **solo los usa la estudiante original.** Están dibujados para su tamaño y no encajan en los 8 nuevos.
- **La estudiante de la 8B sigue disponible** como noveno personaje, con su color y sus accesorios de siempre.
- **El punto de guardado no te deja a mitad de sala:** sigues **desde el inicio de la materia** donde guardaste, con lo que tenías al guardar. Lo explico abajo.

---

## 1. Los 8 estudiantes
Se elige en **PERSONALIZAR → PERSONAJE** (con izquierda y derecha). Debajo de la vista previa dice qué lanza.

| Grupo | Personajes | Lanzan | Crítico |
|---|---|---|---|
| Góticos | Nicolas y Morgan | **Piercings** (aro plateado con bolita) | Aro dorado con piedra roja |
| Nerds | JSON y Python | **Laptops** | Laptop con pantalla roja |
| Puppys | Jonatan y Vale | **Billetes** | Billete dorado |
| Ñeros | Kevin y Yuleisy | Lápices (solo cambia la apariencia) | Lápiz rojo |
| Original | Estudiante | Lápices | Lápiz rojo |

- **Por defecto juegas con Nicolas.**
- **Animaciones en 8 direcciones:**
  - **reposo** (respira) cuando estás quieto;
  - **caminar** al moverte;
  - **ataque** (el gesto de lanzar) al disparar, girado hacia donde disparas.
- **Al recoger un objeto** lo levantan sobre la cabeza.
- **La presentación VS** los muestra de frente, con su color.
- **Sigue igual que siempre:** el **nombre** y el **color** se eligen en PERSONALIZAR y se guardan en tu perfil.

## 2. El Quiz (minijefe)
- **Cuándo aparece:** cada materia tiene un **45 %** de probabilidad de tener un Quiz.
  - Aparece en una de sus salas de combate; nunca en la sala inicial, el Aula de parciales, la Cafetería ni la Biblioteca.
  - Tampoco aparece en la Evaluación definitiva.
- **Cómo se ve:** una hoja de quiz con cabecera morada, un cronómetro y una gran **«?»**. Sale su barra de vida: «QUIZ SORPRESA DE …».
- **Vida:** 40, y sube en las materias posteriores como la de los demás enemigos.
- **Compañía:** solo lo acompañan **2 enemigos normales**.
- **Ataques:** alterna 3 «preguntas». Antes de cada una se infla y la **«?» cambia a «!»** (aviso). Todas se pueden esquivar:
  1. **Pregunta abierta:** 3 disparos en abanico hacia ti.
  2. **Opción múltiple:** un anillo de balas con un **hueco justo hacia ti**. Quedarte quieto o ir hacia el hueco te salva.
  3. **Verdadero o falso:** una espiral lenta de 12 balas.

## 3. Puntos de guardado
- **Al vencer al Quiz** deja un **disquete con un visto bueno** («GUARDAR»). **Tócalo** para guardar.
- **Qué se guarda:** la materia en la que vas, la semilla, tu morral, tus estadísticas (también las de los cafés y bonos), tus créditos y tu estabilidad.
- **Si pierdes**, la pantalla de derrota muestra **«CONTINUAR DESDE <MATERIA>»** (con Enter):
  - vuelves al **inicio de esa materia**, con el mismo mapa y lo que tenías al guardar;
  - las materias que ya aprobaste siguen aprobadas.
- **Puedes continuar varias veces** desde el mismo punto. Si encuentras otro Quiz y guardas, el nuevo reemplaza al anterior.
- **El punto de guardado se borra** al empezar un semestre nuevo (REINICIAR o MATRICULAR), al aprobar el semestre o al cancelarlo.
- **En el historial**, cada derrota sigue contando como intento reprobado.

## 4. Arreglo: cuadros blancos en el HUD
- **El fallo:** los íconos del morral en el HUD se dibujaban en el mismo paso que el fondo, y a veces uno salía como un **cuadro blanco**. Era el mismo fallo que encontré en la mochila de la 8B.
- **El arreglo:** ahora cada ícono es su propio nodo (como en la mochila) y se pinta siempre bien.

---

### Lista para comprobar la Fase 8C en tu PC
1. Descomprime `SemestreInfinito_fase8C.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **PERSONALIZAR:** pasa por los 9 personajes. ¿Se ven bien? ¿Te gustan los colores?
3. **MATRICULAR:** camina en diagonal y dispara en las 8 direcciones. ¿Se ven las animaciones?
4. **Tamaño:** ¿el personaje se ve bien en la sala o lo quieres más grande?
5. **Lo que lanzan:** ¿se distinguen el piercing, la laptop y el billete?
6. **Quiz:** explora hasta encontrar uno (no siempre hay). ¿Es justo? ¿Muy fácil o muy difícil?
7. **Guardado:** toca el disquete y luego déjate vencer: ¿aparece CONTINUAR y vuelves con tus cosas?
8. **HUD:** ¿siguen apareciendo cuadros blancos en las casillas de objetos?

## 5. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase8c.gd
```
**Cambios en pruebas anteriores (y por qué):**
- **5:** PERSONALIZAR ahora empieza por PERSONAJE y el color por defecto es «Original». La prueba elige primero a la estudiante original y luego el rosado y la gorra, como antes.
- **8B:** sus pruebas son de la estudiante original, así que la eligen al empezar.

## 6. Cómo está construido (lo nuevo)
```
assets/sprites/students/<id>/       Tus hojas: idle.png, walk.png, attack.png (4×8 cuadros de 32×48)
assets/shaders/recolor.gdshader     Cambia el color de la ropa
scripts/player/player_look.gd       CHARACTERS: personajes, grupo, qué lanzan y qué colores son ropa
scripts/player/player.gd            _animate_sheet(): reposo/caminar/ataque en 8 direcciones
                                    snapshot() y restore(): foto del jugador para el guardado
scripts/combat/projectile.gd        skin_texture: piercing, laptop, billete o lápiz
tools/make_projectiles.py           Dibuja piercings, laptops y billetes
tools/make_quiz.py                  Dibuja el Quiz y el disquete de guardado
scripts/enemies/enemy_quiz.gd       El Quiz y sus 3 preguntas
scripts/items/save_point.gd         El disquete
scripts/core/game.gd                _roll_quiz(), _spawn_quiz(), save_checkpoint(), continue_from_checkpoint()
scripts/ui/end_screen.gd            Botón «CONTINUAR DESDE …»
scripts/progression/profile_store.gd  "checkpoint" en el perfil
```
- **Para añadir un personaje:**
  1. Pon sus 3 hojas en `assets/sprites/students/<id>/`.
  2. Añade una línea en `CHARACTERS` (`player_look.gd`).
- **Para cambiar la probabilidad del Quiz:** `quiz_chance` en el Inspector de `scenes/main/game.tscn` (está en 0,45).

## 7. Siguiente paso
**No empiezo la 8D (jefes, Altavoz, PERDISTE y salones) hasta que confirmes que esta funciona.**
