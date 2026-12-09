"""Correcciones 8D: el clon («Copia digital») de El Edificio.

Antes el clon se dibujaba con el estudiante viejo (un cuadrado). Ahora es un
estudiante genérico del mismo tamaño y forma que los personajes nuevos, en
holograma cian con líneas de escaneo. Es el mismo para todos los personajes.
Sale de la hoja de caminar de la estudiante con pelo corto (fila de frente).

Salida: assets/sprites/bosses/clon.png (4 cuadros de 40×48 en fila).
Uso:  python3 tools/make_clone.py   (después de make_estudiante.py)
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "sprites" / "students" / "estudiante" / "walk_corto.png"
DST = ROOT / "assets" / "sprites" / "bosses" / "clon.png"
FW, FH = 40, 48


def main() -> None:
    walk = Image.open(SRC).convert("RGBA")
    out = Image.new("RGBA", (FW * 4, FH), (0, 0, 0, 0))
    for c in range(4):
        fr = walk.crop((c * FW, 0, c * FW + FW, FH))
        holo = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        for y in range(FH):
            for x in range(FW):
                r, g, b, a = fr.getpixel((x, y))
                if a < 20:
                    continue
                lum = (r * 3 + g * 6 + b) / 10 / 255
                if lum < 0.18:  # contorno
                    col = (20, 90, 110, 255)
                else:
                    t = min(1.0, 0.35 + lum)
                    col = (int(90 * t), int(240 * t), int(255 * t), 255)
                if y % 3 == 0:  # líneas de escaneo
                    col = (col[0] // 2, col[1] * 2 // 3, col[2] * 2 // 3, 255)
                holo.putpixel((x, y), col)
        out.paste(holo, (c * FW, 0))
    out.save(DST)
    print("clon:", DST)


if __name__ == "__main__":
    main()
