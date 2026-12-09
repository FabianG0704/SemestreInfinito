"""Correcciones 8D: ilustraciones de las escenas de los finales (pixel art original).

Cada escena es una imagen de 160×90 que el juego muestra a ×4 (640×360) con un
zoom lento, un fundido y un cuadro de texto abajo (StoryOverlay, estilo "escena").
Salida: assets/ui/escenas/<id>.png
  auditorio   El auditorio después de la Evaluación definitiva (la gorra de El Mariscal)
  habitacion  Tu habitación al amanecer, el portátil con todo APROBADO
  ventanilla  La ventanilla de cancelaciones con el sello
  salida      La puerta principal abierta: calle, bus, farolas
  reflejo     Tu reflejo, de rodillas, con la boleta arrugada
  boletas     Notas y parciales volando como simples papeles
  amanecer    Ventana abierta al amanecer: el final verdadero
Uso:  python3 tools/make_escenas.py   (después de make_bosses.py y make_estudiante.py)
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "ui" / "escenas"
W, H = 160, 90
INK = (18, 14, 22)


def student(scale: int = 1, row: int = 0, sheet: str = "idle_corto.png") -> Image.Image:
    img = Image.open(ROOT / "assets/sprites/students/estudiante" / sheet).convert("RGBA")
    fr = img.crop((0, row * 48, 40, row * 48 + 48))
    return fr.resize((40 * scale, 48 * scale), Image.NEAREST) if scale != 1 else fr


def gradient(d: ImageDraw.ImageDraw, top, bottom, y0=0, y1=H) -> None:
    for y in range(y0, y1):
        t = (y - y0) / max(1, y1 - y0 - 1)
        d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))


def auditorio() -> Image.Image:
    img = Image.new("RGBA", (W, H), (30, 26, 34, 255))
    d = ImageDraw.Draw(img)
    gradient(d, (26, 22, 30), (46, 38, 44), 0, 52)
    d.rectangle([0, 52, W, H], fill=(64, 48, 40))                 # escenario de madera
    for y in range(56, H, 6):
        d.line([(0, y), (W, y)], fill=(54, 40, 34))
    d.rectangle([40, 8, 120, 40], fill=(36, 54, 46), outline=(100, 74, 50))   # pizarrón
    d.text((48, 18), "DEFINITIVA", fill=(200, 210, 196))
    d.line([(50, 30), (110, 30)], fill=(150, 160, 150))
    # Butacas vacías
    for row, y in enumerate((66, 76, 86)):
        for x in range(4 + row * 3, W, 14):
            d.rectangle([x, y - 6, x + 10, y], fill=(110, 30, 36), outline=INK)
    # Reloj que vuelve a andar
    d.ellipse([132, 10, 150, 28], fill=(224, 220, 206), outline=INK)
    d.line([(141, 19), (141, 12)], fill=INK)
    d.line([(141, 19), (147, 22)], fill=(190, 40, 40))
    # La gorra de El Mariscal sobre el escritorio
    d.rectangle([62, 44, 98, 52], fill=(90, 62, 40), outline=INK)
    d.ellipse([70, 36, 90, 44], fill=(64, 76, 62), outline=INK)
    d.rectangle([70, 41, 90, 44], fill=(190, 36, 44))
    d.point([(80, 38)], fill=(240, 200, 80))
    # Foco de luz
    light = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(light)
    ld.polygon([(70, 0), (90, 0), (110, 60), (50, 60)], fill=(255, 240, 200, 36))
    img.alpha_composite(light)
    return img


def habitacion() -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, 62], fill=(70, 66, 96))                 # pared
    d.rectangle([0, 62, W, H], fill=(86, 64, 52))                 # piso
    # Ventana con amanecer
    d.rectangle([14, 10, 58, 46], fill=(120, 96, 80), outline=INK)
    for y in range(12, 45):
        t = (y - 12) / 33
        d.line([(16, y), (56, y)], fill=(int(250 - 60 * t), int(170 + 40 * t), int(130 + 80 * t)))
    d.ellipse([28, 30, 44, 46], fill=(255, 226, 120))
    d.line([(36, 12), (36, 45)], fill=(120, 96, 80))
    d.line([(16, 28), (56, 28)], fill=(120, 96, 80))
    # Cama
    d.rectangle([96, 50, 154, 70], fill=(70, 90, 150), outline=INK)
    d.rectangle([98, 46, 116, 54], fill=(236, 232, 220), outline=INK)
    # Escritorio con portátil
    d.rectangle([56, 52, 94, 56], fill=(140, 100, 62), outline=INK)
    d.rectangle([60, 56, 62, 72], fill=(110, 78, 48))
    d.rectangle([88, 56, 90, 72], fill=(110, 78, 48))
    d.rectangle([66, 38, 86, 51], fill=(40, 44, 54), outline=INK)
    d.rectangle([68, 40, 84, 49], fill=(30, 60, 40))
    for i, y in enumerate((41, 43, 45, 47)):
        d.line([(69, y), (78, y)], fill=(120, 220, 140))
        d.point([(82, y)], fill=(120, 220, 140))
    d.rectangle([64, 51, 88, 52], fill=(160, 164, 176))
    # Póster
    d.rectangle([124, 12, 146, 36], fill=(226, 220, 196), outline=INK)
    d.text((127, 18), "</>", fill=(60, 100, 190))
    return img


def ventanilla() -> Image.Image:
    """La ventanilla del juego (tools/make_ventanilla.py), con el funcionario
    sin rostro sellando el formulario con un guante blanco."""
    import make_ventanilla
    img = Image.new("RGBA", (W, H), (60, 56, 70, 255))
    d = ImageDraw.Draw(img)
    gradient(d, (56, 52, 66), (30, 28, 38))
    booth = make_ventanilla.booth(True, 1).image()
    img.alpha_composite(booth, (32, 2))
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "PatrickHand-Regular.ttf"), 10)
    d.text((80, 7), "CANCELACIONES", fill=(250, 240, 230), font=font, anchor="mm")
    # Formulario sobre el mostrador, con el sello
    d.rectangle([58, 55, 92, 66], fill=(240, 236, 220), outline=INK)
    for y in (58, 61):
        d.line([(61, y), (78, y)], fill=(110, 110, 140))
    d.ellipse([79, 56, 90, 66], outline=(200, 40, 40))
    # Guante blanco con el sello, saliendo del hueco de la ventanilla
    d.rectangle([80, 42, 88, 49], fill=(236, 236, 240), outline=INK)
    d.rectangle([82, 49, 86, 53], fill=(90, 60, 40), outline=INK)
    d.rectangle([80, 53, 88, 55], fill=(176, 40, 44), outline=INK)
    return img


def salida() -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, H], fill=(44, 40, 50))                  # pared del pasillo
    # Puerta doble abierta: afuera, la calle al anochecer
    d.rectangle([40, 8, 120, 84], fill=(20, 18, 24))
    for y in range(10, 60):
        t = (y - 10) / 50
        d.line([(42, y), (118, y)], fill=(int(60 + 140 * t), int(70 + 60 * t), int(130 - 30 * t)))
    d.rectangle([42, 60, 118, 84], fill=(70, 70, 76))
    d.line([(42, 70), (118, 70)], fill=(220, 210, 120))
    # Bus
    d.rectangle([60, 46, 112, 64], fill=(230, 180, 60), outline=INK)
    for x in range(64, 108, 9):
        d.rectangle([x, 49, x + 6, 55], fill=(140, 190, 220))
    d.ellipse([66, 60, 74, 68], fill=INK)
    d.ellipse([98, 60, 106, 68], fill=INK)
    # Farola
    d.line([(50, 20), (50, 60)], fill=(30, 30, 34))
    d.ellipse([46, 16, 54, 22], fill=(255, 230, 150))
    # Hojas de la puerta abiertas
    d.polygon([(40, 8), (24, 14), (24, 82), (40, 84)], fill=(110, 80, 56), outline=INK)
    d.polygon([(120, 8), (136, 14), (136, 82), (120, 84)], fill=(110, 80, 56), outline=INK)
    # El estudiante de espaldas, corriendo hacia afuera
    st = student(1, 4)
    img.alpha_composite(st, (60, 42))
    return img


def reflejo() -> Image.Image:
    img = Image.new("RGBA", (W, H), (10, 8, 14, 255))
    d = ImageDraw.Draw(img)
    light = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(light)
    ld.polygon([(70, 0), (90, 0), (120, 90), (40, 90)], fill=(230, 220, 255, 30))
    img.alpha_composite(light)
    d.ellipse([46, 76, 114, 88], fill=(30, 26, 40))
    # El reflejo: el estudiante en sombras, de rodillas
    st = student(1, 0)
    dark = Image.new("RGBA", st.size, (0, 0, 0, 0))
    for y in range(st.height):
        for x in range(st.width):
            r, g, b, a = st.getpixel((x, y))
            if a > 20:
                v = (r + g + b) // 9
                dark.putpixel((x, y), (v + 20, v + 10, v + 30, 255))
    kneel = dark.crop((0, 0, 40, 36))
    img.alpha_composite(kneel, (60, 46))
    d.point([(76, 57), (83, 57)], fill=(255, 60, 60))             # ojos rojos que se apagan
    # La boleta arrugada en las manos
    d.polygon([(72, 70), (88, 68), (90, 78), (73, 80)], fill=(232, 228, 214), outline=INK)
    d.line([(75, 72), (86, 71)], fill=(200, 50, 50))
    d.line([(75, 75), (84, 74)], fill=(120, 120, 150))
    return img


def boletas() -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    gradient(d, (40, 44, 70), (90, 70, 90))
    rng = random.Random(5)
    for _ in range(26):
        x, y = rng.randrange(-4, W), rng.randrange(-4, H)
        a = rng.uniform(0, math.pi)
        w, h = rng.randrange(8, 14), rng.randrange(10, 16)
        pts = []
        for px, py in ((0, 0), (w, 0), (w, h), (0, h)):
            pts.append((x + px * math.cos(a) - py * math.sin(a), y + px * math.sin(a) + py * math.cos(a)))
        d.polygon(pts, fill=(236, 232, 220), outline=(150, 146, 140))
        mark = rng.choice([(200, 50, 50), (60, 150, 80), (60, 80, 160)])
        d.point([(x + 3, y + 3), (x + 4, y + 3)], fill=mark)
    st = student(1, 0)
    img.alpha_composite(st, (60, 38))
    return img


def amanecer() -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    gradient(d, (250, 190, 150), (130, 170, 220), 0, 60)
    d.ellipse([62, 34, 98, 70], fill=(255, 236, 160))
    d.rectangle([0, 56, W, H], fill=(70, 110, 90))
    for x in range(0, W, 12):
        d.rectangle([x, 50 + (x * 7) % 8, x + 10, 60], fill=(56, 92, 76))
    # Marco de la ventana abierta (estamos dentro, mirando afuera)
    d.rectangle([0, 0, 14, H], fill=(60, 50, 60))
    d.rectangle([146, 0, W, H], fill=(60, 50, 60))
    d.rectangle([0, 0, W, 8], fill=(60, 50, 60))
    d.rectangle([0, 80, W, H], fill=(110, 80, 60))
    st = student(1, 4)
    img.alpha_composite(st, (60, 34))
    return img


SCENES = {"auditorio": auditorio, "habitacion": habitacion, "ventanilla": ventanilla,
          "salida": salida, "reflejo": reflejo, "boletas": boletas, "amanecer": amanecer}


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for name, fn in SCENES.items():
        fn().convert("RGBA").save(OUT_DIR / f"{name}.png")
    print("Escenas:", ", ".join(SCENES))


if __name__ == "__main__":
    main()
