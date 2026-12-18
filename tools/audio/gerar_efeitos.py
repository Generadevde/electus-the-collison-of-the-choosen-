"""Gera todos os efeitos sonoros do jogo por síntese, sem gravação externa.
    blender -b --python tools/audio/gerar_efeitos.py [-- pasta [nome ...]]
Cada som sai em duas a quatro variações (nome_1.ogg, nome_2.ogg...), para não repetir igual."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from sint import *

SONS = {}


def som(nome, variacoes=3, forte=-17.0, sala=None):
    """forte: volume médio (dB) do trecho mais forte. sala: (t60, mix, brilho) de reverberação."""
    def reg(f):
        SONS[nome] = (f, variacoes, forte, sala)
        return f
    return reg


def zeros(n):
    return np.zeros(n).view(V)


def j(r, x, pct=.08):
    return x * (1 + r.uniform(-pct, pct))


def s(r):
    return int(r.integers(0, 2 ** 31))


# ---------------------------------------------------------------- peças de montar

def sopro_ar(r, d, f0, f1, f2, largura=1.2, pico=.45):
    """Algo cortando o ar: ruído com a faixa subindo e descendo."""
    n = n_de(d); meio = int(n * pico)
    x = ruido(d, s(r))
    a = varre(x[:meio], (f0 / largura, f0 * largura), (f1 / largura, f1 * largura), 6)
    b = varre(x[meio:], (f1 / largura, f1 * largura), (f2 / largura, f2 * largura), 6)
    return (np.concatenate([a, b]) * sino(d, pico, 2.2)).view(V)


def pancada(r, hz=80, d=.16, cai=.5, forca=1.0):
    return seno(rampa_exp(j(r, hz), j(r, hz) * cai, d)) * decai(d, 22 / (d / .16)) * forca


def estouro(r, d, alto0, alto1, queda, baixo=40):
    """Rajada de ruído que escurece enquanto morre: tiro, explosão."""
    x = varre(ruido(d, s(r)), (baixo, alto0), (baixo, alto1), 8)
    return x * decai(d, queda, .0006)


def metal(r, base, d, n=9, queda=6.0, espalha=.33, brilho=1.0):
    """Chapa ou lâmina batida: parciais desafinados."""
    l = []
    for k in range(n):
        hz = base * (1 + k * (1.47 + r.uniform(-espalha, espalha))) * r.uniform(.97, 1.03)
        l.append((hz, r.uniform(.4, 1) / (1 + k * .35 / brilho), queda * (1 + k * .5) * r.uniform(.7, 1.4)))
    return modos(l, d, s(r))


def madeira(r, base, d=.25):
    return modos([(base, 1, 38), (base * 2.3, .5, 55), (base * 3.9, .3, 80), (base * 5.4, .15, 110)], d, s(r))


def acorde(notas, d, onda=seno, queda=3.0, ataque=.01, vib=0.0):
    y = zeros(n_de(d)); t = tempo(d)
    for k, hz in enumerate(notas):
        f = hz * (1 + vib * np.sin(TAU * 5.2 * t + k))
        y += seno(f) * np.minimum(t / ataque, 1) * np.exp(-t * queda * (1 + k * .15)) / len(notas)
    return y


def sino_claro(r, hz, d, queda=4.0):
    return modos([(hz, 1, queda), (hz * 2.0, .5, queda * 1.4), (hz * 2.76, .32, queda * 1.8), (hz * 5.4, .2, queda * 2.6), (hz * 8.9, .08, queda * 4)], d, s(r))


# ---------------------------------------------------------------- passos e corpo

def _passo(r, calcanhar, ponta, gap=.07):
    return soma(calcanhar, (ponta, j(r, gap, .25)))


@som('passo_terra', 4, -24)
def _(r):
    c = pancada(r, 95, .07, .6) * .8 + cor(.07, 150, 900, s(r)) * decai(.07, 55) * 1.2
    p = cor(.09, 400, 2600, s(r)) * decai(.09, 45, .004) * .7
    return _passo(r, c, p)


@som('passo_grama', 4, -25)
def _(r):
    c = pancada(r, 85, .06, .6) * .5 + cor(.08, 200, 1200, s(r)) * decai(.08, 50) * .7
    folha = (cor(.16, 1800, 9000, s(r)) * sino(.16, .3, 1.5) + estalos(.16, 160, 2500, 11000, s(r), 1500) * 1.4) * .9
    return _passo(r, soma(c, (folha, .005)), cor(.1, 2200, 8000, s(r)) * decai(.1, 40, .01) * .5)


@som('passo_pedra', 4, -24)
def _(r):
    c = pancada(r, 120, .05, .55) * .7 + cor(.05, 700, 3800, s(r)) * decai(.05, 85, .0008) * 1.3
    p = cor(.06, 1200, 5200, s(r)) * decai(.06, 75, .002) * .8 + estalos(.08, 60, 2000, 7000, s(r)) * .5
    return _passo(r, c, p, .08)


@som('passo_madeira', 4, -24)
def _(r):
    c = madeira(r, j(r, 170, .12), .2) * 1.0 + cor(.04, 500, 3000, s(r)) * decai(.04, 90) * .7
    p = madeira(r, j(r, 240, .12), .14) * .5 + cor(.05, 900, 4000, s(r)) * decai(.05, 80) * .5
    return _passo(r, c, p, .085)


@som('passo_metal', 4, -24)
def _(r):
    c = metal(r, j(r, 310, .1), .3, 7, 22) * .8 + pancada(r, 110, .05, .6) * .6 + cor(.03, 1500, 7000, s(r)) * decai(.03, 120) * .8
    p = metal(r, j(r, 520, .1), .2, 5, 34) * .4 + cor(.04, 2000, 8000, s(r)) * decai(.04, 100) * .4
    return _passo(r, c, p, .08)


@som('passo_neve', 4, -25)
def _(r):
    def range_(d):
        return estalos(d, 900, 900, 6500, s(r), 2200, (.3, 1)) * sino(d, .35, 1.2) * 1.6 + cor(d, 600, 3000, s(r)) * sino(d, .4, 1.5) * .5
    return _passo(r, range_(.16) + pancada(r, 70, .08, .6) * .3, range_(.12) * .6, .11)


@som('passo_areia', 4, -26)
def _(r):
    c = cor(.14, 500, 5000, s(r)) * sino(.14, .2, 1.4) + pancada(r, 70, .07, .6) * .35
    return _passo(r, c, cor(.12, 900, 6000, s(r)) * sino(.12, .3, 1.6) * .6, .09)


@som('passo_agua', 4, -23)
def _(r):
    resp = cor(.3, 700, 6500, s(r)) * decai(.3, 13, .012)
    bolhas = zeros(n_de(.3))
    for k in range(5):
        hz = r.uniform(350, 1100); d = r.uniform(.03, .07)
        b = seno(rampa_exp(hz, hz * 1.9, d)) * decai(d, 50, .004) * .35
        i = int(r.uniform(.02, .2) * SR); bolhas[i:i + len(b)] += b
    return soma(pancada(r, 90, .08, .6) * .5, resp, bolhas)


@som('passo_armadura', 4, -27)
def _(r):
    """Tilintar de placa e malha, tocado por cima do passo de quem veste armadura."""
    y = zeros(n_de(.22))
    for k in range(r.integers(3, 6)):
        i = int(r.uniform(0, .1) * SR)
        m = metal(r, r.uniform(1400, 3600), .1, 4, 60, .5) * r.uniform(.3, 1)
        y[i:i + len(m)] += m[:len(y) - i]
    return y + cor(.22, 2500, 9000, s(r)) * decai(.22, 30, .01) * .25


@som('roupa', 3, -29)
def _(r):
    return cor(.22, 500, 4500, s(r)) * sino(.22, r.uniform(.3, .5), 1.6)


@som('pulo', 3, -24)
def _(r):
    return soma(sopro_ar(r, .22, 300, 900, 600) * .8, pancada(r, 100, .06, .6) * .5, cor(.1, 600, 3000, s(r)) * decai(.1, 40) * .5)


@som('pouso', 3, -19)
def _(r):
    return soma(pancada(r, 75, .16, .5) * 1.2, cor(.12, 150, 1800, s(r)) * decai(.12, 35, .001), (cor(.18, 1200, 6000, s(r)) * decai(.18, 26, .01) * .4, .02))


@som('esquiva', 3, -21)
def _(r):
    return soma(sopro_ar(r, .3, 250, 1300, 400, 1.5) * 1.1, (cor(.2, 700, 5000, s(r)) * sino(.2, .3) * .45, .05), (pancada(r, 85, .07, .6) * .35, .2))


@som('queda', 3, -17, (.5, .12, .4))
def _(r):
    """Corpo no chão."""
    return soma(pancada(r, 62, .25, .45) * 1.3, cor(.2, 100, 1400, s(r)) * decai(.2, 22, .001) * 1.0, (pancada(r, 85, .12, .6) * .6, .11), (cor(.25, 800, 5000, s(r)) * decai(.25, 18, .01) * .3, .04))


@som('planar', 2, -24)
def _(r):
    return sopro_ar(r, 1.6, 300, 900, 350, 1.8, .5) + cor(1.6, 150, 600, s(r)) * sino(1.6, .5, 1) * .5


# ---------------------------------------------------------------- golpes

@som('sopro_leve', 4, -22)
def _(r):
    return sopro_ar(r, j(r, .16), 900, 3800, 1400, 1.35)


@som('sopro', 4, -21)
def _(r):
    return sopro_ar(r, j(r, .22), 600, 2600, 900, 1.4)


@som('sopro_pesado', 4, -19)
def _(r):
    return sopro_ar(r, j(r, .36), 200, 1100, 320, 1.7) * 1.2 + sopro_ar(r, .36, 80, 300, 100, 1.5) * .8


@som('sopro_lamina', 4, -21)
def _(r):
    d = j(r, .24)
    canto = metal(r, j(r, 2900, .1), d, 5, 16, .2) * sino(d, .5, 1.5) * .14
    return sopro_ar(r, d, 900, 4200, 1500, 1.3) + canto


@som('sopro_haste', 3, -20)
def _(r):
    return sopro_ar(r, j(r, .3), 350, 1900, 500, 1.25) + sopro_ar(r, .3, 1500, 4500, 1800, 1.2) * .3


@som('corte', 4, -16)
def _(r):
    """Lâmina em carne."""
    rasgo = varre(ruido(.14, s(r)), (2500, 11000), (900, 5000), 6) * decai(.14, 30, .001) * .9
    return soma(pancada(r, 90, .12, .5) * .9, cor(.09, 300, 2200, s(r)) * decai(.09, 45, .001) * 1.1, rasgo, (estalos(.12, 90, 800, 4000, s(r), 700) * .5, .01))


@som('pancada', 4, -15)
def _(r):
    """Arma pesada ou contundente em corpo."""
    return soma(pancada(r, 68, .22, .45) * 1.5, cor(.1, 150, 1500, s(r)) * decai(.1, 38, .0008) * 1.3, cor(.04, 1500, 6000, s(r)) * decai(.04, 110) * .7, (estalos(.1, 70, 500, 3000, s(r), 600) * .5, .015))


@som('impacto', 4, -16)
def _(r):
    return soma(pancada(r, 82, .15, .5) * 1.1, cor(.09, 250, 2600, s(r)) * decai(.09, 42, .0008) * 1.2, cor(.05, 2000, 8000, s(r)) * decai(.05, 90) * .5)


@som('impacto_armadura', 4, -16, (.5, .12, .7))
def _(r):
    """Golpe em quem veste placa."""
    return soma(metal(r, j(r, 420, .2), .5, 10, 12) * .7, pancada(r, 90, .12, .5) * .9, cor(.04, 2500, 11000, s(r)) * decai(.04, 110) * .9)


@som('bloqueio', 4, -15, (.7, .16, .8))
def _(r):
    """Aço contra aço."""
    return soma(metal(r, j(r, 780, .18), .9, 11, 5.5, .3, 1.5) * .9, metal(r, j(r, 1900, .2), .4, 6, 14) * .4, cor(.03, 3000, 14000, s(r)) * decai(.03, 150, .0003) * 1.2, pancada(r, 140, .06, .6) * .5)


@som('bloqueio_madeira', 3, -16, (.4, .1, .4))
def _(r):
    return soma(madeira(r, j(r, 210, .15), .3) * 1.2, pancada(r, 95, .1, .55), cor(.05, 800, 5000, s(r)) * decai(.05, 80) * .8, metal(r, 1300, .15, 4, 30) * .2)


@som('guarda', 3, -24)
def _(r):
    return soma(cor(.16, 500, 3500, s(r)) * sino(.16, .35, 1.6) * .8, (metal(r, j(r, 1500, .2), .14, 4, 40) * .3, .05), (pancada(r, 110, .05, .6) * .3, .06))


@som('guarda_quebra', 2, -14, (.8, .2, .7))
def _(r):
    return soma(metal(r, 300, 1.0, 12, 5) * .8, pancada(r, 60, .3, .4) * 1.4, estouro(r, .3, 9000, 800, 16) * .9, (estalos(.4, 70, 1500, 9000, s(r)) * .6, .05))


@som('sacar', 3, -25)
def _(r):
    return soma(cor(.14, 500, 4000, s(r)) * sino(.14, .4, 1.5), (madeira(r, 320, .08) * .4, .08), (cor(.02, 2000, 7000, s(r)) * decai(.02, 160) * .6, .1))


@som('sacar_lamina', 3, -23, (.4, .1, .9))
def _(r):
    d = j(r, .34)
    raspa = varre(ruido(d, s(r)), (1800, 5000), (4500, 13000), 8) * sino(d, .75, 1.6) * .5
    return soma(raspa, (metal(r, j(r, 2500, .1), .45, 9, 9, .3, 2) * .2 + metal(r, j(r, 4100, .1), .3, 6, 14, .3) * .1, d * .8))


@som('sacar_arma', 3, -24)
def _(r):
    return soma(cor(.12, 400, 3500, s(r)) * sino(.12, .4, 1.5) * .8, (metal(r, j(r, 900, .15), .08, 5, 70) * .5 + cor(.015, 1500, 9000, s(r)) * decai(.015, 200), .1), (metal(r, 1500, .06, 4, 90) * .35, .17))


# ---------------------------------------------------------------- armas de fogo

def _tiro(r, corpo_hz, estalo, cauda, grave, d_cauda=.9):
    seco = soma(cor(.004, 1500, 16000, s(r)) * decai(.004, 500, .0002) * 1.6, estouro(r, .16, 15000, estalo, 38) * 1.5,
                pancada(r, corpo_hz, .14, .45) * grave, estouro(r, .3, 2500, 300, 16, 60) * .7)
    eco = estouro(r, d_cauda, 3200, 350, 5.0 / d_cauda, 90) * cauda
    return soma(seco, (eco, .018))


@som('tiro_pistola', 4, -13, (.9, .1, .45))
def _(r):
    return _tiro(r, j(r, 150), 2400, .22, .9, .55)


@som('tiro_fuzil', 4, -12, (1.3, .13, .4))
def _(r):
    return _tiro(r, j(r, 115), 1700, .3, 1.2, .8)


@som('tiro_rajada', 4, -14, (.7, .08, .45))
def _(r):
    """Tiro curto das automáticas: sem cauda comprida, para não embolar."""
    return _tiro(r, j(r, 135), 2200, .12, 1.0, .3)


@som('tiro_espingarda', 4, -11, (1.5, .16, .35))
def _(r):
    return soma(_tiro(r, j(r, 78), 1100, .45, 1.9, 1.1), pancada(r, 52, .3, .5) * 1.2, (estouro(r, .2, 6000, 700, 22) * .6, .012))


@som('tiro_pesado', 3, -11, (1.8, .2, .3))
def _(r):
    """Lança-granadas e canhões: baque oco e grave."""
    oco = seno(rampa_exp(j(r, 210), 95, .22)) * decai(.22, 15) * 1.2
    return soma(oco, pancada(r, 60, .3, .45) * 1.6, estouro(r, .25, 5000, 400, 20) * 1.0, (estouro(r, .8, 1800, 250, 5, 70) * .35, .02))


@som('tiro_silenciado', 4, -20)
def _(r):
    return soma(estouro(r, .09, 5000, 900, 55, 300) * 1.0, pancada(r, 190, .05, .6) * .5, (metal(r, j(r, 1700, .2), .06, 4, 80) * .25, .01), sopro_ar(r, .12, 1500, 4000, 2000) * .4)


@som('tiro_besta', 4, -18)
def _(r):
    corda = dedilhada(j(r, 105), .35, .25, s(r), .985) * decai(.35, 9, .001) * 1.2
    return soma(corda, madeira(r, j(r, 260, .1), .2) * .9, cor(.03, 1500, 8000, s(r)) * decai(.03, 130) * .8, (sopro_ar(r, .18, 1500, 5000, 2500, 1.3) * .5, .02))


@som('tiro_arco', 4, -20)
def _(r):
    corda = dedilhada(j(r, 150), .3, .3, s(r), .98) * decai(.3, 12, .001)
    return soma(corda, (sopro_ar(r, .22, 1800, 6000, 3000, 1.3) * .6, .01), madeira(r, 400, .1) * .3)


def _laser(r, f0, f1, d, corpo=1.0):
    f = rampa_exp(j(r, f0), f1, d, .6)
    y = (seno(f) + quadrada(f * .5, harm=9) * .35 + fm(f0 * .25, f0 * .73, 2.5 * decai(d, 12), d) * .4) * decai(d, 13 / (d / .22), .001)
    chiado = estouro(r, d * .6, 14000, 3000, 30, 2000) * .5
    return soma(y * corpo, chiado, pancada(r, 130, .08, .5) * .6)


@som('laser_pistola', 4, -16, (.6, .12, .9))
def _(r):
    return _laser(r, 2300, 420, .2)


@som('laser_fuzil', 4, -15, (.8, .14, .85))
def _(r):
    return soma(_laser(r, 1700, 240, .26, 1.1), seno(rampa_exp(520, 90, .2)) * decai(.2, 16) * .6)


@som('laser_rajada', 4, -17, (.4, .08, .9))
def _(r):
    return _laser(r, 2600, 700, .12)


@som('laser_pesado', 3, -12, (1.6, .2, .6))
def _(r):
    """Canhão de trilhos: carga curta, estalo e trovão."""
    carga = seno(rampa_exp(300, 2400, .09)) * sino(.09, .9, 2) * .5
    corpo = (serra(rampa_exp(j(r, 900), 55, .5), harm=30) + seno(rampa_exp(160, 38, .5)) * 1.4) * decai(.5, 8, .001)
    return soma(carga, (corpo, .08), (estouro(r, .35, 16000, 1200, 16) * 1.1, .08), (estalos(.5, 120, 2500, 12000, s(r)) * decai(.5, 6) * .7, .1))


@som('pente_sai', 3, -24)
def _(r):
    return soma(metal(r, j(r, 1100, .15), .07, 5, 80) * .7 + cor(.015, 1500, 9000, s(r)) * decai(.015, 220) * 1.2, (cor(.1, 600, 4000, s(r)) * sino(.1, .3, 1.5) * .5, .03), (madeira(r, 420, .06) * .5, .12))


@som('pente_entra', 3, -22)
def _(r):
    return soma(cor(.08, 700, 4500, s(r)) * sino(.08, .6, 1.5) * .5, (metal(r, j(r, 800, .15), .09, 6, 60) * .9 + pancada(r, 170, .04, .6) * .7 + cor(.012, 2000, 10000, s(r)) * decai(.012, 250) * 1.3, .08))


@som('ferrolho', 3, -22)
def _(r):
    def clique(hz):
        return metal(r, j(r, hz, .1), .07, 6, 75) * .8 + cor(.012, 2000, 11000, s(r)) * decai(.012, 260) * 1.2
    return soma(clique(1300), (cor(.07, 1500, 6000, s(r)) * sino(.07, .5) * .35, .03), (clique(900) + pancada(r, 200, .03, .6) * .5, .13))


@som('celula', 3, -22, (.4, .1, .9))
def _(r):
    """Carga de arma futurista."""
    sobe = (seno(rampa_exp(280, 1500, .32, 1.6)) + seno(rampa_exp(560, 3000, .32, 1.6)) * .4) * sino(.32, .85, 1.5) * .6
    return soma(metal(r, 1500, .05, 4, 90) * .5, (sobe, .03), (sino_claro(r, j(r, 1760), .25, 14) * .5, .34))


@som('vazio', 3, -26)
def _(r):
    return metal(r, j(r, 1700, .1), .05, 5, 110) * .8 + cor(.01, 2500, 12000, s(r)) * decai(.01, 300) * 1.3


@som('modo', 3, -25)
def _(r):
    return soma(metal(r, j(r, 2100, .1), .04, 4, 120) + cor(.008, 3000, 12000, s(r)) * decai(.008, 350), (metal(r, j(r, 1500, .1), .05, 4, 100) * .8, .05))


@som('bala_parede', 4, -20)
def _(r):
    """Tiro que erra e bate em pedra ou terra."""
    return soma(cor(.05, 800, 7000, s(r)) * decai(.05, 80, .0005) * 1.3, pancada(r, 160, .05, .6) * .6, (estalos(.2, 110, 1500, 9000, s(r), 1200) * decai(.2, 14) * .8, .01))


@som('ricochete', 4, -21, (.5, .12, .9))
def _(r):
    f = rampa_exp(j(r, 3800, .2), j(r, 1300, .2), .3, .5)
    return soma(cor(.02, 2500, 12000, s(r)) * decai(.02, 180) * 1.1, seno(f) * decai(.3, 13, .001) * .5 + seno(f * 1.51) * decai(.3, 18) * .2)


@som('flecha_crava', 3, -21)
def _(r):
    return soma(madeira(r, j(r, 330, .15), .16) * 1.0, cor(.03, 1200, 7000, s(r)) * decai(.03, 120) * .8, (dedilhada(j(r, 62), .25, .15, s(r), .97) * decai(.25, 14) * .5, .01))


@som('explosao', 3, -10, (2.0, .2, .3))
def _(r):
    return soma(pancada(r, 58, .6, .4) * 2.0, estouro(r, .7, 9000, 180, 7.5) * 1.5, estouro(r, .12, 15000, 2500, 40) * .9, (estalos(1.0, 60, 400, 5000, s(r), 500) * decai(1.0, 3.5) * .7, .08), (cor(1.2, 30, 140, s(r)) * decai(1.2, 3.5, .03) * 1.4, .03))


@som('granada_quica', 3, -23)
def _(r):
    return soma(metal(r, j(r, 900, .15), .1, 5, 55) * .8, pancada(r, 180, .04, .6) * .6)


# ---------------------------------------------------------------- objetos e itens

@som('quebra', 4, -15, (.5, .1, .4))
def _(r):
    """Madeira quebrando."""
    y = soma(pancada(r, 85, .14, .5) * 1.1, cor(.08, 400, 4500, s(r)) * decai(.08, 55, .0006) * 1.3)
    for k in range(r.integers(4, 8)):
        y = soma(y, (madeira(r, r.uniform(180, 700), .16) * r.uniform(.3, .8), r.uniform(.0, .28)))
    return soma(y, (estalos(.45, 80, 900, 7000, s(r), 800) * decai(.45, 7) * .9, .02))


@som('quebra_metal', 3, -15, (.9, .16, .7))
def _(r):
    y = soma(pancada(r, 75, .18, .5) * 1.1, cor(.05, 1500, 11000, s(r)) * decai(.05, 90) * 1.0)
    for k in range(4):
        y = soma(y, (metal(r, r.uniform(240, 900), .7, 8, r.uniform(6, 14)) * r.uniform(.3, .7), r.uniform(0, .22)))
    return y


@som('quebra_pedra', 3, -14, (.6, .12, .35))
def _(r):
    y = soma(pancada(r, 60, .25, .45) * 1.4, estouro(r, .2, 6000, 500, 24) * 1.2)
    return soma(y, (estalos(.7, 55, 300, 4500, s(r), 420, (.3, 1)) * decai(.7, 4.5) * 1.3, .03), (cor(.6, 60, 400, s(r)) * decai(.6, 6, .02) * .9, .02))


@som('quebra_vidro', 3, -16, (.6, .14, .95))
def _(r):
    y = cor(.05, 2500, 15000, s(r)) * decai(.05, 70, .0004) * 1.4
    for k in range(r.integers(14, 22)):
        hz = r.uniform(2200, 9500); d = r.uniform(.06, .3)
        y = soma(y, (modos([(hz, 1, 22 / d * .1 + 12), (hz * 1.63, .4, 30)], d, s(r)) * r.uniform(.1, .45), r.uniform(0, .45) ** 1.6))
    return y


@som('apanhar', 3, -22)
def _(r):
    return soma(cor(.1, 600, 4500, s(r)) * sino(.1, .35, 1.5) * .7, (sino_claro(r, j(r, 990, .03), .25, 16) * .5, .05), (sino_claro(r, j(r, 1480, .03), .3, 14) * .4, .11))


@som('apanhar_arma', 3, -22, (.3, .08, .8))
def _(r):
    return soma(cor(.12, 500, 4000, s(r)) * sino(.12, .4, 1.5) * .7, (metal(r, j(r, 950, .15), .3, 8, 16) * .6 + pancada(r, 150, .05, .6) * .4, .07))


@som('apanhar_municao', 3, -23)
def _(r):
    y = cor(.08, 800, 5000, s(r)) * sino(.08, .4) * .5
    for k in range(4):
        y = soma(y, (metal(r, r.uniform(2400, 4200), .07, 3, 70) * r.uniform(.4, .8), .03 + k * r.uniform(.022, .04)))
    return y


@som('usar', 2, -23)
def _(r):
    """Beber uma poção."""
    y = zeros(n_de(.6))
    for k in range(3):
        d = .11; f = rampa_exp(j(r, 300, .15), j(r, 620, .15), d)
        g = (seno(f) * .6 + cor(d, 300, 2500, s(r)) * .5) * sino(d, .4, 1.4)
        i = int((.05 + k * .17) * SR); y[i:i + len(g)] += g
    return y


@som('cura', 2, -20, (1.2, .3, .9))
def _(r):
    notas = [523.25, 659.25, 783.99, 1046.5]
    y = zeros(n_de(1.0))
    for k, hz in enumerate(notas):
        b = sino_claro(r, hz, .8, 5) * .5
        i = int(k * .07 * SR); y[i:i + len(b)] += b[:len(y) - i]
    return y + varre(ruido(1.0, s(r)), (2000, 5000), (5000, 14000), 8) * sino(1.0, .3, 2) * .12


@som('escudo_recarga', 2, -21, (.8, .25, .9))
def _(r):
    f = rampa_exp(220, 880, .5, 1.5)
    return (seno(f) * .5 + seno(f * 1.5) * .3 + seno(f * 2.01) * .2) * sino(.5, .8, 1.8) + cor(.5, 3000, 12000, s(r)) * sino(.5, .8, 2) * .08


@som('bau', 2, -19, (.6, .14, .5))
def _(r):
    range_ = serra(rampa_exp(j(r, 140), 260, .45), harm=14) * (1 + .8 * seno(31, .45)) * sino(.45, .5, 1) * .35
    return soma(metal(r, 700, .08, 5, 60) * .6, (filtro(range_, 150, 2400), .06), (madeira(r, 150, .3) * 1.0 + pancada(r, 80, .1, .5) * .6, .5))


@som('porta', 2, -20, (.6, .14, .5))
def _(r):
    range_ = serra(rampa_exp(j(r, 95), j(r, 210), .6, .7), harm=16) * (1 + .9 * seno(j(r, 23), .6)) * sino(.6, .4, 1) * .4
    return soma(filtro(range_, 120, 2600), (madeira(r, 120, .3) * .8, .62))


@som('moedas', 3, -20, (.3, .1, .95))
def _(r):
    y = zeros(n_de(.5))
    for k in range(r.integers(5, 8)):
        hz = r.uniform(3200, 6200)
        m = modos([(hz, 1, 28), (hz * 1.34, .6, 35), (hz * 2.11, .3, 50)], .18, s(r)) * r.uniform(.4, 1)
        i = int((k * r.uniform(.035, .06)) * SR); y[i:i + len(m)] += m[:len(y) - i]
    return y


# ---------------------------------------------------------------- interface

@som('clique', 2, -24)
def _(r):
    return modos([(j(r, 1250, .02), 1, 90), (2480, .4, 130)], .07, s(r)) + cor(.006, 2000, 9000, s(r)) * decai(.006, 400) * .5


@som('foco', 1, -30)
def _(r):
    return modos([(1900, 1, 140), (2850, .3, 180)], .04, s(r))


@som('mensagem', 2, -25, (.3, .1, .8))
def _(r):
    """Chegou um aviso: duas notinhas de vidro, baixas."""
    f = j(r, 1320, .03)
    return soma(modos([(f, 1, 22), (f * 2.01, .25, 30)], .22, s(r)), (modos([(f * 1.5, .9, 20), (f * 3.02, .2, 28)], .3, s(r)), .085))


@som('abrir', 1, -23, (.4, .15, .9))
def _(r):
    return soma(sopro_ar(r, .16, 800, 3000, 1600) * .5, (acorde([660, 990], .3, queda=10), .04))


@som('fechar', 1, -24, (.4, .15, .9))
def _(r):
    return soma(sopro_ar(r, .14, 2400, 1000, 600) * .5, (acorde([990, 660], .25, queda=13), .02))


@som('erro', 1, -22)
def _(r):
    b = (quadrada(196, .11, 8) * .5 + seno(196, .11)) * adsr(.11, .004, .05, .7, .03)
    return soma(b, (afina(b, .84), .13)) * .7


@som('confirmar', 1, -21, (.6, .2, .9))
def _(r):
    return soma(sino_claro(r, 783.99, .3, 11), (sino_claro(r, 1174.66, .5, 8), .09))


@som('comprar', 2, -20, (.5, .16, .95))
def _(r):
    y = zeros(n_de(.6))
    for k in range(6):
        hz = r.uniform(3400, 6000)
        m = modos([(hz, 1, 26), (hz * 1.34, .6, 34)], .2, s(r)) * r.uniform(.4, .9)
        i = int(k * r.uniform(.03, .05) * SR); y[i:i + len(m)] += m[:len(y) - i]
    return soma(y, (sino_claro(r, 1046.5, .5, 8) * .5, .22))


@som('forjar', 2, -15, (.9, .18, .7))
def _(r):
    """Martelo na bigorna, três vezes."""
    y = zeros(1)
    for k, forca in enumerate([1.0, .65, 1.0]):
        b = soma(metal(r, j(r, 1050, .04), .7, 10, 7, .2, 1.6) * .8, metal(r, 2600, .3, 5, 16) * .3, pancada(r, 120, .08, .5) * .8, cor(.02, 3000, 14000, s(r)) * decai(.02, 200) * 1.1) * forca
        y = soma(y, (b, k * .27 + (.0 if k < 2 else .06)))
    return y


@som('desmontar', 2, -19, (.5, .14, .7))
def _(r):
    y = zeros(1)
    for k in range(5):
        y = soma(y, (metal(r, r.uniform(500, 2200), .25, 6, r.uniform(14, 30)) * r.uniform(.3, .8) + cor(.012, 2000, 10000, s(r)) * decai(.012, 250) * .6, k * r.uniform(.05, .09)))
    return soma(y, cor(.3, 500, 3500, s(r)) * sino(.3, .3) * .3)


@som('equipar', 2, -22, (.3, .1, .7))
def _(r):
    return soma(cor(.14, 500, 4000, s(r)) * sino(.14, .4, 1.5) * .8, (metal(r, j(r, 800, .15), .2, 7, 22) * .6 + pancada(r, 130, .05, .6) * .5, .09), (cor(.1, 1500, 6000, s(r)) * sino(.1, .3) * .3, .16))


@som('alerta', 1, -19, (.6, .18, .8))
def _(r):
    b = (seno(880, .16) + seno(1320, .16) * .4 + quadrada(440, .16, 6) * .2) * adsr(.16, .005, .05, .8, .06)
    return soma(b, (b, .24))


@som('contagem', 1, -20, (.4, .15, .8))
def _(r):
    return (seno(660, .12) + seno(1320, .12) * .3) * adsr(.12, .003, .04, .7, .05)


@som('largada', 1, -17, (.9, .22, .8))
def _(r):
    return (seno(1320, .5) + seno(1980, .5) * .4 + seno(660, .5) * .5) * adsr(.5, .003, .1, .7, .3)


@som('eliminacao', 2, -18, (1.0, .25, .7))
def _(r):
    return soma(pancada(r, 110, .2, .4) * 1.0, acorde([392, 587.33, 783.99], .7, queda=5) * 1.2, (cor(.3, 2500, 10000, s(r)) * decai(.3, 12, .01) * .15, .0))


@som('onda', 1, -17, (1.6, .3, .6))
def _(r):
    """Trompa de aviso de uma nova onda."""
    f = 146.83 * (1 + .004 * seno(5, 1.3))
    return filtro(serra(f, harm=18) + serra(f * 1.5, harm=12) * .6 + serra(f * 2, harm=10) * .35, 90, 1900) * adsr(1.3, .12, .3, .85, .45)


@som('zona', 1, -19, (1.5, .3, .5))
def _(r):
    f = 110 * (1 + .003 * seno(4, 1.2))
    return filtro(serra(f, harm=14) + serra(f * 1.189, harm=12) * .7, 70, 1400) * adsr(1.2, .2, .3, .8, .5)


@som('fama', 1, -18, (1.4, .3, .9))
def _(r):
    y = zeros(1)
    for k, hz in enumerate([523.25, 659.25, 783.99, 1046.5, 1318.5]):
        y = soma(y, (sino_claro(r, hz, .9, 4.5) * .5 + dedilhada(hz / 2, .8, .6, s(r)) * .35, k * .085))
    return y


@som('missao', 1, -19, (1.2, .28, .9))
def _(r):
    return soma(sino_claro(r, 587.33, .6, 6), (sino_claro(r, 880, .6, 6), .12), (sino_claro(r, 1174.66, .9, 4.5), .24))


@som('viajar', 3, -24)
def _(r):
    """Passo no mapa do mundo."""
    return soma(pancada(r, 100, .06, .6) * .7, cor(.07, 300, 2400, s(r)) * decai(.07, 50) * 1.0, (cor(.08, 900, 5000, s(r)) * decai(.08, 45, .005) * .5, .1), (pancada(r, 110, .05, .6) * .5, .2))


@som('descoberta', 1, -19, (1.6, .32, .85))
def _(r):
    return soma(varre(ruido(.7, s(r)), (800, 2000), (3000, 12000), 8) * sino(.7, .8, 2) * .2, (acorde([392, 493.88, 587.33, 783.99], 1.2, queda=3) * 1.4, .25), (sino_claro(r, 1567.98, .9, 5) * .3, .4))


@som('surgir', 3, -19, (.8, .2, .6))
def _(r):
    return soma(varre(ruido(.5, s(r)), (150, 500), (1500, 6000), 8) * sino(.5, .75, 2) * .9, seno(rampa_exp(90, 260, .5)) * sino(.5, .8, 2) * .6, (pancada(r, 90, .12, .5) * .8, .45))


@som('estrondo', 3, -12, (1.6, .2, .3))
def _(r):
    """Passo e golpe de um chefe."""
    return soma(pancada(r, 46, .5, .5) * 2.0, estouro(r, .4, 3000, 200, 11) * 1.2, (cor(.9, 30, 160, s(r)) * decai(.9, 4.5, .02) * 1.4, .02), (estalos(.6, 50, 300, 3500, s(r), 420) * decai(.6, 5) * .7, .05))


# ---------------------------------------------------------------- estados

@som('queimando', 3, -25)
def _(r):
    return (cor(.5, 250, 2600, s(r)) * (.55 + .45 * filtro(ruido(.5, s(r)), 4, 30) * 6).clip(0, 1.5) + estalos(.5, 26, 1200, 9000, s(r), 900) * 1.5) * sino(.5, .3, 1)


@som('congelar', 3, -17, (.7, .18, .95))
def _(r):
    y = varre(ruido(.3, s(r)), (1500, 5000), (5000, 15000), 8) * sino(.3, .7, 2) * .4
    y = soma(y, estalos(.5, 70, 2500, 13000, s(r), 1400, (.3, 1)) * sino(.5, .5, 1) * 1.3)
    for k in range(7):
        hz = r.uniform(2400, 7500)
        y = soma(y, (modos([(hz, 1, 20), (hz * 1.52, .5, 28)], .25, s(r)) * r.uniform(.15, .4), r.uniform(.05, .38)))
    return soma(y, (pancada(r, 150, .08, .5) * .7 + cor(.04, 1500, 9000, s(r)) * decai(.04, 90), .3))


@som('descongelar', 3, -18, (.5, .14, .95))
def _(r):
    y = cor(.05, 2000, 14000, s(r)) * decai(.05, 70, .0005) * 1.2
    for k in range(10):
        hz = r.uniform(2600, 8500)
        y = soma(y, (modos([(hz, 1, 30), (hz * 1.6, .4, 40)], .15, s(r)) * r.uniform(.15, .4), r.uniform(0, .3) ** 1.5))
    return y


@som('paralisado', 3, -19, (.4, .1, .8))
def _(r):
    z = serra(j(r, 105), .45, 30) * (filtro(ruido(.45, s(r)), 15, 90) * 9).clip(-1, 1)
    return filtro(z, 400, 9000) * sino(.45, .15, 1.2) + estalos(.45, 60, 3000, 14000, s(r), 2500) * 1.2


@som('preso', 3, -19, (.4, .1, .5))
def _(r):
    """Raízes prendendo."""
    range_ = serra(rampa_exp(j(r, 70), j(r, 150), .4), harm=20) * (filtro(ruido(.4, s(r)), 12, 50) * 10).clip(0, 1) * sino(.4, .5, 1)
    return soma(filtro(range_, 150, 3000) * .9, estalos(.4, 40, 500, 5000, s(r), 700) * 1.0, cor(.4, 1500, 7000, s(r)) * sino(.4, .4) * .25)


@som('escudo_quebra', 3, -15, (.8, .2, .9))
def _(r):
    y = soma(pancada(r, 120, .15, .4) * .8, seno(rampa_exp(1400, 240, .3)) * decai(.3, 11) * .6, cor(.05, 2000, 14000, s(r)) * decai(.05, 70) * 1.1)
    for k in range(12):
        hz = r.uniform(1800, 7000)
        y = soma(y, (modos([(hz, 1, 18), (hz * 1.5, .4, 26)], .25, s(r)) * r.uniform(.12, .35), r.uniform(0, .35) ** 1.4))
    return y


@som('escudo_bate', 3, -19, (.4, .14, .9))
def _(r):
    """Golpe absorvido por um domo mágico."""
    return soma(seno(rampa_exp(j(r, 520), 300, .25)) * decai(.25, 13) * .9, seno(rampa_exp(j(r, 1040), 620, .2)) * decai(.2, 18) * .35, cor(.06, 1500, 9000, s(r)) * decai(.06, 60) * .5, pancada(r, 110, .08, .5) * .5)


# ---------------------------------------------------------------- magia: as formas (sem elemento)

@som('fm_preparo', 3, -24, (.6, .2, .8))
def _(r):
    """Juntando energia antes de soltar."""
    d = j(r, .5)
    return varre(ruido(d, s(r)), (200, 600), (1800, 7000), 8) * sino(d, .9, 2.4) * .7 + seno(rampa_exp(j(r, 150), j(r, 620), d, 1.6)) * sino(d, .92, 2.6) * .45


@som('fm_projetil', 3, -21)
def _(r):
    return soma(sopro_ar(r, .32, 500, 2600, 900, 1.5, .25), pancada(r, 120, .1, .45) * .7)


@som('fm_cone', 3, -20)
def _(r):
    return sopro_ar(r, .7, 250, 1900, 500, 1.8, .22) * 1.1 + cor(.7, 80, 300, s(r)) * sino(.7, .25, 1.4) * .6


@som('fm_pulso', 3, -15, (1.0, .18, .5))
def _(r):
    return soma(pancada(r, 70, .4, .4) * 1.6, sopro_ar(r, .55, 300, 2200, 250, 1.8, .15) * 1.2, cor(.03, 1500, 9000, s(r)) * decai(.03, 120) * .7)


@som('fm_area', 3, -20, (.9, .2, .6))
def _(r):
    return soma(seno(rampa_exp(j(r, 220), 80, .5)) * decai(.5, 7, .02) * .9, sopro_ar(r, .6, 200, 1500, 350, 1.8, .3), (pancada(r, 75, .2, .5) * .8, .12))


@som('fm_parede', 3, -17, (.7, .15, .4))
def _(r):
    sobe = (cor(.5, 50, 500, s(r)) + estalos(.5, 60, 300, 3500, s(r), 500) * 1.2) * sino(.5, .7, 1.4)
    return soma(sobe, seno(rampa_exp(60, 130, .5)) * sino(.5, .8, 1.6) * .8, (pancada(r, 62, .25, .5) * 1.4 + cor(.08, 300, 3500, s(r)) * decai(.08, 45), .46))


@som('fm_avanco', 3, -19)
def _(r):
    return soma(sopro_ar(r, .34, 300, 3400, 500, 1.6, .35) * 1.2, sopro_ar(r, .34, 1500, 7000, 2000, 1.3, .35) * .35, pancada(r, 100, .08, .5) * .5)


@som('fm_feixe', 2, -19, (.5, .12, .8))
def _(r):
    """Feixe contínuo: dura o que dura o raio."""
    d = 1.3; base = j(r, 138)
    corpo = (serra(base, d, 20) * .5 + serra(base * 1.005, d, 20) * .5 + seno(base * 2.99, d) * .3) * (1 + .15 * seno(27, d))
    return (filtro(corpo, 100, 4200) + cor(d, 2500, 11000, s(r)) * .22 * (1 + .5 * seno(41, d))) * adsr(d, .04, .2, .85, .28)


@som('fm_chuva', 3, -21)
def _(r):
    """Coisas caindo do céu, uma atrás da outra."""
    y = zeros(n_de(1.0))
    for k in range(5):
        d = r.uniform(.25, .38); f = rampa_exp(r.uniform(2600, 3800), r.uniform(600, 900), d, 1.4)
        a = (seno(f) * .25 + sopro_ar(r, d, 3000, 1500, 600, 1.4, .7)) * sino(d, .85, 2)
        i = int((k * .15 + r.uniform(0, .05)) * SR); y[i:i + len(a)] += a[:len(y) - i]
    return y


@som('fm_armadilha', 2, -23, (.4, .12, .8))
def _(r):
    return soma(metal(r, 1300, .08, 5, 70) * .7, (seno(rampa_exp(400, 900, .16)) * sino(.16, .8, 1.5) * .45, .07), (metal(r, 2100, .06, 4, 90) * .5, .24))


@som('fm_armadilha_dispara', 3, -16, (.5, .12, .7))
def _(r):
    return soma(metal(r, j(r, 900, .1), .3, 8, 20) * .8, cor(.03, 2000, 12000, s(r)) * decai(.03, 150) * 1.3, pancada(r, 110, .12, .45) * 1.0, (sopro_ar(r, .25, 400, 2800, 500, 1.6, .2) * .8, .01))


@som('fm_escudo', 3, -19, (.9, .25, .85))
def _(r):
    f = rampa_exp(j(r, 160), j(r, 420), .55, .6)
    corpo = (seno(f) + seno(f * 2.005) * .5 + seno(f * 3.01) * .25) * sino(.55, .55, 1.5)
    return soma(corpo * .7, varre(ruido(.55, s(r)), (500, 1500), (2500, 9000), 8) * sino(.55, .6, 1.8) * .3, (sino_claro(r, j(r, 1320), .5, 8) * .3, .3))


@som('fm_invocar', 3, -17, (1.2, .25, .6))
def _(r):
    puxa = inverte(estouro(r, .55, 7000, 400, 9)) * .8
    return soma(puxa, seno(rampa_exp(60, 240, .55, 2)) * sino(.55, .9, 2.4) * .8, (pancada(r, 72, .3, .45) * 1.5 + cor(.06, 500, 6000, s(r)) * decai(.06, 60) * 1.0, .55), (sopro_ar(r, .4, 300, 1500, 250, 1.8, .15) * .7, .56))


@som('fm_torreta', 2, -18, (.5, .12, .7))
def _(r):
    y = zeros(1)
    for k in range(6):
        y = soma(y, (metal(r, j(r, 1300 + k * 120, .05), .05, 5, 90) * .7 + cor(.01, 2000, 10000, s(r)) * decai(.01, 300), k * .055))
    return soma(y, (metal(r, 420, .5, 9, 10) * .9 + pancada(r, 95, .12, .5) * 1.0, .38), (seno(rampa_exp(300, 900, .25)) * sino(.25, .8) * .3, .45))


@som('fm_torre', 2, -18, (1.4, .28, .6))
def _(r):
    zum = (seno(98, 1.0) + seno(147, 1.0) * .6 + seno(196.5, 1.0) * .4) * adsr(1.0, .25, .3, .8, .4)
    return soma(pancada(r, 65, .25, .5) * 1.3, cor(.1, 200, 2500, s(r)) * decai(.1, 40), (zum * .8, .05), (sino_claro(r, 784, .9, 4.5) * .35, .3))


@som('fm_passiva_liga', 2, -22, (.8, .25, .9))
def _(r):
    return soma(acorde([330, 495, 660], .6, queda=5, ataque=.04), varre(ruido(.4, s(r)), (800, 2000), (3000, 10000), 6) * sino(.4, .7, 2) * .15)


@som('fm_passiva_desliga', 2, -24, (.6, .2, .8))
def _(r):
    return soma(acorde([660, 495, 330], .45, queda=7, ataque=.02) * .9, varre(ruido(.3, s(r)), (3000, 9000), (600, 1500), 6) * sino(.3, .2, 2) * .15)


@som('fm_voa', 3, -26)
def _(r):
    """Projétil mágico passando."""
    return sopro_ar(r, .5, 400, 1400, 500, 1.6, .5) + seno(rampa_exp(j(r, 420), j(r, 300), .5)) * sino(.5, .5, 1.5) * .25


@som('sem_energia', 1, -24)
def _(r):
    return soma(seno(rampa_exp(330, 180, .16)) * decai(.16, 16, .004), cor(.1, 300, 2000, s(r)) * decai(.1, 30) * .5)


# ---------------------------------------------------------------- magia: os oito elementos
# Cada elemento tem três sons: lançar (sai da mão), impacto (acerta) e área (fica no lugar).

def fogo_rugido(r, d, pico=.2):
    tremor = (.6 + filtro(ruido(d, s(r)), 3, 22) * 7).clip(.1, 1.6)
    return (cor(d, 70, 900, s(r)) * 1.3 + cor(d, 900, 4500, s(r)) * .45) * tremor * sino(d, pico, 1.3)


@som('mg_fogo_lancar', 3, -18)
def _(r):
    return soma(fogo_rugido(r, .55, .15), sopro_ar(r, .35, 300, 2200, 500, 1.7, .2) * .9, estalos(.5, 40, 1500, 9000, s(r), 900) * .7, pancada(r, 85, .15, .45) * .8)


@som('mg_fogo_impacto', 3, -13, (1.2, .16, .4))
def _(r):
    return soma(pancada(r, 62, .45, .42) * 1.7, estouro(r, .5, 8000, 220, 9) * 1.4, (fogo_rugido(r, .9, .08) * 1.0, .03), (estalos(.9, 45, 1200, 9000, s(r), 800) * decai(.9, 3) * .9, .06))


@som('mg_fogo_area', 2, -21)
def _(r):
    return fogo_rugido(r, 1.6, .3) + estalos(1.6, 35, 1200, 10000, s(r), 900) * sino(1.6, .4, .8) * 1.1


def gelo_cacos(r, d, quantos, vol=.4):
    y = zeros(n_de(d))
    for k in range(quantos):
        hz = r.uniform(2600, 9000); dd = r.uniform(.08, .3)
        m = modos([(hz, 1, 16), (hz * 1.47, .5, 22), (hz * 2.3, .25, 34)], dd, s(r)) * r.uniform(.2, 1) * vol
        i = int(r.uniform(0, d - dd) ** 1.0 * SR); y[i:i + len(m)] += m
    return y


@som('mg_gelo_lancar', 3, -19, (.6, .16, .95))
def _(r):
    return soma(varre(ruido(.4, s(r)), (1200, 4000), (4000, 15000), 8) * sino(.4, .3, 1.8) * .7, gelo_cacos(r, .4, 7, .3), sopro_ar(r, .3, 700, 3500, 1200, 1.5, .25) * .6, sino_claro(r, j(r, 2093), .4, 9) * .25)


@som('mg_gelo_impacto', 3, -15, (.9, .2, .95))
def _(r):
    return soma(cor(.05, 1800, 15000, s(r)) * decai(.05, 65, .0004) * 1.4, pancada(r, 130, .12, .45) * .9, gelo_cacos(r, .6, 18, .4) * decai(.6, 3), estalos(.5, 80, 2500, 14000, s(r), 1500) * decai(.5, 6) * 1.2, estouro(r, .25, 9000, 1500, 20, 500) * .7)


@som('mg_gelo_area', 2, -22, (.8, .2, .95))
def _(r):
    vento = varre(ruido(1.6, s(r)), (900, 2500), (1500, 5000), 8) * sino(1.6, .4, .9) * .5
    return vento + gelo_cacos(r, 1.6, 14, .28) + estalos(1.6, 28, 3000, 14000, s(r), 1800) * sino(1.6, .5, .8) * .8


def raio_zumbido(r, d, hz=95):
    z = serra(j(r, hz), d, 40) * (filtro(ruido(d, s(r)), 20, 140) * 8).clip(-1, 1)
    return filtro(z, 350, 10000)


@som('mg_raio_lancar', 3, -17, (.5, .12, .85))
def _(r):
    return soma(cor(.012, 2000, 16000, s(r)) * decai(.012, 220, .0002) * 1.6, raio_zumbido(r, .35) * decai(.35, 8, .002) * 1.2, estalos(.35, 130, 3000, 15000, s(r), 2500) * decai(.35, 6) * 1.2, pancada(r, 140, .1, .4) * .7)


@som('mg_raio_impacto', 3, -12, (1.6, .2, .6))
def _(r):
    """O estalo e o trovão logo atrás."""
    estalo = cor(.02, 1500, 16000, s(r)) * decai(.02, 140, .0002) * 2.0 + estouro(r, .18, 15000, 2000, 28, 400) * 1.5
    trovao = (cor(1.1, 35, 320, s(r)) * (.5 + filtro(ruido(1.1, s(r)), 2, 14) * 8).clip(.1, 1.8)) * decai(1.1, 3.6, .01) * 1.8
    return soma(estalo, pancada(r, 75, .3, .4) * 1.5, (trovao, .03), (raio_zumbido(r, .4) * decai(.4, 9) * .9, .02))


@som('mg_raio_area', 2, -21, (.4, .1, .85))
def _(r):
    return raio_zumbido(r, 1.5, 70) * (.5 + .5 * (filtro(ruido(1.5, s(r)), 3, 16) * 8).clip(-1, 1)) * sino(1.5, .4, .8) * .9 + estalos(1.5, 55, 3000, 15000, s(r), 2500) * 1.3


def natureza_ranger(r, d, f0=75, f1=150):
    y = serra(rampa_exp(j(r, f0), j(r, f1), d), harm=22) * (filtro(ruido(d, s(r)), 10, 55) * 10).clip(0, 1)
    return filtro(y, 140, 3200)


def folhas(r, d):
    return cor(d, 2200, 10000, s(r)) * (.4 + filtro(ruido(d, s(r)), 6, 30) * 8).clip(0, 1.6) * .5 + estalos(d, 90, 2500, 11000, s(r), 1600) * .9


@som('mg_natureza_lancar', 3, -19)
def _(r):
    return soma(natureza_ranger(r, .35) * sino(.35, .3, 1.2) * .9, folhas(r, .45) * sino(.45, .25, 1.3), sopro_ar(r, .3, 500, 2400, 800, 1.5, .25) * .6, dedilhada(j(r, 98), .4, .2, s(r), .975) * .5)


@som('mg_natureza_impacto', 3, -15, (.6, .14, .5))
def _(r):
    y = soma(pancada(r, 85, .2, .45) * 1.2, cor(.08, 300, 3500, s(r)) * decai(.08, 45, .0006) * 1.2, (folhas(r, .5) * decai(.5, 6, .01) * 1.1, .01))
    for k in range(5):
        y = soma(y, (madeira(r, r.uniform(200, 650), .15) * r.uniform(.3, .7), r.uniform(0, .2)))
    return soma(y, (natureza_ranger(r, .3, 120, 70) * decai(.3, 9) * .7, .03))


@som('mg_natureza_area', 2, -21)
def _(r):
    return natureza_ranger(r, 1.5, 60, 110) * sino(1.5, .35, .9) * .7 + folhas(r, 1.5) * sino(1.5, .4, .8) * .9 + estalos(1.5, 18, 400, 3000, s(r), 600) * .8


def vento_uivo(r, d, f0, f1, vol=.3):
    """Assobio estreito no meio do vento."""
    x = ruido(d, s(r)); y = np.zeros(len(x)); u = np.linspace(0, 1, len(x))
    for k in range(8):
        c = k / 7; f = f0 * (f1 / f0) ** c
        y += filtro(x, f * .96, f * 1.04, .08) * np.clip(1 - np.abs(u - c) * 7, 0, 1)
    return y / (np.max(np.abs(y)) + 1e-9) * vol


@som('mg_vento_lancar', 3, -19)
def _(r):
    return soma(sopro_ar(r, .5, 250, 2600, 450, 1.9, .3) * 1.2, vento_uivo(r, .5, j(r, 700), j(r, 1500)) * sino(.5, .35, 1.5), sopro_ar(r, .5, 2500, 8000, 3000, 1.4, .3) * .3)


@som('mg_vento_impacto', 3, -16, (.7, .15, .6))
def _(r):
    return soma(pancada(r, 78, .25, .45) * 1.2, sopro_ar(r, .6, 500, 3200, 250, 2.0, .1) * 1.4, vento_uivo(r, .5, j(r, 1700), j(r, 600)) * decai(.5, 6, .01), cor(.6, 60, 250, s(r)) * decai(.6, 6, .01) * .8)


@som('mg_vento_area', 2, -22)
def _(r):
    lento = (.5 + filtro(ruido(1.7, s(r)), .7, 3) * 16).clip(.15, 1.6)
    return (cor(1.7, 180, 1500, s(r)) * 1.0 + cor(1.7, 1500, 6000, s(r)) * .3) * lento * sino(1.7, .45, .8) + vento_uivo(r, 1.7, 600, 1100, .25) * sino(1.7, .5, 1.5) * lento


def terra_pedras(r, d, por_s=40):
    return estalos(d, por_s, 250, 4200, s(r), 420, (.3, 1.0))


@som('mg_terra_lancar', 3, -17, (.5, .12, .35))
def _(r):
    return soma(cor(.45, 40, 420, s(r)) * sino(.45, .35, 1.3) * 1.6, terra_pedras(r, .45, 55) * sino(.45, .4, 1) * 1.2, pancada(r, 58, .22, .5) * 1.2, sopro_ar(r, .3, 200, 1300, 300, 1.7, .3) * .6)


@som('mg_terra_impacto', 3, -12, (.9, .15, .3))
def _(r):
    return soma(pancada(r, 50, .5, .45) * 2.0, estouro(r, .3, 5000, 300, 16) * 1.3, (terra_pedras(r, .9, 60) * decai(.9, 3.6) * 1.4, .03), (cor(.8, 30, 220, s(r)) * decai(.8, 5, .01) * 1.5, .01))


@som('mg_terra_area', 2, -20)
def _(r):
    tremor = (.5 + filtro(ruido(1.6, s(r)), 2, 12) * 9).clip(.15, 1.7)
    return cor(1.6, 30, 260, s(r)) * tremor * sino(1.6, .4, .8) * 1.7 + terra_pedras(r, 1.6, 30) * sino(1.6, .45, .8) * 1.1


@som('mg_luz_lancar', 3, -19, (1.0, .26, .95))
def _(r):
    base = j(r, 880, .02)
    return soma(sino_claro(r, base, .6, 6) * .6, (sino_claro(r, base * 1.5, .5, 7) * .4, .04), varre(ruido(.4, s(r)), (2500, 7000), (6000, 16000), 8) * sino(.4, .35, 2) * .3, sopro_ar(r, .25, 1200, 5000, 2200, 1.4, .25) * .4)


@som('mg_luz_impacto', 3, -15, (1.4, .28, .95))
def _(r):
    base = j(r, 523.25, .02)
    y = soma(cor(.04, 2500, 16000, s(r)) * decai(.04, 80, .0004) * 1.2, pancada(r, 130, .15, .45) * .8)
    for k, m in enumerate([1, 1.25, 1.5, 2, 3]):
        y = soma(y, (sino_claro(r, base * m, .9, 4.5) * .35, k * .012))
    return soma(y, varre(ruido(.5, s(r)), (6000, 16000), (2000, 6000), 8) * decai(.5, 7, .003) * .35)


@som('mg_luz_area', 2, -22, (1.5, .3, .95))
def _(r):
    d = 1.7; t = tempo(d)
    coro = sum(seno(hz * (1 + .003 * np.sin(TAU * (4 + k) * t))) * (.5 + .5 * np.sin(TAU * (.6 + k * .23) * t + k)) for k, hz in enumerate([523.25, 784, 1046.5, 1568])) / 4
    return coro * sino(d, .45, .9) * .9 + cor(d, 5000, 15000, s(r)) * sino(d, .5, 1) * .12 + gelo_cacos(r, d, 6, .12)


def sombra_sussurro(r, d):
    return varre(ruido(d, s(r)), (1800, 5000), (300, 900), 8) * (.4 + filtro(ruido(d, s(r)), 5, 28) * 8).clip(0, 1.6) * .6


@som('mg_sombra_lancar', 3, -19, (1.0, .25, .35))
def _(r):
    b = j(r, 82)
    zumbe = (seno(b, .6) + seno(b * 1.06, .6) + seno(b * 1.5, .6) * .4) * sino(.6, .3, 1.3) * .5
    return soma(inverte(estouro(r, .28, 5000, 300, 14)) * .8, (zumbe, .05), (sombra_sussurro(r, .5) * sino(.5, .2, 1.3), .2), (pancada(r, 70, .2, .4) * .9, .27))


@som('mg_sombra_impacto', 3, -15, (1.4, .25, .3))
def _(r):
    b = j(r, 61)
    zumbe = (seno(rampa_exp(b * 2, b, .8)) + seno(rampa_exp(b * 2.12, b * 1.06, .8))) * decai(.8, 4, .005) * .9
    return soma(pancada(r, 55, .4, .4) * 1.6, estouro(r, .3, 3500, 200, 14) * 1.0, zumbe, (sombra_sussurro(r, .8) * decai(.8, 4, .02) * 1.0, .03))


@som('mg_sombra_area', 2, -22, (1.2, .28, .3))
def _(r):
    d = 1.7; b = j(r, 73)
    return (seno(b, d) + seno(b * 1.045, d) + seno(b * 1.498, d) * .5 + seno(b * 2.02, d) * .25) * sino(d, .45, .9) * .5 + sombra_sussurro(r, d) * sino(d, .5, .8) * .9


# Misturas com nome próprio: som único, por cima dos dois elementos.
@som('mg_vapor', 2, -20)
def _(r):
    return varre(ruido(.9, s(r)), (2500, 12000), (900, 5000), 8) * decai(.9, 3.5, .01) + estalos(.5, 50, 800, 5000, s(r), 700) * .5


@som('mg_magma', 2, -17, (.6, .12, .3))
def _(r):
    bolhas = zeros(n_de(.9))
    for k in range(9):
        hz = r.uniform(90, 260); d = r.uniform(.05, .12)
        b = seno(rampa_exp(hz, hz * 1.8, d)) * sino(d, .6, 1.5) * .6
        i = int(r.uniform(0, .7) * SR); bolhas[i:i + len(b)] += b
    return soma(bolhas, fogo_rugido(r, .9, .2) * .8, terra_pedras(r, .9, 25) * .8)


# ---------------------------------------------------------------- voz
# Esforço, dor e queda: pulso de garganta passando por formantes de vogal, com ar. O jogo afina cada lutador num tom.

def voz(r, d, f0, f1, vogais, ar=.25, aspero=.0, pico=.15):
    """vogais: lista de (formante1, formante2) por onde a boca passa ao longo do som."""
    n = n_de(d); t = np.arange(n) / SR; u = np.linspace(0, 1, n)
    tom = rampa_exp(f0, f1, d, .7) * (1 + .02 * filtro(r.uniform(-1, 1, n), 3, 25) * 8) * (1 + .01 * np.sin(TAU * 6 * t))
    fonte = serra(tom, harm=34) + (serra(tom * .5, harm=20) * aspero if aspero else 0)       # a metade do tom dá a voz rasgada
    fonte = fonte * (1 - ar * .5) + filtro(r.uniform(-1, 1, n), 400, 7000) * ar * (.6 + .4 * np.abs(serra(tom, harm=6)))
    y = np.zeros(n); k = len(vogais)
    for i, (a1, a2) in enumerate(vogais):
        peso = np.clip(1 - np.abs(u * max(k - 1, 1) - i), 0, 1) if k > 1 else 1.0
        y += (filtro(fonte, a1 * .82, a1 * 1.2, .3) + filtro(fonte, a2 * .88, a2 * 1.13, .28) * .5 + filtro(fonte, 2400, 3300, .3) * .16 + filtro(fonte, 80, 300) * .25) * peso
    return y * sino(d, pico, 1.4)


A_, O_, U_, E_, H_ = (760, 1200), (520, 900), (360, 750), (560, 1750), (640, 1100)


@som('voz_esforco', 4, -21, (.25, .06, .5))
def _(r):
    """O 'hã!' de quem desfere um golpe."""
    b = j(r, 150, .12)
    return voz(r, j(r, .2, .15), b * 1.25, b * .85, [H_, A_] if r.random() < .5 else [E_, A_], .35, .3, .12)


@som('voz_esforco_forte', 4, -19, (.3, .07, .5))
def _(r):
    b = j(r, 140, .12)
    return voz(r, j(r, .36, .12), b * 1.15, b * 1.35, [O_, A_, A_], .3, .55, .35)


@som('voz_dor', 4, -20, (.25, .06, .5))
def _(r):
    b = j(r, 170, .12)
    return voz(r, j(r, .24, .15), b * 1.4, b * .8, [A_, O_] if r.random() < .5 else [E_, U_], .3, .35, .08)


@som('voz_dor_forte', 3, -18, (.3, .07, .5))
def _(r):
    b = j(r, 165, .1)
    return voz(r, j(r, .42, .1), b * 1.5, b * .7, [A_, A_, O_], .28, .6, .1)


@som('voz_morte', 3, -19, (.5, .1, .45))
def _(r):
    b = j(r, 150, .1)
    return voz(r, j(r, .75, .1), b * 1.2, b * .52, [A_, O_, U_, U_], .45, .4, .08)


@som('voz_folego', 3, -27)
def _(r):
    """Respiração de esforço, na esquiva."""
    d = j(r, .22)
    return (filtro(r.uniform(-1, 1, n_de(d)), 500, 1400, .4) + filtro(r.uniform(-1, 1, n_de(d)), 1800, 3200, .4) * .6) * sino(d, .3, 1.5)


# ---------------------------------------------------------------- ambiente curto

@som('fogueira', 2, -26)
def _(r):
    return fogo_rugido(r, 2.0, .5) * .5 + estalos(2.0, 22, 1200, 9000, s(r), 900) * 1.3


@som('agua_mergulho', 3, -17, (.5, .12, .7))
def _(r):
    y = soma(pancada(r, 80, .2, .45) * 1.2, cor(.6, 500, 7000, s(r)) * decai(.6, 7, .01) * 1.3)
    for k in range(12):
        hz = r.uniform(300, 1400); d = r.uniform(.03, .08)
        y = soma(y, (seno(rampa_exp(hz, hz * 2, d)) * sino(d, .5) * .3, r.uniform(.05, .6)))
    return y


def main():
    arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    pasta = arg[0] if arg else os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/electus/audio/sfx')
    so = set(arg[1:])
    total = 0
    for nome, (f, variacoes, forte, sala) in SONS.items():
        if so and nome not in so:
            continue
        for k in range(variacoes):
            r = np.random.default_rng(semente(nome, k))
            x = f(r)
            if sala:
                x = reverb(x, sala[0], sala[1], sala[2], sem=semente(nome) % 7 + 1)
            x = apara(x)
            x = satura(nivela(x, 1.0), 1.15)
            ganho = 10 ** ((forte - volume_medio(x)) / 20)
            x = x * min(ganho, .97 / np.max(np.abs(x)))
            gravar(os.path.join(pasta, '%s_%d.ogg' % (nome, k + 1)), x)
            total += 1
            print('SOM %-24s %d  %.2f s  pico %.2f  médio %.1f dB' % (nome, k + 1, len(x) / SR, np.max(np.abs(x)), volume_medio(x)))
    print('TOTAL', total, 'arquivos,', len(SONS), 'sons')


main()
