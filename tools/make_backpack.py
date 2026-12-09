"""Fase 8B: la mochila abierta del menú de pausa (pixel art original, 120×110).

Uso (desde la carpeta del proyecto):  python tools/make_backpack.py   (necesita Pillow)
Genera assets/ui/pause/mochila.png. En el juego se dibuja al doble (240×220) y
los 4 bolsillos se colocan dentro del forro oscuro (x 14..105, y 22..91).
"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas  # noqa: E402

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "pause")
OUT = (26, 18, 26)
BAG = (150, 52, 66)
BAG_L = (186, 78, 88)
BAG_D = (104, 32, 48)
LINING = (44, 30, 46)
LINING_L = (62, 44, 64)
ZIP = (210, 206, 196)
ZIP_D = (130, 126, 120)
STITCH = (214, 120, 120)
STRAP = (70, 52, 60)
STRAP_L = (98, 76, 86)
TAB = (230, 196, 90)


def round_rect(c, x0, y0, x1, y1, col, r=4):
    c.rect(x0 + r, y0, x1 - r, y1, col)
    c.rect(x0, y0 + r, x1, y1 - r, col)
    for (cx, cy) in ((x0 + r, y0 + r), (x1 - r, y0 + r), (x0 + r, y1 - r), (x1 - r, y1 - r)):
        c.ellipse(cx + 0.5, cy + 0.5, r + 0.4, r + 0.4, col)


def backpack():
    c = Canvas(120, 110)
    # Asa de arriba.
    c.ring(60, 10, 13, 9, STRAP)
    for x in range(48, 73):
        for y in range(0, 10):
            if c.get(x, y) == STRAP and y <= 3:
                c.set(x, y, STRAP_L)
    # Tirantes asomando a los lados.
    c.rect(1, 24, 5, 92, STRAP)
    c.rect(114, 24, 118, 92, STRAP)
    c.vline(2, 26, 90, STRAP_L)
    c.vline(115, 26, 90, STRAP_L)
    # Cuerpo de la mochila.
    round_rect(c, 6, 12, 113, 108, BAG, 9)
    c.rect(10, 13, 109, 16, BAG_L)
    c.vline(7, 22, 98, BAG_L)
    c.rect(10, 104, 109, 107, BAG_D)
    # Abertura: forro oscuro con la cremallera alrededor.
    round_rect(c, 12, 20, 107, 93, ZIP_D, 5)
    round_rect(c, 14, 22, 105, 91, LINING, 4)
    c.rect(16, 23, 103, 26, LINING_L)  # luz en el borde de arriba del forro
    for x in range(14, 106, 2):
        c.set(x, 20, ZIP)
        c.set(x + 1, 93, ZIP)
    for y in range(22, 92, 2):
        c.set(12, y, ZIP)
        c.set(107, y + 1, ZIP)
    # Tirador de la cremallera.
    c.rect(108, 30, 110, 37, ZIP)
    c.rect(109, 38, 111, 41, TAB)
    # Costuras.
    for x in range(12, 108, 3):
        c.set(x, 17, STITCH)
    for y in range(24, 100, 3):
        c.set(9, y, STITCH)
        c.set(110, y, STITCH)
    # Bolsillo de abajo con su cremallera y un parche.
    c.rect(24, 96, 95, 105, BAG_D)
    for x in range(26, 94, 2):
        c.set(x, 97, ZIP)
    c.rect(54, 99, 65, 104, TAB)
    c.rect(56, 100, 63, 103, (240, 220, 140))
    c.outline(OUT)
    return c


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    backpack().image().save(os.path.join(OUT_DIR, "mochila.png"))
    print("mochila.png generada en %s" % os.path.normpath(OUT_DIR))


if __name__ == "__main__":
    main()
