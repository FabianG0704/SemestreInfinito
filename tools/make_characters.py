"""Fase 8B: protagonista, accesorios, Porti_lla y el lápiz (pixel art original).

Uso (desde la carpeta del proyecto):  python tools/make_characters.py   (necesita Pillow)

Protagonista: hoja de 4×4 fotogramas de 20×30 px.
  filas: 0 abajo, 1 arriba, 2 derecha, 3 izquierda
  columnas: 0 quieta, 1 paso A, 2 paso B, 3 recoger (solo en la fila 0)
Se genera en dos capas: `player_base.png` (todo menos el suéter) y
`player_sweater.png` (el suéter en grises), que el juego tiñe con el color
elegido en PERSONALIZAR.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas, sheet, T  # noqa: E402

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "characters")
W, H = 20, 30

OUT = (34, 22, 30)
SKIN = (247, 215, 186)
SKIN_S = (222, 178, 150)
BLUSH = (240, 162, 160)
HAIR = (104, 58, 44)
HAIR_D = (72, 38, 32)
HAIR_L = (146, 88, 64)
EYE = (44, 26, 32)
SW_L = (255, 255, 255)
SW_M = (212, 212, 212)
SW_D = (166, 166, 166)
COLLAR = (240, 236, 228)
SKIRT = (92, 44, 64)
SKIRT_D = (62, 28, 44)
SOCK = (236, 232, 226)
SHOE = (74, 42, 46)
RIBBON = (196, 52, 64)


def legs(base: Canvas, phase: int, side: bool) -> None:
    """Piernas, calcetines y zapatos. phase: 0 quieta, 1 paso A, -1 paso B."""
    if not side:
        for lx, raised in ((7, phase == 1), (11, phase == -1)):
            bottom = 26 if raised else 27
            base.rect(lx, 23, lx + 1, bottom - 1, SOCK)
            base.hline(lx, lx + 1, 23, SKIN)
            base.hline(lx - (1 if lx == 7 else 0), lx + 1 + (1 if lx == 11 else 0), bottom, SHOE)
        return
    # De lado: una pierna delante y otra detrás.
    front = {0: 10, 1: 12, -1: 9}[phase]
    back = {0: 8, 1: 7, -1: 9}[phase]
    for lx, c_sock in ((back, (214, 210, 204)), (front, SOCK)):
        base.rect(lx, 23, lx + 1, 26, c_sock)
        base.hline(lx, lx + 1, 23, SKIN_S if lx == back else SKIN)
        base.hline(lx, lx + 2, 27, SHOE)


def braid(base: Canvas, x: int, top: int, bottom: int) -> None:
    for y in range(top, bottom + 1):
        base.hline(x, x + 1, y, HAIR if (y - top) % 2 == 0 else HAIR_D)
    base.hline(x, x + 1, bottom - 1, RIBBON)
    base.set(x, bottom + 1, HAIR_D)


def front(phase: int = 0, pickup: bool = False):
    base, sw = Canvas(W, H), Canvas(W, H)
    legs(base, phase, False)
    # Falda con pliegues.
    base.rect(6, 19, 13, 19, SKIRT)
    base.rect(5, 20, 14, 22, SKIRT)
    base.hline(5, 14, 22, SKIRT_D)
    for x in (7, 10, 12):
        base.vline(x, 20, 21, SKIRT_D)
    # Suéter (capa que se tiñe).
    sw.rect(6, 12, 13, 18, SW_L)
    sw.vline(6, 12, 18, SW_M)
    sw.vline(13, 12, 18, SW_M)
    sw.hline(6, 13, 18, SW_D)
    swing = {0: 0, 1: 1, -1: -1}[phase]
    if pickup:
        # Brazos arriba, sosteniendo lo que recoge.
        sw.rect(4, 7, 5, 12, SW_L)
        sw.rect(14, 7, 15, 12, SW_L)
        sw.vline(4, 7, 12, SW_M)
        sw.vline(15, 7, 12, SW_M)
        base.rect(4, 5, 5, 6, SKIN)
        base.rect(14, 5, 15, 6, SKIN)
    else:
        sw.rect(4, 13 + swing, 5, 17 + swing, SW_L)
        sw.rect(14, 13 - swing, 15, 17 - swing, SW_L)
        sw.vline(4, 13 + swing, 17 + swing, SW_M)
        sw.vline(15, 13 - swing, 17 - swing, SW_M)
        base.hline(4, 5, 18 + swing, SKIN)
        base.hline(14, 15, 18 - swing, SKIN)
    # Cuello del suéter.
    base.hline(7, 12, 12, COLLAR)
    base.hline(8, 11, 13, COLLAR)
    base.hline(9, 10, 11, SKIN_S)
    # Cabeza.
    base.hline(6, 13, 1, HAIR)
    base.rect(4, 2, 15, 10, HAIR)
    base.set(4, 2, T)
    base.set(15, 2, T)
    base.hline(6, 9, 2, HAIR_L)
    base.hline(5, 7, 3, HAIR_L)
    base.rect(6, 6, 13, 10, SKIN)
    base.hline(8, 11, 5, SKIN)
    base.hline(7, 12, 10, SKIN)
    base.set(6, 10, HAIR)
    base.set(13, 10, HAIR)
    base.vline(5, 5, 10, HAIR_D)
    base.vline(14, 5, 10, HAIR_D)
    if pickup:
        base.set(7, 8, EYE); base.set(8, 7, EYE); base.set(9, 8, EYE)  # ojos contentos ^ ^
        base.set(10, 8, EYE); base.set(11, 7, EYE); base.set(12, 8, EYE)
        base.hline(9, 10, 10, (190, 90, 90))
    else:
        base.hline(7, 8, 8, EYE)
        base.hline(11, 12, 8, EYE)
        base.hline(9, 10, 10, SKIN_S)
    base.set(7, 9, BLUSH)
    base.set(12, 9, BLUSH)
    braid(base, 2, 8, 16)
    braid(base, 16, 8, 16)
    sw.clear_where(base)
    base.outline(OUT, others=[sw])
    return base, sw


def back(phase: int = 0):
    base, sw = Canvas(W, H), Canvas(W, H)
    legs(base, phase, False)
    base.rect(6, 19, 13, 19, SKIRT)
    base.rect(5, 20, 14, 22, SKIRT)
    base.hline(5, 14, 22, SKIRT_D)
    for x in (8, 11):
        base.vline(x, 20, 21, SKIRT_D)
    sw.rect(6, 11, 13, 18, SW_L)
    sw.vline(6, 11, 18, SW_M)
    sw.vline(13, 11, 18, SW_M)
    sw.hline(6, 13, 18, SW_D)
    swing = {0: 0, 1: -1, -1: 1}[phase]
    sw.rect(4, 13 + swing, 5, 17 + swing, SW_M)
    sw.rect(14, 13 - swing, 15, 17 - swing, SW_M)
    base.hline(4, 5, 18 + swing, SKIN_S)
    base.hline(14, 15, 18 - swing, SKIN_S)
    base.hline(6, 13, 1, HAIR)
    base.rect(4, 2, 15, 10, HAIR)
    base.set(4, 2, T)
    base.set(15, 2, T)
    base.vline(9, 2, 9, HAIR_D)
    base.hline(6, 8, 2, HAIR_L)
    base.hline(11, 13, 3, HAIR_L)
    base.hline(5, 14, 10, HAIR_D)
    braid(base, 2, 8, 16)
    braid(base, 16, 8, 16)
    sw.clear_where(base)
    base.outline(OUT, others=[sw])
    return base, sw


def side(phase: int = 0):
    """Mirando a la derecha."""
    base, sw = Canvas(W, H), Canvas(W, H)
    legs(base, phase, True)
    base.rect(7, 19, 12, 19, SKIRT)
    base.rect(6, 20, 13, 22, SKIRT)
    base.hline(6, 13, 22, SKIRT_D)
    base.vline(9, 20, 21, SKIRT_D)
    sw.rect(7, 12, 12, 18, SW_L)
    sw.vline(7, 12, 18, SW_M)
    sw.hline(7, 12, 18, SW_D)
    swing = {0: 0, 1: 1, -1: -1}[phase]
    # Brazo (más oscuro para que se distinga del cuerpo).
    sw.rect(9 + swing, 13, 10 + swing, 17, SW_D)
    base.hline(9 + swing, 10 + swing, 18, SKIN)
    # Cabeza.
    base.hline(7, 12, 1, HAIR)
    base.rect(5, 2, 14, 10, HAIR)
    base.set(5, 2, T)
    base.set(14, 2, T)
    base.rect(10, 5, 14, 10, SKIN)
    base.hline(10, 11, 5, HAIR)
    base.set(14, 5, HAIR)
    base.hline(7, 10, 2, HAIR_L)
    base.hline(12, 13, 8, EYE)
    base.set(13, 9, BLUSH)
    base.set(14, 10, SKIN_S)
    base.hline(10, 11, 11, SKIN_S)
    braid(base, 5, 9, 16)
    sw.clear_where(base)
    base.outline(OUT, others=[sw])
    return base, sw


# --- Accesorios (capa encima, mismo orden de fotogramas) -----------------------

CAP = (204, 46, 58)
CAP_D = (150, 28, 42)
GLASS = (58, 50, 74)
LENS = (190, 226, 250)
PHONE = (52, 52, 64)
PHONE_L = (96, 96, 112)


def accessory(kind: str, view: str, phase: int, pickup: bool = False) -> Canvas:
    c = Canvas(W, H)
    if kind == "gorra":
        if view == "front":
            c.rect(5, 0, 14, 3, CAP)
            c.hline(6, 13, 0, CAP_D)
            c.hline(4, 15, 4, CAP_D)
            c.set(9, 1, (240, 240, 240))
        elif view == "back":
            c.rect(5, 0, 14, 4, CAP)
            c.hline(8, 11, 4, CAP_D)
        else:
            c.rect(6, 0, 13, 3, CAP)
            c.hline(7, 12, 0, CAP_D)
            c.hline(11, 17, 4, CAP_D)
        c.outline(OUT)
    elif kind == "lentes":
        # Montura fina y cristal con brillo; los ojos se ven a través.
        if view == "front":
            for x0 in (6, 10):
                c.hline(x0, x0 + 3, 7, GLASS)
                c.vline(x0, 7, 9, GLASS)
                c.vline(x0 + 3, 7, 9, GLASS)
                c.hline(x0 + 1, x0 + 2, 9, (*LENS, 150))
            c.hline(9, 10, 7, GLASS)
        elif view == "side":
            c.hline(11, 14, 7, GLASS)
            c.vline(11, 7, 9, GLASS)
            c.vline(14, 7, 9, GLASS)
            c.hline(12, 13, 9, (*LENS, 150))
            c.hline(8, 10, 7, GLASS)
    elif kind == "audifonos":
        if view in ("front", "back"):
            c.hline(5, 14, 0, PHONE)
            c.set(4, 1, PHONE)
            c.set(15, 1, PHONE)
            c.rect(2, 5, 4, 9, PHONE)
            c.rect(15, 5, 17, 9, PHONE)
            c.vline(3, 6, 8, PHONE_L)
            c.vline(16, 6, 8, PHONE_L)
        else:
            c.hline(7, 12, 0, PHONE)
            c.rect(7, 5, 9, 9, PHONE)
            c.vline(8, 6, 8, PHONE_L)
        c.outline(OUT)
    return c


# --- Porti_lla (El de Rojo) ------------------------------------------------------

def portilla(frame: int) -> Canvas:
    c = Canvas(W, H)
    skin, skin_s = (214, 166, 128), (184, 136, 104)
    red, red_d = (214, 40, 46), (150, 22, 32)
    jean, jean_d = (64, 86, 140), (44, 60, 104)
    hair = (30, 24, 26)
    bob = 1 if frame == 1 else 0
    # Piernas (jean) y tenis.
    c.rect(7, 22, 8, 26, jean)
    c.rect(11, 22, 12, 26, jean)
    c.vline(8, 22, 26, jean_d)
    c.vline(12, 22, 26, jean_d)
    c.hline(6, 8, 27, (240, 240, 240))
    c.hline(11, 13, 27, (240, 240, 240))
    body = Canvas(W, H)
    # Camiseta roja con una P.
    body.rect(6, 12, 13, 21, red)
    body.hline(6, 13, 21, red_d)
    body.rect(4, 12, 5, 15, red)
    body.rect(14, 12, 15, 15, red)
    body.rect(4, 16, 5, 18, skin)
    body.rect(14, 16, 15, 18, skin)
    body.pattern(["111", "1.1", "111", "1..", "1.."], {"1": (250, 236, 220)}, 9, 14)
    # Cabeza: pelo corto, cara y gorra roja.
    body.rect(6, 4, 13, 10, skin)
    body.rect(5, 3, 14, 5, hair)
    body.set(5, 6, hair)
    body.set(14, 6, hair)
    body.set(5, 7, hair)
    body.set(14, 7, hair)
    body.hline(9, 10, 11, skin_s)
    body.set(7, 7, (30, 20, 24))
    body.set(12, 7, (30, 20, 24))
    body.hline(8, 11, 9, (150, 70, 60))  # sonrisa
    body.set(8, 8, skin_s)
    body.set(11, 8, skin_s)
    body.rect(5, 0, 14, 2, red)
    body.hline(6, 13, 0, red_d)
    body.hline(4, 16, 3, red_d)
    body.set(9, 1, (250, 236, 220))
    if frame == 2:  # saluda
        body.rect(14, 12, 15, 15, T)
        body.rect(14, 16, 15, 18, T)
        body.rect(15, 8, 16, 12, red)
        body.rect(15, 5, 16, 7, skin)
    c.paste(body.shifted(0, bob))
    c.outline(OUT)
    return c


# --- Lápiz (proyectil) -------------------------------------------------------------

def pencil(crit: bool = False) -> Canvas:
    c = Canvas(14, 5)
    body, body_d = ((214, 48, 56), (160, 28, 40)) if crit else ((246, 198, 62), (206, 150, 40))
    c.rect(0, 1, 1, 3, (240, 140, 156))   # borrador
    c.rect(2, 1, 3, 3, (188, 190, 200))   # virola
    c.vline(3, 1, 3, (140, 142, 152))
    c.rect(4, 1, 10, 3, body)
    c.hline(4, 10, 3, body_d)
    c.rect(11, 1, 12, 3, (234, 204, 156))  # madera
    c.set(12, 1, T)
    c.set(12, 3, T)
    c.set(13, 2, (60, 60, 72))  # punta de grafito
    c.set(12, 2, (90, 90, 100))
    c.outline(OUT)
    return c


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    bases, sweaters = [], []
    for row in range(4):
        for col in range(4):
            phase = {0: 0, 1: 1, 2: -1}.get(col, 0)
            if row == 0:
                b, s = front(phase, pickup=(col == 3))
            elif row == 1:
                b, s = back(phase) if col < 3 else (None, None)
            else:
                b, s = side(phase) if col < 3 else (None, None)
                if row == 3 and b is not None:
                    b, s = b.mirrored(), s.mirrored()
            bases.append(b)
            sweaters.append(s)
    sheet(bases, 4).save(os.path.join(OUT_DIR, "player_base.png"))
    sheet(sweaters, 4).save(os.path.join(OUT_DIR, "player_sweater.png"))
    for kind in ("gorra", "lentes", "audifonos"):
        frames = []
        for row in range(4):
            for col in range(4):
                phase = {0: 0, 1: 1, 2: -1}.get(col, 0)
                view = {0: "front", 1: "back", 2: "side", 3: "side"}[row]
                if row > 0 and col == 3:
                    frames.append(None)
                    continue
                a = accessory(kind, view, phase, pickup=(col == 3))
                frames.append(a.mirrored() if row == 3 else a)
        sheet([f if f is not None else Canvas(W, H) for f in frames], 4).save(os.path.join(OUT_DIR, "acc_%s.png" % kind))
    sheet([portilla(i) for i in range(3)], 3).save(os.path.join(OUT_DIR, "portilla.png"))
    proj = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "projectiles")
    os.makedirs(proj, exist_ok=True)
    pencil().image().save(os.path.join(proj, "lapiz.png"))
    pencil(True).image().save(os.path.join(proj, "lapiz_critico.png"))
    print("Personajes generados en", os.path.normpath(OUT_DIR))


if __name__ == "__main__":
    main()
