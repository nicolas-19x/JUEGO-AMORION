"""Textura de suelo de cantera (tierra con grava), sin servicios de pago.

Salida, en el formato que pide Terrain3D:
  dirt_alb_ht.png   RGB = color, A = altura
  dirt_nrm_rgh.png  RGB = normal (OpenGL, +Y), A = rugosidad
Son repetibles (ruido periódico por FFT). Uso:
  python3 tools/gen_quarry_tex.py assets/stages/cantera
"""
import sys
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(42)


def fractal(beta, seed):
    r = np.random.default_rng(seed)
    w = r.standard_normal((N, N))
    f = np.fft.fftfreq(N)
    fx, fy = np.meshgrid(f, f)
    k = np.sqrt(fx ** 2 + fy ** 2)
    k[0, 0] = 1
    spec = np.fft.fft2(w) / k ** beta
    spec[0, 0] = 0
    out = np.real(np.fft.ifft2(spec))
    out -= out.min()
    return out / out.max()


def pebbles(count, rmin, rmax, seed):
    """Piedrecitas redondeadas en un mapa periódico: altura y tono por piedra."""
    r = np.random.default_rng(seed)
    h = np.zeros((N, N))
    tone = np.zeros((N, N))
    yy, xx = np.mgrid[0:N, 0:N]
    for _ in range(count):
        cx, cy = r.uniform(0, N, 2)
        rad = r.uniform(rmin, rmax)
        sq = r.uniform(0.6, 1.0)
        ang = r.uniform(0, np.pi)
        dx = (xx - cx + N / 2) % N - N / 2
        dy = (yy - cy + N / 2) % N - N / 2
        u = dx * np.cos(ang) + dy * np.sin(ang)
        v = (-dx * np.sin(ang) + dy * np.cos(ang)) / sq
        d = np.sqrt(u ** 2 + v ** 2) / rad
        bump = np.clip(1 - d ** 2, 0, 1) ** 0.6
        m = bump > h
        h = np.where(m, bump, h)
        tone = np.where(m, r.uniform(-1, 1), tone)
    return h, tone


def main(out):
    base = fractal(1.6, 1)
    fine = fractal(0.9, 2)
    big, big_t = pebbles(90, 5, 10, 3)
    small, small_t = pebbles(1400, 1.2, 3.2, 4)
    height = 0.6 * base + 0.12 * fine + 0.3 * big + 0.15 * small
    height = (height - height.min()) / (height.max() - height.min())
    # color: tierra ocre polvorienta, piedras más claras o grises
    dirt = np.array([0.58, 0.47, 0.36])
    dark = np.array([0.40, 0.31, 0.24])
    stone_light = np.array([0.63, 0.56, 0.47])
    stone_grey = np.array([0.50, 0.45, 0.40])
    t = base[..., None]
    col = dirt * (1 - t) * 0.9 + dark * t * 0.6 + dirt * 0.25
    col = col * (0.85 + 0.3 * fine[..., None])
    for hmap, tmap in ((big, big_t), (small, small_t)):
        w = (np.clip(hmap * 2, 0, 1) * 0.65)[..., None]
        st = np.where(tmap[..., None] > 0, stone_light, stone_grey) * (0.85 + 0.25 * np.abs(tmap[..., None]))
        st = st * (0.8 + 0.25 * hmap[..., None])
        col = col * (1 - w) + st * w
    # oclusión en las juntas entre piedras
    col *= (0.88 + 0.12 * np.clip(height * 1.6, 0, 1))[..., None]
    alb = np.dstack([np.clip(col, 0, 1), height])
    Image.fromarray((alb * 255).astype(np.uint8), "RGBA").save(f"{out}/dirt_alb_ht.png", optimize=True)
    # normal (OpenGL) a partir de la altura, periódica
    s = 2.2
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * s
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * s
    n = np.dstack([-gx, gy, np.ones_like(gx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    rough = 0.82 + 0.15 * (1 - np.clip(big * 2 + small, 0, 1))
    nrm = np.dstack([n * 0.5 + 0.5, rough])
    Image.fromarray((np.clip(nrm, 0, 1) * 255).astype(np.uint8), "RGBA").save(f"{out}/dirt_nrm_rgh.png", optimize=True)
    print("escrito", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/stages/cantera")
