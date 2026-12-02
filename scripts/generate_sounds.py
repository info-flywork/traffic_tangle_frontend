#!/usr/bin/env python3
"""Traffic Tangle ses efektlerini ve döngü müziğini sentezler.

Çıktı: assets/sounds/*.wav (efektler, 44.1 kHz mono 16 bit) ve
assets/sounds/music.mp3 (ffmpeg ile MP3). Telifsiz, tamamen sentetik:
oyuncak araba kornası (kare dalga + yumuşatma), vınlama (filtreli gürültü),
çan / marimba tınıları.

Kullanım: python3 scripts/generate_sounds.py
"""
from __future__ import annotations

import subprocess
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[1] / "assets" / "sounds"
RNG = np.random.default_rng(11)


def t(dur: float) -> np.ndarray:
    return np.arange(int(SR * dur)) / SR


def env(n: int, attack: float = 0.004, decay: float = 8.0) -> np.ndarray:
    x = np.arange(n) / SR
    return np.clip(x / attack, 0, 1) * np.exp(-decay * x)


def note(n: float) -> float:
    """MIDI nota -> Hz."""
    return 440.0 * 2 ** ((n - 69) / 12)


def bell(freq: float, dur: float = 0.6, decay: float = 6.0, vol: float = 1.0) -> np.ndarray:
    x = t(dur)
    tone = (
        np.sin(2 * np.pi * freq * x)
        + 0.4 * np.sin(2 * np.pi * freq * 2.76 * x) * np.exp(-12 * x)
        + 0.2 * np.sin(2 * np.pi * freq * 5.4 * x) * np.exp(-25 * x)
    )
    return vol * tone * env(len(x), decay=decay)


def marimba(freq: float, dur: float = 0.5, decay: float = 7.0, vol: float = 1.0) -> np.ndarray:
    x = t(dur)
    tone = np.sin(2 * np.pi * freq * x) + 0.3 * np.sin(2 * np.pi * freq * 4 * x) * np.exp(-30 * x)
    return vol * tone * env(len(x), decay=decay)


def horn(freq: float, dur: float = 0.18, vol: float = 1.0) -> np.ndarray:
    """Oyuncak korna: iki yakın kare dalga, yumuşak kenarlı."""
    x = t(dur)
    sq = np.sign(np.sin(2 * np.pi * freq * x)) + 0.6 * np.sign(np.sin(2 * np.pi * freq * 1.26 * x))
    kernel = np.ones(24) / 24  # kaba alçak geçiren: sert kenarları törpüler
    sq = np.convolve(sq, kernel, mode="same")
    shape = np.clip(x / 0.01, 0, 1) * np.clip((dur - x) / 0.03, 0, 1)
    return vol * sq * shape


def whoosh(dur: float = 0.16, lo: float = 0.02, hi: float = 0.2, vol: float = 1.0) -> np.ndarray:
    """Filtreli gürültü süpürmesi (araç kayması)."""
    n = int(SR * dur)
    noise = RNG.normal(0, 1, n)
    out = np.zeros(n)
    y = 0.0
    for i in range(n):
        a = lo + (hi - lo) * (i / n)
        y += a * (noise[i] - y)
        out[i] = y
    x = np.arange(n) / n
    return vol * out * np.sin(np.pi * x) ** 1.5


def knock(freq: float = 220, dur: float = 0.12, vol: float = 1.0) -> np.ndarray:
    x = t(dur)
    body = np.sin(2 * np.pi * freq * x) * np.exp(-30 * x)
    noise = RNG.normal(0, 1, len(x)) * np.exp(-200 * x) * 0.5
    return vol * (body + noise)


def mix(parts: list[tuple[float, np.ndarray]], dur: float) -> np.ndarray:
    out = np.zeros(int(SR * dur))
    for start, sig in parts:
        i = int(SR * start)
        j = min(len(out), i + len(sig))
        out[i:j] += sig[: j - i]
    return out


def write(name: str, sig: np.ndarray, peak: float = 0.85) -> None:
    sig = sig / (np.max(np.abs(sig)) or 1) * peak
    fade = min(len(sig), int(SR * 0.01))
    sig[-fade:] *= np.linspace(1, 0, fade)
    data = (sig * 32767).astype(np.int16)
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def car_exit() -> None:
    """Çıkış: korna yerine yumuşak marimba "plop" + hafif rüzgâr; üst üste
    hızlı çalınınca da yormaz."""
    write(
        "car_exit.wav",
        mix(
            [
                (0, 0.35 * whoosh(0.28, 0.03, 0.18)),
                (0.02, marimba(note(76), 0.45, 9)),
                (0.09, 0.6 * marimba(note(83), 0.5, 9)),
            ],
            0.55,
        ),
        peak=0.5,
    )


def effects() -> None:
    write("tap.wav", knock(880, 0.06), peak=0.45)
    ticktock()
    write(
        "car_bump.wav",
        mix([(0, knock(95, 0.22)), (0, 0.7 * knock(180, 0.12)), (0.05, 0.35 * knock(60, 0.18))], 0.3),
        peak=0.7,
    )
    write("car_slide.wav", mix([(0, whoosh(0.16)), (0.12, 0.6 * knock(160, 0.1))], 0.24), peak=0.55)
    car_exit()
    write("wrong_gate.wav", mix([(0, horn(note(50), 0.12)), (0.15, horn(note(47), 0.18))], 0.36), peak=0.6)
    write(
        "gate_open.wav",
        mix([(i * 0.07, bell(note(n), 0.7, 5)) for i, n in enumerate([67, 72, 76, 79])], 1.0),
        peak=0.7,
    )
    shimmer = [(i * 0.04, bell(note(n), 0.5, 7, 0.6)) for i, n in enumerate([96, 91, 98, 93, 100, 95])]
    write("freeze.wav", mix(shimmer + [(0, 0.4 * whoosh(0.5, 0.1, 0.5))], 0.8), peak=0.6)
    write(
        "wand.wav",
        mix([(i * 0.05, bell(note(n), 0.4, 8, 0.7)) for i, n in enumerate([84, 88, 91, 96, 100])]
            + [(0.1, 0.5 * whoosh(0.35, 0.3, 0.05))], 0.7),
        peak=0.65,
    )
    write(
        "color_box.wav",
        mix([(0, knock(300, 0.1)), (0.08, marimba(note(79), 0.4)), (0.16, marimba(note(84), 0.5))], 0.7),
        peak=0.7,
    )
    write("hint.wav", mix([(0, bell(note(81), 0.5, 7)), (0.14, bell(note(88), 0.7, 6))], 0.9), peak=0.6)
    write("coin.wav", mix([(0, marimba(note(88), 0.25, 10)), (0.07, marimba(note(95), 0.45, 8))], 0.55), peak=0.65)
    write("low_time.wav", mix([(0, knock(1200, 0.05)), (0.25, knock(900, 0.05))], 0.35), peak=0.5)
    fan = [(0, 72), (0.11, 76), (0.22, 79), (0.36, 84)]
    parts = [(s, marimba(note(n), 1.0, 4)) for s, n in fan]
    parts += [(0.36, bell(note(n), 1.3, 3, 0.5)) for n in (72, 76, 79)]
    parts += [(0.0, 0.5 * horn(note(72), 0.1)), (0.12, 0.5 * horn(note(79), 0.16))]
    write("level_complete.wav", mix(parts, 1.8))
    write(
        "fail.wav",
        mix([(i * 0.16, marimba(note(n), 0.6, 5)) for i, n in enumerate([67, 64, 60, 55])], 1.2),
        peak=0.6,
    )


def pluck(freq: float, dur: float = 0.35, vol: float = 1.0) -> np.ndarray:
    """Yumuşak pizzicato: üçgenimsi dalga, hızlı sönüm."""
    x = t(dur)
    tone = (
        np.sin(2 * np.pi * freq * x)
        + 0.3 * np.sin(2 * np.pi * 2 * freq * x)
        + 0.12 * np.sin(2 * np.pi * 3 * freq * x)
    )
    return vol * tone * env(len(x), attack=0.003, decay=9.0)


def hat(dur: float = 0.05, vol: float = 1.0) -> np.ndarray:
    n = int(SR * dur)
    noise = RNG.standard_normal(n)
    noise = noise - np.convolve(noise, np.ones(4) / 4, mode="same")  # tiz
    return vol * noise * env(n, attack=0.001, decay=70.0)


def kick(vol: float = 1.0) -> np.ndarray:
    x = t(0.18)
    f = 120 * np.exp(-18 * x) + 45
    return vol * np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(x), decay=16.0)


def ticktock() -> None:
    """Saat tik / tak: kısa tahta tıkırtısı + metal çınlama (tak daha pes)."""
    for name, f in (("tick.wav", 2400), ("tock.wav", 1700)):
        x = t(0.09)
        click = np.sin(2 * np.pi * f * x) * env(len(x), attack=0.0005, decay=60)
        body = 0.6 * knock(f / 4, 0.08)
        write(name, mix([(0, click), (0, body)], 0.1), peak=0.7)


def music() -> None:
    """~18 sn döngü, C majör, 116 BPM: I–V–vi–IV üzerinde akılda kalan
    marimba melodisi, sekmeli bas, hafif davul. Telifsiz, sentetik."""
    bpm = 116
    beat = 60 / bpm
    bars = 8
    dur = bars * 4 * beat
    # (kök, üçlü, beşli) MIDI — C G Am F, iki kez.
    chords = [(48, 52, 55), (43, 47, 50), (45, 48, 52), (41, 45, 48)] * 2
    # Melodi: (vuruş, nota, süre-vuruş). 4 ölçülük motif + varyasyon.
    a = [(0, 72, 1), (1, 76, .5), (1.5, 79, .5), (2, 76, 1), (3, 74, 1),
         (4, 74, 1), (5, 79, .5), (5.5, 77, .5), (6, 76, 1), (7, 74, 1),
         (8, 72, 1), (9, 76, .5), (9.5, 81, .5), (10, 79, 1), (11, 76, 1),
         (12, 77, 1), (13, 76, .5), (13.5, 74, .5), (14, 72, 2)]
    b = [(0, 79, 1), (1, 81, .5), (1.5, 79, .5), (2, 76, 1), (3, 79, 1),
         (4, 74, 1), (5, 76, .5), (5.5, 74, .5), (6, 71, 2),
         (8, 72, 1), (9, 76, .5), (9.5, 79, .5), (10, 84, 1), (11, 81, 1),
         (12, 77, .5), (12.5, 79, .5), (13, 76, 1), (14, 72, 2)]
    parts: list[tuple[float, np.ndarray]] = []
    for i, (bt, n, ln) in enumerate(a + [(x + 16, y, z) for x, y, z in b]):
        parts.append((bt * beat, marimba(note(n), 0.25 + ln * beat, 5, 0.42)))
    for bar, (root, third, fifth) in enumerate(chords):
        s0 = bar * 4 * beat
        # Bas: kök – beşli sekmesi.
        for k, n in enumerate([root, root + 7, root + 12, root + 7]):
            parts.append((s0 + k * beat, pluck(note(n - 12), 0.5, 0.55)))
        # Akor: arka vuruşlarda yumuşak çan.
        for k in (1, 3):
            for n in (third + 12, fifth + 12):
                parts.append((s0 + k * beat, pluck(note(n), 0.3, 0.16)))
        # Davul: 1 ve 3'te kick, sekizliklerde hat.
        for k in (0, 2):
            parts.append((s0 + k * beat, kick(0.5)))
        for e in range(8):
            parts.append((s0 + e * beat / 2, hat(vol=0.06 if e % 2 else 0.035)))
    sig = mix(parts, dur + 2)
    tail = sig[int(SR * dur):]
    sig = sig[: int(SR * dur)]
    sig[: len(tail)] += tail
    wav = OUT / "_music.wav"
    write(wav.name, sig, peak=0.6)
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-codec:a", "libmp3lame", "-b:a", "128k",
         str(OUT / "music.mp3")],
        check=True,
    )
    wav.unlink()


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    import sys
    if "--exit-only" in sys.argv:
        car_exit()
        sys.exit()
    if "--tick-only" in sys.argv:
        ticktock()
        sys.exit()
    if "--music-only" not in sys.argv:
        effects()
    music()
    print("✔", sorted(p.name for p in OUT.iterdir()))
