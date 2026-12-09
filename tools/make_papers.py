"""Fase 8B: la hojita de cuaderno que aparece en el suelo (16×16, pixel art original).

Uso (desde la carpeta del proyecto):  python tools/make_papers.py   (necesita Pillow)
Genera assets/sprites/props/nota.png
"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas  # noqa: E402

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "props")
OUT = (40, 34, 44)
PAPER = (248, 246, 236)
PAPER_D = (214, 208, 190)
BLUE = (120, 160, 220)
RED = (220, 90, 90)
INK = (50, 60, 110)


def nota():
    c = Canvas(16, 16)
    c.rect(2, 1, 13, 14, PAPER)
    # esquina doblada arriba a la derecha
    c.set(13, 1, None)
    c.set(12, 1, None)
    c.set(13, 2, None)
    c.rect(11, 1, 11, 2, PAPER_D)
    c.set(12, 2, PAPER_D)
    c.vline(13, 3, 14, PAPER_D)
    c.hline(2, 13, 14, PAPER_D)
    # renglones azules y margen rojo
    for y in (4, 7, 10, 13):
        c.hline(3, 12, y, BLUE)
    c.vline(5, 1, 13, RED)
    # agujeros de la espiral
    for y in (3, 7, 11):
        c.set(3, y, (90, 84, 96))
    # garabatos «escritos a mano»
    c.pattern(["1.11.1", ".1..1."], {"1": INK}, 6, 5)
    c.pattern(["11.1.1", "..1..."], {"1": INK}, 6, 8)
    c.pattern(["1.11"], {"1": INK}, 6, 11)
    c.outline(OUT)
    return c


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    nota().image().save(os.path.join(OUT_DIR, "nota.png"))
    print("nota.png generada en %s" % os.path.normpath(OUT_DIR))


if __name__ == "__main__":
    main()
