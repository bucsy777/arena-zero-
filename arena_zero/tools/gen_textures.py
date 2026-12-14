"""Procedural, seamless textures for Arena Zero. Run: python3 gen_textures.py ../textures"""
import os, sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "textures"
os.makedirs(OUT, exist_ok=True)
N = 512


def fnoise(n, beta, seed, ax=1.0, ay=1.0):
    """Seamless 1/f^beta noise in 0..1. ax/ay > 1 stretch features along that axis."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((n, n)))
    fy = np.fft.fftfreq(n)[:, None] * ay
    fx = np.fft.fftfreq(n)[None, :] * ax
    k = np.sqrt(fx ** 2 + fy ** 2)
    k[0, 0] = 1.0
    f = f / (k ** (beta / 2.0))
    f[0, 0] = 0
    o = np.real(np.fft.ifft2(f))
    return (o - o.min()) / (o.max() - o.min() + 1e-9)


def blur(a, r=1, passes=1):
    for _ in range(passes):
        for axis in (0, 1):
            acc = np.zeros_like(a)
            for d in range(-r, r + 1):
                acc += np.roll(a, d, axis)
            a = acc / (2 * r + 1)
    return a


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save_rgb(name, arr):
    img = (np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(img, "RGB").save(os.path.join(OUT, name), optimize=True)


def normal_map(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    nx, ny, nz = -dx, dy, np.ones_like(h)
    l = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
    return np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5


def cracks(n, seed, count=5, steps=170):
    r = np.random.default_rng(seed)
    m = np.zeros((n, n))
    for _ in range(count):
        x, y = r.uniform(0, n, 2)
        a = r.uniform(0, 2 * np.pi)
        for _ in range(steps):
            a += r.normal(0, 0.07)
            x += np.cos(a) * 1.5
            y += np.sin(a) * 1.5
            m[int(y) % n, int(x) % n] = 1
    return np.clip(blur(m, 1, 1) * 3.5, 0, 1) * 0.8


def concrete(n, seed, tone, joints=0, ties=False, crack_count=3):
    low = fnoise(n, 2.2, seed)
    mid = fnoise(n, 1.2, seed + 1)
    hi = fnoise(n, 0.3, seed + 2)
    v = tone + (low - 0.5) * 0.16 + (mid - 0.5) * 0.12 + (hi - 0.5) * 0.14
    stain = smooth(0.6, 0.85, fnoise(n, 2.6, seed + 3))
    v = v * (1 - 0.28 * stain)
    h = (mid * 0.5 + hi * 0.5) * 0.35
    yy, xx = np.mgrid[0:n, 0:n]
    j = np.zeros((n, n))
    if joints:
        dxj = np.minimum(xx % joints, joints - xx % joints)
        dyj = np.minimum(yy % joints, joints - yy % joints)
        j = np.maximum(np.clip(1 - dxj / 3.0, 0, 1), np.clip(1 - dyj / 3.0, 0, 1))
    if ties:
        rr = np.sqrt(((xx % 128) - 64.0) ** 2 + ((yy % 128) - 64.0) ** 2)
        hole = np.clip(1 - (rr - 5) / 2.0, 0, 1)
        j = np.maximum(j, hole)
    c = cracks(n, seed + 4, crack_count) if crack_count else 0
    j = np.clip(j + c * 0.7, 0, 1)
    v = v * (1 - 0.6 * j)
    h = h - j * 0.8
    rgb = np.stack([v * 1.0, v * 0.985, v * 0.94], -1)
    return rgb, h


def brick():
    n, bw, bh = N, 64, 32
    albedo = np.zeros((n, n, 3))
    albedo[:] = (0.62, 0.60, 0.55)
    h = np.zeros((n, n))
    r = np.random.default_rng(11)
    palette = [np.array(c) for c in [(0.55, 0.24, 0.17), (0.62, 0.30, 0.20), (0.48, 0.22, 0.16),
                                      (0.66, 0.40, 0.28), (0.50, 0.30, 0.22)]]
    for row in range(n // bh):
        off = bw // 2 if row % 2 else 0
        for col in range(n // bw):
            x0, y0 = col * bw + off, row * bh
            ys = np.arange(y0 + 2, y0 + bh - 1) % n
            xs = np.arange(x0 + 2, x0 + bw - 1) % n
            c = palette[r.integers(len(palette))] * r.uniform(0.85, 1.15)
            albedo[np.ix_(ys, xs)] = c
            h[np.ix_(ys, xs)] = 1.0
    grain = fnoise(n, 0.4, 21)
    blot = fnoise(n, 2.0, 22)
    dirt = smooth(0.55, 0.85, fnoise(n, 2.8, 23))
    albedo = albedo * (0.85 + 0.3 * grain)[..., None] * (0.9 + 0.2 * blot)[..., None]
    albedo = albedo * (1 - 0.2 * dirt)[..., None]
    return albedo, blur(h, 1, 2) + (grain - 0.5) * 0.15


def wood():
    n, ph = N, 64
    r = np.random.default_rng(5)
    grain = fnoise(n, 1.6, 31, ax=10.0)
    fine = fnoise(n, 1.0, 32, ax=6.0)
    albedo = np.zeros((n, n, 3))
    yy, xx = np.mgrid[0:n, 0:n]
    for p in range(n // ph):
        albedo[p * ph:(p + 1) * ph] = np.array([0.52, 0.36, 0.20]) * r.uniform(0.8, 1.15)
    shade = 0.72 + 0.55 * grain + np.sin(fine * 38) * 0.05
    albedo = albedo * shade[..., None]
    gy = yy % ph
    gap = np.clip(1 - np.minimum(gy, ph - gy) / 2.5, 0, 1)
    joint = np.zeros((n, n))
    nails = np.zeros((n, n))
    for p in range(n // ph):
        xj = int(r.integers(60, 450))
        joint[p * ph:(p + 1) * ph, xj:xj + 2] = 1
        for nx in (xj - 14, xj + 16):
            for ny in (p * ph + 14, p * ph + ph - 14):
                rr = np.sqrt((xx - nx) ** 2 + (yy - ny) ** 2)
                nails = np.maximum(nails, np.clip(1 - (rr - 3) / 1.5, 0, 1))
    dark = np.clip(gap + joint, 0, 1)
    albedo = albedo * (1 - 0.65 * dark)[..., None]
    albedo = albedo * (1 - nails)[..., None] + nails[..., None] * np.array([0.16, 0.16, 0.18])
    h = grain * 0.25 - dark * 0.8 + nails * 0.4
    return albedo, h


def corrugated():
    n, period = N, 32
    yy, xx = np.mgrid[0:n, 0:n]
    ridge = 0.5 + 0.5 * np.sin(xx / period * 2 * np.pi)
    scr = fnoise(n, 0.5, 41, ay=8.0)
    rust = smooth(0.62, 0.80, fnoise(n, 2.4, 42))
    base = (0.72 + 0.12 * ridge) * (0.88 + 0.24 * scr)
    rgb = np.stack([base * 0.97, base, base * 1.03], -1)
    rgb = rgb * (1 - rust)[..., None] + np.array([0.48, 0.24, 0.10]) * (0.8 + 0.3 * scr)[..., None] * rust[..., None]
    return rgb, ridge + (scr - 0.5) * 0.05 + rust * 0.05


def camo():
    n = 256
    yy, xx = np.mgrid[0:n, 0:n]
    a, b, c = fnoise(n, 2.4, 51), fnoise(n, 2.0, 52), fnoise(n, 2.8, 53)
    col = np.zeros((n, n, 3))
    col[:] = (0.28, 0.32, 0.17)
    col[a > 0.58] = (0.17, 0.22, 0.10)
    col[b > 0.62] = (0.34, 0.24, 0.14)
    col[c > 0.68] = (0.07, 0.08, 0.06)
    weave = 0.93 + 0.07 * np.sin(xx * np.pi / 2) * np.sin(yy * np.pi / 2)
    return col * (weave * (0.9 + 0.2 * fnoise(n, 0.4, 54)))[..., None]


def skin():
    n = 128
    v = 0.95 + 0.1 * fnoise(n, 1.5, 61)
    return np.stack([0.86 * v, 0.66 * v, 0.52 * v], -1)


def steel():
    n = 256
    g = fnoise(n, 1.2, 71, ax=10.0)
    s = fnoise(n, 0.3, 72)
    v = 0.20 + 0.12 * g + 0.04 * s
    return np.stack([v * 0.95, v * 0.98, v * 1.05], -1)


def fabric(tone):
    n = 128
    yy, xx = np.mgrid[0:n, 0:n]
    weave = 0.92 + 0.08 * np.sin(xx * np.pi / 2) * np.sin(yy * np.pi / 2)
    v = (0.9 + 0.2 * fnoise(n, 0.8, 81)) * weave
    return np.stack([tone[0] * v, tone[1] * v, tone[2] * v], -1)


rgb, h = concrete(N, 1, 0.45, joints=256)
save_rgb("floor.png", rgb); save_rgb("floor_n.png", normal_map(h, 6))
rgb, h = brick()
save_rgb("brick.png", rgb); save_rgb("brick_n.png", normal_map(h, 3))
rgb, h = wood()
save_rgb("wood.png", rgb); save_rgb("wood_n.png", normal_map(h, 6))
rgb, h = corrugated()
save_rgb("metal_corr.png", rgb); save_rgb("metal_corr_n.png", normal_map(h, 10))
rgb, h = concrete(N, 9, 0.55, joints=256, ties=True, crack_count=3)
save_rgb("concrete.png", rgb); save_rgb("concrete_n.png", normal_map(h, 6))
save_rgb("camo.png", camo())
save_rgb("skin.png", skin())
save_rgb("steel.png", steel())
save_rgb("fabric_dark.png", fabric((0.16, 0.17, 0.15)))
print("textures written to", OUT)
