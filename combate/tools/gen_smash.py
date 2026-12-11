"""Sintetiza los sonidos de rotura de objetos (sin servicios de pago).

  smash_wood_0..2.wav  caja que revienta: crujido seco + astillas + golpe grave
  smash_clay_0..2.wav  tinaja que se hace añicos: chasquido + tintineo de tiestos
  thud_0..1.wav        objeto pesado que cae o rueda (barril, cubo)

Uso:  python3 tools/gen_smash.py assets/audio
Solo usa numpy y la biblioteca estándar.
"""
import sys
import wave
import numpy as np

SR = 44100


def env(n, attack, decay):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t / decay)


def lowpass(x, cut):
    # filtro de un polo, ida y vuelta: suave y sin desfase
    a = np.exp(-2 * np.pi * cut / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    acc = 0.0
    for i in range(len(y) - 1, -1, -1):
        acc = (1 - a) * y[i] + a * acc
        y[i] = acc
    return y


def bandnoise(rng, n, lo, hi):
    w = rng.standard_normal(n)
    return lowpass(w, hi) - lowpass(w, lo)


def place(buf, snd, at):
    i = int(at * SR)
    j = min(len(buf), i + len(snd))
    buf[i:j] += snd[: j - i]


def wood(seed):
    rng = np.random.default_rng(seed)
    n = int(SR * 1.1)
    out = np.zeros(n)
    # golpe grave del cuerpo de la caja
    t = np.arange(int(SR * 0.35)) / SR
    f = 95 + rng.uniform(-10, 10)
    out[: len(t)] += np.sin(2 * np.pi * f * t * (1 - t * 0.6)) * env(len(t), 0.002, 0.07) * 0.9
    # crujido principal: ruido medio con resonancias de tabla
    m = int(SR * 0.25)
    crack = bandnoise(rng, m, 300, 3200) * env(m, 0.001, 0.04)
    for fr in rng.uniform(380, 900, 3):
        tt = np.arange(m) / SR
        crack += np.sin(2 * np.pi * fr * tt) * env(m, 0.001, 0.05) * 0.25
    place(out, crack * 1.4, 0.0)
    # astillas: chasquidos cortos que siguen
    for _ in range(rng.integers(9, 15)):
        at = rng.uniform(0.02, 0.5) ** 1.4
        k = int(SR * rng.uniform(0.01, 0.04))
        s = bandnoise(rng, k, 900, 6000) * env(k, 0.0005, 0.008) * rng.uniform(0.2, 0.7)
        place(out, s, at)
    # tablas que caen al suelo
    for _ in range(rng.integers(3, 6)):
        at = rng.uniform(0.25, 0.85)
        k = int(SR * 0.12)
        tt = np.arange(k) / SR
        s = (np.sin(2 * np.pi * rng.uniform(160, 320) * tt) * 0.6 + bandnoise(rng, k, 200, 1500)) * env(k, 0.001, 0.025)
        place(out, s * rng.uniform(0.15, 0.4), at)
    return out


def clay(seed):
    rng = np.random.default_rng(seed)
    n = int(SR * 1.2)
    out = np.zeros(n)
    t = np.arange(int(SR * 0.2)) / SR
    out[: len(t)] += np.sin(2 * np.pi * (140 + rng.uniform(-15, 15)) * t) * env(len(t), 0.001, 0.04) * 0.6
    m = int(SR * 0.18)
    place(out, bandnoise(rng, m, 800, 7000) * env(m, 0.0005, 0.03) * 1.5, 0.0)
    # tiestos: tintineos con parciales inarmónicos
    for _ in range(rng.integers(14, 22)):
        at = rng.uniform(0.0, 0.9) ** 1.6
        k = int(SR * 0.09)
        tt = np.arange(k) / SR
        f0 = rng.uniform(1400, 4200)
        s = sum(np.sin(2 * np.pi * f0 * r * tt) / (i + 1) for i, r in enumerate((1, 2.31, 3.87)))
        place(out, s * env(k, 0.0003, rng.uniform(0.008, 0.025)) * rng.uniform(0.08, 0.35), at)
    return out


def thud(seed):
    rng = np.random.default_rng(seed)
    n = int(SR * 0.6)
    out = np.zeros(n)
    t = np.arange(n) / SR
    f = 70 + rng.uniform(-8, 8)
    out += np.sin(2 * np.pi * f * t) * env(n, 0.002, 0.09)
    out += bandnoise(rng, n, 120, 900) * env(n, 0.001, 0.03) * 0.8
    return out


def save(path, x):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.89
    fade = int(SR * 0.02)
    x[-fade:] *= np.linspace(1, 0, fade)
    pcm = (x * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("escrito", path)


if __name__ == "__main__":
    d = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
    for i in range(3):
        save(f"{d}/smash_wood_{i}.wav", wood(10 + i))
        save(f"{d}/smash_clay_{i}.wav", clay(20 + i))
    for i in range(2):
        save(f"{d}/thud_{i}.wav", thud(30 + i))
