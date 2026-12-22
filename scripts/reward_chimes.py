"""Generate the short metal impacts used only by the result counter."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100


def render(name, duration, hits):
    samples = [0.0] * int(duration * RATE)
    rng = random.Random(82)
    for start, hz, gain, decay in hits:
        offset = round(start * RATE)
        for i in range(len(samples) - offset):
            t = i / RATE
            a = math.tau * hz * t
            ring = (math.sin(a) + .38 * math.sin(a * 1.014)
                    + .52 * math.sin(a * 2.43) * math.exp(-18 * t)
                    + .29 * math.sin(a * 3.89) * math.exp(-35 * t))
            impact = rng.uniform(-1, 1) * .65 * math.exp(-420 * t)
            samples[offset+i] += gain * min(1, t / .0008) * (
                ring * math.exp(-decay * t) + impact)
    scale = 26000 / max(map(abs, samples))
    path = Path(__file__).resolve().parents[1] / 'assets' / 'sounds' / name
    with wave.open(str(path), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', ''))
        out.writeframes(b''.join(struct.pack('<h', round(x * scale *
            min(1, (len(samples)-i-1)/440))) for i, x in enumerate(samples)))


if __name__ == '__main__':
    render('gold_tick.wav', .19, [(0, 1320, 1, 29), (.029, 1976, .68, 33)])
    render('gold_finish.wav', .44, [(0, 1568, 1, 23), (.041, 1976, .8, 20),
                                    (.093, 2637, .58, 14), (.098, 1318, .44, 13)])
