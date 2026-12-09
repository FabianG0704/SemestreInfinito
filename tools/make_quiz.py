"""Fase 8C: el minijefe Quiz y el punto de guardado (pixel art original).

Uso (desde la carpeta del proyecto):  python tools/make_quiz.py   (necesita Pillow)
Genera:
  assets/sprites/enemies/quiz.png       tira de 2 fotogramas de 34×38 («?» y «!»)
  assets/sprites/props/guardado.png     punto de guardado (disquete con visto bueno), 2 fotogramas de 18×18
"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas, sheet, T  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")
OUT = (28, 18, 26)
PAPER = (244, 240, 224)
PAPER_D = (204, 196, 176)
HEADER = (120, 60, 160)
HEADER_D = (80, 36, 120)
RED = (214, 46, 56)
INK = (40, 30, 60)
GOLD = (240, 196, 70)
GOLD_D = (180, 130, 40)


def quiz(f):
    """Hoja de quiz con cabecera morada «QUIZ», una gran interrogación (o
    exclamación al atacar), ojos enojados, casillas de respuesta y un
    cronómetro en la esquina."""
    c = Canvas(34, 38)
    c.rect(4, 4, 29, 35, PAPER)
    c.vline(29, 4, 35, PAPER_D)
    c.hline(4, 29, 35, PAPER_D)
    c.rect(4, 4, 29, 10, HEADER)
    c.hline(4, 29, 10, HEADER_D)
    # «QUIZ» en letras de 3×5
    letters = {
        "Q": ["111", "1.1", "1.1", "111", "..1"],
        "U": ["1.1", "1.1", "1.1", "1.1", "111"],
        "I": ["111", ".1.", ".1.", ".1.", "111"],
        "Z": ["111", "..1", ".1.", "1..", "111"],
    }
    x = 8
    for ch in "QUIZ":
        c.pattern(letters[ch], {"1": (250, 240, 255)}, x, 5)
        x += 4
    # Cronómetro arriba a la derecha
    c.ellipse(28.5, 4.5, 4.4, 4.4, (230, 230, 236))
    c.ring(28.5, 4.5, 4.4, 4.4, RED)
    c.vline(28, 2, 4, INK)
    c.hline(28, 30 if f == 0 else 29, 4, INK)
    c.rect(27, 0, 29, 0, RED)
    # Ojos enojados
    c.set(8, 13, INK); c.set(9, 13, INK); c.set(10, 14, INK); c.rect(9, 15, 10, 16, INK)
    c.set(25, 13, INK); c.set(24, 13, INK); c.set(23, 14, INK); c.rect(23, 15, 24, 16, INK)
    # Signo grande en el centro
    if f == 0:
        c.pattern([".111.", "1...1", "....1", "...1.", "..1..", "..1..", ".....", "..1.."], {"1": RED}, 14, 14)
    else:
        c.pattern(["..1..", "..1..", "..1..", "..1..", "..1..", "..1..", ".....", "..1.."], {"1": RED}, 14, 14)
    # Opciones de respuesta (casillas)
    for i, y in enumerate((25, 28, 31)):
        c.rect(7, y, 8, y + 1, INK)
        c.hline(11, 25 - i * 3, y + 1, (150, 160, 200))
    if f == 1:
        c.set(7, 25, RED); c.set(8, 26, RED)
    c.outline(OUT)
    return c


def guardado(f):
    """Disquete con un visto bueno dorado: el punto de guardado."""
    c = Canvas(18, 18)
    c.rect(2, 2, 15, 15, (60, 90, 170))
    c.rect(5, 2, 12, 7, (200, 204, 216))
    c.rect(10, 3, 11, 6, (60, 90, 170))
    c.rect(4, 10, 13, 15, (244, 240, 224))
    c.hline(5, 12, 12, (150, 160, 200))
    c.set(15, 2, T)
    check = GOLD if f == 0 else (255, 240, 150)
    c.line(6, 13, 8, 15, check)
    c.line(8, 15, 13, 9, check)
    c.line(9, 15, 14, 9, GOLD_D)
    c.outline(OUT)
    return c


def main():
    os.makedirs(os.path.join(ROOT, "enemies"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "props"), exist_ok=True)
    sheet([quiz(0), quiz(1)], 2).save(os.path.join(ROOT, "enemies", "quiz.png"))
    sheet([guardado(0), guardado(1)], 2).save(os.path.join(ROOT, "props", "guardado.png"))
    print("quiz.png y guardado.png generados")


if __name__ == "__main__":
    main()
