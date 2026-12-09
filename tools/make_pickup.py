"""Correcciones 8D: animación de recoger («¡lo tengo!») para los 9 personajes.

Lee la hoja de reposo de cada personaje (assets/sprites/students/<id>/idle*.png)
y escribe pickup*.png con el mismo formato (4×8 cuadros de 40×48; las 8 filas
son iguales porque al recoger el personaje siempre mira hacia abajo):
  0  se agacha (se encoge desde los pies)
  1  se estira hacia arriba
  1  se estira y empieza a subir los brazos
  2  sostiene el objeto sobre la cabeza (brazos levantados; los que colgaban se borran)
  3  igual, 1 píxel más arriba (respira)
El objeto lo dibuja el juego encima (Visual/HeldItem) en los cuadros 2 y 3.
Para la estudiante original también se hacen los accesorios (acc_<tipo>_pickup.png).

IMPORTANTE (2026-12-06): los pickup*.png oficiales los dibujó Nicolas a mano.
Este script ya NO los sobrescribe: escribe en tools/pickup_generado/ (para
comparar). Para forzar que reemplace los oficiales: python3 tools/make_pickup.py --sobrescribir

Uso:  python3 tools/make_pickup.py   (después de normalize_students.py y make_estudiante.py)
"""
from collections import Counter
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "assets" / "sprites" / "students"
FW, FH = 40, 48
FEET = 45
OUT = (22, 14, 22, 255)
IDS = ["nicolas", "morgan", "json", "python", "jonatan", "vale", "kevin", "yuleisy", "estudiante"]


def squash(frame: Image.Image, sx: float, sy: float, lift: int = 0) -> Image.Image:
    """Escala alrededor de los pies (centro abajo)."""
    w, h = max(1, round(FW * sx)), max(1, round(FH * sy))
    big = frame.resize((w, h), Image.NEAREST)
    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    out.paste(big, (round(FW / 2 - w / 2), round(FEET - FEET * sy) - lift), big)
    return out


def skin_color(frame: Image.Image):
    """Color de piel más común en la cara (para dibujar las manos)."""
    box = frame.getchannel("A").getbbox()
    counts = Counter()
    for y in range(box[1] + 4, min(box[1] + 18, FH)):
        for x in range(box[0], box[2]):
            r, g, b, a = frame.getpixel((x, y))
            if a > 200 and r > 150 and r > g > b and r - b > 40:
                counts[(r, g, b, 255)] += 1
    return counts.most_common(1)[0][0] if counts else (238, 196, 160, 255)


def _span(frame: Image.Image, y: int):
    xs = [x for x in range(FW) if frame.getpixel((x, y))[3] > 20]
    return (xs[0], xs[-1]) if xs else None


def neck_row(frame: Image.Image) -> int:
    """Fila más angosta entre la cabeza y los hombros."""
    top = frame.getchannel("A").getbbox()[1]
    best = (99, top + 16)
    for y in range(top + 11, min(top + 24, FH)):
        sp = _span(frame, y)
        if sp and sp[1] - sp[0] < best[0]:
            best = (sp[1] - sp[0], y)
    return best[1]


def arm_color(frame: Image.Image, neck: int):
    """Color de la manga: el más común en el borde del brazo (a 1 px del contorno)."""
    counts = Counter()
    for y in range(neck + 3, neck + 9):
        sp = _span(frame, y)
        if sp:
            for x in (sp[0] + 1, sp[1] - 1):
                px = frame.getpixel((x, y))
                if px[3] > 200 and sum(px[:3]) > 60:
                    counts[px] += 1
    return counts.most_common(1)[0][0] if counts else (60, 60, 70, 255)


def _line(img: Image.Image, p0, p1, color, width: int) -> None:
    steps = max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1]), 1)
    r = width // 2
    for i in range(steps + 1):
        t = i / steps
        cx = round(p0[0] + (p1[0] - p0[0]) * t)
        cy = round(p0[1] + (p1[1] - p0[1]) * t)
        for dx in range(-r, width - r):
            for dy in range(-r, width - r):
                x, y = cx + dx, cy + dy
                if 0 <= x < FW and 0 <= y < FH:
                    img.putpixel((x, y), color)


def raise_arms(frame: Image.Image, skin, hand_y: int) -> Image.Image:
    """Quita los brazos que cuelgan a los lados y los dibuja levantados: del
    hombro suben junto a la cabeza y las manos quedan arriba, donde el juego
    dibuja el objeto (16×16, centrado)."""
    out = frame.copy()
    neck = neck_row(frame)
    sleeve = arm_color(frame, neck)
    cx = FW // 2
    head_half = 0
    top = frame.getchannel("A").getbbox()[1]
    for y in range(top, neck):
        sp = _span(frame, y)
        if sp:
            head_half = max(head_half, max(cx - sp[0], sp[1] - cx))
    head_half = min(head_half, 13)
    # 1) Borrar los brazos: las 3 columnas de cada lado del torso.
    hip = neck + 14
    shoulders = None
    for y in range(neck + 1, min(hip, FEET - 6)):
        sp = _span(frame, y)
        if not sp or sp[1] - sp[0] < 15:
            continue
        if shoulders is None:
            shoulders = sp
        for x in list(range(sp[0], sp[0] + 3)) + list(range(sp[1] - 2, sp[1] + 1)):
            out.putpixel((x, y), (0, 0, 0, 0))
        out.putpixel((sp[0] + 3, y), OUT)
        out.putpixel((sp[1] - 3, y), OUT)
    if shoulders is None:
        shoulders = (cx - 9, cx + 9)
    # Restos de las manos más abajo (a la altura de la cadera): fuera del torso.
    lo, hi = shoulders[0] + 3, shoulders[1] - 3
    for y in range(neck + 1, min(neck + 20, FEET - 4)):
        for x in range(FW):
            if (x < lo or x > hi) and out.getpixel((x, y))[3] > 0:
                out.putpixel((x, y), (0, 0, 0, 0))
    # 2) Brazos levantados (contorno y manga), codo hacia afuera.
    for side in (-1, 1):
        sx = (shoulders[0] + 3) if side < 0 else (shoulders[1] - 3)
        shoulder = (sx, neck + 3)
        elbow = (cx + side * (head_half + 2), (neck + hand_y) // 2 + 1)
        hand = (cx + side * 8, hand_y + 1)
        for p0, p1 in ((shoulder, elbow), (elbow, hand)):
            _line(out, p0, p1, OUT, 4)
        for p0, p1 in ((shoulder, elbow), (elbow, hand)):
            _line(out, p0, p1, sleeve, 2)
        # mano
        for x in range(hand[0] - 1, hand[0] + 2):
            for y in range(hand[1] - 2, hand[1] + 1):
                out.putpixel((x, y), OUT)
        for x in range(hand[0] - 1 + (1 if side > 0 else 0), hand[0] + 1 + (1 if side > 0 else 0)):
            for y in range(hand[1] - 1, hand[1] + 1):
                if 0 <= x < FW:
                    out.putpixel((x, y), skin)
    return out


def build(idle: Image.Image, accessory: bool = False, skin=None, base_idle: Image.Image = None) -> Image.Image:
    base = idle.crop((0, 0, FW, FH))
    frames = [squash(base, 1.06, 0.86), squash(base, 0.96, 1.04, 2), base.copy(), squash(base, 1.0, 1.0, 1)]
    if not accessory:
        top = base.getchannel("A").getbbox()[1]
        frames[1] = raise_arms(frames[1], skin, top + 8)   # a medio subir
        frames[2] = raise_arms(frames[2], skin, top)
        frames[3] = raise_arms(frames[3], skin, top - 1)
    sheet = Image.new("RGBA", (FW * 4, FH * 8), (0, 0, 0, 0))
    for r in range(8):
        for c, fr in enumerate(frames):
            sheet.paste(fr, (c * FW, r * FH))
    return sheet


def main() -> None:
    import sys
    overwrite = "--sobrescribir" in sys.argv
    for cid in IDS:
        folder = DIR / cid
        out = folder if overwrite else ROOT / "tools" / "pickup_generado" / cid
        out.mkdir(parents=True, exist_ok=True)
        for idle_path in sorted(folder.glob("idle*.png")):
            idle = Image.open(idle_path).convert("RGBA")
            skin = skin_color(idle.crop((0, 0, FW, FH)))
            name = idle_path.name.replace("idle", "pickup")
            build(idle, skin=skin).save(out / name)
            print(cid, name, "piel", skin[:3])
        for acc in sorted(folder.glob("acc_*_idle.png")):
            idle = Image.open(acc).convert("RGBA")
            build(idle, accessory=True).save(out / acc.name.replace("_idle", "_pickup"))


if __name__ == "__main__":
    main()
