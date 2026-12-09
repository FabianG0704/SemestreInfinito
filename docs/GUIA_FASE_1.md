# Semestre Infinito: guía de la Fase 1 (prototipo)

**Objetivo de la Fase 1 (GDD, sección 15):** una habitación jugable que permita combatir, recibir daño, derrotar enemigos y reiniciar.
**Motor:** Godot 4.7.2 Standard (sin .NET), GDScript, renderizador Compatibility.

---

## 0. Qué está comprobado y qué no

| Comprobación | Estado |
|---|---|
| El proyecto abre y se importa en Godot 4.7.2 oficial sin errores ni advertencias | ✅ Verificado (Linux, modo headless) |
| Prueba automática `tests/test_fase1.gd`: 32 de 32 comprobaciones correctas | ✅ Verificado |
| El juego se renderiza con el renderizador Compatibility (OpenGL) | ✅ Verificado (capturas en `docs/capturas/fase1/`, renderizado por software) |
| Funciona en **tu** Windows con **tu** tarjeta gráfica | ❓ **Lo debes probar tú** |
| Sensación de juego (velocidad, dificultad, si es divertido) | ❓ **Lo debes probar tú** |
| Mando (gamepad) | ⚠️ Está configurado en el Input Map, pero **no lo pude probar con un mando real** |

---

## 1. Qué descargar (solo una cosa)

1. Entra a la página oficial: https://godotengine.org/download/archive/4.7.2-stable/
2. Descarga **Godot Engine 4.7.2, Standard, Windows 64-bit**. El archivo se llama `Godot_v4.7.2-stable_win64.exe.zip` (unos 86 MB).
   - **No** descargues la versión **.NET** (esa es para C#; nosotros usamos GDScript).
   - **No** descargues todavía las **Export templates** (1,3 GB). Solo se necesitan al final, para crear el `.exe` del juego (Fase 8).
3. No necesitas instalar nada más por ahora: ni Visual Studio, ni Python, ni Git. (Git lo recomiendo más adelante, ver sección 8).

## 2. Instalar Godot

Godot no tiene instalador: es un programa portátil.

1. Crea la carpeta `C:\Godot`.
2. Descomprime el zip ahí. Quedarán dos archivos:
   - `Godot_v4.7.2-stable_win64.exe` → el editor (el que usarás siempre).
   - `Godot_v4.7.2-stable_win64_console.exe` → igual, pero con una ventana negra que muestra mensajes. Úsalo si algo falla, o para correr las pruebas automáticas.
3. (Opcional) Clic derecho en el primero → *Enviar a → Escritorio (crear acceso directo)*.

**Sobre tu tarjeta gráfica:** el renderizador Compatibility necesita OpenGL 3.3. La GeForce 940MX lo soporta. Si al abrir Godot sale un error de OpenGL o la ventana sale negra, actualiza el controlador de NVIDIA desde la página de NVIDIA (no desde Windows Update).

## 3. Abrir el proyecto

1. Descomprime `SemestreInfinito_fase1.zip` en `Documentos`. Debe quedar `Documentos\SemestreInfinito\project.godot`.
2. Abre Godot. Verás el **Administrador de proyectos**.
3. Pulsa **Importar**, busca `Documentos\SemestreInfinito\project.godot` y pulsa **Abrir / Importar y editar**.
4. La primera vez tarda unos segundos: Godot crea la carpeta oculta `.godot/` (es caché, se regenera sola, nunca la subas a Git).
5. Si Godot te pregunta por cambiar el idioma del editor, es opcional (Editor → Configuración del editor → Interfaz → Editor → Idioma).

## 4. Jugar

Pulsa **F5** (o el botón ▶ arriba a la derecha).

| Acción | Teclado | Mando |
|---|---|---|
| Moverse | W A S D | Stick izquierdo |
| Disparar (dirección independiente) | Flechas ← ↑ → ↓ (se pueden combinar para diagonal) | Stick derecho |
| Reiniciar (en la pantalla de fin) | R o clic en el botón | Start |

**Qué pasa en la partida:**
- Despiertas en un aula. Aparecen 4 **Parciales sorpresa** (hojas poseídas) que **parpadean** antes de atacar (señal visual de aparición).
- Te persiguen. Si te tocan pierdes 1 de **Estabilidad** (tienes 6), la cámara tiembla y quedas 1 segundo invulnerable (parpadeas).
- Cada enemigo aguanta 3 disparos. Los pupitres y las paredes bloquean disparos y movimiento.
- Las 4 puertas están **cerradas (rojas)** mientras haya enemigos. Al eliminarlos, se **abren (verde)**.
- Si cruzas una puerta abierta: **SALA APROBADA**. Si tu estabilidad llega a 0: **SEMESTRE REPROBADO**. En ambos casos puedes reiniciar y el contador de intento sube.

### Lista para comprobar la Fase 1 en tu PC (márcala y me cuentas)

- [ ] El juego abre con F5 en una ventana de 1280 × 720 y se ve nítido (pixelado, no borroso).
- [ ] Te mueves con WASD y no atraviesas paredes ni pupitres.
- [ ] Disparas con las flechas, en 8 direcciones.
- [ ] Los enemigos parpadean al aparecer, luego te persiguen y parpadean en blanco al recibir disparos.
- [ ] Al tocarte un enemigo baja un cuadrito rojo de estabilidad y la pantalla tiembla.
- [ ] Al matar a los 4, las puertas pasan a verde y sale el mensaje "¡Sala despejada!".
- [ ] Al cruzar una puerta verde aparece "SALA APROBADA".
- [ ] Si te dejas matar aparece "SEMESTRE REPROBADO" y con R se reinicia con "Intento N.º 02".
- [ ] (Si tienes mando) Funciona con los dos sticks.

## 5. Correr la prueba automática (opcional, recomendado)

Esto es exactamente lo que yo ejecuté. Abre **cmd** (tecla Windows → escribe `cmd`) y pega:

```bat
"C:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "%USERPROFILE%\Documents\SemestreInfinito" -s res://tests/test_fase1.gd
```

Debe terminar con `Resultado: 32/32 comprobaciones correctas`. Si tu carpeta Documentos está en OneDrive, cambia la ruta por la real (por ejemplo `%USERPROFILE%\OneDrive\Documentos\SemestreInfinito`).

## 6. Cómo está construido (para entenderlo, no para copiarlo a mano)

### Configuración del proyecto (ya hecha en `project.godot`)

Si algún día creas un proyecto nuevo desde cero, esto es lo que se cambió en **Proyecto → Configuración del proyecto** (activa *Configuración avanzada* arriba a la derecha):

| Dónde | Valor |
|---|---|
| Al crear el proyecto: Renderizador | **Compatibility** |
| Display → Window → Size → Viewport Width / Height | 640 / 360 (resolución interna del GDD) |
| Display → Window → Size → Window Width / Height Override | 1280 / 720 (ventana inicial 2×) |
| Display → Window → Stretch → Mode / Aspect / Scale Mode | viewport / keep / integer (píxeles nítidos, 16:9 sin deformar) |
| Rendering → Textures → Canvas Textures → Default Texture Filter | Nearest (pixel art) |
| Input Map | `move_*`, `shoot_*`, `restart` con teclado y mando |
| Layer Names → 2D Physics | 1 mundo, 2 jugador, 3 enemigos, 4 proyectiles_jugador |

### Estructura de carpetas (la del GDD, sección 19.2)

```text
SemestreInfinito/
├── project.godot                  Configuración (resolución, Input Map, renderizador)
├── scenes/
│   ├── main/game.tscn             Escena principal: raíz de partida
│   ├── player/player.tscn         Jugador (CharacterBody2D)
│   ├── player/projectile.tscn     Proyectil (Area2D)
│   ├── enemies/parcial_sorpresa.tscn  Enemigo básico
│   ├── rooms/classroom_room.tscn  La habitación (aula) con paredes, pupitres y puertas
│   ├── rooms/door.tscn            Puerta reutilizable (se usa 4 veces, rotada)
│   └── ui/hud.tscn, end_screen.tscn   Interfaz
├── scripts/
│   ├── core/game.gd               Ciclo del intento: crear sala/jugador, victoria, derrota, reinicio
│   ├── core/camera_shake.gd       Cámara fija por sala con sacudida al recibir daño
│   ├── combat/health_component.gd Vida reutilizable (Estabilidad del jugador y vida de enemigos)
│   ├── combat/projectile.gd       Movimiento, alcance e impacto del proyectil
│   ├── player/player.gd           Movimiento, disparo, invulnerabilidad visual
│   ├── enemies/enemy_chaser.gd    Aviso de aparición, persecución, daño por contacto
│   ├── rooms/room.gd              Aparición de enemigos, cierre/apertura de puertas
│   ├── rooms/door.gd              Estado abierta/cerrada y detección de salida
│   └── ui/hud.gd, end_screen.gd   Mostrar datos y pantalla de fin
├── tests/test_fase1.gd            Prueba automática de la Fase 1
├── assets/ resources/             Vacías por ahora (se llenan en fases siguientes)
└── docs/                          GDD, esta guía y capturas
```

Añadí las subcarpetas `scripts/player`, `scripts/enemies`, `scripts/rooms` y `scripts/ui`, que no estaban en el árbol del GDD, para que cada script esté junto a su tema.

### Decisiones de arquitectura (siguiendo el GDD, sección 19.1)

- **Sin Autoload ni Singleton.** `game.gd` es la raíz de partida: crea la sala y el jugador y les pasa las referencias que necesitan (por ejemplo, a quién persiguen los enemigos, o dónde se crean los proyectiles).
- **Señales para los eventos:** `died`, `damaged`, `health_changed`, `cleared`, `exit_reached`, `restart_requested`. El HUD no sabe nada del jugador; la partida le pasa los datos.
- **Composición:** `HealthComponent` es un nodo que se agrega al jugador y a los enemigos. Los jefes también lo usarán.
- **Interfaz común de daño:** todo lo que puede recibir daño tiene `take_hit(cantidad, dirección)`.
- **Valores ajustables desde el Inspector:** selecciona el nodo `Player` en `player.tscn` y verás velocidad, daño, cadencia, velocidad y alcance del disparo. Lo mismo con el enemigo y con `HealthComponent`. Son propuestas (GDD, sección 16): cámbialas y prueba.

## 7. Limitaciones honestas de esta Fase 1

- **Gráficos provisionales:** figuras de colores (Polygon2D), como pide el GDD. Se reemplazan después sin cambiar la lógica.
- **Sin sonido** todavía.
- **Fuente por defecto de Godot**, no una fuente pixel art. Se verá algo suavizada; se cambia en la fase de pulido.
- **Las paredes son rectángulos de colisión, no `TileMapLayer`.** Lo hice así para no crear un tileset sin gráficos todavía. El cambio a `TileMapLayer` encaja mejor en la Fase 2, cuando hagamos las plantillas de habitaciones.
- **Las puertas no llevan a otra sala.** Cruzarlas termina el intento con "SALA APROBADA". Esa pantalla es un añadido mío para cerrar el ciclo del prototipo: en la Fase 2 se reemplaza por la transición a la siguiente sala.
- **Solo hay un tipo de enemigo** (Parcial sorpresa). Los demás llegan en la Fase 3.
- Las estadísticas del jugador son variables del Inspector, todavía no un gestor de estadísticas con objetos (eso es la Fase 5).

## 8. Recomendado antes de la Fase 2: guardar una copia con Git

No es obligatorio, pero te salva si algo se rompe. Si ya tienes Git instalado, dentro de la carpeta del proyecto:

```bat
git init
git add .
git commit -m "Fase 1: prototipo jugable"
```

El `.gitignore` ya excluye la carpeta `.godot/`. Los archivos `.uid` **sí** se suben (Godot los usa para encontrar los scripts).

## 9. Siguiente paso

Prueba la lista de la sección 4 y dime qué funciona y qué no (si algo falla, copia el texto rojo del panel **Salida** de abajo en Godot o una captura). Cuando confirmes que la Fase 1 funciona en tu PC, pasamos a la **Fase 2: generación procedural** (grafo de salas, plantillas, puertas que conectan salas, transiciones y minimapa).
