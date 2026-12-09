"""Fase 8D: salones con aspecto de aula (baldosas y decoración, pixel art original).

Uso (desde la carpeta del proyecto):  python tools/make_classroom.py   (necesita Pillow)

Reemplaza assets/tilesets/aula_tiles.png (mismas 4 baldosas de 32×32, mismo
orden, así que el TileSet y las colisiones no cambian):
  0 suelo de tablas de madera · 1 pared (yeso verdoso con zócalo) ·
  2 pupitre con silla · 3 suelo bajo las puertas
Y la decoración de la pared de arriba: pizarra, reloj y ventana
(assets/sprites/props/pizarra.png, reloj.png, ventana.png).
Colores apagados y algo sucios, como un colegio de noche.
"""
import os
import random
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas, T  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = (24, 18, 20)


def floor(c: Canvas, ox: int, rng: random.Random) -> None:
    base = [(74, 58, 48), (68, 53, 44), (79, 62, 50), (71, 56, 46)]
    for row in range(4):
        y0 = row * 8
        col = base[row % 4]
        c.rect(ox, y0, ox + 31, y0 + 7, col)
        c.hline(ox, ox + 31, y0 + 7, (52, 40, 34))           # junta entre tablas
        c.hline(ox, ox + 31, y0, tuple(min(255, v + 8) for v in col))
        seam = (row * 13 + 5) % 32
        c.vline(ox + seam, y0, y0 + 6, (52, 40, 34))           # fin de tabla
        for _ in range(3):                                     # vetas
            x = rng.randrange(32)
            c.hline(ox + x, ox + min(31, x + rng.randrange(2, 6)), y0 + rng.randrange(2, 6), (62, 48, 40))


def wall(c: Canvas, ox: int) -> None:
    c.rect(ox, 0, ox + 31, 31, (84, 98, 88))                   # yeso
    c.rect(ox, 0, ox + 31, 1, (104, 118, 106))
    for x, y in ((5, 6), (19, 4), (26, 12), (11, 15)):          # manchas
        c.set(ox + x, y, (76, 90, 80))
        c.set(ox + x + 1, y, (76, 90, 80))
    c.rect(ox, 19, ox + 31, 20, (120, 112, 92))                 # moldura
    c.rect(ox, 21, ox + 31, 31, (70, 54, 44))                   # zócalo de madera
    for x in (7, 15, 23, 31):
        c.vline(ox + x, 21, 31, (54, 40, 34))
    c.hline(ox, ox + 31, 31, (40, 30, 26))


def desk(c: Canvas, ox: int, rng: random.Random) -> None:
    floor(c, ox, rng)
    metal, metal_d = (118, 122, 130), (78, 80, 88)
    # Silla detrás (respaldo) y patas
    c.rect(ox + 8, 22, ox + 23, 25, (60, 74, 96))
    c.rect(ox + 8, 26, ox + 9, 30, metal_d)
    c.rect(ox + 22, 26, ox + 23, 30, metal_d)
    # Patas del pupitre
    c.rect(ox + 4, 18, ox + 5, 27, metal)
    c.rect(ox + 26, 18, ox + 27, 27, metal)
    # Tapa de madera
    c.rect(ox + 2, 5, ox + 29, 18, (150, 108, 66))
    c.hline(ox + 2, ox + 29, 5, (176, 132, 84))
    c.rect(ox + 2, 17, ox + 29, 18, (112, 78, 48))
    c.vline(ox + 29, 6, 18, (126, 88, 54))
    # Rayones y un lápiz olvidado
    c.line(ox + 6, 9, ox + 10, 11, (128, 90, 56))
    c.hline(ox + 16, ox + 24, 12, (240, 196, 70))
    c.set(ox + 25, 12, (60, 40, 30))
    c.set(ox + 15, 12, (230, 140, 150))


def door_floor(c: Canvas, ox: int) -> None:
    c.rect(ox, 0, ox + 31, 31, (30, 26, 28))
    for y in (7, 15, 23, 31):
        c.hline(ox, ox + 31, y, (22, 18, 20))


def tiles() -> None:
    rng = random.Random(7)
    c = Canvas(128, 32)
    floor(c, 0, rng)
    wall(c, 32)
    desk(c, 64, rng)
    door_floor(c, 96)
    c.image().save(os.path.join(ROOT, "assets", "tilesets", "aula_tiles.png"))


def pizarra() -> Canvas:
    c = Canvas(160, 26)
    c.rect(0, 0, 159, 23, (112, 80, 52))                       # marco
    c.rect(2, 2, 157, 21, (38, 62, 50))                        # pizarra verde
    for x, y in ((20, 6), (60, 15), (110, 8), (140, 17)):       # borrones de tiza
        c.hline(2 + x, 2 + x + 14, y, (54, 80, 66))
        c.hline(2 + x + 2, 2 + x + 10, y + 1, (50, 76, 62))
    c.rect(10, 22, 149, 23, (140, 104, 70))                    # repisa
    c.rect(30, 21, 35, 21, (236, 236, 226))                    # tiza
    c.rect(120, 21, 127, 22, (96, 70, 140))                    # borrador
    c.outline(OUT)
    return c


def reloj() -> Canvas:
    c = Canvas(16, 16)
    c.ellipse(8, 8, 7, 7, (224, 220, 206))
    c.ring(8, 8, 7, 7, (60, 56, 60))
    c.vline(8, 3, 8, (30, 24, 28))                              # las agujas no se mueven
    c.hline(8, 11, 8, (30, 24, 28))
    c.set(8, 8, (190, 40, 40))
    return c


def ventana() -> Canvas:
    c = Canvas(30, 24)
    c.rect(0, 0, 29, 23, (150, 146, 132))                      # marco
    c.rect(2, 2, 27, 21, (14, 12, 26))                         # vacío infinito
    for x, y in ((6, 5), (20, 9), (12, 15), (24, 18)):
        c.set(x, y, (120, 110, 170))
    c.vline(14, 2, 21, (150, 146, 132))
    c.hline(2, 27, 11, (150, 146, 132))
    c.outline(OUT)
    return c


def main() -> None:
    tiles()
    props = os.path.join(ROOT, "assets", "sprites", "props")
    pizarra().image().save(os.path.join(props, "pizarra.png"))
    reloj().image().save(os.path.join(props, "reloj.png"))
    ventana().image().save(os.path.join(props, "ventana.png"))
    print("Aula: baldosas y decoración guardadas")


if __name__ == "__main__":
    main()
