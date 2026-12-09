# Semestre Infinito: guía de la Fase 2 (generación procedural)

**Criterio de aceptación (GDD, sección 15):** se generan mapas conectados, reproducibles por semilla y sin habitaciones obligatorias inaccesibles.
**Motor:** el mismo de la Fase 1 (Godot 4.7.2 Standard). No tienes que descargar nada nuevo.

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| El proyecto importa y corre en Godot 4.7.2 sin errores ni advertencias | ✅ Verificado (Linux, modo headless) |
| `tests/test_fase2.gd`: 25/25. Incluye **2000 semillas**: todas válidas, conectadas y reproducibles; 1614 mapas distintos; el jefe nunca queda pegado al inicio | ✅ Verificado |
| Recorrido real en el juego: cruzar puertas hasta el Aula de parciales, volver a una sala limpia sin que reaparezcan enemigos y ganar el bloque | ✅ Verificado por la prueba automática |
| `tests/test_fase1.gd` (combate de la Fase 1, adaptado): 27/27 | ✅ Verificado |
| Capturas renderizadas con el renderizador Compatibility | ✅ En `docs/capturas/fase2/` |
| Que funcione y se sienta bien en **tu** PC | ❓ **Lo debes probar tú** |

### ⚠️ Un bug de la Fase 1 que encontré y corregí

En la Fase 1 **los disparos atravesaban paredes, pupitres y puertas cerradas**. Mi prueba de la Fase 1 no lo revisaba, así que se me pasó. Lo descubrí al añadir una prueba de "disparo contra la pared".

**Causa:** el proyectil (`Area2D`) tenía desactivada la opción **Monitorable**. En el motor de física 2D de Godot, un `Area2D` con Monitorable desactivado **no detecta cuerpos estáticos** (paredes). Sí detectaba a los enemigos, por eso el combate parecía correcto.
**Arreglo:** se activó Monitorable en `scenes/player/projectile.tscn`. Ahora hay una prueba automática que lo comprueba.

## 1. Actualizar tu proyecto

1. Cierra Godot.
2. Renombra tu carpeta actual a `SemestreInfinito_fase1` como respaldo. Si le hiciste cambios propios, dímelo y los integramos.
3. Descomprime `SemestreInfinito_fase2.zip` en Documentos. Debe quedar `Documentos\SemestreInfinito\project.godot`.
4. En el Administrador de proyectos: **Importar** → `project.godot`. Si te aparece el proyecto viejo duplicado, quítalo de la lista: eso no borra archivos.
5. Pulsa **F5**.

## 2. Qué hay de nuevo al jugar

- **Cada intento genera un bloque nuevo de 5 a 8 salas.** Empiezas en el **Salón inicial**, que no tiene enemigos y tiene las puertas abiertas.
- **Las puertas llevan a otras salas.** Al cruzarlas hay un fundido corto. Al entrar a una sala con enemigos, sus puertas se cierran hasta que la limpies.
- **Las salas limpias se quedan limpias.** Si vuelves atrás, no reaparecen los enemigos.
- **Hay 4 plantillas de combate distintas:** Salón de clases, Salón de hileras, Pasillo de columnas y Aula de examen.
- **Horario académico (minimapa)**, arriba a la derecha:
  - blanco: sala actual
  - gris: salas visitadas
  - oscuro: puertas descubiertas que aún no has cruzado
  - rojo: Aula de parciales
- **Las puertas doradas llevan al Aula de parciales.** Tiene 6 enemigos. Al limpiarla aparece una **salida verde** en el centro; si la tocas, ganas con **BLOQUE APROBADO**.
- Arriba se muestra la **semilla**. En la consola (panel **Salida**) se imprime el mapa en texto, por ejemplo:

```text
[C]-[C]-[C]-[C]
         |   |
        [B] [S]
```
`S` = inicio, `B` = jefe, `C` = combate.

### Lista para comprobar la Fase 2 en tu PC

- [ ] Al reiniciar (R) cambia el mapa y la semilla.
- [ ] Las puertas te llevan a otra sala y apareces junto a la puerta contraria.
- [ ] Al entrar a una sala con enemigos, sus puertas se ponen rojas; al limpiarla, se abren.
- [ ] Si vuelves a una sala ya limpia, sigue vacía.
- [ ] El minimapa se actualiza y muestra en rojo el Aula de parciales cuando la descubres.
- [ ] Los disparos ya **no** atraviesan paredes ni pupitres.
- [ ] Llegas al Aula de parciales, la limpias, tocas la salida verde y ves "BLOQUE APROBADO".
- [ ] **Semilla fija:** abre `scenes/main/game.tscn`, selecciona el nodo `Game` y, en el Inspector, pon **Fixed Seed** = 42. Juega dos veces: debe salir el mismo mapa de arriba. Vuelve a ponerlo en 0 para que sea aleatorio.

## 3. Pruebas automáticas

En cmd (cambia la ruta si tu Documentos está en OneDrive):

```bat
cd /d "%USERPROFILE%\Documents\SemestreInfinito"
"C:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_fase1.gd
"C:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/test_fase2.gd
```

Deben terminar en `27/27` y `25/25`. La de la Fase 2 tarda unos segundos porque genera 4000 mapas.

## 4. Cómo crear tu propia sala (sin programar)

Las salas se diseñan como texto de 20 columnas × 10 filas:

| Carácter | Significado |
|---|---|
| `#` | pared |
| `.` | suelo |
| `D` | pupitre (obstáculo) |
| `E` | aparece un enemigo |

1. En el panel **Sistema de archivos**, entra en `resources/room_templates/`, haz clic derecho en `combate_salon.tres` → **Duplicar** y ponle un nombre (por ejemplo `combate_biblioteca.tres`).
2. Selecciónalo. En el Inspector cambia **Display Name** y edita **Layout**.
3. **Reglas:** el borde debe ser `#`. Las 2 casillas frente a cada puerta (centro de cada lado) deben ser `.`, porque ahí entra el jugador.
4. Abre `scenes/main/game.tscn`, selecciona `Game` y arrastra tu `.tres` a la lista **Room Templates**.
5. Ejecuta `test_fase2.gd`. Si rompiste una regla, te dirá qué casilla está mal.

## 5. Cómo está construido

```text
scripts/procedural/
├── floor_generator.gd   Genera el grafo con una semilla (no crea nodos ni escenas)
├── floor_layout.gd      El mapa: salas, inicio, jefe, validación (BFS), ruta y dibujo en texto
└── room_data.gd         Datos de una sala: celda, tipo, puertas, plantilla, distancia
scripts/rooms/
├── room.gd              Construye la sala: TileMapLayer, puertas, enemigos y salida del bloque
├── room_template.gd     Recurso de plantilla (texto) + su validación
└── door.gd              Puerta abierta/cerrada (+ estilo dorado de jefe)
scripts/ui/minimap.gd    Horario académico (dibujado con _draw)
scripts/core/game.gd     Raíz de partida: semilla, sala actual, salas visitadas/limpias y transiciones
resources/room_templates/  6 plantillas (.tres)
resources/tilesets/aula_tileset.tres  TileSet provisional (pared y pupitre tienen colisión)
assets/tilesets/aula_tiles.png        Textura provisional de 4 baldosas
tools/generar_tileset.gd             Script que generó la textura y el TileSet
```

**Algoritmo** (GDD, sección 19.4):
1. Con la semilla se elige el tamaño del bloque (5–8).
2. Se traza una **ruta principal** sin cruces desde el inicio; la última sala es la del **jefe**.
3. Se añaden **ramas** desde otras salas (nunca desde la del jefe, para que quede en un extremo con una sola puerta).
4. Se **valida**: conectividad por BFS, puertas bidireccionales, cantidad de salas, jefe a distancia ≥ 2. Si falla, se reintenta, hasta 50 veces. Si aun así falla, se usa un mapa lineal seguro. En 2000 semillas nunca hizo falta.

**Decisiones:**
- El generador es una clase `RefCounted` pura: no sabe nada de escenas. Por eso se puede probar con miles de semillas en segundos.
- Solo existe en memoria la **sala actual**. Del resto se guarda un diccionario ligero (`visited_cells` y `cleared_cells`), como pide el GDD.
- Las paredes ahora son un **TileMapLayer**, como prometí en la Fase 1.
- El jugador ya **no se recrea** al cambiar de sala: conserva su estabilidad.
- Sigue sin haber Autoload ni Singleton.

## 6. Limitaciones honestas de esta Fase 2

- **El Aula de parciales es provisional:** usa los mismos Parciales sorpresa (6). El jefe real, El Retoño de Zeus, es la **Fase 4**.
- **Solo hay salas de inicio, combate y jefe.** Biblioteca, Cafetería, Enfermería, Baño, Sala secreta, etc. necesitan objetos y créditos, que son las Fases 3 y 5.
- **Un solo bloque.** El orden aleatorio de las 5 materias y el escalado de dificultad por posición vienen con el contenido (Fase 6).
- **Todas las salas miden lo mismo** (20 × 10 baldosas). No hay salas grandes ni en forma de L.
- **Gráficos de baldosas provisionales** generados por código, y todavía sin sonido.
- El minimapa tapa la esquina superior derecha de la sala. No tapa puertas, pero si te molesta lo movemos.
- Aún hay **un solo tipo de enemigo**. Más enemigos, patrones y recompensas son la **Fase 3**.

## 7. Siguiente paso

Prueba la lista de la sección 2 y dime qué funciona y qué no. Si algo sale en rojo en el panel **Salida**, mándame una captura. Cuando confirmes que la Fase 2 funciona en tu PC, pasamos a la **Fase 3: combate** (enemigos reutilizables, patrones de ataque, estadísticas y recompensas al limpiar salas).
