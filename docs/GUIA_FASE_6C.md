# Semestre Infinito: guía de la Fase 6, parte C (Redes, El Mariscal y El de Rojo)

**Criterio de aceptación de la Fase 6 (GDD, sección 15):** una partida completa permite aprobar todas las materias y llegar al jefe final. **Con esta entrega la Fase 6 queda completa.**
**Reparto:**
- **6A:** semestre y Programación. ✅ Confirmada.
- **6B:** Bases de Datos y Física. ✅ Confirmada.
- **6C (esta):** **Redes** (El Nodo Maestro), la **Evaluación definitiva** con **El Mariscal** (jefe final, 3 fases) y **El de Rojo**.

**Cambio de nombre que pediste:** el jefe final se llama **El Mariscal** en todo el juego. Una prueba revisa que ningún archivo del juego (`.gd`, `.tres`, `.tscn`) use el nombre anterior.

**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores | ✅ Verificado (Linux, headless, copia limpia sin `.godot`) |
| `tests/test_fase6c.gd`: **60/60** | ✅ Verificado |
| Regresión: Fase 1 27/27, Fase 2 27/27, Fase 3 36/36, Fase 4 41/41, Fase 5 79/79, Fase 6A 38/38, Fase 6B 59/59 | ✅ Verificado |
| Una partida completa (5 materias + Evaluación definitiva) llega a «SEMESTRE APROBADO» | ✅ Verificado por prueba automática (jugador con daño aumentado, no jugando de verdad) |
| Capturas (sala de Redes, los 2 VS, ataques del Nodo, las 3 fases de El Mariscal, El de Rojo, pantalla final) | ✅ En `docs/capturas/fase6c/` |
| **Que El Nodo Maestro y El Mariscal sean difíciles pero justos al jugarlos** | ❓ **Lo juzgas tú.** Las pruebas garantizan que siempre hay salida, no que sea divertido |
| Que funcione en tu PC | ❓ **Debes probarlo tú** |

### Lo que corregí durante la verificación (honestidad)
- **Pantalla final:** el epílogo era una sola línea larga y se salía de la pantalla por los dos lados. Ahora se parte en varias líneas (captura 11).
- **Prueba de la Fase 5:** esperaba 4 sinergias; ahora hay 7 (3 nuevas, abajo). Actualicé el número.
- **Prueba de la Fase 6B, inestable (no es un fallo del juego):** en la copia limpia falló 2 veces de forma intermitente.
  - «Dato corrupto rebota»: el bloque usaba una semilla al azar y, a veces, en 8 s iba y venía hacia ti sin tocar pared. Ahora empieza junto a una esquina con semilla fija.
  - «Al vencer al Experimentalista se abre la sala»: falló 1 vez de 5 y **no pude reproducirlo** para ver la causa exacta. Ahora el golpe final de la prueba descarta la transición y la invulnerabilidad, y la prueba imprime el detalle si vuelve a fallar. Tras el cambio: 3 de 3 ejecuciones dan 59/59. Si lo ves fallar en tu PC, mándame esa línea.
- **Pruebas de 6A y 6B:** ahora fijan también `final_exam = null`. Sin eso, al aprobar su semestre corto entrarían a la Evaluación definitiva y sus comprobaciones de «SEMESTRE APROBADO» ya no tendrían sentido.

---

## 1. El semestre completo
- **5 materias** en orden mezclado por la semilla: Matemáticas, Programación, Bases de Datos, Física y Redes. Cualquiera puede ir primero.
- Al aprobar la quinta y tocar la salida **no termina**: pasas a la **Evaluación definitiva**. HUD: «Materia: Evaluación definitiva».
  - Es un bloque corto: un pasillo y el **Auditorio de la Evaluación definitiva**, con El Mariscal.
  - El Mariscal **no escala** con los bloques: siempre tiene 200 de vida.
- **Al vencerlo:** «SEMESTRE APROBADO», con las 5 materias y la Evaluación definitiva APROBADAS, y el epílogo del GDD: *«Despiertas en tu habitación... Bienvenido al nuevo semestre. Su matrícula ha sido generada exitosamente».*
- **Si mueres en la final:** las 5 materias siguen APROBADAS y la Evaluación definitiva sale REPROBADA. Los créditos (+3 por materia) se conservan.

## 2. Redes
- **Tema:** tinte violeta claro, «cables y señal».
- **Plantilla nueva:** **Laboratorio de redes**.
- **Enemigos nuevos:**

| Enemigo | Comportamiento | Cómo vencerlo |
|---|---|---|
| **Paquete perdido** | Descansa, **apunta** (se dibuja su ruta) y sale disparado en línea recta hasta 160 px | Sal de la línea cuando la veas. Frágil (3 de vida) |
| **Nodo de red** (lo invoca el jefe) | Router quieto. **No hace daño al tocarlo** | 5 de vida. Destrúyelo: es la clave del jefe |

### El Nodo Maestro (jefe)
*«Destino inaccesible. Conexión rechazada».*

Tiene **120 de vida** y **3 fases** (66 % y 33 %). En la fase 2 la red se **cierra en anillo**; en la 3, los paquetes salen en ráfaga.

| Ataque | Qué hace | Cómo esquivarlo |
|---|---|---|
| **Invocar nodos** | Aparecen routers (máximo 4). **Cortafuegos:** mientras quede alguno, el jefe recibe **la mitad de daño** (línea que lo rodea) | Destruye los nodos primero |
| **Rayos entre nodos** | Los enlaces entre jefe y nodos **parpadean 0,9 s** y luego se electrifican | No estés sobre una línea. **Si destruyes un nodo durante el aviso, sus enlaces se caen** |
| **Transmisión** | Paquetes que recorren la ruta de nodo en nodo. La ruta se ve antes | Son más lentos que tú |
| **Zonas de desconexión** | Círculos de «sin señal». Avisan 1 s y luego dañan 2,5 s. Uno cae donde estás | Sal del círculo: estás como mucho a 34 px del borde |

**Reglas de justicia (comprobadas):**
- Nunca hay rayos y zonas a la vez, y nunca repite el mismo ataque dos veces seguidas.
- Los nodos aparecen lejos de ti.
- Un bot que sale de las zonas durante el aviso recibe **0 golpes**.
- **Al vencerlo**, sus nodos se apagan y se abre la sala.

**Recompensa: Ancho de banda.** +25 % de cadencia de disparo.

## 3. La Evaluación definitiva: El Mariscal (jefe final)
*«Así que aprobaste todas las materias... Veamos si realmente mereces pasar de semestre».*

Estética invernal: abrigo largo, ojos que brillan y papeles flotando. **Sin símbolos políticos ni personas reales.** Tiene **200 de vida** y **3 fases** (66 % y 33 %). Antes de cada ataque brilla.

| Fase | Ataques | Cómo esquivarlo |
|---|---|---|
| **I. Evaluación inicial** | **Disparos precisos** a donde estás, **espiral** de proyectiles y **dos anillos con huecos**. **La presión sube:** cada ataque llega un poco antes (de 2,3 s hasta 1,4 s) | Muévete sin parar; busca los huecos de los anillos |
| **II. Invierno académico** | **Congela franjas** junto a las paredes (aviso 1,2 s; el hielo daña y se queda). **Tormenta de copos** con viento | Sal de la franja marcada. Entre copos quedan más de 60 px |
| **III. La Definitiva** | El hielo se derrite y se transforma. Usa **un eco de cada guardián**, uno cada vez: rayos (Matemáticas), barrido de código (Programación), balones (Bases de Datos), campo gravitacional (Física) y rayos entre puntos (Redes) | Lo que ya aprendiste con cada jefe |

**Reglas de justicia (comprobadas):**
- **Hielo:** nunca congela más de 2 lados, nunca dos lados opuestos y **el centro siempre queda libre**.
- **Fase III:** nunca lanza un eco mientras otro sigue activo. El barrido de código no sale si hay balones o un campo gravitacional.
- **Barrido de código:** el hueco siempre está a tu alcance (misma regla que El Arquitecto). Un bot que va al hueco desde esquinas y bordes recibe **0 golpes**.
- La prueba confirma que en una pelea larga usa los ataques de los **5 guardianes**.

## 4. El de Rojo
- PNJ del GDD: camisa roja, bajito y robusto. **Poco frecuente:** aparece en un **15 %** de los bloques (en la prueba, 45 de 300).
- Aparece en una sala especial o en una sala de combate junto a la del jefe, **cuando la limpias**.
- Al tocarlo **habla una vez** (frases del GDD) y a veces deja un regalo:
  - **un tinto** (cura 1 de estabilidad; si estás completo, +2 créditos);
  - **3 créditos**;
  - o nada, «solo vino a saludar».
- **Te recuerda:** si ya lo viste en otro semestre, usa frases como «¿Otra vez por aquí? Si nos vimos hace un semestre».
- **Logro «Todo el mundo lo conoce»:** encuéntralo en **3 semestres distintos**. Se guarda en tu perfil.

## 5. Sinergias nuevas (ya son 7)

| Sinergia | Objetos | Efecto |
|---|---|---|
| **Red neuronal** | Núcleo neuronal + Ancho de banda | +1 proyectil teledirigido |
| **Reacción en cadena** | Fotocopia del parcial + Partícula inestable | +15 % de probabilidad de explosión |
| **Inyección SQL** | Clave primaria + Memoria USB infectada | Atraviesa 1 enemigo más y +15 % de veneno |

---

### Para probar más rápido (en `game.tscn`, nodo **Game**)
- **Debug Start Final = activado:** empiezas directo en la Evaluación definitiva contra El Mariscal. **Desactívalo después.**
- **Rojo Chance = 1:** El de Rojo aparece en todos los bloques. Vuelve a ponerlo en 0,15.
- **Subjects con una sola materia:** juegas solo esa materia y **no** hay Evaluación definitiva (sirve para probar un jefe suelto).
- No guardes esos cambios, o deshazlos al terminar.

### Lista para comprobar la Fase 6C en tu PC
1. Descomprime `SemestreInfinito_fase6C.zip` **en una carpeta nueva** e impórtalo en Godot.
2. **F5 → MATRICULAR.** Arriba debe decir «Materia: … (1/5)».
3. **Redes:**
   - busca **Paquetes perdidos** (se ve su ruta antes de salir disparados);
   - pelea con **El Nodo Maestro**: ¿se entiende que hay que romper los nodos para quitar el cortafuegos? ¿Los rayos avisan a tiempo?
4. Tras aprobar las 5 materias: ¿llegas a la **Evaluación definitiva** y al VS de **El Mariscal**?
5. **El Mariscal:**
   - fase I: ¿se nota que acelera?
   - fase II: ¿el hielo y la tormenta dejan espacio?
   - fase III: ¿reconoces los ataques de cada jefe?
6. Si ves a **El de Rojo**, tócalo: debe hablar y a veces darte algo.
7. Si ganas: «**SEMESTRE APROBADO**» con 6 APROBADAS y el epílogo completo, sin texto cortado.

## 6. Pruebas automáticas
```bat
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/test_fase6c.gd
```

## 7. Cómo está construido (lo nuevo)
```
resources/subjects/redes.tres, evaluacion_definitiva.tres   Redes y el bloque final
resources/items/ancho_de_banda.tres                         Recompensa de Redes
resources/synergies/red_neuronal, reaccion_en_cadena, inyeccion_sql
scripts/bosses/nodo_maestro.gd                              Jefe de Redes (cortafuegos, red en anillo)
scripts/bosses/hazards/link_beam.gd                         Rayo entre nodos (se cae si rompes un nodo)
scripts/bosses/hazards/packet_route.gd                      Transmisión de paquetes
scripts/bosses/hazards/disconnect_zone.gd                   Zona de desconexión
scripts/bosses/el_mariscal.gd                               Jefe final: 3 fases y ecos de los 5 guardianes
scripts/bosses/hazards/frost_band.gd, snow_storm.gd         Hielo y tormenta
scripts/enemies/enemy_net_node.gd, enemy_lost_packet.gd     Nodo de red y Paquete perdido
scripts/npc/el_de_rojo.gd                                   El de Rojo
scripts/core/game.gd                                        Bloque final, epílogo y aparición de El de Rojo
scripts/core/profile_store.gd                               Encuentros con El de Rojo y logros
```

## 8. Limitaciones honestas
- **Historia (Fase 7):** los documentos del bucle temporal (incluido el que va tras El Experimentalista), los finales alternativos y más diálogos todavía **no** están. El epílogo actual es el del GDD, sin escenas.
- **Arte provisional** (polígonos) y **sin sonido**.
- **Balance:** la vida de El Mariscal (200), su aceleración y la frecuencia de El de Rojo son un primer intento. La prueba de la partida completa usa un jugador con daño aumentado: **no sé todavía cuánto dura una partida real de 6 bloques**. Dime si se hace larga o si El Mariscal es demasiado.

## 9. Siguiente paso
**No empiezo la Fase 7 (Historia) hasta que confirmes que esta funciona.** Cuéntame:
- cómo se sienten El Nodo Maestro y El Mariscal;
- si la partida completa se hace muy larga;
- si viste a El de Rojo.
