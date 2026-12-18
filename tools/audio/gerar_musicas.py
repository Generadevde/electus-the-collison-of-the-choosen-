"""Compõe e grava a trilha do jogo por síntese, sem gravação externa: estéreo, 44,1 kHz, em laço sem emenda.
    blender -b --python tools/audio/gerar_musicas.py [-- pasta [faixa ...]]
Cada tema de partida tem três camadas do mesmo tamanho (base, combate, final) que tocam juntas e sincronizadas."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from sint import *

NOMES = {'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11}


def midi(nome):
    """'d4', 'f#5', 'bb3' -> número MIDI."""
    n = NOMES[nome[0]]; i = 1
    while nome[i] in '#b':
        n += 1 if nome[i] == '#' else -1; i += 1
    return n + 12 * (int(nome[i:]) + 1)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def frase(texto):
    """'a4:1.5 d5:.5 -:1' -> [(tempo, midi ou None, duração)] em tempos."""
    t = 0.0; l = []
    for p in texto.split():
        nome, d = p.split(':'); d = float(d)
        if nome != '-':
            l.append((t, midi(nome), d))
        t += d
    return l


ACORDES = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 7, 10), 'm7': (0, 3, 7, 10), 'sus': (0, 5, 7), 'maj7': (0, 4, 7, 11)}


def acorde(nome):
    """'Dm', 'Bb', 'F#m7' -> (classe da fundamental, intervalos)."""
    i = 2 if len(nome) > 1 and nome[1] in '#b' else 1
    f = NOMES[nome[0].lower()] + (1 if nome[1:i] == '#' else -1 if nome[1:i] == 'b' else 0)
    return f % 12, ACORDES[nome[i:]]


def notas_do(nome, grave=48, quantas=4):
    """Notas do acorde a partir de `grave`, subindo."""
    f, ints = acorde(nome)
    base = grave + (f - grave) % 12
    l = []; o = 0
    while len(l) < quantas:
        for i in ints:
            if len(l) < quantas:
                l.append(base + i + o)
        o += 12
    return l


# ---------------------------------------------------------------- instrumentos (devolvem vetor mono)

def cordas(f, d, vel=1.0, ataque=.22, solta=.45, brilho=1.0, sem=0):
    """Naipe de cordas: várias serras desafinadas, com vibrato que demora a entrar."""
    r = rng(sem); n = n_de(d + solta); t = np.arange(n) / SR; y = np.zeros(n)
    for k in range(6):
        vib = 1 + .004 * np.sin(TAU * r.uniform(4.6, 5.9) * t + r.uniform(0, TAU)) * np.minimum(t / .5, 1)
        y += serra(f * (1 + r.uniform(-.007, .007)) * vib, harm=int(min(28, 9000 / f)))
    y = filtro(y, f * .6, min(1500 + 5200 * brilho * vel, 11000), .7)
    env = np.minimum(t / ataque, 1) ** 1.3 * np.where(t < d, 1.0, np.exp(-(t - d) / solta * 4.5))
    return y * env * vel / 6


def curtas(f, d=.16, vel=1.0, sem=0):
    """Cordas em golpe curto (staccato) ou beliscadas."""
    return cordas(f, d, vel, .012, .12, 1.3, sem) * 1.3


def pizz(f, vel=1.0, sem=0):
    y = dedilhada(f, .5, .35, sem, .985) * decai(.5, 7, .002)
    return filtro(y, f * .7, 3200) * vel


def alaude(f, d=1.2, vel=1.0, sem=0, brilho=.55):
    y = dedilhada(f, d, brilho, sem, .9965) * decai(d, 1.6 / d + .6, .001)
    corpo = filtro(y, 110, 420) * .5      # a caixa do instrumento
    return (y + corpo) * vel * 1.1


def harpa(f, d=2.0, vel=1.0, sem=0):
    y = dedilhada(f, d, .6, sem, .9985) * decai(d, 1.1, .002)
    return (y + seno(f, d) * decai(d, 2.2) * .3) * vel * 1.0


def flauta(f, d, vel=1.0, sem=0):
    r = rng(sem); n = n_de(d + .12); t = np.arange(n) / SR
    sobe = 1 - .012 * np.exp(-t / .045)                    # ataca um tico abaixo
    vib = 1 + .006 * np.sin(TAU * 5.1 * t + r.uniform(0, TAU)) * np.clip((t - .18) / .3, 0, 1)
    ff = f * sobe * vib
    y = seno(ff) + seno(ff * 2) * .3 + seno(ff * 3) * .16 + seno(ff * 4) * .07 + seno(ff * 5) * .04
    sopro = filtro(r.uniform(-1, 1, n), f * 1.5, 9000) * (.16 + .3 * np.exp(-t / .05))
    env = np.minimum(t / .055, 1) * np.where(t < d, 1.0, np.exp(-(t - d) / .05)) * (1 + .12 * np.sin(TAU * 5.1 * t) * np.clip((t - .2) / .3, 0, 1))
    return (y + sopro) * env * vel * .36


def trompa(f, d, vel=1.0, sem=0, ataque=.07):
    """Metal: o timbre abre junto com o volume."""
    r = rng(sem); n = n_de(d + .25); t = np.arange(n) / SR
    y = np.zeros(n)
    for k in range(3):
        y += serra(f * (1 + r.uniform(-.004, .004)) * (1 + .003 * np.sin(TAU * 5 * t + k)), harm=int(min(26, 8000 / f)))
    env = np.minimum(t / ataque, 1) * np.where(t < d, 1 - .25 * np.minimum(t / max(d, .01), 1), .75 * np.exp(-(t - d) / .12))
    escuro = filtro(y, f * .7, f * 3.2, .7); claro = filtro(y, f * .7, min(f * 10, 8000), .8)
    abre = np.clip(env * vel * 1.2, 0, 1) ** 1.5
    return (escuro * (1 - abre) + claro * abre) * env * vel / 3 * 1.2


def coro(f, d, vel=1.0, sem=0, vogal='a'):
    r = rng(sem); n = n_de(d + .6); t = np.arange(n) / SR; y = np.zeros(n)
    for k in range(5):
        vib = 1 + .006 * np.sin(TAU * r.uniform(4.5, 6) * t + r.uniform(0, TAU))
        y += serra(f * (1 + r.uniform(-.008, .008)) * vib, harm=int(min(30, 9000 / f)))
    f1, f2, f3 = {'a': (780, 1180, 2700), 'o': (500, 880, 2600), 'u': (350, 700, 2500)}[vogal]
    y = filtro(y, f1 * .8, f1 * 1.25, .35) + filtro(y, f2 * .88, f2 * 1.14, .3) * .55 + filtro(y, f3 * .9, f3 * 1.1, .3) * .2 + filtro(r.uniform(-1, 1, n), 2500, 6000) * .05
    env = np.minimum(t / .3, 1) ** 1.4 * np.where(t < d, 1.0, np.exp(-(t - d) / .5 * 4))
    return y * env * vel / 5 * 1.6


def sino(f, d=2.0, vel=1.0, sem=0):
    return modos([(f, 1, 2.2), (f * 2.0, .45, 3.2), (f * 2.76, .3, 4.5), (f * 5.4, .16, 7), (f * 8.93, .06, 10)], d, sem) * vel * .5


def piano_el(f, d, vel=1.0, sem=0):
    """Piano elétrico (FM)."""
    n = n_de(d + .3); t = np.arange(n) / SR
    y = np.sin(TAU * f * t + (1.6 * vel) * np.exp(-t * 5) * np.sin(TAU * f * 14 * t) * .25 + 1.1 * np.exp(-t * 2.2) * np.sin(TAU * f * t))
    env = np.minimum(t / .004, 1) * np.exp(-t * 1.5) * np.where(t < d, 1.0, np.exp(-(t - d) / .08))
    return y * env * vel * .5 * (1 + .1 * np.sin(TAU * 4.2 * t))


def guitarra(f, d, vel=1.0, sem=0, abafa=False, suja=0.0):
    y = dedilhada(f, d + .1, .15 if abafa else .75, sem, .96 if abafa else .9975) * decai(d + .1, (16 if abafa else 1.4), .001)
    if suja > 0:
        y = satura(filtro(y, 90, 5000) * (2 + suja * 14), 1.0)
        y = filtro(y, 110, 4800, .5)            # caixa de som
    return y * vel * (.5 if suja else .8) * np.where(np.arange(len(y)) / SR < d, 1.0, np.exp(-(np.arange(len(y)) / SR - d) / .03))


def baixo(f, d, vel=1.0, sem=0, dedo=True):
    n = n_de(d + .08); t = np.arange(n) / SR
    y = seno(f, d + .08) * 1.0 + filtro(serra(f, d + .08, 16), f * .8, 520 + 900 * vel) * .7
    if dedo:
        y += filtro(rng(sem).uniform(-1, 1, n), 700, 2600) * np.exp(-t * 90) * .25
    env = np.minimum(t / .006, 1) * (.55 + .45 * np.exp(-t * 6)) * np.where(t < d, 1.0, np.exp(-(t - d) / .03))
    return y * env * vel * .6


def baixo_sint(f, d, vel=1.0, sem=0, abre=1.0):
    n = n_de(d + .05); t = np.arange(n) / SR
    cru = serra(f, d + .05, 30) + quadrada(f * .5, d + .05, 12) * .6
    fechado = filtro(cru, 30, 240, .6); aberto = filtro(cru, 30, 900 + 1800 * abre, .6)
    e = np.exp(-t * 14)
    env = np.minimum(t / .004, 1) * np.where(t < d, 1.0, np.exp(-(t - d) / .02))
    return (fechado * (1 - e) + aberto * e + seno(f, d + .05) * .5) * env * vel * .5


def almofada(f, d, vel=1.0, sem=0, brilho=.5, ataque=.6, solta=1.0):
    """Sintetizador de fundo: sete serras bem abertas."""
    r = rng(sem); n = n_de(d + solta); t = np.arange(n) / SR; y = np.zeros(n)
    for k in range(7):
        y += serra(f * 2 ** (r.uniform(-14, 14) / 1200) * (1 + .002 * np.sin(TAU * r.uniform(.2, .7) * t + k)), harm=int(min(30, 10000 / f)))
    y = filtro(y, f * .5, 900 + 7000 * brilho, .8)
    env = np.minimum(t / ataque, 1) ** 1.5 * np.where(t < d, 1.0, np.exp(-(t - d) / solta * 4))
    return y * env * vel / 7 * 1.3


def pluque(f, d=.3, vel=1.0, sem=0, onda='q', brilho=1.0):
    """Nota curta de sintetizador, com o filtro fechando."""
    n = n_de(d + .1); t = np.arange(n) / SR
    cru = (quadrada(f, d + .1, 22, .35) if onda == 'q' else serra(f, d + .1, 26)) + seno(f * 2.005, d + .1) * .15
    e = np.exp(-t * 16)
    y = filtro(cru, f * .7, 700, .6) * (1 - e) + filtro(cru, f * .7, 1500 + 5500 * brilho, .6) * e
    return y * np.minimum(t / .003, 1) * np.exp(-t * (4.5 / d)) * vel * .45


def solo(f, d, vel=1.0, sem=0, de=None):
    """Voz principal de sintetizador; `de` = nota de onde escorrega."""
    r = rng(sem); n = n_de(d + .25); t = np.arange(n) / SR
    ff = f * (1 + .006 * np.sin(TAU * 5.6 * t) * np.clip((t - .15) / .25, 0, 1))
    if de:
        ff = ff * (de / f) ** np.exp(-t / .035)
    y = serra(ff, harm=28) + serra(ff * 1.007, harm=28) * .7 + quadrada(ff * .5, harm=10) * .3
    y = filtro(y, f * .8, 8000, .7)
    env = np.minimum(t / .015, 1) * np.where(t < d, 1.0, np.exp(-(t - d) / .09))
    return y * env * vel * .28


# percussão
def bumbo(vel=1.0, f0=110, f1=44, d=.32, clique=.5, sem=0):
    t = tempo(d)
    y = seno(rampa_exp(f0, f1, d, .35)) * np.exp(-t * 11) + filtro(ruido(d, sem), 1200, 6000) * np.exp(-t * 180) * clique * .3
    return satura(y * 1.4, 1.2) * vel


def caixa(vel=1.0, sem=0, afina=190, seca=1.0):
    d = .24; t = tempo(d)
    corpo = (seno(rampa_exp(afina * 1.4, afina, d, .3)) + seno(afina * 1.59, d) * .5) * np.exp(-t * 26)
    esteira = filtro(ruido(d, sem), 900, 12000) * np.exp(-t * 20 * seca)
    return (corpo * .7 + esteira * 1.1) * vel


def palma(vel=1.0, sem=0):
    d = .22; y = np.zeros(n_de(d)); r = rng(sem)
    for k, a in enumerate([0, .011, .023, .034]):
        b = filtro(ruido(.1, sem + k), 800, 3800) * decai(.1, 40 if k == 3 else 170, .0005)
        i = int(a * SR); y[i:i + len(b)] += b[:len(y) - i]
    return y * vel * .9


def chimbal(vel=1.0, aberto=False, sem=0):
    d = .32 if aberto else .07; t = tempo(d)
    y = sum(quadrada(f, d, 6) for f in (3120, 4170, 5410, 6220, 7460, 8930)) / 6 + ruido(d, sem) * .7
    return filtro(y, 6500, 16000) * np.exp(-t * (11 if aberto else 75)) * vel * 1.3


def prato(vel=1.0, sem=0, d=2.2):
    t = tempo(d)
    y = sum(quadrada(f * (1 + .01 * k), d, 5) for k, f in enumerate((2310, 3170, 3930, 4710, 5630, 6880, 8140))) / 7 + ruido(d, sem)
    return filtro(y, 3200, 15000) * (np.exp(-t * 2.2) + np.exp(-t * 14) * .8) * vel * .8


def sobe_prato(d=2.5, vel=1.0, sem=0):
    return filtro(ruido(d, sem), 2500, 14000) * (np.linspace(0, 1, n_de(d)) ** 2.6) * vel * .3


def tambor(vel=1.0, f=95, d=.5, sem=0, pele=.5):
    """Tambor de mão ou de guerra: `pele` = quanto estala."""
    t = tempo(d)
    y = seno(rampa_exp(f * 1.6, f, d, .25)) * np.exp(-t * 7.5) + seno(f * 1.52, d) * np.exp(-t * 11) * .35
    y += filtro(ruido(d, sem), 300, 3500) * np.exp(-t * 55) * pele
    return y * vel


def taiko(vel=1.0, sem=0):
    d = 1.4; t = tempo(d)
    y = seno(rampa_exp(120, 52, d, .15)) * np.exp(-t * 4.2) * 1.3 + seno(83, d) * np.exp(-t * 6) * .4 + filtro(ruido(d, sem), 150, 2400) * np.exp(-t * 35) * .7
    return satura(y, 1.3) * vel


def pandeiro(vel=1.0, sem=0, forte=False):
    d = .16; r = rng(sem); y = np.zeros(n_de(d))
    for k in range(6):
        f = r.uniform(4200, 9800)
        y += modos([(f, 1, 55), (f * 1.41, .5, 70)], d, sem + k) * r.uniform(.3, 1)
    y = y / 4 + filtro(ruido(d, sem), 5000, 14000) * decai(d, 45, .001) * .5
    if forte:
        y += tambor(.6, 180, d, sem, .8)[:len(y)]
    return y * vel * 1.2


def chocalho(vel=1.0, sem=0):
    d = .09
    return filtro(ruido(d, sem), 5000, 13000) * np.sin(np.pi * np.linspace(0, 1, n_de(d))) ** 1.5 * vel * .9


def timpano(f, vel=1.0, sem=0):
    d = 1.6; t = tempo(d)
    y = seno(rampa_exp(f * 1.12, f, d, .1)) * np.exp(-t * 3) + seno(f * 1.5, d) * np.exp(-t * 5) * .4 + seno(f * 1.99, d) * np.exp(-t * 6.5) * .25
    return (y + filtro(ruido(d, sem), 200, 2500) * np.exp(-t * 40) * .5) * vel


# ---------------------------------------------------------------- mesa de mistura

class Mesa:
    """Uma camada: várias pistas estéreo em laço (o que passa do fim volta para o começo)."""
    def __init__(self, bpm, compassos, por_compasso=4, sem=1):
        self.bpm = bpm; self.tb = 60.0 / bpm; self.pc = por_compasso
        self.n = int(round(compassos * por_compasso * self.tb * SR))
        self.compassos = compassos
        self.pistas = {}
        self.r = np.random.default_rng(sem)
        self.s = 0

    def pista(self, nome, vol=1.0, pan=0.0, sala=.2, largura=0.0):
        self.pistas[nome] = {'vol': vol, 'pan': pan, 'sala': sala, 'largura': largura, 'e': np.zeros(self.n), 'd': np.zeros(self.n)}

    def sem(self):
        self.s += 1
        return self.s * 7919 + 13

    def por(self, nome, tempo_, som_, vol=1.0, pan=None, humano=.006):
        """Põe um som no tempo (em tempos do compasso, contados do começo)."""
        p = self.pistas[nome]
        i0 = int((tempo_ * self.tb + self.r.uniform(-humano, humano)) * SR) % self.n
        pn = p['pan'] if pan is None else pan
        ge, gd = np.cos((pn + 1) * np.pi / 4), np.sin((pn + 1) * np.pi / 4)
        x = np.asarray(som_) * vol
        k = 0
        while k < len(x):                      # dá a volta quantas vezes precisar
            m = min(len(x) - k, self.n - i0)
            p['e'][i0:i0 + m] += x[k:k + m] * ge
            p['d'][i0:i0 + m] += x[k:k + m] * gd
            k += m; i0 = 0

    def bombeia(self, nome, tempos, fundo=.35, volta=.22):
        """Abaixa a pista a cada batida do bumbo, como nos sintetizadores de pista de dança."""
        g = np.ones(self.n)
        for t in tempos:
            i = int(t * self.tb * SR) % self.n
            k = n_de(volta); curva = fundo + (1 - fundo) * np.linspace(0, 1, k) ** 1.5
            m = min(k, self.n - i); g[i:i + m] = np.minimum(g[i:i + m], curva[:m])
        self.pistas[nome]['e'] *= g; self.pistas[nome]['d'] *= g

    def misturar(self, t60=2.2, brilho=.5):
        e = np.zeros(self.n); d = np.zeros(self.n); me = np.zeros(self.n); md = np.zeros(self.n)
        for nome, p in self.pistas.items():
            pe, pd = p['e'] * p['vol'], p['d'] * p['vol']
            if p['largura'] > 0:               # abre o som: atrasa um lado alguns milissegundos
                k = int(p['largura'] * .012 * SR)
                pd = np.roll(pd, k)
            e += pe; d += pd
            me += pe * p['sala']; md += pd * p['sala']
        he, hd = resposta(t60, brilho, 5, True)
        def circ(x, h):                        # convolução circular: a cauda da sala também dá a volta
            H = np.zeros(self.n); m = min(len(h), self.n); H[:m] = h[:m]
            return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(H), self.n)
        re, rd = circ(me, he), circ(md, hd)
        return e + re * 2.0 + rd * .5, d + rd * 2.0 + re * .5


def _acabamento(x):
    """Régua final igual para tudo: tira o subgrave inútil e abre os agudos."""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-9
    ar = 1 + (10 ** (7.0 / 20) - 1) / (1 + (3200 / f) ** 2)      # +7 dB acima de uns 3 kHz
    grave = 1 / (1 + (28 / f) ** 4)
    lama = 1 - .22 / (1 + ((np.log2(f / 300)) / .9) ** 2)         # alivia um pouco os 300 Hz
    return np.fft.irfft(X * ar * grave * lama, len(x))


def finalizar(pares, alvo_db=-16.5):
    """Mesma régua para todas as camadas de um tema: ganho único, pelo volume de todas tocando juntas."""
    se = sum(p[0] for p in pares); sd = sum(p[1] for p in pares)
    medio = 10 * np.log10(np.mean(se ** 2 + sd ** 2) / 2 + 1e-12)
    g = 10 ** ((alvo_db - medio) / 20)
    saida = []
    for e, d in pares:
        e, d = _acabamento(e) * g, _acabamento(d) * g
        pico = max(np.max(np.abs(e)), np.max(np.abs(d)))
        if pico > .6:                          # arredonda os picos sem distorcer o resto
            e, d = np.tanh(e / .8) * .8, np.tanh(d / .8) * .8
        saida.append((e, d))
    return saida


# ---------------------------------------------------------------- peças de arranjo

def cada_compasso(prog, por=4):
    for c, nome in enumerate(prog):
        yield c, c * por, nome


def tocar_frase(m, pista, inst, texto, comeco, vol=1.0, transp=0, liga=.92, **k):
    for t, n, d in frase(texto):
        m.por(pista, comeco + t, inst(hz(n + transp), d * m.tb * liga, sem=m.sem(), **k), vol)


# ================================================================ MEDIEVAL — ré menor, 96 bpm

MED_A = ['Dm', 'C', 'Bb', 'C', 'Dm', 'F', 'C', 'Dm']
MED_B = ['F', 'C', 'Gm', 'Dm', 'Bb', 'F', 'C', 'A']
MED = MED_A + MED_A + MED_B + MED_A
MED_MEL_A = 'a4:1.5 d5:.5 f5:1 e5:1  e5:1.5 d5:.5 c5:1 g4:1  d5:1 f5:1 d5:1 bb4:1  c5:1.5 d5:.5 e5:2  f5:1 a5:1 g5:.5 f5:.5 e5:1  f5:1.5 e5:.5 c5:1 a4:1  g4:1 c5:1 e5:1 d5:.5 c5:.5  d5:3 -:1'
MED_MEL_B = 'a5:2 f5:1 c5:1  g5:2 e5:1 c5:1  bb5:1 a5:1 g5:1 d5:1  f5:1.5 e5:.5 d5:2  d5:1 f5:1 bb5:1 a5:1  a5:1.5 g5:.5 f5:2  e5:1 g5:1 e5:1 c5:1  c#5:2 e5:1 a4:1'
MED_CONTRA = 'd4:4  e4:4  f4:4  g4:2 e4:2  a4:4  a4:2 c5:2  g4:4  f4:3 -:1'


def medieval():
    b = Mesa(96, 32)
    b.pista('grave', 1.1, 0, .3, 1); b.pista('alaude', 1.1, -.35, .22); b.pista('harpa', .8, .4, .3); b.pista('flauta', .55, .1, .32); b.pista('viola', .5, -.15, .3, 1)
    for c, t, nome in cada_compasso(MED):
        ns = notas_do(nome, 38, 6)
        if c % 2 == 0 or MED[c] != MED[c - 1]:
            dur = 4 * b.tb * (2 if c + 1 < len(MED) and MED[c + 1] == nome else 1)
            b.por('grave', t, cordas(hz(ns[0]), dur, .8, .5, .9, .5, b.sem()), 1); b.por('grave', t, cordas(hz(ns[0] + 7), dur, .6, .6, .9, .5, b.sem()), .8)
            b.por('grave', t, cordas(hz(ns[0] - 12), dur, .9, .4, .9, .3, b.sem()), 1.2)
        desenho = [0, 2, 3, 4, 5, 4, 3, 2] if c % 4 != 3 else [0, 2, 3, 4, 5, 3, 4, 5]
        for i, q in enumerate(desenho):
            b.por('alaude', t + i * .5, alaude(hz(ns[q] + 12), 1.4, .55 if i % 4 else .8, b.sem()), 1)
        if 8 <= c < 16 or c >= 24:   # a harpa entra na repetição
            for i, q in enumerate([1, 3, 5]):
                b.por('harpa', t + 1 + i * 1.0, harpa(hz(ns[q] + 24), 2.2, .5, b.sem()), 1)
    tocar_frase(b, 'flauta', flauta, MED_MEL_A, 0, 1.0)
    tocar_frase(b, 'viola', cordas, MED_CONTRA, 32, .9, brilho=.9, ataque=.15)
    tocar_frase(b, 'harpa', harpa, MED_MEL_A, 32, .9, liga=3)
    tocar_frase(b, 'flauta', flauta, MED_MEL_B, 64, 1.0)
    tocar_frase(b, 'flauta', flauta, MED_MEL_A, 96, 1.0)
    tocar_frase(b, 'viola', cordas, MED_CONTRA, 96, .8, 12, brilho=1.0, ataque=.15)

    c2 = Mesa(96, 32, sem=2)
    c2.pista('tambor', .9, -.1, .15); c2.pista('pandeiro', .7, .35, .15); c2.pista('graves', .8, .1, .2); c2.pista('palmas', .4, -.3, .2)
    for c, t, nome in cada_compasso(MED):
        ns = notas_do(nome, 38, 3)
        for q, v, f in ((0, 1, 80), (.75, .45, 150), (1.5, .8, 80), (2, .55, 150), (2.5, .9, 80), (3, .5, 150), (3.5, .6, 150)):
            c2.por('tambor', t + q, tambor(v, f, .45, c2.sem(), .6 if f > 100 else .35), 1)
        for i in range(8):
            c2.por('pandeiro', t + i * .5, pandeiro(.5 if i % 2 else .9, c2.sem(), i in (2, 6)), 1)
        for i, (q, v) in enumerate(((0, 1), (.5, .6), (1, .8), (1.5, .6), (2, 1), (2.5, .6), (3, .8), (3.5, .7))):   # cordas graves em galope
            c2.por('graves', t + q, curtas(hz(ns[0] + (7 if i == 5 else 0)), .15, v, c2.sem()), 1)
            if i % 2 == 0:
                c2.por('graves', t + q + .25, curtas(hz(ns[0]), .1, v * .5, c2.sem()), 1)
        if c % 8 == 7:   # virada
            for i in range(6):
                c2.por('tambor', t + 2.5 + i * .25, tambor(.6 + i * .08, 140 - i * 12, .4, c2.sem(), .5), 1)

    f = Mesa(96, 32, sem=3)
    f.pista('taiko', 1.0, 0, .3); f.pista('trompas', .8, -.2, .35, 1); f.pista('coro', .6, .15, .45, 1); f.pista('pratos', .5, .3, .3); f.pista('altas', .45, .35, .3, 1)
    for c, t, nome in cada_compasso(MED):
        ns = notas_do(nome, 50, 4)
        f.por('taiko', t, taiko(1.0, f.sem()), 1); f.por('taiko', t + 2.5, taiko(.6, f.sem()), 1)
        if c % 2 == 1:
            f.por('taiko', t + 3.5, taiko(.5, f.sem()), 1)
        dur = 4 * f.tb * .95
        for k, q in enumerate(ns[:3]):
            f.por('coro', t, coro(hz(q + 12), dur, .7, f.sem(), 'a' if (c // 4) % 2 == 0 else 'o'), 1)
        f.por('trompas', t, trompa(hz(ns[0]), dur * .5, .8, f.sem()), 1); f.por('trompas', t + 2, trompa(hz(ns[2]), dur * .45, .9, f.sem()), 1)
        if c % 8 == 0:
            f.por('pratos', t, prato(1.0, f.sem()), 1)
        if c % 8 == 7:
            f.por('pratos', t + 4 - 2.5 / f.tb, sobe_prato(2.5, 1, f.sem()), 1, humano=0)
        for i in range(8):   # cordas agudas repetindo
            f.por('altas', t + i * .5, curtas(hz(ns[i % 3] + 24), .12, .5 + .3 * (i % 4 == 0), f.sem()), 1)
    tocar_frase(f, 'trompas', trompa, MED_MEL_B, 64, .8, -12)
    return [('medieval_base', b.misturar(2.4, .5)), ('medieval_combate', c2.misturar(1.6, .4)), ('medieval_final', f.misturar(2.6, .5))]


# ================================================================ CONTEMPORÂNEO — mi menor, 108 bpm

CON_A = ['Em', 'Em', 'C', 'D', 'Em', 'G', 'C', 'B7']
CON_B = ['C', 'D', 'Em', 'Em', 'Am', 'C', 'D', 'B']
CON = CON_A + CON_A + CON_B + CON_A
CON_MEL_A = 'e4:1 g4:.5 b4:1.5 a4:1  g4:1.5 e4:.5 e4:2  e4:1 g4:.5 c5:1.5 b4:1  a4:1.5 f#4:.5 d4:2  e4:1 b4:1 e5:1 d5:1  b4:1.5 g4:.5 d5:2  c5:1 b4:1 g4:1 e4:1  f#4:2 d#4:2'
CON_MEL_B = 'g4:2 e5:2  f#5:1.5 e5:.5 d5:2  e5:1 d5:1 b4:1 g4:1  b4:3 -:1  a4:1 c5:1 e5:1 c5:1  g5:2 e5:2  f#5:1 e5:1 d5:1 a4:1  b4:2 d#5:2'


def contemporaneo():
    b = Mesa(108, 32, sem=11)
    b.pista('piano', .7, -.2, .3, 1); b.pista('violao', .7, .35, .25); b.pista('sub', .7, 0, .05); b.pista('fundo', .45, 0, .4, 1); b.pista('tema', .8, .1, .35)
    for c, t, nome in cada_compasso(CON):
        ns = notas_do(nome, 40, 6)
        for q in ns[2:5]:
            b.por('piano', t, piano_el(hz(q + 12), 3.6 * b.tb, .6, b.sem()), 1); b.por('piano', t + 2.5, piano_el(hz(q + 12), 1.3 * b.tb, .4, b.sem()), .7)
        for i, q in enumerate([0, 3, 4, 5, 3, 4, 5, 4]):
            if not (c % 4 == 3 and i > 5):
                b.por('violao', t + i * .5, guitarra(hz(ns[q] + 12), .9, .5 if i % 2 else .75, b.sem()), 1)
        b.por('sub', t, baixo(hz(ns[0]), 3.4 * b.tb, .7, b.sem(), False), 1)
        if c % 2 == 0:
            for q in (ns[0] + 12, ns[2] + 12):
                b.por('fundo', t, almofada(hz(q), 8 * b.tb * .95, .7, b.sem(), .25, 1.2, 1.5), 1)
    tocar_frase(b, 'tema', piano_el, CON_MEL_A, 0, 1.0, 12, vel=.8)
    tocar_frase(b, 'tema', guitarra, CON_MEL_A, 32, 1.0, 12, liga=1.6, vel=.9)
    tocar_frase(b, 'tema', piano_el, CON_MEL_B, 64, 1.0, 12, vel=.85)
    tocar_frase(b, 'tema', piano_el, CON_MEL_A, 96, 1.0, 12, vel=.8); tocar_frase(b, 'tema', guitarra, CON_MEL_A, 96, .6, 24, liga=1.6)

    c2 = Mesa(108, 32, sem=12)
    c2.pista('bumbo', 1.0, 0, .06); c2.pista('caixa', .8, .05, .2); c2.pista('chimbal', .45, .3, .1); c2.pista('baixo', .9, 0, .06); c2.pista('abafada', .55, -.4, .15)
    for c, t, nome in cada_compasso(CON):
        ns = notas_do(nome, 28, 3)
        for q in ((0, 1.5, 2.5) if c % 2 == 0 else (0, .75, 2.5, 3.25)):
            c2.por('bumbo', t + q, bumbo(1.0, 120, 46, .3, .7, c2.sem()), 1, humano=.002)
        for q in (1, 3):
            c2.por('caixa', t + q, caixa(1.0, c2.sem()), 1, humano=.003)
        if c % 8 == 7:
            for i in range(4):
                c2.por('caixa', t + 3 + i * .25, caixa(.5 + i * .15, c2.sem(), 190 + i * 15), 1)
        for i in range(8):
            c2.por('chimbal', t + i * .5, chimbal(.9 if i % 2 == 0 else .55, i == 7 and c % 2 == 1, c2.sem()), 1)
            if i % 2 == 1:
                c2.por('chimbal', t + i * .5 + .25, chimbal(.3, False, c2.sem()), 1)
        for q, k, d in ((0, 0, .45), (.5, 0, .2), (.75, 0, .2), (1.5, 12, .4), (2, 0, .45), (2.5, 7, .2), (3, 0, .2), (3.5, 10 if nome.endswith('m') else 11, .4)):
            c2.por('baixo', t + q, baixo(hz(ns[0] + k), d * c2.tb, .9, c2.sem()), 1)
        for i in range(16):
            if i % 4 != 3:
                c2.por('abafada', t + i * .25, guitarra(hz(ns[0] + 12 + (7 if i % 8 == 6 else 0)), .1, .5 + .4 * (i % 4 == 0), c2.sem(), True, .25), 1)

    f = Mesa(108, 32, sem=13)
    f.pista('forca', .7, -.3, .2, 1); f.pista('forca2', .7, .3, .2, 1); f.pista('cordas', .6, 0, .4, 1); f.pista('pratos', .5, .2, .3); f.pista('tons', .8, 0, .2)
    for c, t, nome in cada_compasso(CON):
        ns = notas_do(nome, 40, 4)
        for q, d in ((0, 1.4), (1.5, .9), (2.5, 1.4)):
            for pista, des in (('forca', 0), ('forca2', .006)):
                for k in (0, 7, 12):
                    f.por(pista, t + q + des, guitarra(hz(ns[0] + k), d * f.tb, .8, f.sem(), False, .6), 1)
        for q in ns[1:3]:
            f.por('cordas', t, cordas(hz(q + 24), 4 * f.tb * .95, .8, .12, .3, 1.2, f.sem()), 1)
        if c % 4 == 0:
            f.por('pratos', t, prato(1.0, f.sem()), 1)
        if c % 8 == 7:
            f.por('pratos', t + 4 - 2.0 / f.tb, sobe_prato(2.0, 1, f.sem()), 1, humano=0)
            for i in range(6):
                f.por('tons', t + 2.5 + i * .25, tambor(.8, 150 - i * 14, .4, f.sem(), .6), 1, pan=-.5 + i * .2)
    tocar_frase(f, 'cordas', cordas, CON_MEL_B, 64, 1.0, 12, brilho=1.3, ataque=.08)
    return [('contemporaneo_base', b.misturar(1.8, .55)), ('contemporaneo_combate', c2.misturar(1.1, .5)), ('contemporaneo_final', f.misturar(2.0, .55))]


# ================================================================ FUTURISTA — lá menor, 120 bpm

FUT_A = ['Am', 'F', 'C', 'G', 'Am', 'F', 'C', 'G']
FUT_B = ['F', 'G', 'Am', 'Em', 'F', 'G', 'E', 'E']
FUT = FUT_A + FUT_A + FUT_B + FUT_A
FUT_MEL_A = 'a4:2 e5:2  f5:1.5 e5:.5 c5:2  e5:2 g5:2  d5:1.5 b4:.5 g4:2  a5:1 e5:1 c5:1 e5:1  f5:2 a5:2  g5:1.5 e5:.5 c5:2  b4:2 d5:2'
FUT_MEL_B = 'f5:2 c5:1 a4:1  g5:2 d5:1 b4:1  a5:1.5 g5:.5 e5:2  e5:1 g5:1 b5:2  f5:1 a5:1 c6:2  b5:1.5 a5:.5 g5:2  g#5:2 e5:2  e5:1 g#5:1 b5:2'


def futurista():
    b = Mesa(120, 32, sem=21)
    b.pista('fundo', .6, 0, .45, 1); b.pista('arp', .55, -.3, .35); b.pista('arp2', .3, .45, .45); b.pista('sub', .7, 0, .03); b.pista('sino', .7, .15, .5)
    for c, t, nome in cada_compasso(FUT):
        ns = notas_do(nome, 45, 6)
        for q in (ns[0], ns[1] + 12, ns[2] + 12):
            b.por('fundo', t, almofada(hz(q), 4 * b.tb * .98, .7, b.sem(), .35 + .2 * (c >= 16), .5, 1.2), 1)
        seq = [0, 2, 4, 5, 4, 2, 3, 2, 0, 2, 4, 5, 4, 2, 5, 4]
        for i, q in enumerate(seq):
            n = pluque(hz(ns[q] + 12), .22, .5 + .35 * (i % 4 == 0), b.sem(), 'q', .5 + .4 * (c // 8 % 2))
            b.por('arp', t + i * .25, n, 1, humano=.001); b.por('arp2', t + i * .25 + .75, n, .7, humano=.001)   # eco em colcheia pontuada
        b.por('sub', t, baixo_sint(hz(ns[0] - 12), 3.8 * b.tb, .6, b.sem(), .1), 1)
    tocar_frase(b, 'sino', sino, MED_MEL_A[:0] + FUT_MEL_A, 0, 1.0, 12, liga=3)
    tocar_frase(b, 'sino', sino, FUT_MEL_A, 32, .8, 12, liga=3)
    tocar_frase(b, 'sino', sino, FUT_MEL_B, 64, 1.0, 12, liga=3)
    tocar_frase(b, 'sino', sino, FUT_MEL_A, 96, 1.0, 12, liga=3)

    c2 = Mesa(120, 32, sem=22)
    c2.pista('bumbo', 1.0, 0, .04); c2.pista('palma', .7, 0, .25); c2.pista('chimbal', .4, .3, .08); c2.pista('baixo', .85, 0, .04); c2.pista('toque', .5, -.35, .3)
    batidas = []
    for c, t, nome in cada_compasso(FUT):
        ns = notas_do(nome, 33, 3)
        for q in range(4):
            c2.por('bumbo', t + q, bumbo(1.0, 150, 42, .3, .9, c2.sem()), 1, humano=0); batidas.append(t + q)
        for q in (1, 3):
            c2.por('palma', t + q, palma(1.0, c2.sem()) + caixa(.5, c2.sem(), 220, 1.6), 1, humano=.001)
        for i in range(16):
            v = .9 if i % 4 == 2 else .35 if i % 2 else .15
            if v > .2:
                c2.por('chimbal', t + i * .25, chimbal(v, i % 4 == 2 and c % 4 == 3, c2.sem()), 1, humano=.001)
        for i in range(16):
            if i % 4 != 0:   # o baixo responde ao bumbo
                c2.por('baixo', t + i * .25, baixo_sint(hz(ns[0] + (12 if i % 8 in (3, 6) else 0)), .2 * c2.tb, .9, c2.sem(), .4 + .5 * (i % 4 == 2)), 1, humano=.001)
        if c % 4 == 3:
            for i in range(4):
                c2.por('toque', t + 3 + i * .25, pluque(hz(ns[0] + 36 + i * 3), .12, .7, c2.sem(), 's'), 1)
        if c % 8 == 7:
            c2.por('toque', t + 4 - 2.0 / c2.tb, sobe_prato(2.0, 1.2, c2.sem()), 1, humano=0)
    c2.bombeia('baixo', batidas, .45, .16)

    f = Mesa(120, 32, sem=23)
    f.pista('solo', .8, 0, .4, 1); f.pista('golpes', .6, 0, .35, 1); f.pista('pratos', .45, .25, .3); f.pista('agudo', .35, .4, .45)
    batidas = [t + q for c, t, nome in cada_compasso(FUT) for q in range(4)]
    for c, t, nome in cada_compasso(FUT):
        ns = notas_do(nome, 57, 4)
        for q in (.5, 1.5, 2.5, 3.5) if c % 2 == 0 else (.5, 1.5, 2.25, 3, 3.5):
            for k in ns[:3]:
                f.por('golpes', t + q, almofada(hz(k), .2 * f.tb, .8, f.sem(), 1.0, .005, .12), 1, humano=.001)
        if c % 8 == 0:
            f.por('pratos', t, prato(1.0, f.sem()), 1)
        for i in range(8):
            f.por('agudo', t + i * .5 + .25, pluque(hz(ns[(i * 2) % 4] + 24), .1, .5, f.sem(), 'q', 1.0), 1, humano=.001)
    ant = None
    for comeco, mel, vol in ((0, FUT_MEL_A, .9), (32, FUT_MEL_A, .9), (64, FUT_MEL_B, 1.0), (96, FUT_MEL_A, 1.0)):
        for t, n, d in frase(mel):
            f.por('solo', comeco + t, solo(hz(n + 12), d * f.tb * .95, 1.0, f.sem(), hz(ant + 12) if ant else None), vol); ant = n
    f.bombeia('golpes', batidas, .5, .14)
    return [('futurista_base', b.misturar(2.6, .65)), ('futurista_combate', c2.misturar(1.0, .6)), ('futurista_final', f.misturar(2.4, .65))]


# ================================================================ MENU — ré menor, 76 bpm

MENU = ['Dm', 'Bb', 'F', 'C', 'Dm', 'Bb', 'Gm', 'A']
MENU_MEL = 'd4:2 a4:2  bb4:3 a4:1  f4:1 a4:1 c5:2  e5:1.5 d5:.5 c5:2  d5:2 f5:2  d5:3 bb4:1  g4:1 bb4:1 d5:2  c#5:3 -:1'
MENU_MEL2 = 'f5:2 e5:1 d5:1  d5:3 f5:1  a5:2 g5:1 f5:1  g5:1.5 f5:.5 e5:2  f5:1 a5:1 d6:2  bb5:2 a5:1 g5:1  bb5:1 a5:1 g5:1 d5:1  e5:3 -:1'


def menu():
    m = Mesa(76, 24, sem=31)
    m.pista('cordas', .7, 0, .4, 1); m.pista('harpa', .65, .3, .35); m.pista('trompa', .8, -.15, .45, 1); m.pista('coro', .5, .1, .5, 1); m.pista('timpano', .8, 0, .35); m.pista('flauta', .7, .2, .4); m.pista('prato', .4, 0, .4)
    prog = MENU * 3
    for c, t, nome in cada_compasso(prog):
        ns = notas_do(nome, 38, 6)
        dur = 4 * m.tb * .98
        m.por('cordas', t, cordas(hz(ns[0]), dur, .8, .5, .8, .5, m.sem()), 1)
        for q in ns[2:5]:
            m.por('cordas', t, cordas(hz(q + 12), dur, .6 + .25 * (c >= 8), .6, .8, .6 + .3 * (c >= 8), m.sem()), .8)
        for i, q in enumerate([0, 2, 3, 4, 5, 4, 3, 4] if c >= 4 else [0, 2, 3, 4]):
            m.por('harpa', t + i * (.5 if c >= 4 else 1.0), harpa(hz(ns[q] + 12), 2.4, .6, m.sem()), 1)
        if c >= 8:
            m.por('timpano', t, timpano(hz(ns[0]), .7 if c % 2 == 0 else .4, m.sem()), 1)
            if c % 8 == 7:
                for i in range(4):
                    m.por('timpano', t + 3 + i * .25, timpano(hz(ns[0]), .3 + i * .15, m.sem()), 1)
        if 8 <= c < 16:
            for q in ns[2:5]:
                m.por('coro', t, coro(hz(q + 12), dur, .7, m.sem(), 'u' if c % 2 else 'o'), 1)
        if c in (8, 16):
            m.por('prato', t, prato(.8, m.sem(), 3.0), 1)
        if c in (7, 15):
            m.por('prato', t + 4 - 3.0 / m.tb, sobe_prato(3.0, .8, m.sem()), 1, humano=0)
    tocar_frase(m, 'trompa', trompa, MENU_MEL, 0, .9, 0, vel=.7, ataque=.12)
    tocar_frase(m, 'trompa', trompa, MENU_MEL, 32, 1.0, 0, vel=.95)
    tocar_frase(m, 'flauta', flauta, MENU_MEL2, 32, .9)
    tocar_frase(m, 'flauta', flauta, MENU_MEL, 64, 1.0, 12)
    tocar_frase(m, 'harpa', harpa, MENU_MEL2, 64, .8, 0, liga=3)
    return [('menu', m.misturar(2.8, .5))]


# ================================================================ MUNDO — sol maior, 92 bpm

MUN_A = ['G', 'D', 'Em', 'C', 'G', 'D', 'C', 'D']
MUN_B = ['Em', 'C', 'G', 'D', 'Em', 'C', 'D', 'D']
MUN = MUN_A + MUN_B + MUN_A
MUN_MEL_A = 'b4:1 d5:1 g5:1.5 f#5:.5  a5:1 f#5:1 d5:2  e5:1 g5:1 b5:1.5 a5:.5  g5:1 e5:1 c5:2  b4:1 d5:1 g5:1 b5:1  a5:1.5 g5:.5 f#5:2  e5:1 g5:1 e5:1 c5:1  d5:3 -:1'
MUN_MEL_B = 'g5:2 e5:1 b4:1  c5:1 e5:1 g5:2  b5:1.5 a5:.5 g5:1 d5:1  f#5:2 a5:2  g5:1 e5:1 b4:1 e5:1  e5:2 c5:2  d5:1 f#5:1 a5:1 f#5:1  d5:3 -:1'


def mundo():
    m = Mesa(92, 24, sem=41)
    m.pista('pizz', 1.1, -.25, .25); m.pista('harpa', .8, .35, .3); m.pista('flauta', .5, .1, .35); m.pista('cordas', .6, 0, .4, 1); m.pista('mao', .8, .1, .2); m.pista('choc', .35, -.3, .15); m.pista('baixo', 1.5, 0, .15); m.pista('sino', .5, .3, .45)
    for c, t, nome in cada_compasso(MUN):
        ns = notas_do(nome, 43, 6)
        for i, q in enumerate([0, 2, 3, 2, 4, 2, 3, 2]):
            m.por('pizz', t + i * .5, pizz(hz(ns[q] + 12), .8 if i % 4 == 0 else .5, m.sem()), 1)
        m.por('baixo', t, pizz(hz(ns[0] - 12), 1.0, m.sem()), 1.3); m.por('baixo', t + 2, pizz(hz(ns[0] - 12 + 7), .8, m.sem()), 1.3)
        if c >= 8:
            for q in ns[2:4]:
                m.por('cordas', t, cordas(hz(q + 12), 4 * m.tb * .97, .6, .5, .7, .6, m.sem()), 1)
            for q, v, f in ((0, .9, 90), (1.5, .5, 160), (2, .7, 90), (3, .5, 160), (3.5, .4, 160)):
                m.por('mao', t + q, tambor(v, f, .35, m.sem(), .5), 1)
        for i in range(8):
            m.por('choc', t + i * .5, chocalho(.9 if i % 2 else .5, m.sem()), 1)
        if c % 2 == 1:
            for i, q in enumerate([5, 4, 3, 2]):
                m.por('harpa', t + 2 + i * .5, harpa(hz(ns[q] + 12), 1.8, .5, m.sem()), 1)
    tocar_frase(m, 'flauta', flauta, MUN_MEL_A, 0, 1.0)
    tocar_frase(m, 'flauta', flauta, MUN_MEL_B, 32, 1.0)
    tocar_frase(m, 'sino', sino, MUN_MEL_B, 32, .5, 12, liga=2)
    tocar_frase(m, 'flauta', flauta, MUN_MEL_A, 64, 1.0); tocar_frase(m, 'sino', sino, MUN_MEL_A, 64, .5, 12, liga=2)
    return [('mundo', m.misturar(2.0, .55))]


# ================================================================ CIDADE — fá maior, 104 bpm: praça e taverna

CID_A = ['F', 'C', 'Dm', 'Bb', 'F', 'C', 'Bb', 'C']
CID_B = ['Dm', 'Bb', 'F', 'C', 'Dm', 'Bb', 'C', 'C']
CID = CID_A + CID_B + CID_A
CID_MEL_A = 'c5:1 f5:1 a5:1.5 g5:.5  g5:1 e5:1 c5:2  d5:1 f5:1 a5:1.5 g5:.5  f5:1 d5:1 bb4:2  a4:1 c5:1 f5:1 a5:1  g5:1.5 f5:.5 e5:2  d5:1 f5:1 d5:1 bb4:1  c5:3 -:1'
CID_MEL_B = 'a5:2 f5:1 d5:1  bb5:1.5 a5:.5 f5:2  a5:1 g5:1 f5:1 c5:1  e5:2 g5:2  f5:1 a5:1 d6:1.5 c6:.5  bb5:1 f5:1 d5:2  e5:1 g5:1 c6:1 g5:1  e5:3 -:1'


def cidade():
    m = Mesa(104, 24, sem=61)
    m.pista('alaude', 1.2, -.3, .22); m.pista('harpa', .7, .4, .3); m.pista('flauta', .5, .1, .3); m.pista('mel', 1.0, .2, .25); m.pista('pand', .7, .25, .15); m.pista('mao', .8, -.1, .2); m.pista('baixo', 1.4, 0, .15); m.pista('cordas', .45, 0, .4, 1)
    for c, t, nome in cada_compasso(CID):
        ns = notas_do(nome, 48, 6)
        for i, q in enumerate([0, 2, 1, 2, 3, 2, 1, 2]):   # dedilhado de taverna
            m.por('alaude', t + i * .5, alaude(hz(ns[q]), 1.0, .85 if i % 2 == 0 else .55, m.sem()), 1)
        m.por('baixo', t, pizz(hz(ns[0] - 12), 1.0, m.sem()), 1.3); m.por('baixo', t + 2.5, pizz(hz(ns[0] - 5), .7, m.sem()), 1.2)
        for i in range(8):
            m.por('pand', t + i * .5, pandeiro(.9 if i in (2, 6) else .45, m.sem(), i in (2, 6)), 1)
        if c >= 8:
            for q, v, f in ((0, .9, 95), (1.5, .5, 150), (2.5, .6, 95), (3, .5, 150)):
                m.por('mao', t + q, tambor(v, f, .3, m.sem(), .5), 1)
        if 8 <= c < 16:
            for q in ns[1:3]:
                m.por('cordas', t, cordas(hz(q + 12), 4 * m.tb * .97, .6, .4, .7, .6, m.sem()), 1)
        if c % 4 == 3:
            for i, q in enumerate([5, 4, 3, 2, 1]):
                m.por('harpa', t + 1.5 + i * .5, harpa(hz(ns[q] + 12), 1.6, .5, m.sem()), 1)
    tocar_frase(m, 'mel', alaude, CID_MEL_A, 0, 1.1, brilho=.7)
    tocar_frase(m, 'flauta', flauta, CID_MEL_B, 32, 1.0)
    tocar_frase(m, 'flauta', flauta, CID_MEL_A, 64, 1.0); tocar_frase(m, 'mel', alaude, CID_MEL_A, 64, .9, -12, brilho=.7)
    return [('cidade', m.misturar(1.6, .55))]


# ================================================================ TORNEIO — ré maior, 126 bpm: fanfarra de arena

TOR_A = ['D', 'D', 'G', 'A', 'D', 'Bm', 'G', 'A']
TOR_B = ['G', 'A', 'Bm', 'Bm', 'G', 'A', 'D', 'D']
TOR = TOR_A + TOR_B + TOR_A
TOR_MEL_A = 'd5:.75 d5:.25 d5:1 a5:2  f#5:1 a5:1 d6:2  b5:1.5 a5:.5 g5:1 b5:1  a5:3 -:1  d5:.75 d5:.25 d5:1 a5:2  b5:1 f#5:1 d5:2  g5:1 b5:1 d6:1 b5:1  c#6:2 e6:1 -:1'
TOR_MEL_B = 'b5:2 g5:1 d5:1  c#6:2 a5:1 e5:1  d6:1.5 c#6:.5 b5:2  f#5:1 b5:1 f#5:2  g5:1 b5:1 d6:2  e6:1.5 d6:.5 c#6:2  d6:2 a5:1 f#5:1  d5:3 -:1'


def torneio():
    m = Mesa(126, 24, sem=71)
    m.pista('trompa', .9, -.15, .35, 1); m.pista('cordas', .6, .1, .35, 1); m.pista('curtas', .8, .2, .25); m.pista('tambor', 1.0, 0, .2); m.pista('caixa', .6, .15, .2); m.pista('timpano', .9, 0, .3); m.pista('prato', .45, 0, .35); m.pista('baixo', 1.3, 0, .15)
    for c, t, nome in cada_compasso(TOR):
        ns = notas_do(nome, 50, 6)
        for i in range(8):   # cordas curtas marcando o passo
            if i not in (3, 7) or c % 2:
                for q in ns[1:3]:
                    m.por('curtas', t + i * .5, curtas(hz(q + 12), .15, .9 if i % 4 == 0 else .55, m.sem()), 1)
        m.por('baixo', t, pizz(hz(ns[0] - 24), 1.0, m.sem()), 1.4); m.por('baixo', t + 2, pizz(hz(ns[0] - 24), .8, m.sem()), 1.3); m.por('baixo', t + 3, pizz(hz(ns[0] - 17), .7, m.sem()), 1.2)
        for q, v, f in ((0, 1.0, 80), (1, .6, 120), (2, .9, 80), (2.5, .5, 120), (3, .7, 120), (3.5, .5, 120)):
            m.por('tambor', t + q, tambor(v, f, .4, m.sem(), .6), 1)
        for i in range(16):   # rufo leve de caixa
            if i % 4 in (2, 3) or i % 8 == 4:
                m.por('caixa', t + i * .25, caixa(.35 if i % 4 == 3 else .6, m.sem(), 210, 1.2), 1)
        if c % 8 == 0:
            m.por('prato', t, prato(.9, m.sem(), 2.4), 1)
        if c % 4 in (0, 3):
            m.por('timpano', t, timpano(hz(ns[0] - 12), .9, m.sem()), 1)
            m.por('timpano', t + 3.5, timpano(hz(ns[0] - 12), .6, m.sem()), 1)
        if 8 <= c < 16:
            for q in ns[0:3]:
                m.por('cordas', t, cordas(hz(q + 12), 4 * m.tb * .97, .7, .2, .8, .8, m.sem()), 1)
    for k, v in ((-12, 1.0), (0, .55)):
        tocar_frase(m, 'trompa', trompa, TOR_MEL_A, 0, v, k)
        tocar_frase(m, 'trompa', trompa, TOR_MEL_A, 64, v, k)
    tocar_frase(m, 'cordas', cordas, TOR_MEL_B, 32, 1.0, 0, ataque=.08, solta=.25)
    tocar_frase(m, 'trompa', trompa, TOR_MEL_B, 32, .6, -12)
    tocar_frase(m, 'cordas', cordas, TOR_MEL_A, 64, .8, 0, ataque=.08, solta=.25)
    return [('torneio', m.misturar(2.0, .55))]


# ================================================================ CHEFE — dó menor, 138 bpm: o guardião da região

CHE_A = ['Cm', 'Cm', 'Ab', 'G', 'Cm', 'Cm', 'Ab', 'G']
CHE_B = ['Fm', 'Fm', 'Cm', 'Cm', 'Ab', 'Ab', 'G', 'G']
CHE = CHE_A + CHE_B + CHE_A
CHE_MEL_A = 'c4:3 eb4:1  g4:3 f4:1  eb4:2 ab4:2  g4:3 -:1  c5:3 bb4:1  g4:2 eb4:2  ab4:2 c5:2  b4:3 -:1'
CHE_MEL_B = 'f4:2 ab4:2  c5:3 ab4:1  g4:2 eb4:2  c4:3 -:1  ab4:2 c5:2  eb5:3 c5:1  d5:2 b4:2  g4:3 -:1'


def chefe():
    m = Mesa(138, 24, sem=81)
    m.pista('curtas', 1.0, -.2, .25); m.pista('grave', 1.2, .1, .25); m.pista('trompa', 1.0, -.1, .4, 1); m.pista('coro', .6, 0, .5, 1); m.pista('taiko', 1.1, 0, .3); m.pista('timpano', .9, 0, .3); m.pista('caixa', .5, .2, .2); m.pista('prato', .45, 0, .4); m.pista('cordas', .5, .15, .4, 1)
    for c, t, nome in cada_compasso(CHE):
        ns = notas_do(nome, 48, 6)
        for i, q in enumerate([0, 0, 2, 0, 1, 0, 2, 0]):   # ostinato que não para
            m.por('curtas', t + i * .5, curtas(hz(ns[q]), .14, 1.0 if i % 4 == 0 else .6, m.sem()), 1)
            m.por('grave', t + i * .5, curtas(hz(ns[0] - 12), .16, .9 if i % 2 == 0 else .5, m.sem()), 1)
        for q, v in ((0, 1.0), (1.5, .7), (2.5, .8), (3, .6), (3.5, .7)):
            m.por('taiko', t + q, taiko(v, m.sem()), 1)
        for i in range(16):
            if c >= 8 and i % 4 in (1, 2):
                m.por('caixa', t + i * .25, caixa(.5, m.sem(), 200, 1.2), 1)
        if c % 2 == 0:
            m.por('timpano', t, timpano(hz(ns[0] - 12), 1.0, m.sem()), 1)
        if c % 8 == 0:
            m.por('prato', t, prato(1.0, m.sem(), 2.6), 1)
        if c % 8 == 7:
            m.por('prato', t + 1.5, sobe_prato(2.5 * m.tb, .8, m.sem()), 1)
        if c >= 8:
            for q in ns[0:3]:
                m.por('coro', t, coro(hz(q + 12), 4 * m.tb * .98, .8, m.sem(), 'a' if c % 2 else 'o'), 1)
        if c >= 16:
            for q in ns[1:3]:
                m.por('cordas', t, cordas(hz(q + 24), 4 * m.tb * .97, .6, .1, .8, 1.0, m.sem()), 1)
    for k, v in ((-12, 1.0), (0, .6)):
        tocar_frase(m, 'trompa', trompa, CHE_MEL_A, 0, v, k, ataque=.05)
        tocar_frase(m, 'trompa', trompa, CHE_MEL_B, 32, v, k, ataque=.05)
        tocar_frase(m, 'trompa', trompa, CHE_MEL_A, 64, v, k, ataque=.05)
    tocar_frase(m, 'cordas', cordas, CHE_MEL_A, 64, .9, 12, ataque=.06, solta=.2)
    return [('chefe', m.misturar(2.2, .5))]


# ================================================================ FECHOS

def fechos():
    v = Mesa(120, 5, sem=51)   # não é laço: sobra silêncio no fim para a cauda da sala não dar a volta
    v.pista('trompa', .9, -.1, .4, 1); v.pista('cordas', .7, .1, .4, 1); v.pista('timpano', .9, 0, .3); v.pista('prato', .5, 0, .35); v.pista('harpa', .6, .3, .35)
    for t, n, d in frase('d4:.5 d4:.25 d4:.25 a4:1 f#4:.5 a4:.5 d5:3'):
        for k in (0, 12):
            v.por('trompa', t, trompa(hz(n + k), d * v.tb * .9, 1.0, v.sem()), 1)
    for q in (50, 57, 62, 66, 69):
        v.por('cordas', 3, cordas(hz(q), 2.6 * v.tb, .9, .08, .8, 1.2, v.sem()), 1)
    v.por('timpano', 0, timpano(hz(38), .8, 1), 1); v.por('timpano', 3, timpano(hz(38), 1.0, 2), 1); v.por('prato', 3, prato(1.0, 3, 2.5), 1)
    for i, q in enumerate([62, 66, 69, 74, 78, 81, 86]):
        v.por('harpa', 3 + i * .12, harpa(hz(q), 2.0, .6, v.sem()), 1)
    d = Mesa(72, 4, sem=52)
    d.pista('cordas', .9, 0, .45, 1); d.pista('trompa', .7, -.1, .45, 1); d.pista('timpano', .8, 0, .35); d.pista('sino', .5, .2, .5)
    for t, n, du in frase('f4:1 e4:1 c4:1 a3:3'):
        d.por('trompa', t, trompa(hz(n), du * d.tb * .95, .7, d.sem(), .12), 1)
    for acorde_, t, du in (((53, 57, 60), 0, 2), ((48, 52, 57), 2, 1), ((45, 50, 53, 57), 3, 3.4)):
        for q in acorde_:
            d.por('cordas', t, cordas(hz(q), du * d.tb, .8, .2, 1.2, .6, d.sem()), 1)
    d.por('timpano', 3, timpano(hz(33), .9, 4), 1); d.por('sino', 3, sino(hz(57), 3.0, .8, 5), 1)
    return [('vitoria', v.misturar(2.4, .55)), ('derrota', d.misturar(3.0, .4))]


FAIXAS = {'medieval': medieval, 'contemporaneo': contemporaneo, 'futurista': futurista, 'menu': menu, 'mundo': mundo, 'cidade': cidade, 'torneio': torneio, 'chefe': chefe, 'fechos': fechos}


def main():
    arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    pasta = arg[0] if arg else os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/electus/audio')
    for nome, f in FAIXAS.items():
        if arg[1:] and nome not in arg[1:]:
            continue
        camadas = f()
        if nome == 'fechos':
            prontas = []
            for c in camadas:   # corta o silêncio do fim
                e, d = finalizar([c[1]], -18.0)[0]
                forte = min(np.nonzero(np.abs(e) + np.abs(d) > .004)[0][-1] + n_de(.1), len(e))
                rampa_fim = np.ones(forte); rampa_fim[-n_de(.1):] = np.linspace(1, 0, n_de(.1))
                prontas.append((e[:forte] * rampa_fim, d[:forte] * rampa_fim))
        else:
            prontas = finalizar([c[1] for c in camadas], -15.5 if len(camadas) > 1 else -17.0)
        for (arq, _), (e, d) in zip(camadas, prontas):
            gravar(os.path.join(pasta, arq + '.ogg'), e, d, q=4)
            print('FAIXA %-22s %.2f s  pico %.2f  médio %.1f dB' % (arq, len(e) / SR, max(np.max(np.abs(e)), np.max(np.abs(d))), 10 * np.log10(np.mean(e ** 2 + d ** 2) / 2 + 1e-12)))


main()
