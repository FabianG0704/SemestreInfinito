"""Fase 8B: un ícono de 16×16 para cada objeto (pixel art original).

Uso (desde la carpeta del proyecto):  python tools/make_items.py   (necesita Pillow)
Cada ícono se guarda como assets/sprites/items/<id>.png (el id del .tres).
"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas, T  # noqa: E402

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "items")
OUT = (30, 22, 30)
WHITE = (246, 244, 236)
PAPER = (240, 234, 214)
PAPER_D = (204, 196, 176)
INK = (60, 64, 92)
RED = (214, 50, 58)
RED_D = (150, 30, 40)
GOLD = (240, 196, 70)
GOLD_D = (190, 136, 40)
GRAY = (150, 152, 166)
GRAY_D = (96, 98, 114)
GREEN = (80, 196, 110)
GREEN_D = (40, 130, 70)
BLUE = (80, 140, 230)
BLUE_D = (44, 88, 170)
PURPLE = (170, 100, 230)
PURPLE_D = (110, 56, 170)
ORANGE = (240, 140, 50)
ORANGE_D = (180, 90, 30)
BROWN = (130, 82, 50)
BROWN_D = (90, 54, 34)


def icon(fn):
    c = Canvas(16, 16)
    fn(c)
    c.outline(OUT)
    return c


def almuerzo(c):  # coca de almuerzo con arroz, huevo y tapa
    c.rect(2, 7, 13, 13, (90, 170, 220))
    c.hline(2, 13, 13, (60, 120, 170))
    c.rect(3, 6, 12, 8, WHITE)
    c.rect(4, 5, 7, 7, WHITE)
    c.rect(8, 5, 10, 7, (250, 210, 80))
    c.set(9, 6, (240, 160, 40))
    c.rect(11, 6, 12, 7, (100, 180, 80))
    c.rect(1, 3, 14, 4, (230, 90, 110))  # tapa abierta detrás
    c.hline(2, 13, 2, (200, 60, 90))


def ancho_de_banda(c):  # señal wifi
    for r, col in ((6.5, BLUE), (4.5, GREEN), (2.5, GREEN_D)):
        for x in range(16):
            for y in range(16):
                d = ((x + 0.5 - 8) ** 2 + (y + 0.5 - 13) ** 2) ** 0.5
                if r - 1.0 <= d <= r and y < 12:
                    c.set(x, y, col)
    c.rect(7, 12, 8, 13, BLUE_D)


def apuntes(c):  # cuaderno de espiral con renglones
    c.rect(3, 1, 13, 14, PAPER)
    c.vline(13, 1, 14, PAPER_D)
    for y in (4, 7, 10):
        c.hline(5, 11, y, BLUE)
    c.hline(5, 9, 12, BLUE)
    for y in range(2, 14, 2):
        c.set(2, y, GRAY_D)
    c.vline(4, 2, 13, (230, 130, 130))


def beca(c):  # certificado enrollado con cinta
    c.rect(1, 5, 14, 10, PAPER)
    c.rect(1, 5, 2, 10, PAPER_D)
    c.rect(13, 5, 14, 10, PAPER_D)
    c.hline(4, 11, 7, INK)
    c.hline(4, 9, 9, INK)
    c.rect(9, 9, 11, 11, RED)
    c.set(9, 12, RED_D)
    c.set(11, 12, RED_D)
    c.set(10, 10, GOLD)


def cafe(c):  # taza con vapor
    c.rect(3, 7, 10, 13, WHITE)
    c.hline(3, 10, 13, PAPER_D)
    c.rect(4, 7, 9, 8, BROWN)
    c.rect(11, 8, 12, 11, WHITE)
    c.set(11, 9, T)
    c.set(11, 10, T)
    for x, y in ((5, 5), (5, 3), (6, 4), (8, 5), (8, 3), (9, 4)):
        c.set(x, y, (200, 200, 210))


def calculadora(c):
    c.rect(3, 1, 12, 14, (70, 76, 96))
    c.rect(4, 2, 11, 5, (170, 210, 170))
    c.pattern(["1.1", "..."], {"1": (60, 90, 60)}, 8, 3)
    for y in (7, 9, 11, 13):
        for x in (4, 6, 8, 10):
            c.set(x, y, (210, 212, 224) if (x, y) != (10, 13) else ORANGE)


def clave(c):  # llave dorada
    c.ring(5, 6, 3.6, 3.6, GOLD)
    c.set(5, 6, GOLD_D)
    c.line(7, 8, 13, 14, GOLD)
    c.line(8, 8, 14, 14, GOLD_D)
    c.rect(11, 12, 12, 13, GOLD)
    c.set(13, 11, GOLD)


def stack(c):  # hoja de código con llaves naranjas
    c.rect(2, 1, 13, 14, (40, 44, 56))
    c.pattern(["11..", "1...", "11..", "1...", "11.."], {"1": ORANGE}, 3, 4)
    c.pattern(["..11", "...1", "..11", "...1", "..11"], {"1": ORANGE}, 9, 4)
    c.hline(6, 9, 6, GREEN)
    c.hline(6, 8, 8, (200, 200, 210))
    c.hline(4, 11, 12, GRAY)


def curva(c):  # papel cuadriculado con curva de campana roja
    c.rect(1, 2, 14, 13, WHITE)
    for x in range(2, 14, 3):
        c.vline(x, 3, 12, (200, 220, 236))
    for y in range(4, 13, 3):
        c.hline(2, 13, y, (200, 220, 236))
    pts = [(2, 12), (4, 11), (5, 9), (6, 6), (7, 4), (8, 4), (9, 6), (10, 9), (11, 11), (13, 12)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        c.line(x0, y0, x1, y1, RED)


def excusa(c):  # nota médica con cruz roja
    c.rect(3, 1, 12, 14, WHITE)
    c.rect(7, 3, 8, 8, RED)
    c.rect(5, 5, 10, 6, RED)
    c.hline(4, 11, 10, GRAY)
    c.hline(4, 9, 12, GRAY)


def fotocopia(c):  # dos hojas (copia) con un 5.0
    c.rect(5, 1, 14, 12, PAPER_D)
    c.rect(1, 3, 10, 14, PAPER)
    c.pattern([".1...", "1.1.1", "111111", "1.1.1", "1.1.."], {"1": RED}, 3, 5)  # «A+»
    c.hline(3, 8, 12, GRAY)


def lapicero(c):  # bolígrafo azul en diagonal
    c.line(3, 13, 12, 4, BLUE)
    c.line(4, 13, 13, 4, BLUE_D)
    c.line(2, 12, 11, 3, BLUE)
    c.rect(11, 2, 13, 3, WHITE)
    c.set(13, 2, GRAY)
    c.set(2, 14, INK)
    c.set(1, 15, OUT)


def usb(c):  # memoria USB con manchas de virus
    c.rect(5, 1, 10, 4, GRAY)
    c.rect(6, 2, 6, 2, OUT)
    c.rect(9, 2, 9, 2, OUT)
    c.rect(4, 5, 11, 14, (60, 60, 70))
    for x, y in ((6, 7), (9, 9), (7, 11), (10, 12)):
        c.set(x, y, (120, 230, 80))
    c.set(5, 12, (120, 230, 80))


def nucleo(c):  # chip con cerebro morado
    c.rect(3, 3, 12, 12, (50, 46, 70))
    for i in range(4, 12, 2):
        for x, y in ((i, 1), (i, 2), (i, 13), (i, 14), (1, i), (2, i), (13, i), (14, i)):
            c.set(x, y, GRAY)
    c.ellipse(8, 8, 3.6, 3.2, PURPLE)
    c.vline(7, 5, 10, PURPLE_D)
    c.set(6, 7, PURPLE_D)
    c.set(9, 8, PURPLE_D)


def particula(c):  # átomo naranja con chispas
    c.ring(8, 8, 6.5, 3.0, ORANGE)
    c.ring(8, 8, 3.0, 6.5, ORANGE_D)
    c.ellipse(8, 8, 2.0, 2.0, (255, 230, 120))
    c.set(1, 2, GOLD)
    c.set(14, 13, GOLD)
    c.set(13, 1, GOLD)


def plazo(c):  # reloj de arena
    c.hline(3, 12, 1, BROWN)
    c.hline(3, 12, 14, BROWN)
    for y in range(2, 14):
        half = abs(y - 7.5)
        w = int(half * 0.8) + 1
        c.hline(8 - w, 7 + w, y, (210, 230, 240))
    c.rect(6, 10, 9, 13, GOLD)
    c.rect(5, 12, 10, 13, GOLD)
    c.vline(7, 7, 9, GOLD)
    c.rect(6, 3, 9, 4, GOLD)


def portatil(c):
    c.rect(2, 2, 13, 10, (60, 64, 80))
    c.rect(3, 3, 12, 9, (90, 170, 240))
    c.hline(4, 8, 4, WHITE)
    c.hline(4, 10, 6, (200, 230, 255))
    c.rect(0, 11, 15, 13, GRAY)
    c.hline(6, 9, 12, GRAY_D)


def raiz(c):  # símbolo de raíz cuadrada dorado
    c.line(1, 9, 3, 8, GOLD)
    c.line(3, 8, 5, 13, GOLD)
    c.line(5, 13, 9, 2, GOLD)
    c.line(6, 13, 10, 2, GOLD_D)
    c.hline(9, 14, 2, GOLD)
    c.pattern(["1.1", ".1.", "1.1"], {"1": GREEN}, 11, 6)


def seguro(c):  # escudo con cruz
    c.rect(3, 2, 12, 8, BLUE)
    for y in range(9, 14):
        w = 13 - y
        c.hline(8 - w // 1 - 0, 7 + w, y, BLUE)
    c.rect(7, 4, 8, 10, WHITE)
    c.rect(5, 6, 10, 7, WHITE)
    c.vline(12, 2, 8, BLUE_D)


def grupo(c):  # dos compañeros
    for cx, col in ((5, (230, 120, 120)), (11, (110, 170, 230))):
        c.ellipse(cx, 5, 2.6, 2.6, (246, 214, 186))
        c.rect(cx - 3, 9, cx + 2, 14, col)
        c.hline(cx - 2, cx + 1, 2, BROWN_D)
        c.set(cx - 2, 3, BROWN_D)


def trasnocho(c):  # luna y estrellas, "Zz"
    c.ellipse(7, 8, 6, 6, (250, 230, 140))
    c.ellipse(10, 6, 5, 5, T)
    c.pattern(["111", "..1", ".1.", "1..", "111"], {"1": WHITE}, 11, 8)
    c.set(13, 2, WHITE)
    c.set(2, 14, WHITE)


ICONS = {
    "almuerzo_casero": almuerzo,
    "ancho_de_banda": ancho_de_banda,
    "apuntes_del_companero": apuntes,
    "beca_universitaria": beca,
    "cafe_recalentado": cafe,
    "calculadora_cientifica": calculadora,
    "clave_primaria": clave,
    "codigo_stack_overflow": stack,
    "curva_de_notas": curva,
    "excusa_medica": excusa,
    "fotocopia_del_parcial": fotocopia,
    "lapicero_prestado": lapicero,
    "memoria_usb_infectada": usb,
    "nucleo_neuronal": nucleo,
    "particula_inestable": particula,
    "plazo_extendido": plazo,
    "portatil_alto_rendimiento": portatil,
    "raiz_del_conocimiento": raiz,
    "seguro_estudiantil": seguro,
    "trabajo_en_grupo": grupo,
    "trasnocho": trasnocho,
}


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, fn in ICONS.items():
        icon(fn).image().save(os.path.join(OUT_DIR, name + ".png"))
    print("%d íconos generados en %s" % (len(ICONS), os.path.normpath(OUT_DIR)))


if __name__ == "__main__":
    main()
