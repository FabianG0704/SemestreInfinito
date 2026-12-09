# Semestre Infinito: guía de la Fase 3 (combate)

**Criterio de aceptación (GDD, sección 15):** limpiar una sala abre sus puertas y permite obtener recompensas.
**Trabajo de la fase:** enemigos reutilizables, patrones de ataque, estadísticas, daño y recompensas.
**Motor:** el mismo (Godot 4.7.2 Standard). No hay que descargar nada.

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores ni advertencias | ✅ Verificado (Linux, headless) |
| `tests/test_fase3.gd`: **36/36** (estadísticas, los 6 enemigos, dificultad por distancia, recompensas en una partida real) | ✅ Verificado |
| Regresión: `test_fase1.gd` 27/27 y `test_fase2.gd` 25/25 | ✅ Verificado |
| Capturas renderizadas | ✅ En `docs/capturas/fase3/` |
| Que la dificultad sea **justa y divertida** | ❓ **Esto lo tienes que decidir tú jugando.** Los números son propuestas (GDD, sección 16) |
| Que funcione en tu PC | ❓ **Lo debes probar tú** |

**Un ajuste que hice gracias a las pruebas:** la Fecha límite empezaba la cuenta regresiva a 72 px, pero su explosión solo alcanzaba 56 px. Si te quedabas quieto, nunca te dañaba. Ahora la cuenta empieza a 64 px y la explosión alcanza 80 px, así que **hay que alejarse**, que es la idea del enemigo.

## 1. Actualizar

Lo mismo que la vez anterior:
1. Cierra Godot y renombra tu carpeta a `SemestreInfinito_fase2`.
2. Descomprime `SemestreInfinito_fase3.zip` en Documentos.
3. Importa `project.godot` y pulsa **F5**.

## 2. Qué hay de nuevo al jugar

### Los 6 enemigos comunes del GDD

| Enemigo | Comportamiento | Aviso antes del peligro | Aparece desde |
|---|---|---|---|
| **Parcial sorpresa** (hoja) | Te persigue rápido. 3 de vida | Parpadeo al aparecer (todos lo tienen) | Distancia 1 |
| **Trabajo pendiente** (libros) | Lento y muy resistente (8). Casi no retrocede al recibir disparos | Lo ves venir | Distancia 1 |
| **Bug** (cuadro verde) | Avanza en zigzag. **Al morir se divide en 2 bugs pequeños** | La sala no se abre hasta matar a los pequeños | Distancia 1 |
| **Compañero fantasma** | Persigue, se desvanece, **reaparece en otro lugar** y repite. Desvanecido no recibe ni hace daño | Parpadea antes de volver a ser tangible | Distancia 2 |
| **Estrés** (sombra morada) | Mantiene la distancia y dispara **ráfagas de 8 proyectiles**; cada ráfaga va girada respecto a la anterior | **Se infla y se pone rojo** medio segundo antes de disparar | Distancia 2 |
| **Fecha límite** (reloj) | Se acerca despacio. Cerca de ti **se detiene, muestra una cuenta regresiva y explota** (2 de daño, radio 80 px) | Número rojo y parpadeo cada vez más rápido | Distancia 3 |

"Distancia" es cuántas salas hay entre esa sala y el inicio. **Cuanto más lejos, más enemigos difíciles.** El Aula de parciales puede tener de todos. Así, la dificultad depende de la posición de la sala y no de la plantilla (GDD, sección 4).

### Recompensas
- Al limpiar una sala aparece en el centro **créditos** (1 a 3) o un **Café de la cafetería** (+1 estabilidad).
- Con la estabilidad llena **el café no se consume**: puedes volver por él cuando te hagan daño.
- Si no recoges la recompensa, **sigue ahí cuando vuelves**. Si la recogiste, no reaparece.
- Los créditos se ven arriba (en amarillo). Todavía no hay en qué gastarlos: la Cafetería (tienda) llega con los objetos.

### Disparos críticos
Tienes un 5 % de probabilidad de crítico: el disparo sale **más grande y naranja** y hace el doble de daño.

### Todo sale de la semilla
Con la misma semilla aparecen **los mismos enemigos y las mismas recompensas** en cada sala, recorras el mapa en el orden que sea. Cada sala tiene su propio generador aleatorio, derivado de la semilla.

### Lista para comprobar la Fase 3 en tu PC

- [ ] En las primeras salas solo salen Parciales sorpresa, Trabajos pendientes y Bugs.
- [ ] Al matar un Bug salen 2 pequeños, y la sala no se abre hasta matarlos.
- [ ] El Compañero fantasma desaparece, reaparece en otro sitio y no le puedes dar mientras está transparente.
- [ ] El Estrés se infla y enrojece antes de disparar, y sus balas te quitan estabilidad y chocan con paredes y pupitres.
- [ ] La Fecha límite muestra la cuenta regresiva y, si te alejas a tiempo, no te daña.
- [ ] Al limpiar una sala aparece créditos o café en el centro, y se recoge al tocarlo.
- [ ] El café con la estabilidad llena se queda en el suelo.
- [ ] Ves de vez en cuando un disparo naranja más grande (crítico).
- [ ] **Opinión:** ¿está muy fácil, muy difícil o bien? (ver sección 4 para ajustarlo)

## 3. Pruebas automáticas

```bat
cd /d "%USERPROFILE%\Documents\SemestreInfinito"
"C:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_fase1.gd
"C:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_fase2.gd
"C:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_fase3.gd
```
Resultados esperados: `27/27`, `25/25` y `36/36`. La de la Fase 3 tarda unos 30 segundos porque espera a que los enemigos actúen en tiempo real.

## 4. Cómo ajustar la dificultad (sin programar)

Todo se cambia en el **Inspector**:

| Qué quieres cambiar | Dónde |
|---|---|
| Velocidad, vida, daño o aviso de un enemigo | Abre `scenes/enemies/<enemigo>.tscn` → nodo raíz (velocidad, daño por contacto, tiempo de aviso...) y `HealthComponent` (vida) |
| Ráfagas del Estrés | `estres.tscn` → Attack Interval, Bullets Per Burst, Bullet Speed |
| Explosión de la Fecha límite | `fecha_limite.tscn` → Trigger Distance, Countdown Time, Explosion Radius, Explosion Damage |
| Desde qué distancia aparece un enemigo y con qué frecuencia | `resources/enemies/<enemigo>.tres` → Min Distance y Weight |
| Tus estadísticas base | `scenes/player/player.tscn` → nodo `Stats` |
| Probabilidad de café y cantidad de créditos | `scenes/main/game.tscn` → nodo `Game` → grupo Recompensas |

Después de cambiar números, vuelve a correr `test_fase3.gd`. Algunas pruebas comprueban valores concretos (por ejemplo, que el Trabajo pendiente tenga 8 de vida), así que pueden fallar a propósito. Si cambias un valor y la prueba falla solo por eso, dímelo y la actualizo.

## 5. Cómo está construido

```text
scripts/enemies/
├── enemy.gd            Base de TODOS los enemigos: aviso, vida, parpadeo, retroceso, contacto, muerte
├── enemy_chaser.gd     Perseguidor (Parcial sorpresa y Trabajo pendiente: mismo script, otros valores)
├── enemy_bug.gd        Zigzag + dividirse al morir
├── enemy_ghost.gd      Máquina de estados: perseguir → desvanecerse → reaparecer
├── enemy_shooter.gd    Mantener distancia + aviso + ráfaga radial alternada
├── enemy_deadline.gd   Acercarse → cuenta regresiva → explotar
└── enemy_entry.gd      Recurso: escena + distancia mínima + peso (lista de enemigos)
scripts/combat/
├── player_stats.gd     Estadísticas con modificadores (suma y multiplicación por origen)
├── projectile.gd       Mismo script para disparos del jugador y de enemigos (cambia la capa)
└── health_component.gd (+ set_max_health)
scripts/items/pickup.gd     Créditos y café
scripts/effects/explosion.gd  Efecto visual de explosión
resources/enemies/*.tres    La lista de enemigos (editable)
```

**Decisiones:**
- **Herencia con ganchos.** `Enemy` tiene el comportamiento común. Cada enemigo solo sobrescribe `_desired_velocity` (cómo se mueve), `_behaviour_process` (temporizadores y ataques), `_on_activated` y `_on_death`. Un enemigo nuevo ocupa entre 30 y 60 líneas.
- **Los enemigos no conocen la estructura de la sala.** Para crear algo (bug hijo, proyectil, explosión) emiten la señal `spawn_requested` y la sala decide dónde va. Es el mismo principio de señales del GDD.
- **Estadísticas con modificadores por origen.** Cada objeto de la Fase 5 hará `stats.add_modifier("cafe_recalentado", "fire_rate", +1)` y podrá quitarse sin afectar a los demás. Esto prepara las sinergias sin implementarlas todavía.
- **Capas de física:** 1 mundo, 2 jugador, 3 enemigos, 4 proyectiles del jugador, 5 proyectiles enemigos.

## 6. Limitaciones honestas de esta Fase 3

- **El Aula de parciales sigue siendo provisional:** es una sala con 6 enemigos comunes. El Retoño de Zeus es la **Fase 4**.
- **Los créditos aún no se pueden gastar.** La Cafetería (tienda) depende de los objetos (Fase 5).
- **No hay objetos todavía** (Café recalentado, Lapicero prestado...). El sistema de estadísticas está listo para recibirlos, pero los objetos y sus sinergias son la **Fase 5**.
- **Los enemigos no tienen IA de caminos.** Van en línea recta hacia ti y pueden atascarse detrás de pupitres. Es aceptable para salas pequeñas; si molesta, se puede añadir navegación (NavigationAgent2D) más adelante.
- **El balance no está probado con jugadores.** Los números son una primera propuesta.
- Gráficos provisionales y todavía sin sonido.

## 7. Siguiente paso

Prueba la lista de la sección 2 y dime qué funciona, qué falla y **qué tal se siente la dificultad**. Cuando confirmes, pasamos a la **Fase 4: primer jefe**, el bloque de Matemáticas con **El Retoño de Zeus** y sus fases de combate.
