"""Fase 8D (y correcciones): los 6 jefes en pixel art (diseño original), sus retratos y el del Altavoz.

Uso (desde la carpeta del proyecto):  python tools/make_bosses.py   (necesita Pillow)

Cada jefe: assets/sprites/bosses/<id>.png, tira de 4 fotogramas del mismo tamaño:
  0-1  fase 1 (respira)
  2-3  fase 2 (furioso: ojos y luces cambian de color)
Retratos (para las cajas de diálogo): assets/sprites/portraits/<id>.png, 64×64.
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas, T  # noqa: E402
from PIL import Image  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT_DIR = os.path.join(ROOT, "assets", "sprites", "bosses")
PORTRAIT_DIR = os.path.join(ROOT, "assets", "sprites", "portraits")

OUT = (22, 14, 22)
WHITE = (246, 244, 236)
CHALK = (226, 236, 220)
YELLOW = (255, 226, 80)
YELLOW_D = (220, 160, 40)
RED = (226, 52, 60)
RED_D = (150, 26, 38)
CYAN = (110, 230, 255)
CYAN_D = (50, 150, 200)
SKIN = (238, 196, 160)
SKIN_S = (206, 156, 122)


def thick_line(c, x0, y0, x1, y1, color, width=2):
    for i in range(width):
        for j in range(width):
            c.line(x0 + i, y0 + j, x1 + i, y1 + j, color)


def glyph(c, rows, x, y, color):
    c.pattern(rows, {"#": color}, x, y)


PI = ["#####", ".#.#.", ".#.#.", ".#.#."]
ROOT_SIGN = ["...###", "...#..", "#..#..", ".#.#..", "..#..."]
CODE_TAG = ["..#.....#.#..", ".#.....#...#.", "#.....#.....#", ".#...#.....#.", "..#.#.....#.."]  # </>


# --- 1. El Retoño de Zeus (Matemáticas) -------------------------------------------------------
def retono(phase: int, bob: int) -> Canvas:
    c = Canvas(64, 72)
    dy = -bob
    leaf, leaf_d, leaf_l = (52, 124, 64), (30, 82, 48), (96, 170, 92)
    bark, bark_d, bark_l = (118, 78, 44), (78, 50, 30), (156, 108, 64)
    eye = YELLOW if phase == 1 else CYAN
    # Raíces
    for x_end, y_end in ((4, 70), (14, 71), (26, 70), (38, 70), (50, 71), (60, 70)):
        thick_line(c, 32 + (x_end - 32) // 4, 60, x_end, y_end - 1, bark_d, 2)
    # Brazos-rama
    thick_line(c, 24, 42 + dy, 8, 30 + dy * 2, bark, 3)
    thick_line(c, 40, 42 + dy, 55, 30 + dy * 2, bark, 3)
    for bx, by in ((6, 27), (54, 27)):
        c.ellipse(bx + 2, by + dy * 2, 5, 4, leaf)
        c.ellipse(bx + 1, by - 1 + dy * 2, 2.5, 1.8, leaf_l)
    # Tronco con corteza
    c.rect(23, 28 + dy, 40, 61, bark)
    for x in (26, 31, 36):
        c.vline(x, 48 + dy, 60, bark_d)
    c.vline(23, 28 + dy, 61, bark_l)
    c.vline(40, 28 + dy, 61, bark_d)
    # Cara
    c.rect(26, 36 + dy, 29, 38 + dy, eye)
    c.rect(34, 36 + dy, 37, 38 + dy, eye)
    c.line(25, 34 + dy, 29, 35 + dy, OUT)
    c.line(34, 35 + dy, 38, 34 + dy, OUT)
    c.hline(28, 35, 43 + dy, OUT)
    for x in (29, 31, 33):
        c.set(x, 42 + dy, OUT)
    # Copa con corona de rayos
    for bx, h in ((18, 12), (32, 16), (46, 12)):
        pts = [(bx, 12 + dy), (bx - 3, 6 + dy), (bx + 1, 6 + dy), (bx - 2, 12 - h + dy)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            thick_line(c, x0, y0, x1, y1, YELLOW, 2)
    c.ellipse(32, 20 + dy, 23, 12, leaf)
    c.ellipse(32, 25 + dy, 21, 6, leaf_d)
    for lx, ly in ((20, 15), (30, 12), (42, 15), (25, 21), (38, 20)):
        c.ellipse(lx, ly + dy, 3.5, 2.2, leaf_l)
    if phase == 2:
        for sx, sy in ((10, 18), (55, 14), (14, 8), (50, 24), (31, 3)):
            c.set(sx, sy + dy, YELLOW)
            c.set(sx + 1, sy + 1 + dy, WHITE)
    c.outline(OUT)
    glyph(c, PI, 2, 46 + dy, CHALK)
    glyph(c, ROOT_SIGN, 57, 44 - dy, CHALK)
    return c


# --- 2. El Experimentalista (Física) ----------------------------------------------------------
def experimentalista(phase: int, bob: int) -> Canvas:
    c = Canvas(56, 72)
    dy = -bob
    coat, coat_s = (236, 238, 240), (186, 192, 204)
    hair, hair_s, hair_l = (28, 26, 34), (14, 12, 20), (70, 70, 90)
    lens = CYAN if phase == 1 else RED
    flask = (110, 230, 120) if phase == 1 else (240, 80, 80)
    # Piernas y zapatos
    c.rect(22, 58, 25, 66, (52, 50, 66))
    c.rect(30, 58, 33, 66, (52, 50, 66))
    c.rect(20, 67, 25, 69, (40, 30, 30))
    c.rect(30, 67, 35, 69, (40, 30, 30))
    # Bata
    c.rect(17, 34 + dy, 38, 60, coat)
    c.rect(15, 50, 40, 60, coat)
    c.vline(27, 36 + dy, 60, coat_s)
    c.vline(38, 34 + dy, 60, coat_s)
    c.rect(23, 34 + dy, 32, 38 + dy, (70, 90, 150))  # camisa y corbata
    c.vline(27, 35 + dy, 42 + dy, RED_D)
    for y in (44, 50):
        c.set(29, y + dy, coat_s)
    # Brazo izquierdo arriba con el átomo
    thick_line(c, 17, 38 + dy, 8, 26 + dy, coat, 3)
    c.rect(6, 22 + dy, 9, 25 + dy, SKIN)
    # Brazo derecho con el matraz
    thick_line(c, 38, 38 + dy, 44, 48 + dy, coat, 3)
    c.rect(43, 49 + dy, 46, 51 + dy, SKIN)
    c.rect(45, 40 + dy, 47, 44 + dy, (200, 220, 230))
    c.ellipse(46, 48 + dy, 5, 4.5, (200, 220, 230))
    c.ellipse(46, 49 + dy, 4, 3, flask)
    c.set(45, 37 + dy - bob, flask)
    c.set(48, 35 + dy, flask)
    # Cabeza
    c.ellipse(27.5, 26 + dy, 8, 8, SKIN)
    c.ellipse(33, 28 + dy, 2.5, 4, SKIN_S)
    # Pelo negro, largo y liso (pedido tras la 8D: nada de puntas)
    c.ellipse(27.5, 19 + dy, 10, 6, hair)
    c.rect(18, 19 + dy, 21, 40 + dy, hair)   # mechón izquierdo hasta los hombros
    c.rect(34, 19 + dy, 37, 40 + dy, hair)   # mechón derecho
    c.rect(17, 30 + dy, 18, 40 + dy, hair_s)
    c.rect(37, 30 + dy, 38, 40 + dy, hair_s)
    c.hline(22, 33, 15 + dy, hair_l)         # brillo
    c.hline(21, 26, 21 + dy, hair)           # flequillo de lado
    c.hline(21, 24, 22 + dy, hair)
    # Gafas
    for gx in (23, 31):
        c.ellipse(gx + 0.5, 26 + dy, 3.2, 3.2, (60, 60, 70))
        c.ellipse(gx + 0.5, 26 + dy, 2, 2, lens)
        c.set(gx, 25 + dy, WHITE)
    c.hline(25, 29, 26 + dy, (60, 60, 70))
    # Bigote
    c.hline(23, 32, 31 + dy, hair_s)
    c.hline(24, 31, 32 + dy, hair)
    if phase == 2:
        for sx, sy in ((14, 10), (40, 12), (12, 20), (42, 20)):
            c.set(sx, sy + dy, YELLOW)
            c.set(sx + 1, sy - 1 + dy, YELLOW)
    c.outline(OUT)
    # Átomo (sin contorno, brilla)
    ax, ay = 8, 16 + dy
    for k in range(3):
        a = math.radians(k * 60 + bob * 20)
        for t in range(0, 360, 12):
            tt = math.radians(t)
            x = ax + math.cos(tt) * 7 * math.cos(a) - math.sin(tt) * 2.5 * math.sin(a)
            y = ay + math.cos(tt) * 7 * math.sin(a) + math.sin(tt) * 2.5 * math.cos(a)
            c.set(int(round(x)), int(round(y)), CYAN if phase == 1 else YELLOW)
    c.rect(ax - 1, ay - 1, ax, ay, WHITE)
    return c


# --- 3. El Velocista (Bases de Datos) --------------------------------------------------------
# Profe de bases de datos que vive para el fútbol (pedido tras la 8D). Solo
# recuerda de lejos a la persona real: pelo oscuro peinado de lado, sonrisa,
# corbata rosada (aquí, sobre la camiseta). El resto es un diseño propio.
def velocista(phase: int, bob: int) -> Canvas:
    c = Canvas(72, 72)
    dy = -bob
    shirt, shirt_d, stripe = (232, 236, 244), (176, 184, 204), (70, 130, 210)
    shorts, sock = (34, 40, 64), (70, 130, 210)
    hair, hair_l = (30, 24, 24), (74, 60, 56)
    tie, tie_d = (236, 150, 186), (196, 104, 146)
    eye = OUT if phase == 1 else RED
    # Líneas de velocidad detrás (más largas al enfurecerse)
    for i, y in enumerate((26, 34, 42, 50)):
        n = 10 if phase == 1 else 16
        c.hline(2 + (i % 2) * 3, 2 + (i % 2) * 3 + n - bob * 2, y + dy, (150, 200, 255) if phase == 1 else (255, 120, 110))
    # Piernas: una adelante (corre en el sitio)
    front = 0 if bob == 0 else 2
    c.rect(27, 52, 32, 60 - front, SKIN)
    c.rect(39, 52, 44, 60 + front - 2, SKIN)
    c.rect(27, 58 - front, 32, 64 - front, sock)
    c.rect(39, 56 + front, 44, 64, sock)
    c.rect(25, 65 - front, 33, 68 - front, OUT)        # tachones
    c.rect(38, 65, 47, 68, OUT)
    c.hline(26, 32, 66 - front, (220, 220, 230))
    c.hline(39, 46, 66, (220, 220, 230))
    # Pantaloneta
    c.rect(25, 46, 46, 54, shorts)
    c.vline(35, 48, 54, (20, 24, 40))
    # Camiseta de rayas con el 10
    c.rect(22, 26 + dy, 49, 47 + dy, shirt)
    for x in (26, 32, 38, 44):
        c.rect(x, 26 + dy, x + 2, 47 + dy, stripe)
    c.rect(22, 44 + dy, 49, 47 + dy, shirt_d)
    c.rect(23, 30 + dy, 31, 37 + dy, shirt)
    c.pattern([".#.###", "##.#.#", ".#.#.#", ".#.#.#", "###.##"], {"#": (30, 50, 110)}, 24, 31 + dy)
    # Corbata rosada (guiño al profe de traje)
    c.rect(34, 26 + dy, 37, 28 + dy, tie_d)
    for y in range(29, 41):
        half = 1 if y < 37 else 2 - (y - 37) // 2
        c.hline(35 - half, 36 + half, y + dy, tie if y % 4 else tie_d)
    # Brazos: manga corta, antebrazo y guantes de portero (verde lima)
    glove, glove_d = (190, 236, 70), (120, 170, 40)
    c.rect(17, 27 + dy, 21, 32 + dy, shirt)
    c.rect(50, 27 + dy, 54, 32 + dy, shirt)
    c.rect(17, 31 + dy, 21, 32 + dy, stripe)
    c.rect(50, 31 + dy, 54, 32 + dy, stripe)
    c.rect(17, 33 + dy, 20, 40 + dy, SKIN)
    c.rect(51, 33 + dy, 54, 40 + dy, SKIN)
    for gx in (15, 50):
        c.rect(gx, 41 + dy, gx + 6, 47 + dy, glove)
        c.hline(gx, gx + 6, 45 + dy, glove_d)
        c.vline(gx + 2, 41 + dy, 44 + dy, glove_d)
        c.vline(gx + 4, 41 + dy, 44 + dy, glove_d)
    # Cabeza
    c.rect(28, 9 + dy, 43, 24 + dy, SKIN)
    c.rect(41, 11 + dy, 43, 24 + dy, SKIN_S)
    c.rect(31, 24 + dy, 40, 25 + dy, SKIN_S)
    c.set(27, 16 + dy, SKIN_S)
    c.set(44, 16 + dy, SKIN_S)
    # Pelo oscuro peinado de lado
    c.rect(27, 4 + dy, 44, 9 + dy, hair)
    c.rect(27, 9 + dy, 29, 14 + dy, hair)
    c.rect(42, 9 + dy, 44, 12 + dy, hair)
    c.hline(30, 41, 3 + dy, hair)
    c.line(31, 5 + dy, 39, 4 + dy, hair_l)
    c.hline(30, 35, 9 + dy, hair)
    # Cara: cejas, ojos y sonrisa grande
    c.hline(31, 34, 12 + dy, hair)
    c.hline(37, 40, 12 + dy, hair)
    c.rect(32, 14 + dy, 33, 16 + dy, eye)
    c.rect(38, 14 + dy, 39, 16 + dy, eye)
    c.set(35, 18 + dy, SKIN_S)
    c.hline(32, 39, 20 + dy, OUT)
    c.hline(33, 38, 21 + dy, WHITE)
    c.set(31, 19 + dy, OUT)
    c.set(40, 19 + dy, OUT)
    if phase == 2:  # sudor de tanto correr
        c.set(26, 10 + dy, CYAN)
        c.set(26, 11 + dy, CYAN)
        c.set(46, 8 + dy, CYAN)
    c.outline(OUT)
    # Balón a sus pies (sin contorno extra)
    bx, by = 54, 64 - bob
    c.ellipse(bx, by, 4.5, 4.5, OUT)
    c.ellipse(bx, by, 3.6, 3.6, WHITE)
    c.rect(bx - 1, by - 1, bx, by, OUT)
    c.set(bx + 2, by + 2, OUT)
    c.set(bx - 3, by + 1, OUT)
    return c


# --- 4. El Nodo Maestro (Redes) ---------------------------------------------------------------
def nodo(phase: int, bob: int) -> Canvas:
    c = Canvas(72, 60)
    dy = -bob
    metal, metal_d, metal_l = (150, 160, 176), (92, 100, 118), (206, 214, 226)
    core = (90, 240, 140) if phase == 1 else RED
    cx, cy = 36, 30 + dy
    # Anillo de nodos con cables
    nodes = []
    for k in range(6):
        a = math.radians(k * 60 + bob * 10 + 15)
        nodes.append((int(cx + math.cos(a) * 30), int(cy + math.sin(a) * 18)))
    for (x0, y0), (x1, y1) in zip(nodes, nodes[1:] + nodes[:1]):
        c.line(x0, y0, x1, y1, (60, 90, 110))
    for x, y in nodes:
        c.line(x, y, cx, cy, (70, 100, 120))
    # Antenas
    thick_line(c, 28, cy - 12, 22, cy - 26, metal_d, 2)
    thick_line(c, 44, cy - 12, 50, cy - 26, metal_d, 2)
    # Núcleo
    c.ellipse(cx, cy, 15, 14, metal)
    c.ellipse(cx - 4, cy - 5, 6, 4, metal_l)
    c.ellipse(cx + 3, cy + 5, 10, 6, metal_d)
    c.hline(cx - 14, cx + 14, cy + 2, metal_d)
    # Ojo
    c.ellipse(cx, cy - 1, 6.5, 6, OUT)
    c.ellipse(cx, cy - 1, 5, 4.5, core)
    c.rect(cx - 1, cy - 3, cx + 1, cy + 1, OUT)
    c.set(cx - 3, cy - 3, WHITE)
    # Luces
    for lx in (cx - 9, cx - 5, cx + 5, cx + 9):
        c.set(lx, cy + 9, core if (lx + bob) % 2 else metal_l)
    c.outline(OUT)
    for x, y in nodes:
        c.ellipse(x + 0.5, y + 0.5, 3, 3, OUT)
        c.ellipse(x + 0.5, y + 0.5, 2, 2, core)
    c.rect(21, cy - 29, 23, cy - 27, core if bob == 0 else WHITE)
    c.rect(49, cy - 29, 51, cy - 27, core if bob == 1 else WHITE)
    return c


# --- 5. El Edificio (Programación) -----------------------------------------------------------
# Superhéroe del código, arrogante, que mira por encima del hombro a los
# ingenieros de sistemas. Chaqueta roja, antifaz plateado y un escudo con un
# edificio en el pecho. Diseño propio (sin logotipos reales).
def edificio(phase: int, bob: int) -> Canvas:
    c = Canvas(60, 78)
    dy = -bob
    jacket, jacket_d, jacket_l = (168, 32, 42), (104, 18, 28), (212, 70, 74)
    shirt = (26, 24, 30)
    mask, mask_d = (196, 202, 214), (120, 128, 142)
    hair = (24, 20, 22)
    eye = (250, 250, 250) if phase == 1 else (255, 60, 40)
    # Capa (se mueve con el viento)
    for y in range(24, 74):
        spread = 10 + (y - 24) // 5 + (bob if y > 50 else 0)
        c.hline(30 - spread, 29 + spread, y + (dy if y < 50 else 0), jacket_d)
    # Piernas y botas
    c.rect(22, 54, 28, 70, shirt)
    c.rect(32, 54, 38, 70, shirt)
    c.rect(21, 68, 28, 73, jacket_d)
    c.rect(32, 68, 39, 73, jacket_d)
    c.hline(21, 39, 54, (60, 56, 64))  # cinturón
    c.rect(28, 53, 32, 55, (200, 200, 210))
    # Torso: camiseta negra y chaqueta roja abierta
    c.rect(18, 26 + dy, 41, 53, shirt)
    c.rect(16, 26 + dy, 23, 53, jacket)
    c.rect(37, 26 + dy, 44, 53, jacket)
    c.vline(23, 27 + dy, 53, jacket_d)
    c.vline(37, 27 + dy, 53, jacket_d)
    c.vline(17, 28 + dy, 50, jacket_l)
    c.hline(16, 22, 38 + dy, jacket_d)
    c.hline(38, 44, 38 + dy, jacket_d)
    # Escudo rojo con un edificio blanco (el "Edificio")
    c.pattern([
        "..#######..",
        ".#########.",
        "###########",
        "###########",
        ".#########.",
        "..#######..",
        "...#####...",
        "....###....",
    ], {"#": RED}, 25, 31 + dy)
    c.pattern([
        ".....#.....",
        "....###....",
        "...#.#.#...",
        "...#####...",
        "...#.#.#...",
        "...#####...",
    ], {"#": WHITE}, 25, 31 + dy)
    # Brazos: puños en la cintura (pose de superioridad)
    c.rect(11, 27 + dy, 16, 40 + dy, jacket)
    c.rect(44, 27 + dy, 49, 40 + dy, jacket)
    c.line(12, 40 + dy, 17, 47 + dy, jacket)
    c.line(13, 40 + dy, 18, 47 + dy, jacket)
    c.line(48, 40 + dy, 43, 47 + dy, jacket)
    c.line(47, 40 + dy, 42, 47 + dy, jacket)
    c.rect(16, 46 + dy, 19, 49 + dy, SKIN)
    c.rect(41, 46 + dy, 44, 49 + dy, SKIN)
    c.rect(10, 26 + dy, 17, 29 + dy, jacket_l)  # hombreras
    c.rect(43, 26 + dy, 50, 29 + dy, jacket_l)
    # Cabeza, mentón alto
    c.rect(22, 9 + dy, 37, 24 + dy, SKIN)
    c.rect(35, 11 + dy, 37, 24 + dy, SKIN_S)
    c.rect(26, 23 + dy, 33, 25 + dy, SKIN_S)
    # Pelo negro corto, peinado hacia arriba
    c.rect(21, 4 + dy, 38, 10 + dy, hair)
    c.rect(21, 10 + dy, 22, 14 + dy, hair)
    c.rect(37, 10 + dy, 38, 13 + dy, hair)
    c.hline(24, 34, 3 + dy, hair)
    c.hline(26, 31, 2 + dy, hair)
    # Antifaz plateado
    c.rect(20, 12 + dy, 39, 17 + dy, mask)
    c.hline(20, 39, 17 + dy, mask_d)
    c.set(29, 16 + dy, mask_d)
    c.set(30, 16 + dy, mask_d)
    c.rect(23, 13 + dy, 26, 15 + dy, OUT)
    c.rect(33, 13 + dy, 36, 15 + dy, OUT)
    c.rect(24, 14 + dy, 25, 14 + dy, eye)
    c.rect(34, 14 + dy, 35, 14 + dy, eye)
    # Sonrisa de suficiencia (de lado)
    c.hline(26, 32, 21 + dy, OUT)
    c.set(33, 20 + dy, OUT)
    c.hline(27, 31, 22 + dy, (210, 120, 110))
    c.outline(OUT)
    if phase == 2:  # ojos encendidos: rayos de calor
        for x0 in (24, 34):
            c.rect(x0, 13 + dy, x0 + 2, 15 + dy, (255, 80, 50))
            c.set(x0 + 1, 14 + dy, (255, 230, 160))
            for k in range(1, 4):
                c.set(x0 + 1 + k * (1 if x0 > 30 else -1), 14 + dy - k, (255, 120, 80))
    return c


# --- 6. El Mariscal (Evaluación definitiva) ---------------------------------------------------
def mariscal(phase: int, bob: int) -> Canvas:
    c = Canvas(96, 108)
    dy = -bob
    coat, coat_d, coat_l = (72, 84, 70), (46, 54, 46), (104, 118, 98)
    cap, band = (64, 76, 62), (190, 36, 44)
    gold, gold_d = (240, 200, 80), (180, 130, 40)
    tech = CYAN if phase == 1 else RED
    eye = (255, 70, 70)
    # Botas
    c.rect(34, 92, 44, 106, (30, 26, 30))
    c.rect(52, 92, 62, 106, (30, 26, 30))
    c.hline(34, 44, 94, (70, 64, 70))
    c.hline(52, 62, 94, (70, 64, 70))
    # Abrigo largo
    for y in range(40, 96):
        half = 18 + (y - 40) * 8 // 56
        c.hline(48 - half, 47 + half, y + (dy if y < 70 else 0), coat)
    c.vline(47, 42 + dy, 95, coat_d)
    for y in range(44, 94):
        c.set(48 - 18 - (y - 40) * 8 // 56, y, coat_l)
        c.set(47 + 18 + (y - 40) * 8 // 56, y, coat_d)
    # Botones dorados, cinturón
    for y in (48, 56, 64, 80, 88):
        c.rect(41, y + (dy if y < 70 else 0), 42, y + 1 + (dy if y < 70 else 0), gold)
        c.rect(53, y + (dy if y < 70 else 0), 54, y + 1 + (dy if y < 70 else 0), gold)
    c.rect(28, 70, 67, 73, (40, 30, 26))
    c.rect(45, 70, 50, 73, gold)
    # Medallas
    for i, col in enumerate(((200, 40, 50), (60, 110, 200), (240, 200, 80), (60, 160, 90))):
        c.rect(30 + i * 3, 48 + dy, 31 + i * 3, 50 + dy, col)
        c.rect(30 + i * 3, 51 + dy, 31 + i * 3, 52 + dy, gold)
    # Hombreras tecnológicas
    for sx in (20, 64):
        c.rect(sx, 38 + dy, sx + 11, 43 + dy, gold_d)
        c.hline(sx + 1, sx + 10, 40 + dy, tech)
        c.rect(sx, 36 + dy, sx + 11, 37 + dy, gold)
    # Brazos y el documento DEFINITIVA (Docs/Definitiva)
    c.rect(18, 44 + dy, 26, 76 + dy, coat)
    c.vline(18, 44 + dy, 76 + dy, coat_l)
    c.rect(69, 44 + dy, 77, 70 + dy, coat)
    c.vline(77, 44 + dy, 70 + dy, coat_d)
    c.rect(19, 77 + dy, 25, 81 + dy, SKIN)
    c.rect(70, 66 + dy, 86, 86 + dy, (240, 234, 214))
    c.hline(72, 84, 70 + dy, RED)
    for y in (74, 77, 80, 83):
        c.hline(72, 84, y + dy, (150, 160, 200))
    c.rect(68, 64 + dy, 72, 70 + dy, SKIN)
    # Cabeza
    c.rect(38, 22 + dy, 57, 38 + dy, SKIN)
    c.rect(55, 24 + dy, 57, 38 + dy, SKIN_S)
    c.rect(40, 36 + dy, 55, 40 + dy, SKIN_S)  # mandíbula
    # Bigote enorme
    c.rect(36, 31 + dy, 59, 33 + dy, (170, 170, 176))
    c.rect(34, 33 + dy, 38, 35 + dy, (170, 170, 176))
    c.rect(57, 33 + dy, 61, 35 + dy, (170, 170, 176))
    c.hline(40, 55, 31 + dy, (210, 210, 216))
    # Cejas y ojos: el derecho es cibernético
    c.hline(40, 45, 25 + dy, (120, 120, 126))
    c.hline(50, 55, 25 + dy, (120, 120, 126))
    c.rect(42, 27 + dy, 44, 28 + dy, OUT)
    c.ring(52.5, 27.5 + dy, 3.6, 3.6, (90, 96, 110))
    c.rect(51, 26 + dy, 53, 28 + dy, eye if phase == 2 or bob == 0 else (255, 140, 140))
    c.line(56, 28 + dy, 59, 33 + dy, tech)
    # Gorra de plato con estrella
    c.rect(34, 14 + dy, 61, 21 + dy, cap)
    c.ellipse(47.5, 12 + dy, 16, 6, cap)
    c.rect(34, 18 + dy, 61, 21 + dy, band)
    c.rect(32, 21 + dy, 63, 23 + dy, (24, 24, 28))
    c.pattern(["..#..", "#####", ".###.", ".#.#."], {"#": gold}, 45, 13 + dy)
    c.hline(36, 59, 10 + dy, coat_l)
    if phase == 2:
        for y in range(48, 92, 6):
            c.line(30, y, 36, y + 4, tech)
            c.line(64, y + 2, 59, y + 6, tech)
    c.outline(OUT)
    return c


BOSSES = {
    # id: (función, recorte del retrato (x, y, lado), fondo del retrato)
    "retono_de_zeus": (retono, (14, 14, 36), (30, 54, 40)),
    "el_experimentalista": (experimentalista, (12, 6, 32), (40, 48, 70)),
    "guardian_del_registro": (velocista, (20, 0, 32), (30, 60, 110)),
    "nodo_maestro": (nodo, (16, 4, 40), (24, 40, 46)),
    "el_arquitecto": (edificio, (14, 0, 32), (90, 30, 36)),
    "el_mariscal": (mariscal, (28, 6, 40), (60, 26, 30)),
}


def portrait(img: Image.Image, crop, bg) -> Image.Image:
    x, y, side = crop
    face = img.crop((x, y, x + side, y + side)).resize((56, 56), Image.NEAREST)
    out = Image.new("RGBA", (64, 64), (*bg, 255))
    for i in range(64):  # degradado suave hacia abajo
        shade = tuple(max(0, v - i // 4) for v in bg)
        out.paste((*shade, 255), (0, i, 64, i + 1))
    out.alpha_composite(face, (4, 6))
    frame = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    for i in range(64):
        for j in (0, 1, 62, 63):
            frame.putpixel((i, j), (240, 236, 220, 255))
            frame.putpixel((j, i), (240, 236, 220, 255))
    out.alpha_composite(frame)
    return out


def altavoz() -> Image.Image:
    c = Canvas(32, 32)
    gray, gray_d, gray_l = (150, 150, 160), (96, 96, 108), (210, 210, 220)
    c.rect(4, 22, 6, 31, gray_d)  # poste
    c.rect(2, 20, 9, 22, gray)
    # Bocina
    for x in range(8, 26):
        half = 2 + (x - 8) * 8 // 18
        c.vline(x, 13 - half, 13 + half, (200, 40, 48) if x < 23 else (140, 20, 30))
    c.rect(5, 10, 9, 16, gray)
    c.vline(9, 9, 17, gray_l)
    c.vline(24, 3, 23, (240, 90, 90))
    c.outline(OUT)
    for r, col in ((4, WHITE), (7, (255, 200, 200))):
        for a in range(-50, 51, 10):
            t = math.radians(a)
            c.set(int(26 + r * math.cos(t)), int(13 + r * math.sin(t)), col)
    img = c.image().resize((56, 56), Image.NEAREST)
    return portrait(img.resize((64, 64), Image.NEAREST), (4, 4, 56), (90, 12, 18))


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(PORTRAIT_DIR, exist_ok=True)
    for boss_id, (draw, crop, bg) in BOSSES.items():
        frames = [draw(1, 0), draw(1, 1), draw(2, 0), draw(2, 1)]
        w, h = frames[0].w, frames[0].h
        strip = Image.new("RGBA", (w * 4, h), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.paste(f.image(), (i * w, 0))
        strip.save(os.path.join(OUT_DIR, f"{boss_id}.png"))
        portrait(frames[0].image(), crop, bg).save(os.path.join(PORTRAIT_DIR, f"{boss_id}.png"))
        print(f"{boss_id}: {w}×{h}")
    altavoz().save(os.path.join(PORTRAIT_DIR, "altavoz.png"))


if __name__ == "__main__":
    main()
