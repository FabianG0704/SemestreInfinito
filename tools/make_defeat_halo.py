"""Fase 8D: halo de luz de la pantalla PERDISTE (cono desde arriba y charco en el suelo).

Uso:  python tools/make_defeat_halo.py   (necesita Pillow) → assets/ui/defeat_halo.png
"""
import os
from PIL import Image

W, H = 240, 330
FLOOR_Y = 292


def main() -> None:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    cx = W / 2
    for y in range(H):
        for x in range(W):
            a = 0.0
            t = y / FLOOR_Y
            half = 14 + t * 92
            d = abs(x - cx) / half
            if d < 1 and y <= FLOOR_Y + 10:
                a = max(a, (1 - d ** 2) * 0.28 * (0.15 + 0.85 * min(t, 1.0)))
            e = ((x - cx) / 105) ** 2 + ((y - FLOOR_Y) / 28) ** 2
            if e < 1:
                a = max(a, (1 - e) ** 1.2 * 0.75)
            if a > 0:
                q = round(a * 12) / 12  # bandas, como en pixel art
                px[x, y] = (255, 246, 214, int(q * 255))
    img.save(os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "defeat_halo.png"))


if __name__ == "__main__":
    main()
