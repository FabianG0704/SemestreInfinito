"""Fase 8A: iconos del HUD (pixel art) en assets/ui/hud/.

Uso (desde la carpeta del proyecto):  python tools/make_hud_icons.py   (necesita Pillow)
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "hud")
O = (20, 12, 16, 255)        # contorno
R = (200, 38, 52, 255)       # rojo
RH = (246, 120, 128, 255)    # brillo
RD = (130, 20, 34, 255)      # sombra
E = (58, 44, 52, 255)        # vacío
EH = (88, 70, 80, 255)
G = (232, 186, 60, 255)      # moneda
GH = (255, 236, 150, 255)
GD = (160, 110, 30, 255)

HEART = [
    ".OO...OO..",
    "OaaO.OaaO.",
    "OabbObbbO.",
    "ObbbbbbbO.",
    "ObbbbbbcO.",
    ".ObbbbcO..",
    "..ObbcO...",
    "...OcO....",
    "....O.....",
]
COIN = [
    "..OOOO..",
    ".OaabbO.",
    "OabbObcO",
    "ObbObbcO",
    "ObbObbcO",
    "ObbObbcO",
    ".ObbbcO.",
    "..OOOO..",
]


def paint(rows, palette, name):
    img = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in palette:
                img.putpixel((x, y), palette[ch])
    img.save(os.path.join(OUT, name + ".png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    paint(HEART, {"O": O, "a": RH, "b": R, "c": RD}, "heart_full")
    paint(HEART, {"O": O, "a": EH, "b": E, "c": E}, "heart_empty")
    paint(COIN, {"O": O, "a": GH, "b": G, "c": GD}, "credit")
    print("Iconos generados en", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
