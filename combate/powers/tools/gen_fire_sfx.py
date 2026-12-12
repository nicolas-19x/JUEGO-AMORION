"""Sonidos sintetizados de «Erupción de Brasas» (sin servicios de pago).
charge.wav : zumbido grave que crece + crepitar que se acelera (0.7 s)
blast.wav  : golpe de aire + rugido de llama que avanza (1.1 s)
erupt.wav  : estampido grave + rugido + cola de chasquidos (2.6 s)
Uso: python3 gen_fire_sfx.py <carpeta_salida>
"""
import sys, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(7)


def lowpass(x, a):
    y = np.empty_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc); y[i] = acc
    return y


def env(n, attack, release, curve=2.0):
    t = np.linspace(0, 1, n)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    r = np.clip((1 - t) / max(release, 1e-4), 0, 1) ** curve
    return a * r


def crackle(n, rate_start, rate_end, gain=1.0):
    out = np.zeros(n)
    rates = np.linspace(rate_start, rate_end, n) / SR
    pos = np.nonzero(rng.random(n) < rates)[0]
    for p in pos:
        L = int(rng.integers(30, 260))
        burst = rng.standard_normal(L) * np.exp(-np.linspace(0, 7, L)) * rng.uniform(0.3, 1.0)
        out[p:p + L] += burst[: max(0, min(L, n - p))]
    # chasquidos agudos: derivada
    return np.diff(out, prepend=0) * gain


def roar(n, cutoff_a, cutoff_b):
    w = rng.standard_normal(n)
    a = np.linspace(cutoff_a, cutoff_b, n)
    y = np.empty(n); acc = 0.0; acc2 = 0.0
    for i in range(n):
        acc += a[i] * (w[i] - acc); acc2 += a[i] * (acc - acc2); y[i] = acc2
    return y / (np.abs(y).max() + 1e-9)


def boom(n, f0, f1, decay):
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 18)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-t * decay)


def save(path, x):
    x = x / (np.abs(x).max() + 1e-9) * 0.89
    s = (np.tanh(x * 1.3) / np.tanh(1.3) * 32000).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(s.tobytes())


out = sys.argv[1]
n = int(SR * 0.7)
t = np.arange(n) / SR
hum = np.sin(2 * np.pi * (55 + 40 * t / 0.7) * t) * 0.5 + np.sin(2 * np.pi * (110 + 90 * t / 0.7) * t) * 0.18
x = hum * env(n, 0.8, 0.08) + roar(n, 0.01, 0.08) * env(n, 0.9, 0.06) * 0.5 + crackle(n, 30, 260, 2.5) * env(n, 0.6, 0.05)
save(f"{out}/charge.wav", x)

n = int(SR * 1.1)
x = roar(n, 0.35, 0.03) * env(n, 0.01, 0.85, 2.5) * 0.9 + boom(n, 160, 45, 9) * 0.9 + crackle(n, 300, 40, 1.8) * env(n, 0.0, 0.9)
save(f"{out}/blast.wav", x)

n = int(SR * 2.6)
x = (boom(n, 120, 32, 3.2) * 1.1 + roar(n, 0.25, 0.015) * env(n, 0.005, 0.95, 1.6) * 0.8
     + crackle(n, 380, 8, 2.2) * env(n, 0.0, 0.98, 1.2))
save(f"{out}/erupt.wav", x)
print("ok")
