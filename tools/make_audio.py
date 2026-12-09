"""Fase 8E: música y efectos de sonido originales, sintetizados por código.

Todo se genera aquí con numpy (ondas cuadradas, triángulo, seno y ruido), sin
muestras de otros juegos. Escribe:
  assets/audio/music/<pista>.ogg   (Ogg Vorbis, en bucle)
  assets/audio/sfx/<efecto>.wav    (16 bits, mono)

Pistas:
  menu        «Pasillo en blanco»: caja de música en La menor (pantalla de inicio)
  explorar    «Hora libre»: bajo que camina, reloj y zumbido de fluorescentes
  jefe        «Parcial»: rápida, con bombo y arpegios (jefes de materia)
  final       «Evaluación definitiva»: marcha (El Mariscal)
  reflejo     «Reflejo»: el tema del menú al revés y distorsionado (final verdadero)
  finales     «Amanecer»: tranquila, para las escenas de los finales

Uso:  python3 tools/make_audio.py   (necesita numpy y ffmpeg)
"""
from pathlib import Path
import subprocess
import wave

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
MUSIC = ROOT / "assets" / "audio" / "music"
SFX = ROOT / "assets" / "audio" / "sfx"
SR = 32000
RNG = np.random.default_rng(7)


def hz(midi: float) -> float:
    return 440.0 * 2 ** ((midi - 69) / 12)


def env(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    """Envolvente ADSR (tiempos en segundos; s = nivel)."""
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    e = np.full(n, s, dtype=np.float64)
    if a_n:
        e[:min(a_n, n)] = np.linspace(0, 1, a_n)[:n]
    if d_n and a_n < n:
        seg = np.linspace(1, s, d_n)[:n - a_n]
        e[a_n:a_n + len(seg)] = seg
    if r_n:
        r_n = min(r_n, n)
        e[-r_n:] *= np.linspace(1, 0, r_n)
    return e


def osc(kind: str, f: float, n: int, duty: float = 0.5) -> np.ndarray:
    t = np.arange(n) / SR
    ph = (f * t) % 1.0
    if kind == "square":
        return np.where(ph < duty, 1.0, -1.0) * 0.6
    if kind == "tri":
        return 2 * np.abs(2 * ph - 1) - 1
    if kind == "saw":
        return (2 * ph - 1) * 0.6
    if kind == "sine":
        return np.sin(2 * np.pi * f * t)
    raise ValueError(kind)


def instrument(name: str, f: float, dur: float) -> np.ndarray:
    n = int(dur * SR)
    if name == "musicbox":
        t = np.arange(n) / SR
        w = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 2 * t) + 0.12 * np.sin(2 * np.pi * f * 5.04 * t)
        return w * np.exp(-t * 3.2) * env(n, 0.002, 0, 1, 0.02) * 0.5
    if name == "piano":
        t = np.arange(n) / SR
        w = sum(np.sin(2 * np.pi * f * k * t) * (0.6 ** k) * np.exp(-t * (1.6 + k)) for k in range(1, 6))
        return w * env(n, 0.004, 0, 1, 0.05) * 0.7
    if name == "lead":
        vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * np.arange(n) / SR)
        t = np.arange(n) / SR
        ph = np.cumsum(f * vib / SR) % 1.0
        return np.where(ph < 0.25, 1.0, -1.0) * 0.35 * env(n, 0.01, 0.08, 0.7, 0.05)
    if name == "pulse":
        return osc("square", f, n, 0.125) * 0.35 * env(n, 0.003, 0.05, 0.6, 0.02)
    if name == "bass":
        return osc("tri", f, n) * 0.55 * env(n, 0.005, 0.1, 0.8, 0.03)
    if name == "sawbass":
        return osc("saw", f, n) * 0.4 * env(n, 0.005, 0.1, 0.7, 0.03)
    if name == "brass":
        w = osc("saw", f, n) + osc("saw", f * 1.005, n)
        return w * 0.22 * env(n, 0.04, 0.1, 0.8, 0.06)
    if name == "pad":
        w = osc("sine", f, n) + 0.5 * osc("sine", f * 2.003, n) + 0.3 * osc("tri", f * 0.998, n)
        return w * 0.16 * env(n, min(0.4, dur / 3), 0.2, 0.8, min(0.5, dur / 3))
    raise ValueError(name)


def drum(name: str) -> np.ndarray:
    if name == "kick":
        n = int(0.18 * SR)
        t = np.arange(n) / SR
        f = 120 * np.exp(-t * 28) + 42
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 18) * 0.9
    if name == "snare":
        n = int(0.16 * SR)
        t = np.arange(n) / SR
        return (RNG.uniform(-1, 1, n) * 0.6 + np.sin(2 * np.pi * 190 * t) * 0.4) * np.exp(-t * 22) * 0.6
    if name == "hat":
        n = int(0.04 * SR)
        noise = RNG.uniform(-1, 1, n)
        noise = np.diff(noise, prepend=0)  # más agudo
        return noise * np.exp(-np.arange(n) / SR * 90) * 0.18
    if name == "tick":  # reloj
        n = int(0.03 * SR)
        t = np.arange(n) / SR
        return np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 200) * 0.25
    raise ValueError(name)


class Track:
    def __init__(self, bpm: float, bars: int, beats_per_bar: int = 4):
        self.beat = 60.0 / bpm
        self.length = int(bars * beats_per_bar * self.beat * SR)
        self.buf = np.zeros(self.length + SR * 4)

    def add(self, beat: float, wave_: np.ndarray, gain: float = 1.0) -> None:
        i = int(beat * self.beat * SR)
        self.buf[i:i + len(wave_)] += wave_ * gain

    def note(self, beat: float, beats: float, midi: float, inst: str, gain: float = 1.0) -> None:
        self.add(beat, instrument(inst, hz(midi), beats * self.beat), gain)

    def render(self) -> np.ndarray:
        out = self.buf[:self.length].copy()
        tail = self.buf[self.length:]
        out[:len(tail)] += tail[:self.length]  # lo que sobra vuelve al principio: bucle sin cortes
        return out


def chord_notes(root: int, kind: str) -> list:
    return [root, root + (3 if kind == "m" else 4), root + 7]


def master(x: np.ndarray, level: float = 0.8) -> np.ndarray:
    x = np.tanh(x * 1.2)
    peak = np.max(np.abs(x)) or 1.0
    return x / peak * level


def save_ogg(name: str, mono: np.ndarray, width: float = 0.0) -> None:
    MUSIC.mkdir(parents=True, exist_ok=True)
    left = mono
    right = np.roll(mono, int(width * SR)) if width else mono
    stereo = np.stack([left, right], axis=1)
    pcm = (np.clip(stereo, -1, 1) * 32767).astype(np.int16)
    tmp = MUSIC / f"_{name}.wav"
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-c:a", "libvorbis", "-q:a", "3",
                    str(MUSIC / f"{name}.ogg")], check=True)
    tmp.unlink()


def save_wav(name: str, mono: np.ndarray, level: float = 0.8) -> None:
    SFX.mkdir(parents=True, exist_ok=True)
    peak = np.max(np.abs(mono)) or 1.0
    pcm = (mono / peak * level * 32767).astype(np.int16)
    with wave.open(str(SFX / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


# --- Pistas ------------------------------------------------------------------------

MENU_PROG = [(57, "m"), (53, ""), (48, ""), (55, "")]          # Am F C G
MENU_MELODY = [76, 74, 72, 71, 72, 69, None, 67, 69, 72, 71, 67, 69, None, 64, None]


def menu() -> np.ndarray:
    tr = Track(80, 16)
    for bar in range(16):
        root, kind = MENU_PROG[bar % 4]
        notes = chord_notes(root, kind)
        for i in range(8):  # arpegio de caja de música
            n = notes[[0, 1, 2, 1, 0, 2, 1, 2][i]] + 12
            tr.note(bar * 4 + i * 0.5, 1.5, n, "musicbox", 0.5)
        tr.note(bar * 4, 4, root - 12, "pad", 0.8)
        if bar >= 4:
            m = MENU_MELODY[(bar * 2) % 16]
            m2 = MENU_MELODY[(bar * 2 + 1) % 16]
            if m:
                tr.note(bar * 4, 2, m, "musicbox", 0.9)
            if m2:
                tr.note(bar * 4 + 2, 2, m2, "musicbox", 0.8)
    out = tr.render()
    out += RNG.normal(0, 0.004, len(out))  # siseo de cinta
    return master(out, 0.6)


def explorar() -> np.ndarray:
    tr = Track(96, 16)
    prog = [(50, "m"), (55, ""), (50, "m"), (57, "m")]      # Dm G Dm Am (dórico)
    motif = [69, 72, 74, 72, 69, 67, 65, 67]
    for bar in range(16):
        root, kind = prog[bar % 4]
        for i, step in enumerate([0, 7, 12, 10]):  # bajo que camina
            tr.note(bar * 4 + i, 0.9, root - 12 + step, "bass", 0.8)
        tr.note(bar * 4, 4, root, "pad", 0.6)
        tr.note(bar * 4, 4, root + (3 if kind == "m" else 4), "pad", 0.5)
        for i in range(4):
            tr.add(bar * 4 + i, drum("tick"), 0.8)
        if bar % 4 in (1, 3) and bar >= 2:
            for i, m in enumerate(motif[:4] if bar % 4 == 1 else motif[4:]):
                tr.note(bar * 4 + i, 0.8, m, "lead", 0.5)
    out = tr.render()
    t = np.arange(len(out)) / SR
    out += 0.01 * np.sin(2 * np.pi * 120 * t) * (1 + 0.3 * np.sin(2 * np.pi * 0.2 * t))  # fluorescente
    return master(out, 0.6)


def jefe() -> np.ndarray:
    tr = Track(140, 16)
    prog = [(52, "m"), (48, ""), (50, ""), (47, "")]       # Em C D B
    for bar in range(16):
        root, kind = prog[bar % 4]
        notes = chord_notes(root, kind if root != 47 else "")
        for i in range(8):
            tr.note(bar * 4 + i * 0.5, 0.45, root - 12 + (12 if i % 2 else 0), "sawbass", 0.7)
            tr.add(bar * 4 + i * 0.5, drum("hat"), 0.8 if i % 2 else 0.5)
        for i in range(16):  # arpegio rápido
            tr.note(bar * 4 + i * 0.25, 0.22, notes[i % 3] + 24, "pulse", 0.45)
        tr.add(bar * 4, drum("kick"))
        tr.add(bar * 4 + 1.5, drum("kick"), 0.8)
        tr.add(bar * 4 + 2, drum("kick"))
        tr.add(bar * 4 + 1, drum("snare"))
        tr.add(bar * 4 + 3, drum("snare"))
        if bar >= 8:
            lead = [76, 79, 78, 74][bar % 4]
            tr.note(bar * 4, 1.5, lead, "lead", 0.6)
            tr.note(bar * 4 + 2, 1.5, lead - 2, "lead", 0.5)
    return master(tr.render(), 0.7)


def final() -> np.ndarray:
    tr = Track(120, 16)
    prog = [(48, "m"), (44, ""), (46, ""), (43, "")]       # Cm Ab Bb G
    theme = [60, 63, 67, 72, 70, 67, 68, 67]
    for bar in range(16):
        root, kind = prog[bar % 4]
        notes = chord_notes(root, kind)
        tr.note(bar * 4, 1, root - 12, "sawbass", 0.8)
        tr.note(bar * 4 + 2, 1, root - 12, "sawbass", 0.8)
        tr.note(bar * 4 + 3, 0.5, root - 5, "sawbass", 0.6)
        tr.note(bar * 4 + 3.5, 0.5, root - 12, "sawbass", 0.6)
        for i in range(4):
            tr.add(bar * 4 + i, drum("kick" if i % 2 == 0 else "snare"))
        tr.add(bar * 4 + 3.25, drum("snare"), 0.5)
        tr.add(bar * 4 + 3.5, drum("snare"), 0.6)
        tr.add(bar * 4 + 3.75, drum("snare"), 0.7)
        for n in notes:
            tr.note(bar * 4, 3.5, n + 12, "brass", 0.35)
        if bar >= 4:
            tr.note(bar * 4, 1.5, theme[(bar * 2) % 8] + 12, "brass", 0.7)
            tr.note(bar * 4 + 2, 1.5, theme[(bar * 2 + 1) % 8] + 12, "brass", 0.6)
    return master(tr.render(), 0.7)


def reflejo() -> np.ndarray:
    tr = Track(128, 16)
    melody = [m for m in reversed(MENU_MELODY)]
    for bar in range(16):
        root, kind = MENU_PROG[(3 - bar) % 4]
        notes = chord_notes(root, "m")  # todo en menor
        for i in range(8):
            tr.note(bar * 4 + i * 0.5, 0.45, notes[[0, 2, 1, 2][i % 4]] + 12, "pulse", 0.5)
            tr.add(bar * 4 + i * 0.5, drum("hat"), 0.6)
        tr.note(bar * 4, 2, root - 12, "sawbass", 0.8)
        tr.note(bar * 4 + 2, 2, root - 13, "sawbass", 0.7)  # medio tono abajo: incómodo
        tr.add(bar * 4, drum("kick"))
        tr.add(bar * 4 + 2, drum("kick"))
        tr.add(bar * 4 + 1, drum("snare"))
        tr.add(bar * 4 + 3, drum("snare"))
        for k in range(2):
            m = melody[(bar * 2 + k) % 16]
            if m:
                tr.note(bar * 4 + k * 2, 1.8, m - 3, "musicbox", 1.0)
                tr.note(bar * 4 + k * 2 + 0.02, 1.8, m - 2.85, "musicbox", 0.5)  # desafinado
    return master(tr.render(), 0.7)


def finales() -> np.ndarray:
    tr = Track(72, 16)
    prog = [(48, ""), (55, ""), (57, "m"), (53, "")]       # C G Am F
    melody = [76, 74, 72, 74, 76, 79, 77, 76, 74, 72, 69, 71, 72, None, 67, None]
    for bar in range(16):
        root, kind = prog[bar % 4]
        for i, n in enumerate(chord_notes(root, kind)):
            tr.note(bar * 4 + i * 0.5, 3.5 - i * 0.5, n, "piano", 0.5)
        tr.note(bar * 4, 4, root - 12, "piano", 0.6)
        tr.note(bar * 4, 4, root, "pad", 0.5)
        if bar >= 2:
            for k in range(2):
                m = melody[(bar * 2 + k) % 16]
                if m:
                    tr.note(bar * 4 + k * 2, 2, m, "piano", 0.8)
    return master(tr.render(), 0.6)


# --- Efectos --------------------------------------------------------------------------

def sweep(f0: float, f1: float, dur: float, kind: str = "square", duty: float = 0.5) -> np.ndarray:
    n = int(dur * SR)
    f = np.geomspace(f0, f1, n)
    ph = np.cumsum(f / SR) % 1.0
    if kind == "square":
        w = np.where(ph < duty, 1.0, -1.0)
    elif kind == "tri":
        w = 2 * np.abs(2 * ph - 1) - 1
    else:
        w = np.sin(2 * np.pi * ph)
    return w


def decay(n: int, k: float) -> np.ndarray:
    return np.exp(-np.arange(n) / SR * k)


def noise(dur: float) -> np.ndarray:
    return RNG.uniform(-1, 1, int(dur * SR))


def blips(notes: list, step: float, inst: str = "pulse") -> np.ndarray:
    out = np.zeros(int((len(notes) * step + 0.3) * SR))
    for i, m in enumerate(notes):
        w = instrument(inst, hz(m), step * 1.6)
        j = int(i * step * SR)
        out[j:j + len(w)] += w
    return out


def sfx() -> dict:
    s = {}
    w = noise(0.09) * 0.5 + sweep(900, 500, 0.09, "tri") * 0.5
    s["disparo"] = w * decay(len(w), 40)                                    # lápiz que sale
    w = sweep(300, 90, 0.08)
    s["golpe"] = w * decay(len(w), 35)                                      # le das a un enemigo
    w = sweep(220, 60, 0.25) * 0.7 + noise(0.25) * 0.3
    s["dano"] = w * decay(len(w), 12)                                       # te golpean
    w = noise(0.3) * 0.6 + sweep(400, 50, 0.3) * 0.4
    s["enemigo_muere"] = w * decay(len(w), 14)
    s["recoger"] = blips([72, 76, 79, 84], 0.06)                            # objeto
    s["moneda"] = blips([88, 93], 0.05)
    s["curar"] = blips([67, 71, 74, 79], 0.07, "musicbox")
    w = noise(0.35) * 0.4 + sweep(90, 60, 0.35, "tri") * 0.6
    s["puerta"] = w * decay(len(w), 9)
    s["sala_limpia"] = blips([67, 72, 76], 0.09, "musicbox")
    s["menu_mover"] = blips([81], 0.03)
    s["menu_aceptar"] = blips([76, 83], 0.04)
    s["menu_volver"] = blips([79, 72], 0.04)
    w = sweep(1200, 1100, 0.025, "square", 0.25)
    s["letra"] = w * decay(len(w), 60) * 0.5                                # texto que se escribe
    w = sweep(80, 400, 0.5) * 0.5 + noise(0.5) * 0.5
    s["jefe_fase"] = w * np.linspace(0.3, 1, len(w)) * decay(len(w), 3)
    w = noise(0.12) * 0.4 + sweep(140, 40, 0.12, "sine") * 0.8
    s["sello"] = w * decay(len(w), 25)                                      # sello de APROBADO
    t = np.arange(int(0.6 * SR)) / SR
    w = noise(0.6) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 9 * t))) * 0.5 + np.sin(2 * np.pi * 880 * t) * 0.15
    s["altavoz"] = w * decay(len(w), 3)                                     # interferencia
    w = noise(0.4) * 0.5 + sweep(60, 30, 0.4, "sine")
    s["vs"] = w * decay(len(w), 7)                                          # golpe de la presentación
    s["aprobado"] = blips([72, 76, 79, 84, 79, 84], 0.11, "piano")
    s["reprobado"] = blips([67, 66, 65, 64], 0.22, "piano")
    w = sweep(2000, 300, 0.15, "tri")
    s["aviso"] = w * decay(len(w), 18)                                      # ataque que viene
    return s


def main() -> None:
    for name, fn, width in (("menu", menu, 0.012), ("explorar", explorar, 0.01), ("jefe", jefe, 0.006),
                            ("final", final, 0.006), ("reflejo", reflejo, 0.015), ("finales", finales, 0.012)):
        save_ogg(name, fn(), width)
        print("música", name)
    for name, w in sfx().items():
        save_wav(name, w, 0.7)
    print("efectos", len(sfx()))


if __name__ == "__main__":
    main()
