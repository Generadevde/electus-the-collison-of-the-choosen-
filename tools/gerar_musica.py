"""Compõe a trilha e os ambientes do jogo por síntese, sem gravação externa, e grava em OGG.
Cada tema tem três camadas do mesmo tamanho (base, combate, final), que tocam juntas e sincronizadas.
Uso: python3 tools/gerar_musica.py [pasta]   (precisa do ffmpeg)"""
from array import array
from pathlib import Path
import math, random, subprocess, sys, tempfile, wave

TX = 22050
BPM = 100
TEMPO = 60 / BPM
BARRAS = 16
N = int(BARRAS * 4 * TEMPO * TX)
PASTA = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / 'assets/electus/audio')
ACORDES = [(38, 'm'), (38, 'm'), (36, 'M'), (36, 'M'), (34, 'M'), (34, 'M'), (33, 'm'), (33, 'm'),
           (38, 'm'), (38, 'm'), (41, 'M'), (41, 'M'), (34, 'M'), (36, 'M'), (33, 'M'), (33, 'M')]
hz = lambda n: 440 * 2 ** ((n - 69) / 12)
terca = lambda t: 3 if t == 'm' else 4


class Faixa:
    """Mistura mono circular: a cauda de uma nota no fim volta ao começo, e o laço não tem emenda."""
    def __init__(self, n=N):
        self.a = array('d', bytes(8 * n)); self.n = n

    def por(self, t, amostras, vol=1.0):
        i = int(t * TX) % self.n
        a, n = self.a, self.n
        for x in amostras:
            a[i] += x * vol
            i += 1
            if i == n:
                i = 0

    def reverb(self, mix=0.3):
        """Quatro ecos realimentados, o bastante para dar sala."""
        seco = self.a
        molhado = array('d', bytes(8 * self.n))
        for atraso, g in ((1557, .77), (1277, .80), (1021, .74), (1871, .72)):
            b = array('d', bytes(8 * atraso)); k = 0; lp = 0.0
            for volta in range(2):   # a segunda passada já começa com a cauda do fim
                for i in range(self.n):
                    y = b[k]
                    lp += (y - lp) * .45
                    b[k] = seco[i] + lp * g
                    k = k + 1 if k + 1 < atraso else 0
                    if volta:
                        molhado[i] += y * .25
        for i in range(self.n):
            seco[i] += molhado[i] * mix

    def gravar(self, nome, pico=0.7, q=3):
        m = max(1e-6, max(abs(x) for x in self.a))
        pcm = array('h', (int(math.tanh(x / m * 1.3) / math.tanh(1.3) * pico * 32767) for x in self.a))
        with tempfile.TemporaryDirectory() as d:
            w = wave.open(d + '/a.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(TX); w.writeframes(pcm.tobytes()); w.close()
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', d + '/a.wav', '-c:a', 'libvorbis', '-q:a', str(q), str(PASTA / (nome + '.ogg'))], check=True)
        print(nome, round(self.n / TX, 2), 's')


def corda(n, dur, brilho=.5, semente=0):
    """Corda dedilhada (Karplus-Strong)."""
    r = random.Random(semente * 131 + n)
    p = max(2, int(TX / hz(n)))
    b = [r.uniform(-1, 1) for _ in range(p)]
    for _ in range(2):
        b = [(b[i] + b[i - 1]) * .5 for i in range(p)]
    out = array('d'); ant = 0.0; k = 0
    queda = .5 ** (1 / (dur * hz(n) * .5))
    for i in range(int(dur * 1.6 * TX)):
        v = b[k]
        b[k] = (v * brilho + (ant if i else v) * (1 - brilho)) * queda
        ant = v
        out.append(v)
        k = k + 1 if k + 1 < p else 0
    # O período inteiro desafina as notas agudas: relê com o passo que dá a frequência exata.
    passo = (p + 1 - brilho) / (TX / hz(n))
    fino = array('d'); x = 0.0
    while x < len(out) - 2:
        i = int(x); fino.append(out[i] + (out[i + 1] - out[i]) * (x - i)); x += passo
    out = fino
    f = int(.05 * TX)
    for i in range(f):
        out[-1 - i] *= i / f
    return out


def arco(n, dur, vol=1.0, harm=6, ataque=.35, vib=.004):
    """Cordas com arco ou coro: harmônicos decrescentes, vibrato e duas vozes levemente desafinadas."""
    m = int((dur + .5) * TX); out = array('d', bytes(8 * m))
    for desaf in (.997, 1.003):
        f = hz(n) * desaf; fase = random.random()
        for i in range(m):
            t = i / TX
            env = min(1, t / ataque) * min(1, max(0, (dur + .5 - t) / .5))
            fase += f * (1 + vib * math.sin(TAU * 5.1 * t)) / TX
            a = TAU * fase
            s = 0.0
            for h in range(1, harm + 1):
                s += math.sin(a * h) / (h ** 1.5)
            out[i] += s * env * vol * .4
    return out


TAU = math.tau


def tambor(f0=78, dur=.5, ruido=.25, sem=1):
    r = random.Random(sem); out = array('d'); lp = 0; fase = 0
    for i in range(int(dur * TX)):
        t = i / TX
        fase += (f0 * (1 + 1.4 * math.exp(-t * 32))) / TX
        lp += (r.uniform(-1, 1) - lp) * .3
        out.append(math.sin(TAU * fase) * math.exp(-t * 8.5) + lp * ruido * math.exp(-t * 38))
    return out


def chiado(dur=.08, filtro=.9, queda=55, sem=2):
    r = random.Random(sem); out = array('d'); lp = 0
    for i in range(int(dur * TX)):
        x = r.uniform(-1, 1); lp += (x - lp) * (1 - filtro)
        out.append((x - lp) * math.exp(-i / TX * queda))
    return out


def caixa(sem=3):
    a = chiado(.22, .5, 20, sem); b = tambor(185, .22, 0)
    return array('d', (x * .7 + y * .5 for x, y in zip(a, b)))


def serra(n, dur, corte=.2, ataque=.01, queda=3.0, desaf=.006, abre=0.0):
    """Sintetizador: duas serras, filtro passa-baixa de dois polos com envelope."""
    out = array('d'); f1, f2 = hz(n) * (1 - desaf) / TX, hz(n) * (1 + desaf) / TX
    a = b = 0.0; x = random.random(); y = random.random()
    for i in range(int(dur * TX)):
        t = i / TX
        x = (x + f1) % 1; y = (y + f2) % 1
        s = x + y - 1
        c = min(.9, corte + abre * math.exp(-t * 7))
        a += (s - a) * c; b += (a - b) * c
        out.append(b * min(1, t / ataque) * math.exp(-t * queda) * min(1, (dur - t) / .03))
    return out


def medieval():
    b = Faixa(); rng = random.Random(4)
    esc = [62, 64, 65, 67, 69, 71, 72, 74]
    for c, (r, t) in enumerate(ACORDES):
        t0 = c * 4 * TEMPO
        notas = [r + 12, r + 19, r + 24, r + 24 + terca(t), r + 31, r + 24 + terca(t), r + 24, r + 19]
        for i, n in enumerate(notas):
            b.por(t0 + i * TEMPO / 2 + rng.uniform(0, .012), corda(n, 1.3, .5, i), .5 if i % 4 else .7)
        if c % 2 == 0:
            b.por(t0, arco(r + 12, 8 * TEMPO, .10)); b.por(t0, arco(r + 19, 8 * TEMPO, .07))
    # Melodia de flauta, com respiros.
    frase = [(0, 74, 3), (3, 72, 1), (4, 69, 4), (8, 67, 2), (10, 69, 2), (12, 65, 4), (16, 62, 3), (19, 65, 1), (20, 69, 4), (24, 67, 2), (26, 64, 2), (28, 64, 4),
             (36, 74, 2), (38, 77, 2), (40, 76, 3), (43, 72, 1), (44, 72, 4), (48, 70, 2), (50, 74, 2), (52, 72, 4), (56, 73, 3), (59, 76, 1), (60, 69, 4)]
    for q, n, d in frase:
        b.por(q * TEMPO, arco(n, d * TEMPO * .85, .16, 2, .07, .007))
    b.reverb(.35); b.gravar('medieval_base')
    c2 = Faixa(); bumbo, cx, ch = tambor(), caixa(), chiado()
    for c, (r, t) in enumerate(ACORDES):
        t0 = c * 4 * TEMPO
        for q, v in ((0, 1), (1.5, .6), (2, .9), (3.5, .6)):
            c2.por(t0 + q * TEMPO, bumbo, v)
        for q in (1, 3):
            c2.por(t0 + q * TEMPO, cx, .35)
        for i in range(8):
            c2.por(t0 + i * TEMPO / 2, ch, .10 if i % 2 else .18)
            # Cordas graves em galope.
            for k, v in ((0, 1), (.25, .5)):
                c2.por(t0 + (i / 2 + k) * TEMPO, corda(r, .35, .35, i), .55 * v)
        if c % 4 == 3:
            for i in range(4):
                c2.por(t0 + (3 + i / 4) * TEMPO, tambor(110 - i * 8, .35), .6)
    c2.reverb(.18); c2.gravar('medieval_combate')
    f = Faixa(); grande = tambor(52, 1.0, .35, 9)
    for c, (r, t) in enumerate(ACORDES):
        t0 = c * 4 * TEMPO
        f.por(t0, grande, 1.1); f.por(t0 + 2.5 * TEMPO, grande, .7)
        if c % 2 == 0:
            for n in (r + 24, r + 24 + terca(t), r + 31, r + 36):
                f.por(t0, arco(n, 8 * TEMPO, .12, 8, .2))
        for i in range(16):
            f.por(t0 + i * TEMPO / 4, corda([r + 36, r + 43, r + 36 + terca(t), r + 43][i % 4], .25, .6, i), .22)
    f.reverb(.35); f.gravar('medieval_final')


def futurista():
    b = Faixa(); rng = random.Random(8)
    for c, (r, t) in enumerate(ACORDES):
        t0 = c * 4 * TEMPO
        if c % 2 == 0:
            for n in (r + 12, r + 19, r + 24 + terca(t), r + 26 if t == 'm' else r + 31):
                b.por(t0, serra(n, 8 * TEMPO, .035, 1.2, .12, .005), .55)
        arp = [0, 7, 12, 12 + terca(t), 19, 12 + terca(t), 12, 7]
        for i in range(16):
            if rng.random() < .8:
                b.por(t0 + i * TEMPO / 4, serra(r + 24 + arp[i % 8], .3, .06, .004, 11, .003, .25), .30 if i % 4 else .42)
        b.por(t0, serra(r, 3.6 * TEMPO, .05, .02, .9, .002), .9)
    b.reverb(.4); b.gravar('futurista_base')
    c2 = Faixa(); bumbo, cx, ch, ab = tambor(54, .32, .1, 5), caixa(6), chiado(.05, .95, 90), chiado(.2, .95, 18)
    for c, (r, t) in enumerate(ACORDES):
        t0 = c * 4 * TEMPO
        for q in range(4):
            c2.por(t0 + q * TEMPO, bumbo, 1.1)
            c2.por(t0 + (q + .5) * TEMPO, ab, .16)
        for q in (1, 3):
            c2.por(t0 + q * TEMPO, cx, .5)
        for i in range(16):
            c2.por(t0 + i * TEMPO / 4, ch, .12 if i % 2 else .2)
            if i % 4:
                c2.por(t0 + i * TEMPO / 4, serra(r + (12 if i % 8 == 7 else 0), .2, .05, .004, 9, .004, .35), .9)
    c2.reverb(.12); c2.gravar('futurista_combate')
    f = Faixa()
    for c, (r, t) in enumerate(ACORDES):
        t0 = c * 4 * TEMPO
        for i, n in enumerate([24, 31, 36, 24 + terca(t), 31, 36 + terca(t), 36, 31]):
            f.por(t0 + i * TEMPO / 2, serra(r + n, .5, .12, .006, 5, .008, .3), .5)
        for n in (12, 19, 24):
            f.por(t0, serra(r + n, 1.6 * TEMPO, .16, .01, 1.6, .012), .5)
        f.por(t0, tambor(44, 1.0, .5, 7), .9)
    f.reverb(.35); f.gravar('futurista_final')


def menu():
    b = Faixa()
    for c, (r, t) in enumerate(ACORDES):
        t0 = c * 4 * TEMPO
        if c % 2 == 0:
            for n in (r + 12, r + 19, r + 24, r + 24 + terca(t)):
                b.por(t0, arco(n, 8 * TEMPO, .10, 5, 1.2))
        for q, n in ((0, r + 24), (1.5, r + 31), (2.5, r + 36), (3, r + 36 + terca(t))):
            b.por(t0 + q * TEMPO, corda(n, 2.4, .5, c), .45)
    b.reverb(.6); b.gravar('menu')


def fechos():
    for nome, notas in (('vitoria', [(0, 62), (.18, 66), (.36, 69), (.54, 74), (.54, 78), (.54, 81)]), ('derrota', [(0, 65), (.35, 64), (.7, 60), (1.1, 57), (1.1, 53), (1.1, 50)])):
        f = Faixa(int(4.5 * TX))
        for t, n in notas:
            f.por(t, corda(n, 1.6, .5), .6)
            f.por(t, arco(n, 1.8 if t > .5 else .4, .14, 6, .05))
        f.por(notas[-1][0], tambor(60, 1.0, .3), .8)
        f.reverb(.4); f.gravar(nome)


def ambientes():
    r = random.Random(5); n = 24 * TX
    f = Faixa(n); lp = lp2 = 0.0
    dobra = 2 * TX
    s = array('d')
    for i in range(n + dobra):
        g = .5 + .3 * math.sin(TAU * 3 * i / n) + .2 * math.sin(TAU * 7 * i / n + 1)
        lp += (r.uniform(-1, 1) - lp) * (.02 + .03 * g); lp2 += (lp - lp2) * .2
        s.append(lp2 * g)
    for i in range(n):   # emenda com fusão
        k = i / dobra if i < dobra else 1
        f.a[i] = s[i] * k + (s[n + i] * (1 - k) if i < dobra else 0)
    for _ in range(9):   # pássaros ao longe
        t = r.uniform(0, 23); base = r.uniform(2300, 3400)
        for k in range(r.randint(2, 5)):
            f.por(t + k * .16, array('d', (math.sin(TAU * (base + 500 * math.sin(j / TX * 60)) * j / TX) * math.sin(math.pi * j / 1800) ** 2 for j in range(1800))), .012)
    f.gravar('ambiente_medieval', .5, 1)
    f = Faixa(n)
    for i in range(n):
        t = i / TX
        f.a[i] = sum(math.sin(TAU * round(h * 24) / 24 * t) * v for h, v in ((55, .5), (110.04, .22), (164.96, .1), (54.5, .3))) * (.8 + .2 * math.sin(TAU * t / 8))
        lp += (r.uniform(-1, 1) - lp) * .08
        f.a[i] += lp * .25
    for k in range(5):
        f.por(r.uniform(0, 23), array('d', (math.sin(TAU * 1180 * j / TX) * math.exp(-j / 1500) for j in range(6000))), .05)
    f.gravar('ambiente_futurista', .4, 1)


PASTA.mkdir(parents=True, exist_ok=True)
random.seed(1)
medieval(); futurista(); menu(); fechos(); ambientes()
