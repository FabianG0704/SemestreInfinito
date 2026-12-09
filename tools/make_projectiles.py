"""Fase 8C: lo que lanza cada grupo de estudiantes (pixel art original).

Uso (desde la carpeta del proyecto):  python tools/make_projectiles.py   (necesita Pillow)
Genera en assets/sprites/projectiles/:
  piercing.png / piercing_critico.png   (góticos)
  laptop.png   / laptop_critico.png     (nerds)
  billete.png  / billete_critico.png    (puppys)
Los lápices (ñeros y la estudiante original) los genera make_characters.py.
Todos miran a la derecha: el juego los gira hacia donde vuelan.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas  # noqa: E402

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "projectiles")
OUT = (24, 18, 26)


def piercing(metal, metal_d, gem):
    """Aro de piercing con una bolita (captive bead ring) y una púa."""
    c = Canvas(11, 11)
    c.ring(5.5, 5.5, 4.6, 4.6, metal)
    for x, y in ((2, 7), (3, 8), (2, 6)):
        c.set(x, y, metal_d)
    c.ellipse(9.0, 5.5, 1.9, 1.9, gem)
    c.set(8, 4, (255, 255, 255))
    c.outline(OUT)
    return c


def laptop(screen, screen_l):
    """Laptop abierta vista de lado, volando."""
    c = Canvas(14, 11)
    c.rect(2, 1, 11, 7, (70, 74, 92))
    c.rect(3, 2, 10, 6, screen)
    c.hline(4, 7, 3, screen_l)
    c.hline(4, 9, 5, screen_l)
    c.rect(0, 8, 13, 9, (170, 172, 186))
    c.hline(1, 12, 9, (120, 122, 136))
    c.set(6, 8, (90, 92, 110))
    c.set(7, 8, (90, 92, 110))
    c.outline(OUT)
    return c


def billete(paper, paper_d, ink):
    """Billete con su signo de dinero."""
    c = Canvas(16, 9)
    c.rect(0, 1, 15, 7, paper)
    c.rect(1, 2, 14, 6, paper_d)
    c.rect(2, 3, 13, 5, paper)
    c.ellipse(8.0, 4.5, 2.6, 2.4, paper_d)
    c.ellipse(8.0, 4.5, 2.6, 2.4, paper)
    c.pattern(["111", "1..", "111", "..1", "111"], {"1": ink}, 7, 2)
    c.set(3, 4, ink)
    c.set(12, 4, ink)
    c.outline(OUT)
    return c


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    out = {
        "piercing": piercing((200, 204, 216), (130, 134, 150), (150, 70, 200)),
        "piercing_critico": piercing((240, 196, 70), (180, 130, 40), (230, 40, 50)),
        "laptop": laptop((90, 170, 240), (200, 230, 255)),
        "laptop_critico": laptop((230, 60, 60), (255, 190, 190)),
        "billete": billete((150, 210, 140), (100, 170, 100), (40, 100, 50)),
        "billete_critico": billete((250, 214, 90), (220, 170, 50), (140, 90, 20)),
    }
    for name, canvas in out.items():
        canvas.image().save(os.path.join(OUT_DIR, name + ".png"))
    print("%d proyectiles generados en %s" % (len(out), os.path.normpath(OUT_DIR)))


if __name__ == "__main__":
    main()
