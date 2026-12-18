"""Ambientes e clima em laço, por síntese: estéreo, sem emenda (o filtro em frequência já é circular).
    blender -b --python tools/audio/gerar_ambientes.py [-- pasta [nome ...]]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from sint import *


def lento(d, f0, f1, sem, fundo=.2):
    """Curva que sobe e desce devagar, circular, entre `fundo` e 1."""
    y = filtro(ruido(d, sem), f0, f1, .5)
    y = y / (np.max(np.abs(y)) + 1e-9)
    return fundo + (1 - fundo) * (y * .5 + .5)


def por(e, d, x, t, pan=0.0, vol=1.0):
    """Soma um som curto na faixa circular."""
    n = len(e); i = int(t * SR) % n
    ge, gd = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
    ix = (i + np.arange(len(x))) % n
    np.add.at(e, ix, x * vol * ge); np.add.at(d, ix, x * vol * gd)


def vento_base(d, sem, grave=120, agudo=1400, sopro=.25):
    e = cor(d, grave, agudo, sem) * lento(d, .05, sopro, sem + 1); di = cor(d, grave, agudo, sem + 2) * lento(d, .05, sopro, sem + 3)
    return e + di * .3, di + e * .3


def passaro(r, tipo):
    if tipo == 0:      # pio que desce
        d = r.uniform(.08, .14); f = rampa_exp(r.uniform(3800, 5200), r.uniform(2600, 3400), d)
        return seno(f) * sino(d, .3, 1.5)
    if tipo == 1:      # trinado
        d = r.uniform(.25, .5); t = tempo(d); base = r.uniform(2800, 4200)
        return seno(base * (1 + .12 * np.sin(TAU * r.uniform(18, 30) * t))) * sino(d, .5, 1) * (.6 + .4 * np.sin(TAU * r.uniform(18, 30) * t))
    d = r.uniform(.12, .2); f = rampa_exp(r.uniform(1800, 2400), r.uniform(2800, 3600), d, 2)   # assobio que sobe
    return (seno(f) + seno(f * 2) * .2) * sino(d, .6, 1.5)


def medieval(dur=32.0):
    r = np.random.default_rng(1)
    e, d = vento_base(dur, 10, 150, 1800, .2)
    fe = cor(dur, 1800, 8000, 20) * lento(dur, .08, .5, 21, .05) * .35; fd = cor(dur, 1800, 8000, 22) * lento(dur, .08, .5, 23, .05) * .35   # folhas
    e = e * .8 + fe; d = d * .8 + fd
    for _ in range(26):
        t = r.uniform(0, dur); pan = r.uniform(-.9, .9); tipo = int(r.integers(0, 3)); longe = r.uniform(.15, .6)
        for k in range(int(r.integers(2, 6))):
            por(e, d, reverb(passaro(r, tipo), 1.2, .5, .6, sem=3) * longe * .25, t + k * r.uniform(.14, .26), pan)
    for _ in range(3):   # corvo ao longe
        t = r.uniform(0, dur); pan = r.uniform(-.8, .8)
        for k in range(2):
            dd = .28; x = filtro(serra(rampa_exp(520, 430, dd), harm=14) * (1 + .7 * seno(62, dd)), 600, 2600) * sino(dd, .3, 1)
            por(e, d, reverb(x, 1.5, .5, .4, sem=4) * .12, t + k * .45, pan)
    return e, d, -27.0


def contemporaneo(dur=32.0):
    r = np.random.default_rng(2)
    e = cor(dur, 40, 260, 30) * lento(dur, .03, .15, 31, .5) * 1.4 + cor(dur, 200, 1500, 32) * lento(dur, .05, .3, 33, .2) * .5    # a cidade ao longe
    d = cor(dur, 40, 260, 34) * lento(dur, .03, .15, 35, .5) * 1.4 + cor(dur, 200, 1500, 36) * lento(dur, .05, .3, 37, .2) * .5
    for _ in range(5):   # carro passando longe
        dd = r.uniform(5, 8); t = r.uniform(0, dur); lado = r.choice([-1, 1])
        x = cor(dd, 90, 900, int(r.integers(1e6))) * sino(dd, .5, 2.5) * .9
        pan = np.linspace(-lado * .8, lado * .8, len(x))
        n = len(e); ix = (int(t * SR) + np.arange(len(x))) % n
        np.add.at(e, ix, x * np.cos((pan + 1) * np.pi / 4)); np.add.at(d, ix, x * np.sin((pan + 1) * np.pi / 4))
    for _ in range(2):   # buzina distante
        dd = r.uniform(.3, .7); f = r.uniform(380, 440)
        por(e, d, reverb(filtro(quadrada(f, dd, 10) + quadrada(f * 1.26, dd, 10), 300, 2200) * adsr(dd, .01, .05, .9, .08), 2.2, .6, .4, sem=6) * .06, r.uniform(0, dur), r.uniform(-.8, .8))
    for _ in range(2):   # cachorro latindo longe
        t = r.uniform(0, dur); pan = r.uniform(-.8, .8)
        for k in range(int(r.integers(2, 4))):
            dd = .13; x = filtro(serra(rampa_exp(520, 330, dd), harm=12) * (1 + .5 * seno(90, dd)), 350, 2400) * sino(dd, .2, 1.2)
            por(e, d, reverb(x, 1.8, .6, .4, sem=7) * .08, t + k * r.uniform(.3, .5), pan)
    ve, vd = vento_base(dur, 40, 300, 2500, .3)
    return e + ve * .35, d + vd * .35, -28.0


def futurista(dur=32.0):
    r = np.random.default_rng(3); t = tempo(dur)
    def inteiro(f):   # frequência que fecha um número inteiro de ciclos no laço
        return round(f * dur) / dur
    zum = sum(np.sin(TAU * inteiro(f) * t + k) * v for k, (f, v) in enumerate(((50, .5), (100.1, .25), (150.3, .12), (49.6, .3), (200.2, .05))))
    zum = zum * (.8 + .2 * np.sin(TAU * inteiro(.125) * t))
    e = zum * .5 + cor(dur, 300, 2400, 50) * lento(dur, .04, .2, 51, .4) * .35 + cor(dur, 5000, 12000, 52) * .03    # ar-condicionado e chiado
    d = zum * .5 + cor(dur, 300, 2400, 53) * lento(dur, .04, .2, 54, .4) * .35 + cor(dur, 5000, 12000, 55) * .03
    for _ in range(7):   # bipes de painel ao longe
        f = r.choice([880, 1175, 1568, 1319]); dd = .09
        x = seno(f, dd) * adsr(dd, .004, .02, .8, .03)
        tt = r.uniform(0, dur); pan = r.uniform(-.9, .9)
        for k in range(int(r.integers(1, 4))):
            por(e, d, reverb(x, 1.6, .6, .8, sem=8) * .05, tt + k * .16, pan)
    for _ in range(3):   # algo grande passando por cima
        dd = r.uniform(5, 7); x = (serra(rampa_exp(70, 95, dd), harm=20) * .4 + cor(dd, 100, 700, int(r.integers(1e6)))) * sino(dd, .5, 2.5) * .5
        por(e, d, filtro(x, 50, 900), r.uniform(0, dur), r.uniform(-.5, .5))
    for _ in range(4):   # válvula soltando ar
        dd = r.uniform(.5, .9)
        por(e, d, reverb(cor(dd, 2500, 9000, int(r.integers(1e6))) * decai(dd, 5, .02), 1.4, .5, .7, sem=9) * .1, r.uniform(0, dur), r.uniform(-.9, .9))
    return e, d, -28.0


def chuva(dur=16.0):
    r = np.random.default_rng(4)
    e = cor(dur, 900, 9000, 60) * lento(dur, .1, .8, 61, .75) + cor(dur, 200, 900, 62) * .35
    d = cor(dur, 900, 9000, 63) * lento(dur, .1, .8, 64, .75) + cor(dur, 200, 900, 65) * .35
    e += estalos(dur, 260, 1500, 10000, 66, 1600, (.2, 1)) * .9; d += estalos(dur, 260, 1500, 10000, 67, 1600, (.2, 1)) * .9    # pingos perto
    for _ in range(60):   # gotas em poça
        f = r.uniform(600, 1800); dd = r.uniform(.03, .06)
        por(e, d, seno(rampa_exp(f, f * 1.7, dd)) * sino(dd, .4, 1.5) * .12, r.uniform(0, dur), r.uniform(-1, 1))
    return e, d, -24.0


def vento(dur=20.0):
    e, d = vento_base(dur, 70, 100, 1100, .35)
    for sem, pan in ((71, -.6), (72, .5), (73, 0)):   # uivos que vão e vêm
        x = ruido(dur, sem); centro = 500 + 500 * lento(dur, .03, .12, sem + 5, 0)
        y = np.zeros(len(x)); passos = 10
        for k in range(passos):
            f = 500 + 500 * k / (passos - 1)
            y += filtro(x, f * .94, f * 1.06, .1) * np.clip(1 - np.abs(centro - f) / (500 / (passos - 1)), 0, 1)
        y = y / (np.sqrt(np.mean(y ** 2)) + 1e-9) * .12 * lento(dur, .04, .2, sem + 9, 0) ** 2
        e += y * np.cos((pan + 1) * np.pi / 4); d += y * np.sin((pan + 1) * np.pi / 4)
    ag_e = cor(dur, 2000, 7000, 80) * lento(dur, .05, .4, 81, 0) ** 2 * .3; ag_d = cor(dur, 2000, 7000, 82) * lento(dur, .05, .4, 83, 0) ** 2 * .3
    return e + ag_e, d + ag_d, -24.0


def trovao():
    """Um trovão só (não é laço): estalo, rolar e eco."""
    r = np.random.default_rng(5); dur = 6.0
    estalo = cor(.5, 200, 9000, 90) * decai(.5, 9, .002) * 1.6
    rola = cor(dur, 28, 260, 91) * lento(dur, .8, 6, 92, .15) * decai(dur, .75, .05) * 2.2
    meio = cor(dur, 200, 1400, 93) * lento(dur, 1.5, 9, 94, .1) * decai(dur, 1.3, .02) * .8
    x = soma(estalo, (rola, .05), (meio, .03))
    e = reverb(x, 3.5, .35, .3, sem=10); d = reverb(x, 3.5, .35, .3, sem=11)
    n = min(len(e), len(d)); fim = np.ones(n); fim[-n_de(.6):] = np.linspace(1, 0, n_de(.6))
    return np.asarray(e[:n]) * fim, np.asarray(d[:n]) * fim, -17.0


def fogueira(dur=8.0):
    """Fogueira em laço, para tocar no lugar de cada uma."""
    def lado(sem):
        return cor(dur, 60, 500, sem) * lento(dur, .3, 2.5, sem + 1, .45) * .9 + cor(dur, 500, 3000, sem + 2) * lento(dur, .5, 4, sem + 3, .3) * .35 + estalos(dur, 20, 1200, 9000, sem + 4, 900, (.2, 1)) * 1.2
    return lado(100), lado(110), -24.0


TODOS = {'fogueira': fogueira, 'ambiente_medieval': medieval, 'ambiente_contemporaneo': contemporaneo, 'ambiente_futurista': futurista, 'chuva': chuva, 'vento': vento, 'trovao': trovao}


def main():
    arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    pasta = arg[0] if arg else os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/electus/audio')
    for nome, f in TODOS.items():
        if arg[1:] and nome not in arg[1:]:
            continue
        e, d, alvo = f()
        e, d = np.asarray(e), np.asarray(d)
        g = 10 ** ((alvo - 10 * np.log10(np.mean(e ** 2 + d ** 2) / 2 + 1e-12)) / 20)
        e, d = np.tanh(e * g / .9) * .9, np.tanh(d * g / .9) * .9
        gravar(os.path.join(pasta, nome + '.ogg'), e, d, q=3)
        print('AMBIENTE %-24s %.1f s  pico %.2f' % (nome, len(e) / SR, max(np.max(np.abs(e)), np.max(np.abs(d)))))


main()
