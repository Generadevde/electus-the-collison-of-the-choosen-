"""Sons do clima por síntese, sem gravação externa: chuva e vento em laço, e trovão.
Uso: python3 tools/gerar_sons_clima.py   (precisa do ffmpeg)"""
from array import array
from pathlib import Path
import math, random, subprocess, tempfile, wave

TX = 22050
PASTA = Path(__file__).resolve().parent.parent / 'assets/electus/audio'
R = random.Random(12)


def gravar(a, nome, pico):
    m = max(abs(x) for x in a)
    pcm = array('h', (int(x / m * pico * 32767) for x in a))
    with tempfile.TemporaryDirectory() as d:
        w = wave.open(d + '/a.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(TX); w.writeframes(pcm.tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', d + '/a.wav', '-c:a', 'libvorbis', '-q:a', '2', str(PASTA / (nome + '.ogg'))], check=True)
    print(nome, round(len(a) / TX, 1), 's')


def laco(a, cauda):
    """Mistura a sobra do fim no começo, para o laço não ter emenda."""
    n = len(a) - cauda
    for i in range(cauda):
        k = i / cauda
        a[i] = a[i] * math.sqrt(k) + a[n + i] * math.sqrt(1 - k)
    return a[:n]


def chuva():
    n = 11 * TX
    a, lp, hp = [0.0] * n, 0.0, 0.0
    for i in range(n):
        x = R.uniform(-1, 1)
        lp += (x - lp) * .42; hp += (lp - hp) * .06
        a[i] = (lp - hp) * .5
    for _ in range(1500):  # pingos perto
        i, f, v = R.randrange(n - 900), R.uniform(1400, 4200), R.uniform(.05, .35)
        for k in range(500):
            a[i + k] += math.sin(k / TX * f * math.tau) * math.exp(-k / 90) * v
    gravar(laco(a, TX), 'chuva', .6)


def vento():
    n = 15 * TX
    a, b1, b2 = [0.0] * n, 0.0, 0.0
    for i in range(n):
        t = i / TX
        forca = .55 + .3 * math.sin(t * math.tau / 7) + .15 * math.sin(t * math.tau / 3.5 + 1)
        c = .015 + .05 * forca
        x = R.uniform(-1, 1)
        b1 += (x - b1) * c; b2 += (b1 - b2) * c
        a[i] = (b1 - b2 * .6) * forca
    gravar(laco(a, TX), 'vento', .6)


def trovao():
    n = 5 * TX
    a, b1, b2 = [0.0] * n, 0.0, 0.0
    golpes = [(0, 1), (.18, .7), (.5, .8), (1.1, .5), (1.7, .35)]
    for i in range(n):
        t = i / TX
        e = sum(v * math.exp(-(t - s) * 2.2) * min((t - s) * 60, 1) for s, v in golpes if t >= s)
        c = .02 + .25 * math.exp(-t * 4)
        x = R.uniform(-1, 1)
        b1 += (x - b1) * c; b2 += (b1 - b2) * .5
        a[i] = b2 * e * min(1, (5 - t))
    gravar(a, 'trovao', .85)


chuva(); vento(); trovao()
