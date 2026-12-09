# Semestre Infinito: guía de la Fase 6, parte A (semestre + Programación)

**Criterio de aceptación de la Fase 6 (GDD, sección 15):** una partida completa permite aprobar todas las materias y llegar al jefe final.
**Cómo se reparte (hay 3 entregas, para que pruebes cada una):**
- **6A (esta):** estructura del semestre con varias materias, más **Programación** y **El Arquitecto**.
- **6B:** Bases de Datos (El Guardián del Registro) y Física (El Experimentalista).
- **6C:** Redes (El Nodo Maestro), **El Soviético** (jefe final, 3 fases) y **El de Rojo**.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase6.gd`: **38/38** | ✅ Verificado |
| Regresión: Fase 1 27/27, Fase 2 27/27, Fase 3 36/36, Fase 4 41/41, Fase 5 79/79 | ✅ Verificado |
| Capturas (sala de Programación, VS, Barrido de código, bloque 2, semestre aprobado) | ✅ En `docs/capturas/fase6/` |
| **Que El Arquitecto sea difícil pero justo al jugarlo** | ❓ **Lo juzgas tú.** Las pruebas garantizan que siempre hay salida, no que sea divertido |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Cambios en pruebas anteriores (y por qué)
- **Fases 2, 4 y 5:** sus partidas ahora fijan `game.subjects = []`. Así juegan un semestre de **solo Matemáticas**, como antes. Sin eso, con la semilla 42 el primer bloque es Programación y las comprobaciones de El Retoño de Zeus no tendrían sentido.
- **Fase 3:** la lista de enemigos comunes tiene 7 (los 6 del GDD + Error de compilación), no 6.
- **Error encontrado y corregido en la verificación final:** si una partida empezaba por Programación, la siguiente partida «de una sola materia» seguía usando Programación en vez de Matemáticas. En el juego normal no se notaba, pero una prueba de la Fase 5 lo detectó (78/79). Ahora `game.gd` recuerda la materia original del editor y la prueba vuelve a dar 79/79.

---

## 1. El semestre (varias materias)
- Al **matricular**, el orden de las materias se **mezcla con la semilla**: misma semilla, mismo orden (GDD 4). Por ahora hay 2 materias: Matemáticas y Programación.
- Al aprobar una materia y tocar la salida, pasas al **siguiente bloque**: mapa nuevo, otra materia y otro jefe.
- **Se conservan** el morral, la estabilidad, los créditos y las sinergias. Es un mismo semestre.
- **La dificultad sube según la posición del bloque**, no según la materia (GDD 4):
  - enemigos +25 % de vida por cada bloque superado;
  - jefe +15 %;
  - los enemigos más difíciles aparecen antes.
- **HUD:** muestra «Materia: Programación (1/2)».
- **Pantalla final:** como en el ejemplo del GDD 11, lista **cada materia** como APROBADA, REPROBADA o PENDIENTE.
- **Créditos académicos:** +3 por **cada** materia aprobada, aunque pierdas después.
- Al aprobar todas: «**SEMESTRE APROBADO**». El Soviético llegará en la parte 6C.

## 2. Programación
- **Tema visual:** baldosas con tinte azul frío y una plantilla nueva, el **Laboratorio de cómputo** (filas de computadores).
- **Enemigos nuevos:**

| Enemigo | Comportamiento | Cómo vencerlo |
|---|---|---|
| **Error de compilación** (en todas las materias desde la distancia 2) | Ventana que alterna: *compilando* (gris, quieta), *aviso* (roja con «!») y **3 disparos seguidos** hacia ti | Atácala mientras está gris |
| **Robot de práctica** (solo en Programación, y lo invoca el jefe) | Solo se mueve en horizontal o vertical, con una pausa breve cada vez que gira | Predecible: espéralo en línea |

## 3. El Arquitecto (jefe de Programación)
*«Tu rendimiento no cumple con los parámetros establecidos. Iniciando optimización».*

Tiene **100 de vida** y **3 fases**: optimización v1, v2 (66 %) y v3 (33 %). En cada fase ataca más seguido y con más fuerza. Antes de cada ataque **brilla en cian**.

| Ataque | Qué hace | Cómo esquivarlo |
|---|---|---|
| **Invocar** | Hace aparecer Robots de práctica (desde la fase 2, también un Bug). **Máximo 3 a la vez** | Elimínalos o rodéalos |
| **Copia digital** | Un **holograma tuyo** aparece donde estás y luego **repite tu recorrido con retraso**. En la fase 3 salen dos | **No te quedes quieto.** Nunca va más rápido que tú |
| **Barrido de código** | Una fila de proyectiles cruza la sala con **un hueco** (marcado en verde durante el aviso). En la fase 3 alterna desde arriba y desde abajo | Ve al hueco verde |
| **Ráfaga binaria** | Anillos de proyectiles (1, 2 o 3 según la fase) | Colócate entre los proyectiles |

**«Aprende» (GDD 6.2: reglas, no una IA real).** Mide en qué tercio de la sala pasas más tiempo. Desde la fase 2 pone el hueco del Barrido **en el tercio que menos usas**, así que te obliga a moverte. Al cambiar de fase lo anuncia: «Optimización v2.0: patrón del estudiante aprendido».

**Reglas de justicia** (tu regla de la Fase 4, comprobada en las pruebas):
- El hueco del Barrido **siempre está a tu alcance**. Se calcula con tu velocidad y el tiempo que tarda la fila en llegar, con un 30 % de margen.
  - Una prueba pone a un bot en las 4 esquinas, el centro y los bordes, en las 3 fases (**18 barridos**).
  - El bot solo camina en línea recta hacia el hueco y recibe **0 golpes**.
- No lanza una Ráfaga mientras cruza un Barrido, ni un Barrido mientras cruzan los anillos de una Ráfaga.
- La Copia digital es **inofensiva durante su aviso** y nunca supera tu velocidad.
- **Al vencerlo**, sus invocados desaparecen con él.

**Recompensa: Núcleo neuronal.** Cada disparo suma un **proyectil pequeño teledirigido** (cian) que gira hacia el enemigo más cercano.

---

### Lista para comprobar la Fase 6A en tu PC
1. Descomprime `SemestreInfinito_fase6A.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **F5 → MATRICULAR.** Arriba debe decir «Materia: … (1/2)». Si quieres empezar por Programación, en `game.tscn` pon **Fixed Seed = 42**.
3. En el bloque de Programación, busca **Errores de compilación** (atácalos cuando estén grises) y **Robots de práctica**.
4. Pelea contra **El Arquitecto**:
   - ¿El hueco verde del Barrido siempre te queda a tu alcance?
   - ¿Las copias te persiguen si te quedas quieto?
5. Recoge el **Núcleo neuronal** y dispara: debe salir un proyectil cian extra que gira.
6. Toca la salida: debes pasar al **bloque 2** con tu morral, tu vida y tus créditos.
7. Aprueba la segunda materia: «**SEMESTRE APROBADO**», con las dos materias APROBADAS.
8. Prueba también a perder en el bloque 2: la primera materia debe seguir APROBADA en la pantalla final.

## 4. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase6.gd
```

## 5. Cómo está construido (lo nuevo)
```
resources/subjects/programacion.tres            Materia: jefe, arena, tinte, recompensa, enemigos y plantillas propias
scripts/bosses/el_arquitecto.gd                 Jefe: ataques, "aprendizaje" y reglas de justicia
scripts/bosses/hazards/code_wall.gd             Barrido de código
scripts/bosses/hazards/digital_echo.gd          Copia digital
scripts/enemies/enemy_compile_error.gd          Error de compilación
scripts/enemies/enemy_robot.gd                  Robot de práctica
scripts/combat/homing_projectile.gd             Proyectil teledirigido (Núcleo neuronal)
scripts/core/game.gd                            _build_semester / _start_block / _next_block
```
**Para añadir una materia** (lo usaré en 6B y 6C):
1. Crea su `SubjectData`.
2. Añádela a `subjects` en el nodo Game.

El orden, la dificultad por bloque y la pantalla final se ajustan solos.

## 6. Limitaciones honestas
- **Solo hay 2 de 5 materias.** El «semestre aprobado» actual termina sin jefe final; eso llega en 6C.
- **La sinergia del GDD Núcleo neuronal + Ancho de banda** necesita el objeto de Redes: llegará en 6C.
- **El arte sigue siendo provisional** (polígonos) y no hay sonido.
- **Balance:** la vida del Arquitecto, la frecuencia de ataques y el +25 % por bloque son un primer intento. Dime si algo se siente injusto o demasiado fácil.

## 7. Siguiente paso
**No empiezo la parte 6B hasta que confirmes que esta funciona.** Cuéntame:
- cómo se siente El Arquitecto;
- si el paso entre bloques es claro.
