"""La estudiante original, redibujada con el estilo de los 8 estudiantes del equipo.

Uso (desde la carpeta del proyecto):  python tools/make_estudiante.py   (necesita Pillow)

Misma forma que las hojas del equipo ya ajustadas (tools/normalize_students.py):
  cuadros de 40×48, 4 columnas × 8 filas, pies en la fila 44, unos 40 px de alto.
  filas: 0 abajo, 1 abajo-izq, 2 izq, 3 arriba-izq, 4 arriba, 5 arriba-der, 6 der, 7 abajo-der
  hojas: idle.png (respira), walk.png (pasos), attack.png (gesto de lanzar)
Accesorios (se dibujan encima, sin cambiar de color), uno por hoja:
  acc_<gorra|lentes|audifonos>_<idle|walk|attack>.png, con los mismos cuadros.

El suéter es azul de verdad (no gris): el shader de color de ropa lo cambia al
color elegido en PERSONALIZAR; con «Original» queda azul.
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas, sheet, T  # noqa: E402

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "students", "estudiante")
W, H = 40, 48
CX = 20

OUT = (30, 20, 30)
SKIN = (247, 215, 186)
SKIN_S = (222, 176, 148)
BLUSH = (238, 150, 150)
HAIR = (110, 60, 44)
HAIR_D = (76, 40, 32)
HAIR_L = (150, 90, 64)
EYE = (42, 24, 30)
EYE_L = (255, 255, 255)
SW_L = (124, 172, 236)
SW_M = (82, 132, 212)
SW_D = (56, 96, 172)
COLLAR = (244, 240, 232)
SKIRT = (110, 48, 70)
SKIRT_D = (74, 30, 48)
SOCK = (238, 234, 228)
SOCK_S = (206, 200, 196)
SHOE = (70, 40, 44)
RIBBON = (204, 52, 64)

CAP = (214, 64, 72)
CAP_D = (160, 40, 52)
CAP_L = (240, 120, 120)
GLASS = (40, 34, 52)
LENS = (190, 226, 246)
PHONE = (60, 62, 80)
PHONE_L = (120, 124, 150)

# Vistas mirando a la derecha (las de la izquierda se sacan en espejo).
FRONT, FRONT34, SIDE, BACK34, BACK = range(5)
ROW_VIEWS = [(FRONT, False), (FRONT34, True), (SIDE, True), (BACK34, True),
             (BACK, False), (BACK34, False), (SIDE, False), (FRONT34, False)]
FACE_SHIFT = {FRONT: 0, FRONT34: 2, SIDE: 3, BACK34: 0, BACK: 0}


def legs(c: Canvas, view: int, step: int) -> None:
    """Piernas con calcetines y zapatos. step: 0 quieta, 1 o -1 un pie levantado."""
    if view in (FRONT, BACK, FRONT34, BACK34):
        spots = [(CX - 4, step == 1), (CX + 1, step == -1)]
        if view in (FRONT34, BACK34):
            spots = [(CX - 3, step == 1), (CX + 1, step == -1)]
        for i, (lx, raised) in enumerate(spots):
            lift = 1 if raised else 0
            c.rect(lx, 36, lx + 2, 37, SKIN if i else SKIN_S)
            c.rect(lx, 38, lx + 2, 41 - lift, SOCK if i else SOCK_S)
            shoe_x = lx - 1 if i == 0 else lx
            c.rect(shoe_x, 42 - lift, shoe_x + 3, 43 - lift, SHOE)
            if view in (FRONT, FRONT34):
                c.hline(shoe_x + 1, shoe_x + 2, 42 - lift, (110, 66, 70))
        return
    # De lado: una pierna delante y otra detrás.
    front = {0: CX + 1, 1: CX + 3, -1: CX - 1}[step]
    back = {0: CX - 2, 1: CX - 4, -1: CX}[step]
    for lx, sock, skin in ((back, SOCK_S, SKIN_S), (front, SOCK, SKIN)):
        c.rect(lx, 36, lx + 2, 37, skin)
        c.rect(lx, 38, lx + 2, 41, sock)
        c.rect(lx, 42, lx + 3, 43, SHOE)


def skirt(c: Canvas, view: int, dy: int) -> None:
    y0, y1 = 32 + dy, 35 + dy
    if view == SIDE:
        for y in range(y0, y1 + 1):
            grow = (y - y0 + 1) // 2
            c.hline(CX - 5 - grow, CX + 4 + grow, y, SKIRT)
        c.vline(CX - 2, y0 + 1, y1, SKIRT_D)
        c.vline(CX + 2, y0 + 1, y1, SKIRT_D)
        return
    for y in range(y0, y1 + 1):
        grow = (y - y0 + 1) // 2
        c.hline(CX - 7 - grow, CX + 6 + grow, y, SKIRT)
    for x in range(CX - 6, CX + 7, 3):
        c.vline(x, y0 + 1, y1, SKIRT_D)
    c.hline(CX - 7, CX + 6, y0, SKIRT_D)


def torso(c: Canvas, view: int, dy: int) -> None:
    y0, y1 = 21 + dy, 31 + dy
    if view == SIDE:
        c.rect(CX - 5, y0 + 1, CX + 4, y1, SW_M)
        c.hline(CX - 4, CX + 3, y0, SW_M)
        c.vline(CX - 5, y0 + 1, y1, SW_D)
        c.vline(CX + 4, y0 + 2, y1, SW_L)
        c.hline(CX - 5, CX + 4, y1, SW_D)
        c.hline(CX + 1, CX + 3, y0, COLLAR)
        return
    c.rect(CX - 5, y0 + 1, CX + 4, y1, SW_M)
    c.hline(CX - 4, CX + 3, y0, SW_M)
    c.vline(CX + 3, y0 + 1, y1, SW_D)
    c.vline(CX + 4, y0 + 2, y1, SW_D)
    c.vline(CX - 5, y0 + 2, y1 - 1, SW_L)
    c.vline(CX - 4, y0 + 3, y1 - 3, SW_L)
    c.hline(CX - 5, CX + 4, y1, SW_D)  # elástico del suéter
    c.hline(CX - 5, CX + 4, y1 - 1, SW_D) if view in (BACK, BACK34) else None
    if view in (FRONT, FRONT34):
        sh = 1 if view == FRONT34 else 0
        c.pattern(["W..W", "WWWW", ".RR."], {"W": COLLAR, "R": RIBBON}, CX - 2 + sh, y0)
        c.vline(CX - 3 + sh, y0 + 4, y0 + 8, SW_D)  # pliegue


def arm(c: Canvas, view: int, dy: int, pose: int, near: bool) -> None:
    """Brazo. pose: 0 reposo, 1 preparar el lanzamiento, 2 lanzar."""
    y0 = 22 + dy
    if view == SIDE:
        ax = CX - 1
        if not near:
            return
        if pose == 0:
            c.rect(ax, y0, ax + 2, y0 + 8, SW_L)
            c.vline(ax, y0 + 1, y0 + 8, SW_D)
            c.rect(ax, y0 + 9, ax + 2, y0 + 10, SKIN)
        elif pose == 1:
            c.line(ax, y0, ax - 5, y0 - 3, SW_L)
            c.line(ax + 1, y0, ax - 4, y0 - 3, SW_L)
            c.line(ax + 1, y0 + 1, ax - 4, y0 - 2, SW_D)
            c.rect(ax - 7, y0 - 5, ax - 5, y0 - 3, SKIN)
        else:
            c.rect(ax, y0 + 1, ax + 9, y0 + 3, SW_L)
            c.hline(ax, ax + 9, y0 + 3, SW_D)
            c.rect(ax + 10, y0 + 1, ax + 12, y0 + 3, SKIN)
        return
    side = 1 if near else -1
    ax = CX + 5 if near else CX - 7
    if view in (FRONT34, BACK34) and not near:
        ax = CX - 6
    if pose == 0 or not near:
        c.rect(ax, y0, ax + 1, y0 + 8, SW_M if side > 0 else SW_L)
        c.vline(ax + (1 if side > 0 else 0), y0 + 1, y0 + 8, SW_D if side > 0 else SW_M)
        c.hline(ax, ax + 1, y0 + 8, SW_D)  # puño
        c.rect(ax, y0 + 9, ax + 1, y0 + 10, SKIN)
        return
    if pose == 1:  # mano arriba, junto a la cabeza
        c.rect(ax, y0 - 6, ax + 1, y0 + 1, SW_M)
        c.vline(ax + 1, y0 - 6, y0 + 1, SW_D)
        c.rect(ax, y0 - 9, ax + 2, y0 - 7, SKIN)
        return
    if view in (BACK, BACK34):  # lanzar hacia arriba
        c.rect(ax + 1, y0 - 8, ax + 2, y0 + 1, SW_M)
        c.vline(ax + 2, y0 - 8, y0 + 1, SW_D)
        c.rect(ax + 1, y0 - 11, ax + 3, y0 - 9, SKIN)
        return
    if view == FRONT34:  # lanzar en diagonal, hacia abajo a la derecha
        c.line(ax, y0, ax + 5, y0 + 5, SW_M)
        c.line(ax + 1, y0, ax + 6, y0 + 5, SW_M)
        c.line(ax, y0 + 1, ax + 5, y0 + 6, SW_D)
        c.rect(ax + 6, y0 + 6, ax + 8, y0 + 8, SKIN)
        return
    # De frente: el brazo baja hacia delante (hacia quien mira)
    c.rect(ax - 1, y0, ax + 1, y0 + 5, SW_M)
    c.vline(ax + 1, y0, y0 + 5, SW_D)
    c.rect(ax - 4, y0 + 5, ax, y0 + 7, SW_L)
    c.rect(ax - 6, y0 + 4, ax - 4, y0 + 7, SKIN)


def head(c: Canvas, view: int, dy: int) -> None:
    hy = 12.5 + dy
    fs = FACE_SHIFT[view]
    # Peinado (lo de detrás de la cabeza)
    def braid(x: int, top: int, bottom: int) -> None:
        for y in range(top, bottom + 1):
            c.hline(x, x + 1, y, HAIR if (y - top) % 2 == 0 else HAIR_D)
        c.hline(x, x + 1, bottom - 1, RIBBON)

    def curl(x: float, y: float) -> None:
        c.ellipse(x, y, 2.6, 2.6, HAIR)
        c.set(int(x) - 1, int(y) - 1, HAIR_L)
        c.set(int(x) + 1, int(y) + 1, HAIR_D)

    if HAIR_STYLE == "trenzas":
        if view == FRONT:
            braid(CX - 10, 15 + dy, 27 + dy)
            braid(CX + 8, 15 + dy, 27 + dy)
        elif view == FRONT34:
            braid(CX - 9, 15 + dy, 27 + dy)
        elif view == SIDE:
            braid(CX - 8, 15 + dy, 27 + dy)
        elif view == BACK34:
            braid(CX - 5, 16 + dy, 28 + dy)
            braid(CX + 4, 16 + dy, 27 + dy)
        else:
            braid(CX - 6, 16 + dy, 28 + dy)
            braid(CX + 4, 16 + dy, 28 + dy)
    elif HAIR_STYLE == "rizado":
        # Melena de rizos: corona de rizos alrededor y rizos hasta los hombros.
        for k in range(14):
            a = math.pi * (0.95 + k / 13.0 * 1.1)
            curl(CX + 0.5 + math.cos(a) * 9.8, hy + math.sin(a) * 8.6)
        sides = {FRONT: (-10, 10), FRONT34: (-9, 9), SIDE: (-8,), BACK34: (-9, 9), BACK: (-9, 9)}[view]
        for sx in sides:
            for y in (hy + 2, hy + 6, hy + 10, hy + 13):
                curl(CX + 0.5 + sx * (1.0 if y < hy + 8 else 0.85), y)
        if view in (BACK, BACK34):
            for x in range(-6, 8, 4):
                curl(CX + 0.5 + x, hy + 11)
    elif HAIR_STYLE == "corto":
        if view in (FRONT, FRONT34, BACK, BACK34):
            c.rect(CX - 9, int(hy), CX - 7, int(hy) + 6, HAIR_D)
            c.rect(CX + 8, int(hy), CX + 10, int(hy) + 6, HAIR_D)
        else:
            c.rect(CX - 8, int(hy), CX - 4, int(hy) + 6, HAIR_D)
    elif HAIR_STYLE == "coleta":
        tail = {FRONT: CX + 9, FRONT34: CX - 9, SIDE: CX - 10, BACK34: CX + 1, BACK: CX - 1}[view]
        for y in range(int(hy) - 2, int(hy) + 15):
            w = 2 if y < hy + 11 else 1
            c.hline(tail - w // 2, tail + w, y, HAIR if (y % 3) else HAIR_D)
        c.rect(tail - 1, int(hy) - 3, tail + 2, int(hy) - 2, RIBBON)
    # Pelo
    c.ellipse(CX + 0.5, hy, 9.6 if HAIR_STYLE == "rizado" else 9.2, 8.2, HAIR)
    c.ellipse(CX + 2.5, hy + 1.5, 6.5, 6.5, HAIR_D) if view in (BACK, BACK34) else None
    for x0, y0 in ((CX - 5, -4), (CX - 1, -6), (CX + 3, -5)):  # brillos del pelo
        c.line(x0, int(hy) + y0, x0 + 1, int(hy) + y0 - 2, HAIR_L)
    c.line(CX - 7, int(hy) - 2, CX - 7, int(hy) + 4, HAIR_D)
    c.line(CX + 8, int(hy) - 2, CX + 8, int(hy) + 4, HAIR_D)
    if view in (BACK, BACK34):
        for x in range(CX - 5, CX + 6, 3):
            c.vline(x, int(hy) + 1, int(hy) + 6, HAIR_D)
        if view == BACK34:  # se asoma la mejilla
            c.rect(CX + 8, int(hy) + 2, CX + 9, int(hy) + 5, SKIN_S)
        return
    # Cara
    fx = CX + 0.5 + fs
    rx = {FRONT: 6.6, FRONT34: 6.0, SIDE: 5.0}[view]
    c.ellipse(fx, hy + 2.6, rx, 5.6, SKIN)
    c.ellipse(fx + rx - 1.5, hy + 3.5, 1.4, 3.0, SKIN_S)
    # Flequillo
    top = int(hy) - 1
    for x in range(int(fx - rx), int(fx + rx) + 1):
        c.vline(x, top, top + (2 if (x + fs) % 3 else 3), HAIR)
    if view == SIDE:
        c.rect(CX - 7, top, CX + 1, top + 9, HAIR)  # pelo detrás de la oreja
        c.rect(CX - 7, top + 9, CX - 4, top + 10, HAIR_D)
        c.rect(CX + 1, top + 4, CX + 2, top + 6, SKIN_S)  # oreja
    ey = int(hy) + 2
    if view == FRONT:
        eyes = [CX - 4, CX + 3]
    elif view == FRONT34:
        eyes = [CX - 1, CX + 5]
    else:
        eyes = [CX + 5]
    for ex in eyes:
        c.rect(ex, ey - 1, ex + 1, ey + 2, EYE)
        c.set(ex, ey, EYE_L)
        c.set(ex + 1, ey + 2, (96, 58, 52))
    if view != SIDE:
        c.set(eyes[0] - 1, ey + 3, BLUSH)
        c.set(eyes[-1] + 2, ey + 3, BLUSH)
        c.set(CX + 1 + fs // 2 * 1 if view == FRONT34 else CX, ey + 4, (170, 84, 84))
    else:
        c.set(CX + 7, ey + 3, BLUSH)
        c.set(CX + 7, ey + 4, (170, 84, 84))


def accessory(kind: str, view: int, dy: int) -> Canvas:
    a = Canvas(W, H)
    hy = int(12.5 + dy)
    fs = FACE_SHIFT[view]
    if kind == "gorra":
        a.ellipse(CX + 0.5, hy - 5, 9.0, 4.6, CAP)
        a.ellipse(CX - 2.0, hy - 7, 3.0, 1.4, CAP_L)
        a.hline(CX - 8, CX + 9, hy - 3, CAP_D)
        if view == FRONT:
            a.rect(CX - 7, hy - 2, CX + 8, hy - 2, CAP_D)
            a.set(CX, hy - 8, (250, 250, 250))
        elif view == FRONT34:
            a.rect(CX - 2, hy - 2, CX + 12, hy - 2, CAP_D)
        elif view == SIDE:
            a.rect(CX + 4, hy - 3, CX + 14, hy - 2, CAP_D)
        else:
            a.rect(CX - 2, hy - 3, CX + 3, hy - 3, (230, 220, 210))  # ajuste trasero
    elif kind == "lentes":
        if view in (BACK, BACK34):
            if view == BACK34:
                a.hline(CX + 6, CX + 9, hy + 2, GLASS)
            return a
        ey = hy + 1
        if view == FRONT:
            lenses = [CX - 5, CX + 2]
        elif view == FRONT34:
            lenses = [CX - 2, CX + 4]
        else:
            lenses = [CX + 4]
        for lx in lenses:
            a.rect(lx, ey, lx + 3, ey + 3, GLASS)
            a.rect(lx + 1, ey + 1, lx + 2, ey + 2, LENS)
        if len(lenses) == 2:
            a.hline(lenses[0] + 4, lenses[1] - 1, ey + 1, GLASS)
        else:
            a.hline(CX + 1, CX + 3, ey + 1, GLASS)
        return a  # sin contorno extra: los lentes ya son oscuros
    elif kind == "audifonos":
        # Correcciones 8D: la diadema sigue la forma de la cabeza y llega
        # hasta los auriculares (antes flotaba separada de ellos).
        if view == SIDE:
            for y in range(hy - 9, hy + 2):
                t = (y - (hy - 9)) / 11.0
                x = int(round(CX - 1 + 2 * t * t))
                a.set(x, y, PHONE)
                a.set(x + 1, y, PHONE_L)
            a.rect(CX - 1, hy + 1, CX + 3, hy + 6, PHONE)
            a.rect(CX, hy + 2, CX + 2, hy + 5, PHONE_L)
        else:
            rx, ry = 10.5, 9.6
            for k in range(0, 61):
                ang = math.pi + math.pi * k / 60.0
                x = int(round(CX + 0.5 + math.cos(ang) * rx))
                y = int(round(hy + math.sin(ang) * ry))
                a.set(x, y, PHONE)
                if k not in (0, 60):
                    a.set(x, y + 1, PHONE_L)
            cups = {FRONT: [CX - 12, CX + 11], FRONT34: [CX - 11, CX + 11],
                    BACK34: [CX - 11, CX + 11], BACK: [CX - 12, CX + 11]}[view]
            for ux in cups:
                a.rect(ux, hy - 1, ux + 2, hy + 5, PHONE)
                a.vline(ux + 1, hy, hy + 4, PHONE_L)
    a.outline(OUT)
    return a


def frame(view: int, mirror: bool, dy: int, step: int, pose: int) -> Canvas:
    c = Canvas(W, H)
    legs(c, view, step)
    if view not in (SIDE,):
        arm(c, view, dy, pose, near=False)
    skirt(c, view, dy)
    torso(c, view, dy)
    if view in (BACK, BACK34):
        head(c, view, dy)
        arm(c, view, dy, pose, near=True)
    else:
        arm(c, view, dy, pose, near=True)
        head(c, view, dy)
    c.outline(OUT)
    return c.mirrored() if mirror else c


IDLE = [(0, 0, 0), (0, 0, 0), (1, 0, 0), (1, 0, 0)]          # (dy, paso, brazo)
WALK = [(0, 1, 0), (-1, 0, 0), (0, -1, 0), (-1, 0, 0)]
ATTACK = [(0, 0, 1), (0, 0, 2), (0, 0, 2), (0, 0, 0)]


def build(anim) -> list:
    frames = []
    for view, mirror in ROW_VIEWS:
        for dy, step, pose in anim:
            frames.append(frame(view, mirror, dy, step, pose))
    return frames


def build_accessory(kind: str, anim) -> list:
    frames = []
    for view, mirror in ROW_VIEWS:
        for dy, _step, _pose in anim:
            a = accessory(kind, view, dy)
            frames.append(a.mirrored() if mirror else a)
    return frames


## Fase 8D: peinados. "trenzas" es el de siempre (idle.png...); los demás se
## guardan como idle_<peinado>.png, walk_<peinado>.png, attack_<peinado>.png.
HAIRS = ["trenzas", "rizado", "corto", "coleta"]
HAIR_STYLE = "trenzas"


def main() -> None:
    global HAIR_STYLE
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, anim in (("idle", IDLE), ("walk", WALK), ("attack", ATTACK)):
        for hair in HAIRS:
            HAIR_STYLE = hair
            suffix = "" if hair == "trenzas" else "_" + hair
            sheet(build(anim), 4).save(os.path.join(OUT_DIR, f"{name}{suffix}.png"))
        HAIR_STYLE = "trenzas"
        for kind in ("gorra", "lentes", "audifonos"):
            sheet(build_accessory(kind, anim), 4).save(os.path.join(OUT_DIR, f"acc_{kind}_{name}.png"))
    print("Estudiante original: hojas guardadas en", os.path.normpath(OUT_DIR))


if __name__ == "__main__":
    main()
