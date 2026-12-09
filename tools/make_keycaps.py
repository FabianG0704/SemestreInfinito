"""Fase 8A: genera los iconos de teclas (pixel art) de assets/ui/keys/.

Uso (desde la carpeta del proyecto):  python tools/make_keycaps.py
Necesita Pillow (pip install pillow). Los PNG ya vienen generados en el
proyecto; solo hace falta volver a ejecutarlo si cambias el diseño.
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "keys")

OUTLINE = (24, 22, 30, 255)
FACE = (232, 226, 214, 255)
FACE_HI = (250, 247, 240, 255)
SIDE = (150, 143, 134, 255)
INK = (34, 30, 40, 255)

# Letras grandes (5x7) para teclas de una letra.
BIG = {
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
    "W": ["10001", "10001", "10001", "10101", "10101", "10101", "01010"],
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
    "UP": ["00100", "01110", "11111", "00100", "00100", "00100", "00000"],
    "DOWN": ["00000", "00100", "00100", "00100", "11111", "01110", "00100"],
    "LEFT": ["0000000", "0010000", "0110000", "1111111", "0110000", "0010000", "0000000"],
    "RIGHT": ["0000000", "0000100", "0000110", "1111111", "0000110", "0000100", "0000000"],
}
# Letras pequeñas (3x5) para teclas con palabra.
SMALL = {
    "E": ["111", "100", "110", "100", "111"],
    "S": ["111", "100", "111", "001", "111"],
    "C": ["111", "100", "100", "100", "111"],
    "N": ["101", "111", "111", "111", "101"],
    "T": ["111", "010", "010", "010", "010"],
    "R": ["110", "101", "110", "101", "101"],
    "P": ["111", "101", "111", "100", "100"],
    "A": ["010", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"],
    "O": ["111", "101", "101", "101", "111"],
    "↵": ["0001", "0001", "0101", "1111", "0100"],
}


def keycap(width: int, glyphs: list) -> Image.Image:
    """Tecla de `width` px de ancho y 14 de alto: cara clara y lado inferior oscuro."""
    h = 14
    img = Image.new("RGBA", (width, h), (0, 0, 0, 0))
    px = img.load()
    for x in range(width):
        for y in range(h):
            corner = (x in (0, width - 1)) and (y in (0, h - 1))
            if corner:
                continue
            edge = x in (0, width - 1) or y in (0, h - 1)
            if edge:
                px[x, y] = OUTLINE
            elif y >= h - 4:
                px[x, y] = SIDE
            elif y == 1:
                px[x, y] = FACE_HI
            else:
                px[x, y] = FACE
    # Glifos centrados en la cara (filas 1 a 9).
    total = sum(len(g[0]) for g in glyphs) + max(0, len(glyphs) - 1)
    gh = len(glyphs[0]) if glyphs else 0
    x0 = (width - total) // 2
    y0 = 1 + (9 - gh) // 2 + (1 if gh <= 5 else 0)
    for g in glyphs:
        for gy, row in enumerate(g):
            for gx, bit in enumerate(row):
                if bit == "1":
                    px[x0 + gx, y0 + gy] = INK
        x0 += len(g[0]) + 1
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    keys = {
        "e": keycap(13, [BIG["E"]]),
        "r": keycap(13, [BIG["R"]]),
        "p": keycap(13, [BIG["P"]]),
        "x": keycap(13, [BIG["X"]]),
        "w": keycap(13, [BIG["W"]]),
        "a": keycap(13, [BIG["A"]]),
        "s": keycap(13, [BIG["S"]]),
        "d": keycap(13, [BIG["D"]]),
        "up": keycap(13, [BIG["UP"]]),
        "down": keycap(13, [BIG["DOWN"]]),
        "left": keycap(13, [BIG["LEFT"]]),
        "right": keycap(13, [BIG["RIGHT"]]),
        "esc": keycap(17, [SMALL[c] for c in "ESC"]),
        "enter": keycap(29, [SMALL[c] for c in "ENTER"] + [SMALL["↵"]]),
        "space": keycap(35, [SMALL[c] for c in "ESPACIO"[:0]]),
    }
    # Barra espaciadora: una línea en vez de texto.
    space = keys["space"]
    for x in range(8, 27):
        space.putpixel((x, 7), INK)
    space.putpixel((8, 6), INK)
    space.putpixel((26, 6), INK)
    for name, img in keys.items():
        img.save(os.path.join(OUT, name + ".png"))
    print("Teclas generadas en", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
