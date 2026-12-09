"""Fase 8B: enemigos (pixel art original), 2 fotogramas cada uno.

Uso (desde la carpeta del proyecto):  python tools/make_enemies.py   (necesita Pillow)
Cada enemigo se guarda como assets/sprites/enemies/<escena>.png: una tira de
2 fotogramas del mismo tamaño (el juego los alterna).
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas, sheet, T  # noqa: E402

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "enemies")
OUT = (28, 18, 26)
WHITE = (246, 244, 236)
PAPER = (240, 234, 214)
PAPER_D = (200, 192, 170)
RED = (214, 46, 56)
RED_D = (150, 26, 38)
EYE = (30, 18, 26)


def angry_eyes(c, x0, y, gap=4, color=EYE):
    """Ojos enfadados: cejas inclinadas y pupila."""
    c.set(x0, y - 1, color); c.set(x0 + 1, y, color); c.set(x0 + 1, y + 1, color)
    x1 = x0 + gap
    c.set(x1 + 1, y - 1, color); c.set(x1, y, color); c.set(x1, y + 1, color)


def parcial(f):  # examen con una F roja y un 0 de nota
    c = Canvas(22, 24)
    c.rect(3, 2, 18, 21, PAPER)
    c.vline(18, 2, 21, PAPER_D)
    if f == 0:
        c.rect(15, 2, 18, 5, T)
        c.line(15, 2, 18, 5, PAPER_D)
        c.rect(15, 3, 16, 5, PAPER_D)
    for y in (13, 16, 19):
        c.hline(5, 16, y, (150, 160, 200))
    c.pattern(["1111", "1...", "111.", "1...", "1..."], {"1": RED}, 5, 4)   # F
    c.ring(13.5, 7.5, 3.2, 3.4, RED)                                        # 0
    angry_eyes(c, 6, 11 if f == 0 else 10, 6)
    c.outline(OUT)
    return c


def trabajo(f):  # pila de trabajos pendientes con reloj y post-its
    c = Canvas(28, 30)
    for i, y in enumerate(range(26, 6, -4)):
        dx = (1 if i % 2 else -1) * (1 if f == 0 else 0)
        c.rect(4 + dx, y - 3, 23 + dx, y, PAPER if i % 2 == 0 else (226, 220, 196))
        c.hline(4 + dx, 23 + dx, y, PAPER_D)
    c.rect(6, 18, 11, 22, (250, 220, 90))  # post-it
    c.hline(7, 10, 20, (180, 140, 40))
    c.ellipse(14, 5, 5, 5, WHITE)
    c.ring(14, 5, 5, 5, RED)
    c.vline(14, 2, 5, EYE)
    c.hline(14, 16, 5, EYE)
    angry_eyes(c, 9, 13, 8)
    c.hline(11, 16, 15, EYE)
    c.outline(OUT)
    return c


def estres(f):  # nube de tormenta con cara enfadada y rayo
    c = Canvas(24, 24)
    body = (92, 70, 120)
    for cx, cy, r in ((8, 10, 6), (15, 8, 7), (17, 13, 5), (6, 14, 4), (12, 14, 6)):
        c.ellipse(cx, cy, r, r * 0.85, body)
    c.ellipse(13, 7, 4, 3, (130, 104, 160))
    angry_eyes(c, 8, 11, 6, (250, 240, 120))
    c.hline(10, 14, 15, (40, 26, 50))
    bolt = [(14, 18), (12, 20), (14, 20), (11, 23)] if f == 0 else [(9, 18), (7, 20), (9, 20), (6, 23)]
    for (x0, y0), (x1, y1) in zip(bolt, bolt[1:]):
        c.line(x0, y0, x1, y1, (250, 220, 60))
    c.outline(OUT)
    return c


def bug(f, size=22):
    c = Canvas(size, size)
    s = size / 22.0
    cx, cy = size / 2, size / 2 + 1
    shell, shell_d = (60, 150, 80), (34, 96, 52)
    legs = [(-1, -3), (-1, 1), (-1, 5), (1, -3), (1, 1), (1, 5)]
    for i, (side, dy) in enumerate(legs):
        wiggle = 1 if (i + f) % 2 == 0 else -1
        x0 = cx + side * 5 * s
        y0 = cy + dy * s
        c.line(int(x0), int(y0), int(x0 + side * 4 * s), int(y0 + wiggle * 2 * s), (40, 30, 34))
    c.ellipse(cx, cy + 1 * s, 6 * s, 7.5 * s, shell)
    c.vline(int(cx), int(cy - 5 * s), int(cy + 8 * s), shell_d)
    for (dx, dy) in ((-3, 0), (3, 3), (-2, 5)):
        c.set(int(cx + dx * s), int(cy + dy * s), (30, 70, 40))
    c.ellipse(cx, cy - 6 * s, 4 * s, 3 * s, (40, 34, 40))
    c.set(int(cx - 2 * s), int(cy - 6 * s), (240, 60, 60))
    c.set(int(cx + 1 * s), int(cy - 6 * s), (240, 60, 60))
    c.line(int(cx - 2 * s), int(cy - 9 * s), int(cx - 4 * s), int(cy - 11 * s), (40, 30, 34))
    c.line(int(cx + 1 * s), int(cy - 9 * s), int(cx + 3 * s), int(cy - 11 * s), (40, 30, 34))
    c.outline(OUT)
    return c


def fantasma(f):  # compañero fantasma: sábana pálida con morral y ojeras
    c = Canvas(22, 24)
    body, shade = (226, 232, 246), (180, 190, 220)
    c.ellipse(11, 9, 7, 7, body)
    c.rect(4, 9, 17, 19, body)
    for x in range(4, 18):
        if (x + f) % 4 < 2:
            c.set(x, 20, body)
    c.vline(17, 9, 19, shade)
    c.rect(2, 11, 4, 17, (90, 110, 170))     # morral
    c.vline(5, 10, 16, (70, 90, 150))
    c.hline(8, 9, 9, EYE)
    c.hline(13, 14, 9, EYE)
    c.hline(8, 9, 10, (150, 160, 200))      # ojeras
    c.hline(13, 14, 10, (150, 160, 200))
    c.ellipse(11.5, 14, 1.4, 1.8, (90, 96, 130))
    c.outline((70, 76, 110))
    return c


def dato(f):  # base de datos (cilindro verde) con fallos de color
    c = Canvas(22, 22)
    g, gd, gl = (70, 200, 110), (34, 130, 70), (150, 250, 170)
    c.rect(4, 5, 17, 17, g)
    c.ellipse(11, 5, 7, 2.6, gl)
    c.ellipse(11, 17, 7, 2.6, g)
    for y in (9, 13):
        c.hline(4, 17, y, gd)
    glitch = [(5, 7), (14, 11), (9, 15), (16, 6)] if f == 0 else [(6, 12), (12, 7), (15, 15), (8, 10)]
    for x, y in glitch:
        c.hline(x, x + 2, y, (240, 60, 200))
    c.pattern(["1.11", "1.1.", "1.11"], {"1": (20, 80, 40)}, 8, 10)
    c.outline(OUT)
    return c


def compilacion(f):  # ventana de error: f=0 pantalla gris, f=1 pantalla roja
    c = Canvas(24, 22)
    c.rect(1, 1, 22, 20, (210, 212, 222))
    c.rect(1, 1, 22, 4, (60, 90, 170))
    c.rect(18, 2, 20, 3, RED)
    c.rect(3, 6, 20, 18, (110, 112, 124) if f == 0 else RED)
    c.hline(3, 20, 18, (80, 82, 94) if f == 0 else RED_D)
    c.outline(OUT)
    return c


def fecha(f):  # despertador con campanas rojas
    c = Canvas(24, 26)
    c.ellipse(12, 15, 9.5, 9.5, RED)
    c.ellipse(12, 15, 7.5, 7.5, WHITE)
    for a in range(12):
        x = 12 + 6.3 * math.cos(a * math.pi / 6)
        y = 15 + 6.3 * math.sin(a * math.pi / 6)
        c.set(int(x), int(y), (120, 120, 130))
    c.vline(12, 10, 15, EYE)
    c.hline(12, 16, 15, EYE)
    off = 0 if f == 0 else 1
    c.ellipse(6 - off, 5, 3, 2.5, RED_D)
    c.ellipse(18 + off, 5, 3, 2.5, RED_D)
    c.set(12, 4, (140, 140, 150))
    c.line(6, 24, 4, 25, EYE)
    c.line(18, 24, 20, 25, EYE)
    c.outline(OUT)
    return c


def nodo(f):  # router con antenas; los LED los pone el juego encima
    c = Canvas(26, 22)
    body, body_d = (70, 74, 92), (46, 50, 64)
    c.rect(2, 8, 23, 21, body)
    c.hline(2, 23, 18, body_d)
    c.hline(2, 23, 19, (100, 104, 124))
    sway = 0 if f == 0 else 1
    c.line(5, 8, 3 - sway, 0, (40, 40, 52))
    c.line(20, 8, 22 + sway, 0, (40, 40, 52))
    c.set(3 - sway, 0, (120, 230, 140))
    c.set(22 + sway, 0, (120, 230, 140))
    for x0 in (5, 11, 17):
        c.rect(x0, 12, x0 + 2, 14, (24, 26, 34))
    for x in range(4, 22, 2):
        c.set(x, 20, body_d)
    c.outline(OUT)
    return c


def paquete(f):  # sobre perdido con sello «?»
    c = Canvas(22, 18)
    c.rect(2, 3, 19, 15, PAPER)
    c.hline(2, 19, 15, PAPER_D)
    tip = 9 if f == 0 else 10
    c.line(2, 3, 10, tip, PAPER_D)
    c.line(19, 3, 11, tip, PAPER_D)
    c.rect(14, 9, 18, 13, (90, 140, 220))
    c.pattern(["11", "..1", ".1", "", ".1"], {"1": WHITE}, 15, 9)
    c.hline(4, 9, 12, (150, 160, 200))
    c.outline(OUT)
    return c


def particula(f):  # esfera (el juego la tiñe según la carga) con órbitas
    c = Canvas(18, 18)
    c.ellipse(9, 9, 6, 6, (200, 200, 210))
    c.ellipse(8, 8, 3, 3, (250, 250, 255))
    c.set(7, 7, WHITE)
    for a in range(0, 360, 30):
        r = a + (15 if f else 0)
        x = 9 + 8 * math.cos(math.radians(r))
        y = 9 + 3 * math.sin(math.radians(r))
        c.set(int(x), int(y), (230, 230, 240))
    c.outline(OUT)
    return c


def robot(f):  # robot de práctica
    c = Canvas(20, 22)
    metal, metal_d = (170, 176, 190), (110, 116, 132)
    c.rect(4, 6, 15, 14, metal)
    c.hline(4, 15, 14, metal_d)
    c.rect(6, 8, 13, 11, (40, 44, 56))
    c.rect(8 if f == 0 else 10, 9, 9 if f == 0 else 11, 10, (250, 80, 80))
    c.vline(10, 2, 5, metal_d)
    c.set(10, 1, (250, 200, 60))
    c.rect(6, 15, 13, 18, metal_d)
    c.rect(5, 19, 8, 20, (60, 60, 72))
    c.rect(11, 19, 14, 20, (60, 60, 72))
    c.rect(2, 8, 3, 12, metal_d)
    c.rect(16, 8, 17, 12, metal_d)
    c.outline(OUT)
    return c


ENEMIES = {
    "parcial_sorpresa": parcial,
    "trabajo_pendiente": trabajo,
    "estres": estres,
    "bug": lambda f: bug(f, 22),
    "bug_mini": lambda f: bug(f, 14),
    "companero_fantasma": fantasma,
    "dato_corrupto": dato,
    "error_de_compilacion": compilacion,
    "fecha_limite": fecha,
    "nodo_de_red": nodo,
    "paquete_perdido": paquete,
    "particula_cargada": particula,
    "robot_de_practica": robot,
}


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, fn in ENEMIES.items():
        sheet([fn(0), fn(1)], 2).save(os.path.join(OUT_DIR, name + ".png"))
    print("%d enemigos generados en %s" % (len(ENEMIES), os.path.normpath(OUT_DIR)))


if __name__ == "__main__":
    main()
