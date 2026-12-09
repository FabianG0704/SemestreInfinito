"""Fase 8B: utilidades para dibujar pixel art por código (Pillow).

Un Canvas es una cuadrícula de colores RGBA. Se dibuja con rectángulos,
líneas y píxeles, y al final se puede contornear automáticamente.
"""
from PIL import Image

T = None  # transparente


class Canvas:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.px = [[T] * w for _ in range(h)]

    def set(self, x: int, y: int, c) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def get(self, x: int, y: int):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return T

    def rect(self, x0: int, y0: int, x1: int, y1: int, c) -> None:
        """Rectángulo relleno con esquinas incluidas (x0..x1, y0..y1)."""
        for y in range(min(y0, y1), max(y0, y1) + 1):
            for x in range(min(x0, x1), max(x0, x1) + 1):
                self.set(x, y, c)

    def hline(self, x0: int, x1: int, y: int, c) -> None:
        self.rect(x0, y, x1, y, c)

    def vline(self, x: int, y0: int, y1: int, c) -> None:
        self.rect(x, y0, x, y1, c)

    def line(self, x0: int, y0: int, x1: int, y1: int, c) -> None:
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.set(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, c) -> None:
        for y in range(self.h):
            for x in range(self.w):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    self.set(x, y, c)

    def ring(self, cx: float, cy: float, rx: float, ry: float, c) -> None:
        for y in range(self.h):
            for x in range(self.w):
                d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2
                if 0.62 <= d <= 1.0:
                    self.set(x, y, c)

    def pattern(self, rows, palette, ox: int = 0, oy: int = 0) -> None:
        """Dibuja un patrón de texto: cada carácter es un color de `palette` ('.' = nada)."""
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch in palette:
                    self.set(ox + x, oy + y, palette[ch])

    def outline(self, c, others=(), diagonal: bool = False) -> None:
        """Pinta `c` en los huecos que tocan algo dibujado (aquí o en `others`)."""
        def solid(x, y):
            if self.get(x, y) is not T:
                return True
            return any(o.get(x, y) is not T for o in others)
        marks = []
        n4 = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        n8 = n4 + [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        for y in range(self.h):
            for x in range(self.w):
                if solid(x, y):
                    continue
                if any(solid(x + dx, y + dy) for dx, dy in (n8 if diagonal else n4)):
                    marks.append((x, y))
        for x, y in marks:
            self.set(x, y, c)

    def clear_where(self, other: "Canvas") -> None:
        for y in range(self.h):
            for x in range(self.w):
                if other.get(x, y) is not T:
                    self.px[y][x] = T

    def mirrored(self) -> "Canvas":
        m = Canvas(self.w, self.h)
        for y in range(self.h):
            m.px[y] = list(reversed(self.px[y]))
        return m

    def shifted(self, dx: int, dy: int) -> "Canvas":
        m = Canvas(self.w, self.h)
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] is not T:
                    m.set(x + dx, y + dy, self.px[y][x])
        return m

    def paste(self, other: "Canvas", ox: int = 0, oy: int = 0) -> None:
        for y in range(other.h):
            for x in range(other.w):
                if other.px[y][x] is not T:
                    self.set(ox + x, oy + y, other.px[y][x])

    def image(self) -> Image.Image:
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for y in range(self.h):
            for x in range(self.w):
                c = self.px[y][x]
                if c is not T:
                    img.putpixel((x, y), c if len(c) == 4 else (*c, 255))
        return img


def sheet(frames, cols: int) -> Image.Image:
    """Une fotogramas (Canvas del mismo tamaño) en una hoja de `cols` columnas."""
    w, h = frames[0].w, frames[0].h
    rows = (len(frames) + cols - 1) // cols
    img = Image.new("RGBA", (w * cols, h * rows), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        if f is None:
            continue
        img.paste(f.image(), ((i % cols) * w, (i // cols) * h))
    return img
