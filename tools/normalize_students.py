"""Ajusta las hojas de los 8 estudiantes del equipo (corrección tras la Fase 8C).

Lee las hojas originales de tools/students_src/<id>/ (32×48, 4×8 cuadros) y
escribe en assets/sprites/students/<id>/ hojas de cuadros de 40×48 donde:

1. Todos miden lo mismo: cada fila (dirección) se escala para que el
   personaje en reposo mida ALTURA píxeles, con los pies en la misma línea.
   Las hojas originales tienen tamaños distintos según el personaje y, en
   algunos, según la dirección (JSON de lado era más bajo que de frente).
2. Arreglos puntuales de las hojas:
   - JSON: en el ataque hacia la izquierda (y las dos diagonales izquierdas)
     el dibujo lanzaba hacia la derecha. Se usa el ataque derecho en espejo.
   - Python: al caminar hacia abajo y en diagonal, los cuadros 2 y 4 eran de
     otro ángulo (saltaba de frente a perfil). Se rehacen a partir de los
     cuadros 1 y 3 con un paso (una pierna apoyada y el cuerpo sube 1 píxel).
   - Góticos (Nicolas y Morgan), tras la 8D: al disparar el cuerpo se corría
     unos píxeles. Cada cuadro de ataque se recoloca para que la cabeza quede
     donde está en reposo (solo se mueve el brazo que lanza).

   - 2.ª ronda de correcciones 8D: cabezas más pequeñas (tools/slim_heads.py).

Uso:  python3 tools/normalize_students.py
"""
from pathlib import Path
from PIL import Image

import slim_heads

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "tools" / "students_src"
DST = ROOT / "assets" / "sprites" / "students"

IDS = ["nicolas", "morgan", "json", "python", "jonatan", "vale", "kevin", "yuleisy"]
ANIMS = ["idle", "walk", "attack"]
SW, SH = 32, 48          # cuadro original
FW, FH = 40, 48          # cuadro nuevo (más ancho: cabe el gesto de lanzar ya escalado)
FEET = 45                # fila bajo los pies (igual en el original y en el nuevo)
ALTURA = 40              # alto del personaje en reposo
TOLERANCIA = 0.04        # diferencias menores no se tocan (escalar estropea el pixel art)

# Filas: 0 abajo, 1 abajo-izq, 2 izq, 3 arriba-izq, 4 arriba, 5 arriba-der, 6 der, 7 abajo-der.
ESPEJO = {1: 7, 2: 6, 3: 5}


def bbox(frame: Image.Image):
    return frame.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()


def scale_frame(frame: Image.Image, factor: float) -> Image.Image:
    """Escala alrededor de los pies (centro abajo) y lo pone en un cuadro FW×FH."""
    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    if abs(factor - 1.0) < 1e-6:
        out.alpha_composite(frame, ((FW - SW) // 2, 0))
        return out
    w, h = round(SW * factor), round(SH * factor)
    big = frame.resize((w, h), Image.NEAREST)
    x = round(FW / 2 - (SW / 2) * factor)
    y = round(FEET - FEET * factor)
    out.paste(big, (x, y), big)
    return out


def row_factor(idle: Image.Image, row: int) -> float:
    box = bbox(idle.crop((0, row * SH, SW, row * SH + SH)))
    factor = ALTURA / (box[3] - box[1])
    return 1.0 if abs(factor - 1.0) < TOLERANCIA else factor


def step_frame(frame: Image.Image, planted_left: bool) -> Image.Image:
    """Cuadro de paso: todo sube 1 píxel salvo la pierna apoyada."""
    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    out.paste(frame.crop((0, 1, FW, FH)), (0, 0))
    legs_top = FEET - 7
    half = (0, legs_top, FW // 2, FEET) if planted_left else (FW // 2, legs_top, FW, FEET)
    out.paste((0, 0, 0, 0), (half[0], half[1] - 1, half[2], half[3]))
    out.paste(frame.crop(half), (half[0], half[1]))
    return out


HEAD_ROWS = 16            # filas de la cabeza que se usan para alinear
STILL_ATTACK = ("nicolas", "morgan")


def _mask(img: Image.Image):
    alpha = img.getchannel("A")
    return [[alpha.getpixel((x, y)) > 20 for x in range(img.width)] for y in range(img.height)]


def head_offset(ref: Image.Image, frame: Image.Image) -> tuple:
    """Desplazamiento (dx, dy) que pone la cabeza de `frame` sobre la de `ref`."""
    box = bbox(ref)
    top = box[1]
    a, b = _mask(ref), _mask(frame)
    best = (-10**9, 0, 0)
    for dy in range(-2, 3):
        for dx in range(-4, 5):
            score = 0
            for y in range(top, min(FH, top + HEAD_ROWS)):
                sy = y - dy
                if not 0 <= sy < FH:
                    continue
                for x in range(FW):
                    sx = x - dx
                    hit = 0 <= sx < FW and b[sy][sx]
                    if a[y][x] and hit:
                        score += 1
                    elif a[y][x] != hit:
                        score -= 1
            score -= abs(dx) + abs(dy)  # ante la duda, no mover
            if score > best[0]:
                best = (score, dx, dy)
    return best[1], best[2]


def still_attack(result: dict) -> None:
    idle, attack = result["idle"], result["attack"]
    for r in range(8):
        ref = idle.crop((0, r * FH, FW, r * FH + FH))
        for c in range(4):
            fr = attack.crop((c * FW, r * FH, c * FW + FW, r * FH + FH))
            dx, dy = head_offset(ref, fr)
            if dx or dy:
                moved = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
                moved.paste(fr, (dx, dy))
                attack.paste((0, 0, 0, 0), (c * FW, r * FH, c * FW + FW, r * FH + FH))
                attack.paste(moved, (c * FW, r * FH))


def build(cid: str) -> dict:
    sheets = {a: Image.open(SRC / cid / f"{a}.png").convert("RGBA") for a in ANIMS}
    factors = [row_factor(sheets["idle"], r) for r in range(8)]
    result = {}
    for anim, src in sheets.items():
        out = Image.new("RGBA", (FW * 4, FH * 8), (0, 0, 0, 0))
        for r in range(8):
            for c in range(4):
                frame = src.crop((c * SW, r * SH, c * SW + SW, r * SH + SH))
                out.paste(scale_frame(frame, factors[r]), (c * FW, r * FH))
        result[anim] = out
    if cid == "json":
        attack = result["attack"]
        for left, right in ESPEJO.items():
            row = attack.crop((0, right * FH, FW * 4, right * FH + FH))
            frames = [row.crop((c * FW, 0, c * FW + FW, FH)).transpose(Image.FLIP_LEFT_RIGHT) for c in range(4)]
            attack.paste((0, 0, 0, 0), (0, left * FH, FW * 4, left * FH + FH))
            for c, fr in enumerate(frames):
                attack.paste(fr, (c * FW, left * FH))
    if cid == "python":
        walk = result["walk"]
        for r in (0, 1, 3, 5, 7):
            f0 = walk.crop((0, r * FH, FW, r * FH + FH))
            f2 = walk.crop((2 * FW, r * FH, 3 * FW, r * FH + FH))
            for c, fr in ((1, step_frame(f0, True)), (3, step_frame(f2, False))):
                walk.paste((0, 0, 0, 0), (c * FW, r * FH, c * FW + FW, r * FH + FH))
                walk.paste(fr, (c * FW, r * FH))
    if cid in STILL_ATTACK:
        still_attack(result)
    slim_heads.slim(cid, result)  # 2.ª ronda 8D: menos cabezones
    return {"sheets": result, "factors": factors}


def main() -> None:
    for cid in IDS:
        data = build(cid)
        (DST / cid).mkdir(parents=True, exist_ok=True)
        for anim, img in data["sheets"].items():
            img.save(DST / cid / f"{anim}.png")
        print(cid, "escala por fila:", " ".join(f"{f:.2f}" for f in data["factors"]))


if __name__ == "__main__":
    main()
