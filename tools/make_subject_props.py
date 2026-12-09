"""Correcciones 8D: cada salón se ve distinto según la materia (pixel art original).

Objetos que se ponen ENCIMA de cada pupitre (la baldosa y su colisión no cambian):
  computador.png       Programación: monitor y teclado (2 cuadros: la pantalla parpadea)
  supercomputadora.png Bases de Datos: armario de discos con luces (2 cuadros)
  servidor.png         Redes: rack de servidores con cables (2 cuadros)
  calculadora.png      Matemáticas: calculadora y hojas con cuentas
  bobina.png           Física: bobina de Tesla con chispa (2 cuadros)
Y un cartel para la pared de arriba de cada materia: cartel_<materia>.png (24×22).
Todos en assets/sprites/props/aula/. Uso:  python3 tools/make_subject_props.py
"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas  # noqa: E402
from PIL import Image  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
DIR = os.path.join(ROOT, "assets", "sprites", "props", "aula")
OUT = (24, 18, 20)
WOOD, WOOD_L, WOOD_D = (150, 108, 66), (176, 132, 84), (112, 78, 48)
METAL, METAL_D, METAL_L = (118, 122, 130), (70, 74, 84), (170, 174, 184)


def strip(frames) -> Image.Image:
    w, h = frames[0].w, frames[0].h
    img = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.paste(f.image(), (i * w, 0))
    return img


def computador(on: int) -> Canvas:
    c = Canvas(32, 32)
    c.rect(4, 4, 27, 19, (62, 64, 72))          # monitor
    c.rect(6, 6, 25, 16, (20, 30, 40))
    green = (90, 230, 140)
    for i, y in enumerate((8, 10, 12, 14)):     # código en pantalla
        c.hline(8 + (i % 2) * 2, 8 + (i % 2) * 2 + 6 + (i * 3) % 7, y, green if on or i < 3 else (20, 30, 40))
    c.set(23, 14, green if on else (20, 30, 40))  # cursor
    c.rect(14, 19, 17, 21, METAL_D)              # pie
    c.rect(6, 22, 25, 26, (200, 200, 196))       # teclado
    for x in range(8, 24, 3):
        c.hline(x, x + 1, 24, (150, 150, 148))
    c.outline(OUT)
    return c


def supercomputadora(on: int) -> Canvas:
    c = Canvas(32, 40)
    c.rect(3, 2, 28, 36, (40, 44, 58))
    c.rect(3, 2, 28, 3, (70, 76, 96))
    for i, y in enumerate(range(6, 34, 5)):     # bandejas de discos
        c.rect(5, y, 26, y + 3, (58, 64, 84))
        c.hline(6, 18, y + 1, (30, 34, 44))
        lit = (i + on) % 2 == 0
        c.set(22, y + 1, (90, 240, 130) if lit else (30, 70, 40))
        c.set(24, y + 1, (250, 190, 60) if not lit else (90, 70, 30))
    c.rect(5, 37, 8, 39, METAL_D)
    c.rect(23, 37, 26, 39, METAL_D)
    c.outline(OUT)
    return c


def servidor(on: int) -> Canvas:
    c = Canvas(32, 38)
    c.rect(5, 2, 26, 34, (30, 32, 38))
    c.rect(5, 2, 26, 3, (60, 62, 72))
    for i, y in enumerate(range(6, 32, 6)):
        c.rect(7, y, 24, y + 4, (52, 56, 66))
        for k, x in enumerate(range(9, 22, 3)):     # puertos con luces
            lit = (k + i + on) % 3 == 0
            c.set(x, y + 2, (100, 200, 255) if lit else (40, 70, 90))
    # Cables que cuelgan (azul, amarillo, rojo)
    for x, col in ((25, (80, 140, 230)), (27, (240, 200, 60)), (29, (220, 70, 70))):
        c.vline(x, 8 + (x - 25) * 3, 30 + on, col)
    c.rect(6, 35, 9, 37, METAL_D)
    c.rect(22, 35, 25, 37, METAL_D)
    c.outline(OUT)
    return c


def calculadora() -> Canvas:
    c = Canvas(32, 32)
    c.rect(4, 7, 15, 17, (236, 232, 214))        # hoja con cuentas
    c.hline(6, 12, 9, (90, 90, 140))
    c.hline(6, 10, 12, (90, 90, 140))
    c.hline(6, 13, 15, (180, 60, 60))
    c.rect(17, 5, 27, 18, (50, 54, 64))          # calculadora
    c.rect(18, 6, 26, 8, (150, 190, 150))
    c.hline(19, 25, 7, (40, 60, 40))
    for y in (10, 12, 14, 16):
        for x in (18, 21, 24):
            c.rect(x, y, x + 1, y, (190, 190, 196) if (x, y) != (24, 16) else (230, 120, 60))
    c.outline(OUT)
    return c


def bobina(on: int) -> Canvas:
    c = Canvas(32, 40)
    c.rect(9, 30, 22, 35, (70, 54, 44))          # base
    c.rect(12, 14, 19, 30, (190, 120, 60))       # bobina de cobre
    for y in range(15, 30, 2):
        c.hline(12, 19, y, (140, 80, 40))
    c.ellipse(15.5, 10, 6, 4, METAL_L)           # toroide
    c.hline(10, 21, 11, METAL)
    c.outline(OUT)
    spark = (190, 220, 255) if on else (240, 240, 255)
    pts = [(15, 5), (11, 2), (8, 4), (4, 1)] if on else [(16, 5), (21, 2), (24, 4), (28, 0)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        c.line(x0, y0, x1, y1, spark)
    return c


def cartel(kind: str) -> Canvas:
    c = Canvas(24, 22)
    c.rect(0, 0, 23, 21, (226, 220, 196))
    c.rect(0, 0, 23, 1, (190, 60, 60))
    ink, blue, red = (40, 40, 60), (60, 100, 190), (190, 60, 60)
    if kind == "matematicas":
        c.pattern(["#####", ".#.#.", ".#.#.", ".#.#."], {"#": ink}, 3, 5)      # π
        c.pattern(["..###", "..#..", "#.#..", ".##.."], {"#": blue}, 12, 5)   # √
        c.hline(3, 20, 13, ink)
        c.pattern(["#.#", ".#.", "#.#"], {"#": red}, 9, 15)                   # x
    elif kind == "fisica":
        c.ellipse(12, 11, 2, 2, red)
        for k in range(0, 360, 20):
            import math
            a = math.radians(k)
            c.set(int(12 + math.cos(a) * 8), int(11 + math.sin(a) * 3), blue)
            c.set(int(12 + math.cos(a) * 3), int(11 + math.sin(a) * 7), blue)
    elif kind == "programacion":
        c.pattern(["..#.....#.#..", ".#.....#...#.", "#.....#.....#", ".#...#.....#.", "..#.#.....#.."], {"#": blue}, 5, 6)
        c.hline(4, 12, 15, (60, 150, 90))
        c.hline(6, 18, 17, (60, 150, 90))
    elif kind == "bases_de_datos":
        for y in (4, 9, 14):
            c.ellipse(12, y + 2, 7, 2, blue)
            c.rect(5, y + 2, 19, y + 4, blue)
            c.ellipse(12, y + 4, 7, 2, (40, 70, 140))
    elif kind == "redes":
        pts = [(5, 6), (18, 5), (12, 12), (5, 17), (19, 17)]
        for i, (x0, y0) in enumerate(pts):
            for x1, y1 in pts[i + 1:]:
                c.line(x0, y0, x1, y1, (150, 150, 170))
        for x, y in pts:
            c.rect(x - 1, y - 1, x + 1, y + 1, blue)
    else:  # evaluación definitiva: aviso de examen
        c.pattern(["###.#.#.###.#.#", "#...#.#.#.#.###", "##...#..###.###", "#...#.#.#.#.#.#", "###.#.#.#.#.#.#"], {"#": red}, 4, 6)
        c.hline(3, 20, 14, ink)
        c.hline(3, 15, 17, ink)
    c.outline(OUT)
    return c


def main() -> None:
    os.makedirs(DIR, exist_ok=True)
    strip([computador(0), computador(1)]).save(os.path.join(DIR, "computador.png"))
    strip([supercomputadora(0), supercomputadora(1)]).save(os.path.join(DIR, "supercomputadora.png"))
    strip([servidor(0), servidor(1)]).save(os.path.join(DIR, "servidor.png"))
    calculadora().image().save(os.path.join(DIR, "calculadora.png"))
    strip([bobina(0), bobina(1)]).save(os.path.join(DIR, "bobina.png"))
    for kind in ("matematicas", "fisica", "programacion", "bases_de_datos", "redes", "evaluacion_definitiva"):
        cartel(kind).image().save(os.path.join(DIR, f"cartel_{kind}.png"))
    print("Objetos de aula por materia guardados en", os.path.normpath(DIR))


if __name__ == "__main__":
    main()
