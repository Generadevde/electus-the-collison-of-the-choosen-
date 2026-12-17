"""Texturas de acabamento da forja, feitas por ruído e que se repetem sem emenda: aço escovado, madeira, couro e manchas.
Uso: blender -b -P tools/blender/texturas_forja.py -- assets/electus/forja"""
import bpy, sys, os
import numpy as np
D = sys.argv[sys.argv.index('--') + 1]
N = 512
rng = np.random.default_rng(7)
fy, fx = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N, indexing='ij')


def ruido(sx, sy, p=1.0):
    """Ruído periódico; sx e sy são as frequências típicas em cada eixo."""
    r = np.sqrt((fx / sx) ** 2 + (fy / sy) ** 2)
    e = np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-r ** p)
    a = np.real(np.fft.ifft2(e))
    return (a - a.mean()) / a.std()


def norm(a, c=2.5):
    return np.clip(a / (2 * c) + .5, 0, 1)


def salvar(nome, a):
    im = bpy.data.images.new(nome, N, N, alpha=False, float_buffer=False)
    im.colorspace_settings.name = 'Non-Color'
    px = np.ones((N, N, 4), np.float32); px[..., :3] = a[..., None]
    im.pixels.foreach_set(px.ravel()); im.filepath_raw = os.path.join(os.path.abspath(D), nome + '.png'); im.file_format = 'PNG'; im.save()


manchas = norm(ruido(5, 5) * .6 + ruido(18, 18) * .35 + ruido(60, 60) * .25, 2.2)
salvar('manchas', manchas)
aco = ruido(140, 4) * .35 + ruido(200, 200) * .15
riscos = np.zeros((N, N))
for k in range(70):
    x, y = rng.integers(0, N, 2); a = rng.normal(.3, .5); c = rng.integers(20, 130); f = rng.uniform(.5, 1.6)
    for t in range(c):
        riscos[int(y + np.sin(a) * t) % N, int(x + np.cos(a) * t) % N] = f * min(t, c - t) / c * 2
salvar('aco', np.clip(norm(aco, 2.5) + riscos * .35, 0, 1))
onda = ruido(3, 2) * 5 + ruido(9, 3) * 1.2
yy = np.arange(N)[:, None] / N
veio = np.sin((yy * 14 * 2 * np.pi) + onda) * .5 + ruido(5, 60) * .25
salvar('madeira', norm(veio, 2.0))
P = rng.random((420, 2)) * N
gy, gx = np.mgrid[0:N, 0:N]
d1 = np.full((N, N), 1e9); d2 = d1.copy()
for px_, py_ in P:
    dx = np.abs(gx - px_); dy = np.abs(gy - py_); dx = np.minimum(dx, N - dx); dy = np.minimum(dy, N - dy)
    d = np.hypot(dx, dy); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
couro = np.clip((d2 - d1) / 9, 0, 1) ** .6 * .75 + norm(ruido(90, 90)) * .25
salvar('couro', couro)
