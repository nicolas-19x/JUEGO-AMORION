"""Sonidos sintetizados de «Pulso Prismático» (Nico), sin servicios de pago.
charge.wav  : silbido ascendente afinado + tics cristalinos que se aceleran (0.4 s)
release.wav : chasquido eléctrico + barrido descendente (0.5 s)
impact.wav  : golpe seco + vidrio que estalla en cascada + cola brillante (1.4 s)
Uso: python3 gen_pulse_sfx.py <carpeta_salida>
"""
import sys, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(11)


def env(n, attack, release, curve=2.0):
    t = np.linspace(0, 1, n)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    r = np.clip((1 - t) / max(release, 1e-4), 0, 1) ** curve
    return a * r


def chirp(n, f0, f1, shape=1.0):
    k = np.linspace(0, 1, n) ** shape
    f = f0 + (f1 - f0) * k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def tink(f, dur, decay):
    """campanita de cristal: parciales inarmónicos que decaen rápido"""
    n = int(SR * dur); t = np.arange(n) / SR
    y = np.zeros(n)
    for ratio, g in ((1.0, 1.0), (2.76, 0.55), (5.4, 0.3), (8.9, 0.15)):
        y += np.sin(2 * np.pi * f * ratio * t + rng.uniform(0, 6)) * g * np.exp(-t * decay * (1 + ratio * 0.3))
    return y


def scatter(n, count, fmin, fmax, start=0.0, spread=1.0, gain=1.0, decay=40):
    out = np.zeros(n)
    for _ in range(count):
        p = int(n * (start + spread * rng.random() ** 1.8))
        s = tink(rng.uniform(fmin, fmax), 0.25, decay) * rng.uniform(0.3, 1.0) * gain
        L = min(len(s), n - p)
        if L > 0:
            out[p:p + L] += s[:L]
    return out


def noise_hp(n):
    w = rng.standard_normal(n)
    return np.diff(w, prepend=0) * 0.5


def boom(n, f0, f1, decay):
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * decay)


def save(path, x):
    x = x / (np.abs(x).max() + 1e-9) * 0.89
    s = (np.tanh(x * 1.3) / np.tanh(1.3) * 32000).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(s.tobytes())


out = sys.argv[1]

n = int(SR * 0.42)
whine = chirp(n, 420, 1650, 1.6) * 0.35 + chirp(n, 840, 3300, 1.6) * 0.12
ticks = np.zeros(n)
for i, tt in enumerate(np.cumsum(np.linspace(0.07, 0.025, 9))):
    p = int(tt * SR)
    if p < n:
        s = tink(1800 + i * 160, 0.08, 70) * 0.5
        L = min(len(s), n - p); ticks[p:p + L] += s[:L]
x = whine * env(n, 0.85, 0.06) + ticks + noise_hp(n) * env(n, 0.9, 0.05) * 0.08
save(f"{out}/charge.wav", x)

n = int(SR * 0.5)
t = np.arange(n) / SR
zap = noise_hp(n) * np.exp(-t * 35) * 0.9
sweep = chirp(n, 2600, 180, 0.4) * np.exp(-t * 9) * 0.6
sub = boom(n, 220, 70, 14) * 0.7
x = zap + sweep + sub + scatter(n, 6, 2500, 4500, 0.0, 0.15, 0.4, 60)
save(f"{out}/release.wav", x)

n = int(SR * 1.4)
t = np.arange(n) / SR
thud = boom(n, 180, 42, 7) * 1.1
crack = noise_hp(n) * np.exp(-t * 28) * 1.0
glass = scatter(n, 46, 1400, 6200, 0.0, 0.55, 0.7, 22)
shimmer = (chirp(n, 3200, 2400) * 0.12 + chirp(n, 4700, 3900) * 0.08) * np.exp(-t * 3.0) * env(n, 0.03, 1.0, 1)
x = thud + crack + glass + shimmer
save(f"{out}/impact.wav", x)
print("ok")
