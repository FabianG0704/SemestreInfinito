"""Correcciones 8D (2.ª ronda): personajes «menos cabezones».

Las cabezas de los estudiantes ocupaban la mitad del alto. Aquí, en cada
cuadro ya normalizado (40×48):
1. Se quitan unas filas y columnas de la cabeza: las más parecidas a su vecina
   (así no se pierden el contorno, los ojos ni la boca).
2. Se repiten unas filas del cuerpo (torso y piernas) para que el personaje mida
   lo mismo y los pies sigan en la misma línea.
Las filas y columnas se eligen con el cuadro en reposo de cada dirección y se
aplican igual a todos los cuadros de esa dirección (sin temblores).

Lo usa tools/normalize_students.py.
"""
from PIL import Image

FW, FH = 40, 48
FEET = 45
# Fila del mentón en reposo mirando abajo, y cuánto quitar: (mentón, filas, columnas)
HEADS = {
    "nicolas": (25, 3, 3), "morgan": (25, 3, 4), "json": (23, 3, 3), "python": (24, 3, 3),
    "jonatan": (22, 3, 3), "vale": (28, 4, 4), "kevin": (21, 3, 3), "yuleisy": (25, 3, 3),
}


def _alpha_rows(frame: Image.Image):
    a = frame.getchannel("A")
    return [y for y in range(FH) if any(a.getpixel((x, y)) > 20 for x in range(FW))]


def _top(frame: Image.Image) -> int:
    rows = _alpha_rows(frame)
    return rows[0] if rows else 0


def _diff(p, q) -> int:
    if p[3] < 20 and q[3] < 20:
        return 0
    return sum(abs(p[i] - q[i]) for i in range(4))


def _pick(scores: list, count: int) -> list:
    """Los `count` índices de menor costo, sin dos seguidos."""
    chosen = []
    for score, idx in sorted(scores):
        if len(chosen) == count:
            break
        if all(abs(idx - c) > 1 for c in chosen):
            chosen.append(idx)
    return sorted(chosen)


def plan(idle: Image.Image, cid: str, neck0: int, top0: int) -> dict:
    """Qué filas/columnas quitar (relativas a la parte de arriba de la cabeza)."""
    _, n_rows, n_cols = HEADS[cid]
    px = idle.load()
    top = _top(idle)
    neck = top + (neck0 - top0)
    # Filas: dentro de la cabeza, sin tocar las 3 de arriba ni las 2 de abajo.
    rows = []
    for y in range(top + 3, neck - 2):
        rows.append((sum(_diff(px[x, y], px[x, y - 1]) for x in range(FW)), y - top))
    # Columnas: mitad a cada lado del centro de la cabeza.
    xs = [x for x in range(FW) if any(px[x, y][3] > 20 for y in range(top, neck))]
    left, right = xs[0], xs[-1]
    center = (left + right) / 2.0
    cols_l, cols_r = [], []
    for x in range(left + 2, right - 1):
        cost = sum(_diff(px[x, y], px[x - 1, y]) for y in range(top, neck))
        (cols_l if x < center else cols_r).append((cost, round(x - center)))
    n_left = n_cols // 2
    return {"rows": _pick(rows, n_rows), "neck": neck - top,
            "cols_l": _pick(cols_l, n_left), "cols_r": _pick(cols_r, n_cols - n_left),
            "top": top}


def apply(frame: Image.Image, p: dict) -> Image.Image:
    src = frame.load()
    top = _top(frame)
    if abs(top - p["top"]) > 2:
        top = p["top"]
    neck = top + p["neck"]
    # Centro de la cabeza de este cuadro
    xs = [x for x in range(FW) if any(src[x, y][3] > 20 for y in range(top, min(neck, FH)))]
    center = (xs[0] + xs[-1]) / 2.0 if xs else FW / 2.0
    drop_l = {round(center + c) for c in p["cols_l"]}
    drop_r = {round(center + c) for c in p["cols_r"]}
    grid = [[src[x, y] for x in range(FW)] for y in range(FH)]
    clear = (0, 0, 0, 0)
    for y in range(0, neck):
        row = grid[y]
        left = [row[x] for x in range(FW) if x < center and x not in drop_l]
        right = [row[x] for x in range(FW) if x >= center and x not in drop_r]
        n_left = sum(1 for x in range(FW) if x < center)
        new = [clear] * (n_left - len(left)) + left + right
        grid[y] = (new + [clear] * FW)[:FW]
    # Filas: quitar de la cabeza y repetir en el cuerpo.
    drop_rows = {top + r for r in p["rows"]}
    n = len(drop_rows)
    body = [r for r in range(neck + 3, FEET - 2)]
    # repeticiones repartidas: torso y piernas
    dup = sorted({body[int(i * (len(body) - 1) / max(n - 1, 1))] for i in range(n)}) if body else []
    while len(dup) < n and body:
        dup.append(body[len(dup)])
    out_rows = []
    for y in range(FH):
        if y in drop_rows:
            continue
        out_rows.append(grid[y])
        if y in dup:
            out_rows.append(list(grid[y]))
    # mantener los pies en su sitio: las filas sobrantes salen por arriba
    while len(out_rows) > FH:
        out_rows.pop(0)
    while len(out_rows) < FH:
        out_rows.insert(0, [clear] * FW)
    out = Image.new("RGBA", (FW, FH))
    out.putdata([p_ for row in out_rows for p_ in row])
    return out


def slim(cid: str, sheets: dict) -> None:
    """Modifica en sitio las hojas {anim: Image} de 4×8 cuadros."""
    if cid not in HEADS:
        return
    neck0 = HEADS[cid][0]
    idle = sheets["idle"]
    top0 = _top(idle.crop((0, 0, FW, FH)))
    plans = [plan(idle.crop((0, r * FH, FW, r * FH + FH)), cid, neck0, top0) for r in range(8)]
    for anim, sheet in sheets.items():
        for r in range(8):
            for c in range(sheet.width // FW):
                box = (c * FW, r * FH, c * FW + FW, r * FH + FH)
                fr = apply(sheet.crop(box), plans[r])
                sheet.paste((0, 0, 0, 0), box)
                sheet.paste(fr, box[:2])
