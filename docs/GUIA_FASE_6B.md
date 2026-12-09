# Semestre Infinito: guía de la Fase 6, parte B (Bases de Datos y Física)

**Criterio de aceptación de la Fase 6 (GDD, sección 15):** una partida completa permite aprobar todas las materias y llegar al jefe final.
**Reparto:**
- **6A:** semestre y Programación. ✅ Confirmada.
- **6B (esta):** **Bases de Datos** (El Guardián del Registro) y **Física** (El Experimentalista). El semestre pasa a tener **4 materias**.
- **6C:** Redes (El Nodo Maestro), **El Soviético** (jefe final) y **El de Rojo**.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase6b.gd`: **59/59** | ✅ Verificado |
| Regresión: Fase 1 27/27, Fase 2 27/27, Fase 3 36/36, Fase 4 41/41, Fase 5 79/79, Fase 6A 38/38 | ✅ Verificado |
| Capturas (las dos salas nuevas, los 2 VS, ataques de ambos jefes, semestre de 4 materias) | ✅ En `docs/capturas/fase6b/` |
| **Que los dos jefes sean difíciles pero justos al jugarlos** | ❓ **Lo juzgas tú.** Las pruebas garantizan que siempre hay salida, no que sea divertido |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Lo que las pruebas me obligaron a corregir (honestidad)
- **Barrida del Guardián:** el aviso rojo era un poco más estrecho que el golpe real (calculé mal el tamaño de tu personaje). Ahora cubre todo el golpe, y tras cada barrida el jefe se queda quieto **0,5 s**.
- **Escudo de portero:** giraba demasiado rápido. Aunque lo rodearas, no llegabas a su espalda antes de que bajara el escudo. Ahora ataja solo lo que llega a menos de 60° de su frente y gira más lento.
- **Prueba de la Fase 6A:** ahora fija su semestre de 2 materias (Matemáticas + Programación). Sin eso, con 4 materias, sus comprobaciones de «(1/2)» ya no tendrían sentido.

---

## 1. El semestre ahora tiene 4 materias
- El orden se mezcla según la semilla. Cualquiera de las 4 puede ir primero.
- Todo lo de la 6A sigue igual:
  - conservas morral, estabilidad y créditos entre bloques;
  - por cada bloque superado, los enemigos tienen +25 % de vida y el jefe +15 %;
  - cada materia aprobada da +3 créditos académicos.
- **Para probar un jefe directamente:** en `game.tscn`, nodo **Game**, propiedad **Subjects**, deja temporalmente **solo** la materia que quieras probar. Para volver al semestre completo, deshaz el cambio y no guardes.
  - Otra opción: **Fixed Seed = 5** empieza por **Bases de Datos**.

## 2. Bases de Datos
- **Tema:** tinte verde, «servidores y cancha».
- **Plantilla nueva:** **Sala de servidores**, con filas de racks.
- **Enemigo nuevo:**

| Enemigo | Comportamiento | Cómo vencerlo |
|---|---|---|
| **Dato corrupto** | Bloque que se desliza **en diagonal** y **rebota** en paredes y pupitres. Cada 3 s se detiene a «corromperse» (tiembla) y sale en diagonal hacia ti | Resistente (5 de vida). Aprovecha cuando se detiene |

### El Guardián del Registro (jefe)
*«Aquí no entra nadie sin estar registrado».*

Tiene **110 de vida** y **2 fases** (la segunda al 50 %). Antes de cada ataque **brilla en verde**.

| Ataque | Qué hace | Cómo esquivarlo |
|---|---|---|
| **Balones de energía** | Balones que **rebotan** contra paredes y bloques. Máximo 3 a la vez. Son inofensivos mientras aparecen | Son más lentos que tú. Mira hacia dónde rebotan |
| **Barrida** | Una **franja roja** marca su recorrido y luego embiste en línea recta. En la fase 2 hace dos seguidas | **Sal de la franja roja.** Después se queda quieto medio segundo: es tu momento para dispararle |
| **Bloques de datos** | Cuadros verdes avisan dónde caerán **bloques** que se vuelven obstáculos | Nunca caen sobre ti ni a tu lado, y nunca te encierran |
| **Portero** | Levanta un **escudo** (arco celeste) que **ataja tus disparos de frente**. Al bajarlo, despeja un balón hacia ti | **Rodéalo de cerca** y dispárale por la espalda. El escudo gira más lento que tú |
| **Eliminación en cascada** (fase 2) | La sala se divide en franjas. Una de cada dos se **borra** en cascada, de un lado al otro, y después le toca a las otras. **Borra también los bloques** | Al ver el aviso, ponte en una franja que no esté marcada y, en la segunda oleada, vuelve a cambiar. Tu franja siempre se borra primero |

**Reglas de justicia (comprobadas en las pruebas):**
- **Barrida:**
  - Un bot sale de la franja en perpendicular en 18 barridas (fases 1 y 2, 6 posiciones) y la barrida lo golpea **0 veces**.
  - Ojo: si después te quedas pegado a él, su contacto sí hace daño, como el de cualquier enemigo.
- **Cascada:**
  - La franja segura está a **58 px** como mucho. Llegas en 0,45 s, y el aviso dura 1,1 s.
  - Un bot que va a la franja segura recibe **0 golpes** en 5 cascadas.
  - Durante la cascada el jefe no lanza nada más y los balones se borran.
- **Bloques:**
  - En una pelea de 70 s ningún bloque apareció sobre el jugador ni dejó parte de la sala encerrada.
  - Si te pones donde iba a caer un bloque, ese bloque no aparece.
- **Al vencerlo**, se borran sus bloques y balones.

**Recompensa: Clave primaria.** +15 de velocidad, y tus disparos **atraviesan a un enemigo** y siguen.

## 3. Física
- **Tema:** tinte ámbar, «aparatos y anomalías».
- **Plantilla nueva:** **Laboratorio de física**.
- **Enemigo nuevo:**

| Enemigo | Comportamiento | Cómo vencerlo |
|---|---|---|
| **Partícula cargada** | Se acerca **en espiral**. Cada 2 s invierte su carga (+ roja / − azul) y con ella el sentido del giro | Frágil (2 de vida) pero rápida. Dispárale cuando cambia de sentido |

### El Experimentalista (jefe)
*«La teoría era correcta. El problema siempre fue el estudiante».*

Tiene **100 de vida** y **3 fases** (66 % y 33 %). Antes de cada ataque **brilla en violeta**.

| Ataque | Qué hace | Cómo esquivarlo |
|---|---|---|
| **Campo gravitacional** | Un pozo violeta que te **atrae**. Su núcleo oscuro hace daño. En la **fase 3** se invierte a mitad de efecto y te **empuja hacia fuera** («inversión temporal»): parpadea en blanco antes de cambiar | Camina en contra: siempre avanzas |
| **Partículas cargadas** | Abanico de proyectiles + y −. Curvan en sentidos opuestos un momento y luego siguen rectos | Colócate entre ellas; no dan vueltas |
| **Matraces** | Proyectiles parabólicos. Un **círculo verde** marca dónde caen desde que los lanza. Lanza 1, 3 o 4 según la fase | Sal del círculo |
| **Inversión gravitacional** (fase 2+) | Flechas naranjas: **toda la sala te arrastra** hacia un lado y luego hacia el contrario | Camina en contra |

**Reglas de justicia (comprobadas):**
- **Empujes:**
  - Nunca hay un campo y una inversión de la sala a la vez, ni dos campos a la vez.
  - **Ningún empuje puede superar el 60 % de tu velocidad.** El límite está en el propio jugador, así que vale para cualquier jefe futuro.
  - Una prueba con el jugador real (input simulado) confirma que junto al núcleo, caminando hacia fuera, te alejas.
- **Matraces:**
  - Un bot que sale de las marcas recibe 0 golpes en 24 matraces (fases 1 a 3).
  - En todos los casos el punto seguro se alcanza antes de que caigan.

**Recompensa: Partícula inestable.** 25 % de probabilidad de una **pequeña explosión violeta** al impactar. Daña a los enemigos cercanos.

---

### Lista para comprobar la Fase 6B en tu PC
1. Descomprime `SemestreInfinito_fase6B.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **F5 → MATRICULAR.** Arriba debe decir «Materia: … (1/4)».
3. **Bases de Datos:**
   - busca **Datos corruptos** (rebotan en diagonal) en la Sala de servidores;
   - pelea con **El Guardián**:
     - ¿la franja roja de la Barrida te avisa a tiempo?
     - ¿puedes rodearlo cuando levanta el escudo?
     - ¿se entiende la Eliminación en cascada?
4. **Física:**
   - busca **Partículas cargadas** (espirales + / −);
   - pelea con **El Experimentalista**: ¿se siente el tirón del campo sin ser injusto? ¿Ves bien los círculos de los matraces?
5. Recoge **Clave primaria** (dispara a dos enemigos en fila) y **Partícula inestable** (verás explosiones violetas de vez en cuando).
6. Si llegas al final: «**SEMESTRE APROBADO**» con las 4 materias APROBADAS.

## 4. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase6b.gd
```

## 5. Cómo está construido (lo nuevo)
```
resources/subjects/bases_de_datos.tres, fisica.tres      Las 2 materias nuevas
scripts/bosses/guardian_del_registro.gd                  Jefe de Bases de Datos
scripts/bosses/hazards/energy_ball.gd                    Balón que rebota
scripts/bosses/hazards/dash_warning.gd                   Franja de aviso de la Barrida
scripts/bosses/hazards/data_block_drop.gd                Bloques de datos (con comprobación de seguridad)
scripts/bosses/hazards/cascade_delete.gd                 Eliminación en cascada
scripts/bosses/el_experimentalista.gd                    Jefe de Física
scripts/bosses/hazards/gravity_well.gd                   Campo gravitacional
scripts/bosses/hazards/charged_shot.gd                   Partícula con carga (proyectil curvo)
scripts/bosses/hazards/flask_lob.gd                      Matraz parabólico
scripts/bosses/hazards/arena_tilt.gd                     Inversión gravitacional de la sala
scripts/enemies/enemy_corrupt_data.gd                    Dato corrupto
scripts/enemies/enemy_charged_particle.gd                Partícula cargada
scripts/rooms/room.gd                                    Bloques dinámicos + "¿el suelo sigue conectado?"
scripts/player/player.gd                                 add_push() con límite del 60 % de tu velocidad
scripts/combat/projectile.gd                             Perforación y explosiones
```

## 6. Limitaciones honestas
- **Quedan Redes y El Soviético (6C).** El «semestre aprobado» todavía termina sin jefe final.
- **El documento del bucle:** el GDD dice que, al vencer a El Experimentalista, encuentras un documento que explica el reinicio temporal. Eso es **historia (Fase 7)**, así que todavía no aparece.
- **Arte provisional** (polígonos) y **sin sonido**.
- **Balance:** la vida de los jefes, la frecuencia de ataques y la fuerza de los empujes son un primer intento. Dime si algo se siente injusto o demasiado fácil.

## 7. Siguiente paso
**No empiezo la 6C hasta que confirmes que esta funciona.** Cuéntame:
- cómo se sienten El Guardián y El Experimentalista;
- si los empujes de Física se sienten bien o molestan.
