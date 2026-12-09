# Semestre Infinito: guía de la Fase 4 (primer jefe: Matemáticas)

**Criterio de aceptación (GDD, sección 15):** se puede completar un bloque desde la sala inicial hasta la aprobación de la materia.
**Trabajo de la fase:** el bloque de Matemáticas y El Retoño de Zeus, con fases de combate. También incluí lo que pediste al probar la Fase 3.
**Motor:** el mismo (Godot 4.7.2 Standard).

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| Importa y corre en Godot 4.7.2 sin errores ni advertencias | ✅ Verificado (Linux, headless) |
| `tests/test_fase4.gd`: **41/41**. Cubre búsqueda de caminos, enemigos nuevos, peligros del jefe, sus 4 ataques, fase 2 y el bloque completo hasta «Materia aprobada» | ✅ Verificado |
| Regresión: Fase 1 27/27, Fase 2 25/25, Fase 3 36/36 | ✅ Verificado |
| Capturas del jefe (presentación, fase 2, materia aprobada) | ✅ En `docs/capturas/fase4/` |
| **Que el jefe sea difícil pero justo** | ❓ **Solo lo puedes juzgar tú jugando.** Las pruebas confirman que los ataques funcionan y dañan, no que el balance sea bueno |
| Que funcione en tu PC | ❓ **Lo debes probar tú** |

## 1. Lo que pediste tras la Fase 3

### Los enemigos ya no se atascan
Antes iban en línea recta hacia ti. Ahora **rodean pupitres, columnas y paredes**.

- **Cómo funciona:** cada sala construye una rejilla **A\*** (`AStarGrid2D`, incluida en Godot) a partir de sus baldosas.
  - Si el enemigo te ve en línea recta, va directo.
  - Si no, pide el camino y se dirige al punto más lejano del camino que sí puede ver. Así se mueve con naturalidad, no en zigzag de casilla en casilla.
  - El camino se recalcula 5 veces por segundo.
- **Por qué no `NavigationAgent2D`:** obliga a hornear mallas de navegación y a configurar polígonos de navegación en el TileSet. En salas de baldosas fijas, A\* sobre la rejilla da el mismo resultado, es más ligero y se puede probar de forma exacta. Si en el futuro hay salas con formas libres, se puede cambiar.
- **Verificado:** en un muro de pupitres con un solo hueco, el enemigo con búsqueda de caminos llega hasta ti. El mismo enemigo sin ella se queda atascado a más de 150 px.

### Enemigos más diferenciados
- **Parcial sorpresa:** cuando está cerca y te ve, **tiembla en rojo** (aviso) y **se lanza** a 260 px/s. Si lo esquivas, queda quieto un momento: es tu oportunidad.
- **Trabajo pendiente:** cuanto más daño recibe, **más rápido va** (de 32 a 85 px/s) y se pone rojo. Ya no conviene dejarlo a medias.

### Jefes más difíciles
El Retoño de Zeus tiene **90 de vida, 4 ataques, 2 fases** y una lluvia de rayos en la fase 2. Con el daño base (1 por disparo, 3 disparos por segundo) el combate dura **unos 30–45 segundos** si aciertas casi todo. Si te parece demasiado, en la sección 4 te digo qué tocar.

## 2. El Retoño de Zeus

Al entrar al Aula de parciales:
1. La puerta se cierra.
2. Aparece la **presentación** (*PARCIAL DE MATEMÁTICAS — El Retoño de Zeus — «Puedes escapar de muchas cosas, pero no de las matemáticas».*).
3. Aparece la **barra de vida** abajo. La marca blanca del centro indica el cambio de fase.

**Fase 1 (100 % → 50 %).** Antes de cada ataque **el árbol brilla en amarillo**. Nunca repite el mismo ataque dos veces seguidas.

| Ataque | Qué hace | Cómo esquivarlo |
|---|---|---|
| **Onda senoidal** | 3 proyectiles que avanzan ondulando como una función seno | Muévete en perpendicular a la onda |
| **Plano cartesiano** | Rayos sobre el eje X y el eje Y que pasan por donde estás. Primero se ven líneas finas parpadeando | Sal de la cruz antes de que caiga el rayo |
| **Triángulo** | Rayos en forma de triángulo alrededor tuyo | Sal del triángulo o quédate en el centro |
| **Raíces** | Brotan bajo tus pies y en otros puntos (círculo marrón de aviso). Después **quedan como obstáculos** que bloquean el paso y los disparos | Muévete al ver el círculo; úsalas como cobertura |

**Fase 2: Tormenta eléctrica (≤ 50 %).** Tiembla 1,5 s (es invulnerable mientras tanto) y cambia:
- ataques un 35 % más seguidos;
- 5 ondas senoidales;
- plano cartesiano **con diagonales** (y = x, y = −x);
- **estrella** de dos triángulos;
- 5 raíces que duran más;
- y además **caen rayos continuamente** cerca de ti, con un círculo de aviso.

**Al vencerlo:**
- desaparecen todos los peligros;
- aparecen la **Raíz del conocimiento** (+1 de daño; tus disparos pasan de 1 a 2) y la salida;
- al tocar la salida verás **MATERIA APROBADA**, con la materia y la recompensa en el historial.

Las baldosas del bloque tienen un ligero **tinte verde** como identidad visual de Matemáticas (GDD, sección 13).

### Lista para comprobar la Fase 4 en tu PC

- [ ] Los enemigos rodean pupitres y columnas en vez de quedarse pegados.
- [ ] El Parcial sorpresa tiembla en rojo y se lanza; el Trabajo pendiente acelera al recibir daño.
- [ ] El HUD dice "Materia: Matemáticas".
- [ ] El Aula de parciales muestra la presentación y la barra de vida.
- [ ] Ves los 4 ataques de la fase 1, y cada uno avisa antes de hacer daño.
- [ ] Las raíces bloquean tu paso y tus disparos, pero no te dejan atrapado si brotan debajo de ti.
- [ ] Al 50 % aparece "¡Tormenta eléctrica!" y empiezan a caer rayos.
- [ ] Al vencerlo recoges la Raíz del conocimiento y llegas a "MATERIA APROBADA".
- [ ] **Opinión:** ¿el jefe es muy fácil, justo o injusto? ¿Algún ataque es imposible de esquivar?

## 3. Pruebas automáticas

```bat
cd /d "%USERPROFILE%\Documents\SemestreInfinito"
"C:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_fase4.gd
```
Resultado esperado: `41/41`. Tarda cerca de un minuto, porque observa al jefe en tiempo real. Las de las fases 1 a 3 también deben seguir pasando.

## 4. Ajustar al jefe (Inspector)

Abre `scenes/bosses/retono_de_zeus/retono_de_zeus.tscn` y selecciona el nodo raíz:

| Propiedad | Efecto |
|---|---|
| `HealthComponent → Max Health` (90) | Duración del combate |
| Attack Interval (2.1 s) | Tiempo entre ataques |
| Phase 2 Speed Multiplier (0.65) | Cuánto se aceleran los ataques en fase 2 (menor = más rápido) |
| Storm Interval (0.85 s) | Frecuencia de los rayos de la tormenta |
| Phase Thresholds ([0.5]) | En qué porcentaje cambia de fase. Se pueden añadir más fases, por ejemplo [0.66, 0.33] |
| Spawn Delay (2.5 s) | Duración de la presentación |

Los avisos de cada peligro están en sus escenas (`lightning_line.tscn`, `root_spike.tscn`...) en *Warn Time*.

## 5. Cómo está construido

```text
scripts/bosses/
├── boss.gd                 Base de los 6 jefes: fases por % de vida, transición invulnerable,
│                           acciones con retraso (schedule) y registro de ataques
├── retono_de_zeus.gd       El jefe de Matemáticas (ataques, fase 2, tormenta)
└── hazards/                Peligros reutilizables para otros jefes:
    ├── lightning_line.gd   rayo en línea (aviso → impacto)
    ├── lightning_strike.gd rayo en un punto
    ├── root_spike.gd       raíz: aviso → brote → obstáculo temporal
    └── sine_projectile.gd  proyectil senoidal
scripts/enemies/enemy_lunger.gd    Parcial sorpresa (embestida)
scripts/enemies/enemy_heavy.gd     Trabajo pendiente (se acelera)
scripts/progression/subject_data.gd  Datos de una materia (nombre, jefe, arena, tinte, recompensa)
scripts/items/item_data.gd           Datos de un objeto (de momento, un modificador de estadística)
resources/subjects/matematicas.tres  La materia de Matemáticas
resources/items/raiz_del_conocimiento.tres
resources/room_templates/jefe_matematicas.tres  Arena del jefe ('B' = posición del jefe)
scenes/bosses/retono_de_zeus/        El jefe y sus peligros
```

**Decisiones:**
- **`Boss` hereda de `Enemy`.** La sala lo trata como un enemigo más: cuenta para limpiar la sala, recibe daño igual y cierra las puertas. Por eso se reutilizó todo sin código especial.
- **Materias como datos.** Las otras 4 materias serán otros `.tres` con su jefe, su arena y su recompensa. `game.gd` no tiene nada escrito específicamente para Matemáticas.
- **Peligros independientes del jefe.** El rayo en línea o la raíz pueden reutilizarlos El Nodo Maestro (rayos entre nodos) o El Soviético en la fase III.
- **El aprendizaje no usa IA real:** solo reglas y estados, como pide el GDD (sección 6.2).

## 6. Limitaciones honestas de esta Fase 4

- **Solo hay una materia.** No hay orden aleatorio de bloques ni paso al siguiente bloque. Las otras 4 materias, sus jefes y El Soviético son la **Fase 6**.
- **El balance del jefe no está probado con personas.** La prueba automática solo confirma que un jugador quieto recibe 7 golpes en 24 s; eso dice que los ataques llegan, no si son justos.
- **Las raíces no actualizan la búsqueda de caminos.** No afecta ahora, porque el jefe no invoca enemigos, pero habrá que tenerlo en cuenta si un jefe futuro combina obstáculos temporales con secuaces.
- **Gráficos del jefe provisionales** (formas y símbolos π, x², √, Δ) y todavía sin sonido ni música de jefe.
- **El morral solo tiene la Raíz del conocimiento.** Los objetos del GDD, sus sinergias y el uso de los créditos son la **Fase 5**.

## 7. Siguiente paso

Juega el bloque completo y cuéntame qué tal el jefe (dificultad, si algún ataque se siente injusto o poco claro) y si los enemigos ya no se atascan. Cuando confirmes, pasamos a la **Fase 5: sistemas roguelite** (objetos, sinergias, reinicio con historial y persistencia básica).
