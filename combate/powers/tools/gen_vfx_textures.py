"""Texturas base de los efectos de poderes (sin servicios de pago).

Todas repetibles (ruido periódico por FFT) y pequeñas (256 px) para móvil:
  noise_fbm.png     R,G,B = tres ruidos fBm independientes (fuego, erosión, deformación)
  noise_cells.png   R = bordes de celdas de Voronoi (grietas), G = distancia al centro
  ember.png         punto suave con núcleo (brasas, chispas)
  smoke.png         bocanada de humo con borde irregular (A = densidad, RGB = sombreado falso)
  flame_card.png    lengua de fuego vertical (A = forma)
Uso: python3 powers/tools/gen_vfx_textures.py powers/shared/textures
"""
import sys
import numpy as np
from PIL import Image

N = 256


def fbm(beta, seed, n=N):
    r = np.random.default_rng(seed)
    w = r.standard_normal((n, n))
    f = np.fft.fftfreq(n)
    fx, fy = np.meshgrid(f, f)
    k = np.sqrt(fx ** 2 + fy ** 2)
    k[0, 0] = 1
    spec = np.fft.fft2(w) / k ** beta
    spec[0, 0] = 0
    out = np.real(np.fft.ifft2(spec))
    out -= out.min()
    return out / out.max()


def cells(count, seed, n=N):
    r = np.random.default_rng(seed)
    pts = r.uniform(0, n, (count, 2))
    yy, xx = np.mgrid[0:n, 0:n]
    d = []
    for px, py in pts:
        dx = (xx - px + n / 2) % n - n / 2
        dy = (yy - py + n / 2) % n - n / 2
        d.append(np.sqrt(dx ** 2 + dy ** 2))
    d = np.sort(np.stack(d), axis=0)
    edge = 1.0 - np.clip((d[1] - d[0]) / 6.0, 0, 1)        # 1 en el borde entre celdas
    center = np.clip(d[0] / (n / np.sqrt(count)), 0, 1)
    return edge, center


def save(arr, path, mode):
    Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), mode).save(path, optimize=True)
    print("escrito", path)


def main(out):
    a, b, c = fbm(1.4, 1), fbm(1.9, 2), fbm(1.1, 3)
    save(np.dstack([a, b, c]), f"{out}/noise_fbm.png", "RGB")

    edge, center = cells(42, 4)
    warp = fbm(1.6, 5)
    edge = np.clip(edge * (0.6 + 0.6 * warp), 0, 1)
    save(np.dstack([edge, center, warp]), f"{out}/noise_cells.png", "RGB")

    yy, xx = np.mgrid[0:64, 0:64]
    rr = np.sqrt((xx - 31.5) ** 2 + (yy - 31.5) ** 2) / 31.5
    core = np.exp(-(rr ** 2) * 18)
    halo = np.clip(1 - rr, 0, 1) ** 2.2
    em = np.clip(core + halo * 0.55, 0, 1)
    save(np.dstack([np.ones_like(em), np.ones_like(em), np.ones_like(em), em]), f"{out}/ember.png", "RGBA")

    n = 128
    yy, xx = np.mgrid[0:n, 0:n]
    rr = np.sqrt((xx - 63.5) ** 2 + (yy - 63.5) ** 2) / 63.5
    nz = fbm(1.5, 6, n)
    dens = np.clip((1 - rr) * 1.6 - 0.35 + (nz - 0.5) * 0.9, 0, 1) ** 1.3
    shade = np.clip(0.55 + (63.5 - yy) / 63.5 * 0.3 + (nz - 0.5) * 0.4, 0, 1)   # luz desde arriba
    save(np.dstack([shade, shade, shade, dens]), f"{out}/smoke.png", "RGBA")

    w, h = 64, 128
    yy, xx = np.mgrid[0:h, 0:w]
    v = yy / (h - 1)                      # 0 arriba (punta), 1 abajo (base)
    half = 0.08 + 0.38 * np.sin(np.clip(v, 0, 1) * np.pi * 0.85) ** 0.9
    x = np.abs(xx - (w - 1) / 2) / ((w - 1) / 2)
    nz = fbm(1.3, 7, 128)[:, :64]
    shape = np.clip((half + (nz - 0.5) * 0.25 - x) / 0.12, 0, 1)
    save(np.dstack([np.ones_like(shape)] * 3 + [shape]), f"{out}/flame_card.png", "RGBA")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "powers/shared/textures")
