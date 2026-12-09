"""Correcciones 8D (2.ª ronda): Ventanilla de cancelaciones y su funcionario.

Escribe:
  assets/sprites/props/ventanilla.png     96×72, 2 cuadros (la lámpara parpadea
                                          y el funcionario inclina la cabeza)
  assets/sprites/portraits/funcionario.png 64×64, retrato para la caja de diálogo

El funcionario: traje blanco, corbata blanca, guantes, y una cara lisa sin rasgos
(solo una sombra suave). Diseño propio.

Uso:  python3 tools/make_ventanilla.py
"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pixel import Canvas, sheet  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = (20, 14, 22, 255)
WALL = (58, 52, 66, 255)
WALL_D = (44, 39, 52, 255)
WOOD = (112, 74, 46, 255)
WOOD_L = (146, 100, 62, 255)
WOOD_D = (78, 50, 32, 255)
GLASS = (150, 190, 210, 110)
GLASS_L = (210, 235, 245, 150)
FRAME = (64, 70, 82, 255)
FRAME_L = (110, 118, 132, 255)
BACK = (24, 24, 34, 255)
LAMP = (255, 236, 170, 255)
LAMP_D = (200, 170, 90, 255)
SUIT = (236, 236, 240, 255)
SUIT_S = (196, 198, 210, 255)
SUIT_D = (150, 152, 168, 255)
FACE = (232, 228, 224, 255)
FACE_S = (204, 198, 196, 255)
FACE_D = (178, 172, 172, 255)
HAIR = (226, 226, 232, 255)
RED = (176, 40, 44, 255)
RED_L = (220, 70, 70, 255)
PAPER = (240, 236, 222, 255)
PAPER_D = (200, 194, 176, 255)
INK = (60, 60, 80, 255)
BRASS = (210, 170, 70, 255)
BRASS_D = (150, 116, 40, 255)


def clerk(c: Canvas, ox: int, oy: int, tilt: int = 0) -> None:
    """Funcionario de medio cuerpo (detrás del vidrio). (ox, oy) = arriba de la cabeza."""
    # hombros y traje
    c.rect(ox - 11, oy + 15, ox + 11, oy + 28, SUIT)
    c.rect(ox - 11, oy + 15, ox - 9, oy + 28, SUIT_S)
    c.rect(ox + 9, oy + 15, ox + 11, oy + 28, SUIT_S)
    c.line(ox - 4, oy + 15, ox - 1, oy + 24, SUIT_D)   # solapas
    c.line(ox + 4, oy + 15, ox + 1, oy + 24, SUIT_D)
    c.rect(ox - 1, oy + 15, ox + 1, oy + 17, SUIT)      # camisa
    c.rect(ox - 1, oy + 17, ox, oy + 23, (250, 250, 252, 255))  # corbata blanca
    c.set(ox, oy + 24, SUIT_S)
    # cuello
    c.rect(ox - 2, oy + 12, ox + 2, oy + 14, FACE_S)
    # cabeza: óvalo liso, sin rasgos
    hx = ox + tilt
    c.ellipse(hx, oy + 6, 6.5, 7.2, FACE_S)        # sombra suave (media luna)
    c.ellipse(hx - 1, oy + 5.5, 5.8, 6.6, FACE)
    c.set(hx - 3, oy + 3, (246, 244, 242, 255))    # brillo
    c.hline(hx - 5, hx + 5, oy - 1, HAIR)          # pelo blanco peinado hacia atrás
    c.hline(hx - 6, hx + 6, oy, HAIR)
    c.set(hx - 6, oy + 1, HAIR)
    c.set(hx + 6, oy + 1, HAIR)
    c.hline(hx - 2, hx + 2, oy + 12, FACE_D)       # sombra bajo la barbilla


def booth(lamp_on: bool, tilt: int) -> Canvas:
    c = Canvas(96, 72)
    # pared de la caseta
    c.rect(2, 10, 93, 71, WALL)
    for y in range(14, 72, 6):
        c.hline(3, 92, y, WALL_D)
    # letrero: placa roja (el texto CANCELACIONES lo pone el juego encima)
    c.rect(14, 0, 81, 10, RED)
    c.hline(15, 80, 1, RED_L)
    c.rect(14, 10, 81, 10, (120, 24, 28, 255))
    c.set(16, 5, BRASS)
    c.set(79, 5, BRASS)
    # ventana: fondo oscuro, funcionario y vidrio
    c.rect(14, 15, 81, 48, BACK)
    c.ellipse(48, 20, 18, 5, (34, 34, 46, 255))  # luz de la lámpara en el fondo
    if lamp_on:
        c.rect(44, 15, 52, 16, LAMP)
        c.rect(42, 17, 54, 17, LAMP_D)
    else:
        c.rect(44, 15, 52, 16, LAMP_D)
    clerk(c, 48, 21, tilt)
    # vidrio con reflejos
    for y in range(15, 49):
        for x in range(14, 82):
            r, g, b, a = c.get(x, y)
            c.set(x, y, (int(r * 0.8 + GLASS[0] * 0.2), int(g * 0.8 + GLASS[1] * 0.2), int(b * 0.8 + GLASS[2] * 0.2), 255))
    c.line(20, 46, 32, 17, GLASS_L)
    c.line(23, 46, 35, 17, GLASS_L)
    c.line(66, 46, 72, 32, GLASS_L)
    # marco metálico y hueco para los papeles
    c.rect(12, 13, 83, 14, FRAME)
    c.hline(12, 83, 13, FRAME_L)
    c.rect(12, 13, 13, 50, FRAME)
    c.rect(82, 13, 83, 50, FRAME)
    c.rect(38, 44, 58, 48, (12, 12, 18, 255))
    c.rect(12, 49, 83, 50, FRAME)
    # mostrador de madera
    c.rect(4, 51, 91, 57, WOOD_L)
    c.hline(4, 91, 51, (170, 122, 80, 255))
    c.rect(6, 58, 89, 71, WOOD)
    for x in range(10, 89, 12):
        c.vline(x, 59, 70, WOOD_D)
    c.hline(6, 89, 58, WOOD_D)
    # papeles, timbre y sello
    c.rect(16, 47, 29, 52, PAPER)
    c.hline(17, 27, 48, INK)
    c.hline(17, 25, 50, INK)
    c.rect(18, 46, 31, 46, PAPER_D)
    c.ellipse(72, 49, 4, 2.2, BRASS)
    c.rect(71, 46, 73, 47, BRASS_D)
    c.hline(68, 76, 51, BRASS_D)
    c.rect(62, 47, 65, 51, (60, 40, 30, 255))
    c.rect(61, 51, 66, 52, RED)
    c.outline(OUT)
    return c


def portrait() -> Canvas:
    c = Canvas(64, 64)
    c.rect(0, 0, 63, 63, (18, 18, 28, 255))
    c.ellipse(32, 8, 30, 14, (32, 32, 46, 255))
    # traje
    c.rect(6, 46, 57, 63, SUIT)
    c.rect(6, 46, 12, 63, SUIT_S)
    c.rect(51, 46, 57, 63, SUIT_S)
    c.line(24, 46, 30, 63, SUIT_D)
    c.line(40, 46, 34, 63, SUIT_D)
    c.rect(29, 46, 35, 50, (250, 250, 252, 255))
    c.rect(30, 50, 34, 63, (250, 250, 252, 255))
    c.vline(32, 51, 63, SUIT_S)
    # cuello
    c.rect(25, 38, 39, 47, FACE_S)
    # cabeza lisa
    c.ellipse(32, 24, 15, 18, FACE_S)
    c.ellipse(30, 23, 13.5, 16.5, FACE)
    c.ellipse(25, 16, 3, 4, (246, 244, 242, 255))
    c.ellipse(32, 41, 8, 2, FACE_D)
    # pelo blanco
    c.ellipse(32, 9, 14, 5, HAIR)
    c.hline(19, 45, 11, (210, 210, 220, 255))
    c.outline(OUT)
    return c


def main() -> None:
    frames = [booth(True, 0), booth(False, 1)]
    path = ROOT / "assets" / "sprites" / "props" / "ventanilla.png"
    sheet(frames, 2).save(path)
    p2 = ROOT / "assets" / "sprites" / "portraits" / "funcionario.png"
    portrait().image().save(p2)
    print(path, p2)


if __name__ == "__main__":
    main()
