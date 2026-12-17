"""Pacote contemporâneo: cidade de tijolo e concreto, rua, armas de hoje e armas de energia que faltavam ao futurista.
Uso: blender -b -P tools/blender/modelar_contemporaneo.py -- assets/electus/contemporaneo
As medidas das peças cabem nas caixas de colisão de data/catalogo.json (no Blender: x, -z, y)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *

PASTA = sys.argv[sys.argv.index('--') + 1]
os.makedirs(PASTA, exist_ok=True)
L = math.pi / 2
CORES = {'tijolo': ((.40, .15, .09), 0, .9), 'tijolo2': ((.30, .11, .07), 0, .9), 'reboco': ((.62, .55, .44), 0, .9), 'concreto': ((.36, .36, .35), 0, .95), 'escuro': ((.045, .05, .055), .2, .6),
         'asfalto': ((.09, .09, .10), 0, .95), 'metal': ((.40, .42, .45), .7, .4), 'aco': ((.16, .17, .19), .7, .4), 'vidro': ((.10, .22, .30), .3, .12), 'branco': ((.74, .74, .72), 0, .6), 'vermelho': ((.55, .05, .04), .1, .4),
         'azul': ((.05, .18, .42), .1, .45), 'amarelo': ((.85, .50, .04), 0, .6), 'verde': ((.08, .27, .14), .1, .6), 'madeira': ((.34, .19, .09), 0, .8), 'papelao': ((.50, .34, .18), 0, .95), 'borracha': ((.03, .03, .032), 0, .95),
         'pano': ((.16, .24, .36), 0, 1)}


def M(n):
    if n == 'luz':
        return mat('c_luz', (1.0, .72, .35), 0, .4, emite=3.0)
    if n == 'energia':
        return mat('f_luz', (.12, .85, .95), 0, .4, emite=3.0)
    if n == 'farol':
        return mat('c_farol', (1, .95, .8), 0, .3, emite=1.2)
    return mat('c_' + n, *CORES[n])


def cx(t, p, m, ch=.02, rot=(0, 0, 0)):
    return caixa(t, p, M(m), ch, rot)


def cil(r, h, p, m, rot=(0, 0, 0), lados=14, ch=.01, r2=None):
    return cone(r, r if r2 is None else r2, h, p, M(m), lados, rot, ch)


def tijolos(x0, x1, z0, z1, semente=1):
    """Parede de tijolo: corpo e fiadas saltadas em tons diferentes."""
    w, h, xc, zc = x1 - x0, z1 - z0, (x0 + x1) / 2, (z0 + z1) / 2
    cx((w, .8, h), (xc, 0, zc), 'tijolo2', 0)
    R = random.Random(semente + int(x0 * 10))
    lin = int(h / .3)
    for i in range(lin):
        x, z = x0 + (.0 if i % 2 else .3), z0 + (i + .5) * h / lin
        while x < x1 - .12:
            c = min(.58, x1 - x - .02)
            if R.random() < .62:
                cx((c - .04, .88, h / lin - .05), (x + c / 2, 0, z), 'tijolo', 0)
            x += .6


def viga(x0, x1, z, h=.22):
    cx((x1 - x0, .96, h), ((x0 + x1) / 2, 0, z), 'concreto', .03)


def janela(x, z, w, h):
    for s in (-1, 1):
        cx((w + .16, .06, h + .16), (x, s * .44, z), 'branco', .01)
        cx((w, .06, h), (x, s * .46, z), 'vidro', 0)
        cx((.05, .07, h), (x, s * .465, z), 'branco', 0); cx((w, .07, .05), (x, s * .465, z), 'branco', 0)


def muro():
    viga(-2, 2, .11); tijolos(-2, 2, .22, 3.8); viga(-2, 2, 3.9, .2)
    janela(-.9, 2.2, 1.0, 1.2)
    cx((.8, .3, .5), (1.1, -.55, 2.7), 'branco', .03); cil(.18, .03, (1.1, -.71, 2.7), 'escuro', (L, 0, 0))


def muro_meio():
    viga(-1, 1, .11); tijolos(-1, 1, .22, 3.8); viga(-1, 1, 3.9, .2)


def muro_janela():
    viga(-2, 2, .11); tijolos(-2, 2, .22, .95); viga(-2, 2, 1.0, .1); tijolos(-2, -.82, 1.05, 3.8, 2); tijolos(.82, 2, 1.05, 3.8, 3); tijolos(-.82, .82, 2.9, 3.8, 4); viga(-2, 2, 3.9, .2)
    cx((1.64, .9, .1), (0, 0, 2.85), 'branco', .01)
    cx((1.9, .9, .05), (0, -.75, 2.75), 'vermelho', .01, (.35, 0, 0)); cx((1.9, .9, .05), (0, .75, 2.75), 'vermelho', .01, (-.35, 0, 0))


def muro_porta():
    viga(-2, -.9, .11); viga(.9, 2, .11); tijolos(-2, -.9, .22, 3.8, 5); tijolos(.9, 2, .22, 3.8, 6); tijolos(-.9, .9, 2.65, 3.8, 7); viga(-2, 2, 3.9, .2)
    for x in (-.88, .88):
        cx((.1, .94, 2.6), (x, 0, 1.3), 'branco', .01)
    cx((1.8, .94, .1), (0, 0, 2.62), 'branco', .01)
    for s in (-1, 1):
        cx((1.5, .06, .42), (0, s * .46, 3.15), 'azul', .02); cx((1.2, .07, .06), (0, s * .47, 3.15), 'luz', 0)


def muro_quebrado():
    viga(-2, 2, .11); tijolos(-2, -.65, .22, 3.7, 8); tijolos(-.65, .8, .22, 1.35, 9); tijolos(.8, 2, .22, 3.3, 10)
    R = random.Random(4)
    for k in range(6):
        x = -.55 + k * .25
        ligar((x, R.uniform(-.2, .2), 1.3), (x + R.uniform(-.1, .1), R.uniform(-.2, .2), 1.3 + R.uniform(.3, .8)), .02, .02, M('aco'), 5)
    for k in range(8):
        cx((.3, .2, .16), (R.uniform(-.6, .8), R.uniform(-.45, -.3), R.uniform(.1, .3)), 'tijolo', .02, (R.random(), R.random(), R.random()))


def pilar():
    cx((1.1, 1.1, .3), (0, 0, .15), 'concreto', .04); cx((.86, .86, 3.5), (0, 0, 2.0), 'tijolo', .03); cx((1.1, 1.1, .3), (0, 0, 3.85), 'concreto', .04)
    for z in (1.1, 2.0, 2.9):
        cx((.92, .92, .08), (0, 0, z), 'tijolo2', 0)


def coluna():  # hidrante
    cil(.3, .1, (0, 0, .05), 'vermelho'); cil(.2, .8, (0, 0, .5), 'vermelho'); cil(.26, .08, (0, 0, .9), 'vermelho'); cil(.22, .2, (0, 0, 1.03), 'vermelho', r2=.08); cil(.05, .12, (0, 0, 1.18), 'metal', lados=6)
    for a in (0, L, 2 * L):
        ligar((0, 0, .66), (math.cos(a) * .33, -math.sin(a) * .33, .66), .1, .1, M('metal'), 10)


def plataforma():
    cx((2.2, 2.2, 1.9), (0, 0, .95), 'concreto', .05); cx((2.24, 2.24, .12), (0, 0, 1.94), 'metal', .02)
    for k in range(4):
        a = k * L
        for j in range(5):
            cx((.03, .2, .3), (math.cos(a) * 1.11 - math.sin(a) * (j - 2) * .42, math.sin(a) * 1.11 + math.cos(a) * (j - 2) * .42, 1.65), 'amarelo' if j % 2 else 'escuro', 0, (0, 0, a))


def terraco():
    cx((3.98, 3.98, 1.86), (0, 0, .93), 'concreto', 0); cx((4, 4, .14), (0, 0, 1.93), 'asfalto', .02)
    for k in range(4):
        a = k * L
        cx((.03, 3.9, .14), (math.cos(a) * 2, math.sin(a) * 2, 1.72), 'amarelo', 0, (0, 0, a))


def lance(y0, z0):
    for k in range(8):
        h = .25 * (k + 1)
        cx((3.6, .5, h + z0), (0, y0 + .25 + .5 * k, (h + z0) / 2), 'concreto', 0)
        cx((3.6, .06, .03), (0, y0 + .04 + .5 * k, h + z0), 'amarelo', 0)


def lateral(y0, comp, alto):
    for s in (-1, 1):
        cx((.2, math.hypot(comp, alto), .3), (s * 1.9, y0 + comp / 2, alto / 2 + .1), 'aco', .02, (math.atan2(alto, comp), 0, 0))


def escada():
    lance(-2, 0); lateral(-2, 4, 2)


def escada_alta():
    lance(-4, 0); lance(0, 2); lateral(-4, 8, 4)


def piso():
    cx((4, 4, .3), (0, 0, -.15), 'concreto', .02); cx((3.9, 3.9, .02), (0, 0, .005), 'asfalto', 0)


def barricada():  # barreira de rua
    for x in (-1, 1):
        cx((1.96, .5, .3), (x, 0, .15), 'concreto', .03); cx((1.96, .26, .8), (x, 0, .68), 'concreto', .05)
        for k in range(4):
            cx((.22, .27, .24), (x - .72 + k * .48, 0, .72), 'vermelho' if k % 2 else 'branco', 0)


def caixa_papel(t, p, g=0):
    x, y, z = p
    cx((t, t, t * .9), (x, y, z + t * .45), 'papelao', .01, (0, 0, g)); cx((t * .14, t * 1.005, t * .905), (x, y, z + t * .45), 'madeira', 0, (0, 0, g))


def caixote():
    cx((1.4, 1.4, 1.36), (0, 0, .75), 'verde', .04)
    for k in range(4):
        a = k * L
        for j in (-.45, .45):
            cx((.05, .12, 1.4), (math.cos(a) * .71 - math.sin(a) * j, math.sin(a) * .71 + math.cos(a) * j, .72), 'aco', .01, (0, 0, a))


def caixas():
    caixa_papel(1.02, (-.5, -.5, 0), .05); caixa_papel(1.0, (.52, -.46, 0), -.06); caixa_papel(.98, (0, .52, 0), .1); caixa_papel(.95, (0, -.1, .92), .5)


def tambor(x, y, c, h=1.5, r=.43, z=0):
    cil(r, h, (x, y, z + h / 2), c, ch=.02)
    for q in (.05, .33, .66, .97):
        cil(r * 1.04, .04, (x, y, z + h * q), c, ch=.01)


def barril():  # caixa d'água
    cil(.72, 1.7, (0, 0, .95), 'azul', lados=18, ch=.03, r2=.78); cil(.8, .12, (0, 0, 1.8), 'azul', lados=18); cil(.78, .16, (0, 0, 1.93), 'azul', lados=18, r2=.3); cil(.74, .1, (0, 0, .05), 'concreto', lados=18)


def barris():
    tambor(-.48, 0, 'vermelho', 1.45); tambor(.48, .02, 'azul', 1.6)


def entulho():
    R = random.Random(11)
    for k in range(26):
        x = R.uniform(-3, 3); a = 1 - abs(x) / 3.6; t = R.uniform(.35, 1.0)
        cx((t * 1.3, t, t * .4), (x, R.uniform(-.65, .65) * a, R.uniform(.1, 1.45) * a), R.choice(['concreto', 'concreto', 'tijolo', 'tijolo2', 'asfalto']), .02, (R.uniform(-.7, .7), R.uniform(-.7, .7), R.random() * 6))
    for k in range(9):
        ligar((R.uniform(-2.4, 2.4), 0, .3), (R.uniform(-2.5, 2.5), R.uniform(-.8, .8), R.uniform(1.0, 1.9)), .025, .025, M('aco'), 5)


def poste():
    cil(.16, .3, (0, 0, .15), 'aco', lados=8); cil(.06, 3.6, (0, 0, 1.9), 'aco', lados=8)
    ligar((0, 0, 3.6), (.8, 0, 3.85), .045, .04, M('aco'), 6); cx((.55, .22, .1), (.95, 0, 3.85), 'aco', .03); cx((.45, .16, .03), (.95, 0, 3.79), 'luz', 0)


def placa():  # letreiro de rua
    cil(.05, 2.9, (0, 0, 1.45), 'metal', lados=8)
    cx((1.3, .1, .85), (0, 0, 2.5), 'azul', .03)
    for s in (-1, 1):
        cx((.8, .02, .09), (-.08, s * .06, 2.62), 'branco', 0); cx((.5, .02, .09), (-.23, s * .06, 2.4), 'branco', 0); cx((.2, .02, .2), (.42, s * .06, 2.42), 'luz', 0, (0, L / 2, 0))


def telhado():  # laje com caixa d'água, ar e antena
    cx((8.8, 8.8, .35), (0, 0, .17), 'concreto', .03)
    for k in range(4):
        a = k * L
        cx((.3, 8.8, .75), (math.cos(a) * 4.25, math.sin(a) * 4.25, .55), 'reboco', .02, (0, 0, a))
    tambor(-2.2, .2, 'azul', 1.5, .9, .75)
    for x, y in ((-2.8, -.4), (-1.6, -.4), (-2.8, .8), (-1.6, .8)):
        cx((.12, .12, .5), (x, y, .5), 'aco', 0)
    for y in (-.7, .8):
        cx((1.3, 1.0, .9), (2.2, y, .8), 'branco', .04); cil(.36, .06, (2.2, y, 1.27), 'escuro')
    cil(.03, 1.6, (.4, 1.0, 1.1), 'metal', lados=6, ch=0)
    for k in range(4):
        cx((.7 - k * .13, .03, .03), (.4, 1.0, 1.2 + k * .18), 'metal', 0)


def torre():
    for x in (-1.8, 1.8):
        for y in (-1.8, 1.8):
            cx((.22, .22, 4), (x, y, 2), 'aco', .01)
    for k in range(4):
        a = k * L
        P = lambda s, z: (math.cos(a) * 1.8 - math.sin(a) * s, math.sin(a) * 1.8 + math.cos(a) * s, z)
        if k != 3:
            ligar(P(-1.8, .3), P(1.8, 3.6), .04, .04, M('aco'), 5); ligar(P(1.8, .3), P(-1.8, 3.6), .04, .04, M('aco'), 5)
            for z in (4.5, 5.0):
                ligar(P(-1.9, z), P(1.9, z), .04, .04, M('amarelo'), 6)
            for s in (-1.8, 0, 1.8):
                ligar(P(s, 4), P(s, 5), .035, .035, M('amarelo'), 6)
    cx((4, 4, .3), (0, 0, 3.85), 'metal', .02)


def obelisco():  # antena de celular
    cx((1.9, 1.9, .85), (0, 0, .42), 'concreto', .05); cx((.7, .5, .9), (.4, .4, 1.2), 'branco', .03)
    for x in (-.35, .35):
        for y in (-.35, .35):
            ligar((x, y, .8), (x * .3, y * .3, 6.2), .05, .03, M('vermelho'), 6)
    for z in (1.8, 2.8, 3.8, 4.8):
        cx((.8 - z * .09, .8 - z * .09, .05), (0, 0, z), 'branco', 0)
    for k in range(3):
        a = k * math.tau / 3
        cx((.12, .26, 1.0), (math.cos(a) * .3, math.sin(a) * .3, 5.6), 'branco', .03, (0, 0, a))
    cil(.07, .14, (0, 0, 6.3), 'luz', ch=0)


def poco():  # chafariz
    cil(.98, .5, (0, 0, .25), 'concreto', lados=20, ch=.03); cil(.84, .04, (0, 0, .5), 'vidro', lados=20, ch=0); cil(.18, .9, (0, 0, .6), 'concreto'); cil(.15, .14, (0, 0, 1.05), 'concreto', r2=.5); cil(.46, .03, (0, 0, 1.12), 'vidro', ch=0)


def roda(x, y, r=.3, g=0):
    cil(r, .2, (x, y, r), 'borracha', (0, L, 0), 14, .02); cil(r * .55, .22, (x, y, r), 'metal', (0, L, 0), 10, 0)


def carroca():  # carro, frente em -Y
    cx((1.7, 3.0, .5), (0, 0, .5), 'vermelho', .1); cx((1.46, 1.7, .55), (0, .15, 1.0), 'vermelho', .12); cx((1.5, 1.35, .36), (0, .15, 1.02), 'vidro', .04); cx((1.25, 1.74, .34), (0, .15, 1.02), 'vidro', .04)
    cx((1.72, .12, .16), (0, -1.48, .38), 'aco', .03); cx((1.72, .12, .16), (0, 1.48, .38), 'aco', .03)
    for s in (-1, 1):
        cx((.3, .06, .14), (s * .6, -1.5, .62), 'farol', .02); cx((.3, .06, .12), (s * .6, 1.5, .62), 'vermelho', .02)
        roda(s * .8, -.95); roda(s * .8, .95)


def tenda():  # furgão de lado
    cx((3.5, 1.75, 1.35), (0, 0, 1.15), 'branco', .12); cx((3.52, 1.77, .3), (0, 0, .75), 'azul', .02); cx((.5, 1.5, .55), (-1.58, 0, 1.4), 'vidro', .05)
    for s in (-1, 1):
        cx((.7, .03, .5), (-1.05, s * .88, 1.42), 'vidro', .02); cx((1.3, .03, .5), (.5, s * .885, 1.4), 'amarelo', .02)
        for x in (-1.1, 1.1):
            cil(.34, .2, (x, s * .78, .34), 'borracha', (L, 0, 0)); cil(.18, .22, (x, s * .78, .34), 'metal', (L, 0, 0), 10, 0)
        cx((.06, .3, .16), (-1.77, s * .6, .78), 'farol', .01)


def banca():
    cx((3.0, 1.1, .95), (0, 0, .48), 'amarelo', .03); cx((3.1, 1.2, .08), (0, 0, .97), 'metal', .01)
    for x in (-1.5, 1.5):
        cil(.04, 2.5, (x, .5, 1.25), 'metal', lados=6, ch=0)
    for k in range(8):
        cx((.42, 1.9, .06), (-1.47 + k * .42, -.1, 2.52), 'vermelho' if k % 2 else 'branco', .01, (.12, 0, 0))
    for k in range(6):
        cx((.3, .3, .24), (-1.2 + k * .48, .2 * (-1) ** k, 1.12), ['verde', 'vermelho', 'azul'][k % 3], .03)


def fogueira():  # tambor aceso
    tambor(0, 0, 'aco', .75, .36)
    R = random.Random(2)
    for k in range(7):
        a = k * .9
        cone(.1, 0, R.uniform(.3, .55), (math.cos(a) * .14, math.sin(a) * .14, .95), M('luz'), 5)


def cerca():
    for x in (-1.95, 0, 1.95):
        cil(.04, 1.15, (x, 0, .57), 'metal', lados=6, ch=0)
    for z in (.1, 1.08):
        ligar((-1.95, 0, z), (1.95, 0, z), .025, .025, M('metal'), 6)
    for k in range(20):
        x = -1.9 + k * .2
        ligar((x, 0, .1), (min(x + .5, 1.95), 0, 1.08), .009, .009, M('metal'), 3); ligar((x, 0, 1.08), (min(x + .5, 1.95), 0, .1), .009, .009, M('metal'), 3)


def lapide():  # caixa de correio
    cil(.05, .5, (0, 0, .25), 'aco', lados=6); cx((.6, .28, .6), (0, 0, .78), 'amarelo', .06); cx((.36, .02, .05), (0, -.145, .88), 'escuro', 0); cx((.36, .02, .05), (0, .145, .88), 'escuro', 0)


def feno():  # pilha de pneus
    for k in range(5):
        x, y = [(0, 0), (.05, -.03), (-.04, .05), (.03, .04), (-.05, 0)][k]
        bpy.ops.mesh.primitive_torus_add(location=(x, y, .15 + k * .28), major_radius=.48, minor_radius=.18, major_segments=18, minor_segments=8)
        fim(bpy.context.object, M('borracha'))


def mesa():  # mesa de piquenique dupla
    for y in (-1, 1):
        for k in range(4):
            cx((.2, 1.8, .06), (-.33 + k * .22, y, .9), 'madeira', .01)
        for s in (-1, 1):
            cx((.28, 1.8, .06), (s * .82, y, .5), 'madeira', .01)
            for q in (-.7, .7):
                ligar((s * .9, y + q, 0), (s * .2, y + q, .88), .04, .04, M('aco'), 5)


def cama():
    cx((2.1, 2.8, .3), (0, 0, .25), 'madeira', .03); cx((2.0, 2.7, .3), (0, 0, .5), 'branco', .08); cx((2.04, 1.8, .32), (0, -.45, .52), 'pano', .08)
    for s in (-1, 1):
        cx((.8, .45, .18), (s * .48, 1.05, .72), 'branco', .07)
    cx((2.1, .1, 1.0), (0, 1.42, .5), 'madeira', .03)


def bau():  # caçamba de lixo
    cx((1.6, 1.2, .9), (0, 0, .55), 'verde', .05); cx((1.66, 1.28, .1), (0, 0, 1.05), 'escuro', .03, (.06, 0, 0))
    for s in (-1, 1):
        for q in (-1, 1):
            cil(.08, .08, (s * .65, q * .45, .06), 'borracha', (0, L, 0), 8, 0)


def tonel():  # gerador
    cx((3.3, 1.7, .16), (0, 0, .1), 'aco', .02); cx((3.2, 1.6, 1.45), (0, 0, .92), 'amarelo', .06); cil(.1, .4, (1.1, .3, 1.75), 'aco')
    for s in (-1, 1):
        for k in range(6):
            cx((1.1, .03, .07), (-.8, s * .81, .55 + k * .15), 'escuro', 0)
        cx((.8, .03, .7), (.8, s * .81, .95), 'aco', .01)


def caixotes():  # máquinas de venda
    for s, c in ((-1, 'vermelho'), (1, 'azul')):
        cx((1.0, 1.7, 2.05), (s * .52, 0, 1.03), c, .04)
        for q in (-1, 1):
            cx((.62, .03, 1.1), (s * .52 - .1, q * .86, 1.35), 'vidro', .01); cx((.16, .03, .4), (s * .52 + .36, q * .86, 1.3), 'luz', 0); cx((.62, .03, .2), (s * .52 - .1, q * .86, .45), 'escuro', 0)


def carga():  # contêiner
    cx((3.2, 3.3, 2.3), (0, 0, 1.17), 'azul', .02)
    for k in range(10):
        for s in (-1, 1):
            cx((.14, .06, 2.1), (-1.4 + k * .31, s * 1.66, 1.17), 'azul', .01); cx((.06, .14, 2.1), (s * 1.61, -1.4 + k * .31, 1.17), 'azul', .01)
    for x in (-1.6, 1.6):
        for y in (-1.65, 1.65):
            cx((.14, .14, 2.4), (x, y, 1.2), 'aco', .01)


# ---- armas: lâmina cresce em +Z; arma de fogo aponta para -Y, empunhadura na origem
def cabo_fogo(m='escuro'):
    cx((.07, .11, .24), (0, .02, -.07), m, .025, (-.25, 0, 0))


def pistola():
    cabo_fogo(); cx((.075, .36, .1), (0, -.13, .1), 'metal', .02); cx((.07, .3, .06), (0, -.1, .03), 'escuro', .01); cil(.022, .05, (0, -.33, .1), 'escuro', (L, 0, 0), 8, 0)
    cx((.015, .1, .02), (0, -.1, -.06), 'escuro', 0); cx((.02, .03, .03), (0, .02, .165), 'escuro', 0)


def fuzil():
    cabo_fogo(); cx((.09, .62, .15), (0, -.2, .08), 'escuro', .02); cx((.1, .4, .12), (0, -.62, .09), 'verde', .02); cil(.026, .34, (0, -.98, .1), 'aco', (L, 0, 0), 8, .005); cil(.04, .1, (0, -1.15, .1), 'escuro', (L, 0, 0), 8, .005)
    cx((.07, .36, .13), (0, .28, .05), 'verde', .03); cx((.06, .12, .34), (0, -.28, -.12), 'aco', .02, (.25, 0, 0)); cx((.05, .34, .05), (0, -.2, .19), 'aco', .01); cil(.035, .22, (0, -.2, .25), 'escuro', (L, 0, 0), 10, .01)


def espingarda():
    cabo_fogo('madeira'); cx((.08, .4, .13), (0, -.12, .08), 'aco', .02); cil(.034, .85, (0, -.7, .11), 'aco', (L, 0, 0), 10, .005); cil(.03, .7, (0, -.62, .04), 'aco', (L, 0, 0), 10, .005)
    cx((.1, .3, .1), (0, -.62, .04), 'madeira', .03); cx((.07, .42, .15), (0, .28, .02), 'madeira', .04, (.12, 0, 0))


def taco():
    cil(.035, .5, (0, 0, 0), 'borracha', lados=12); cil(.035, .85, (0, 0, .65), 'madeira', lados=14, ch=0, r2=.075); cil(.075, .06, (0, 0, 1.1), 'madeira', lados=14, r2=.05); cil(.05, .04, (0, 0, -.26), 'madeira', lados=12)


def facao():
    cx((.05, .05, .3), (0, 0, 0), 'borracha', .015); cx((.1, .06, .04), (0, 0, .17), 'aco', .01); cx((.1, .018, .62), (.01, 0, .5), 'metal', .006); cx((.085, .016, .16), (-.005, 0, .86), 'metal', .006, (0, -.35, 0))


def marreta():
    cil(.035, 1.5, (0, 0, .35), 'madeira', lados=10); cx((.5, .2, .2), (0, 0, 1.1), 'aco', .04)
    for s in (-1, 1):
        cx((.06, .22, .22), (s * .24, 0, 1.1), 'metal', .03)


def escudo_tatico():
    cx((.62, .05, .95), (0, 0, 0), 'escuro', .03); cx((.4, .06, .2), (0, 0, .28), 'vidro', .01); cx((.5, .02, .1), (0, -.035, -.05), 'branco', 0); cx((.06, .1, .3), (0, .06, -.05), 'aco', .01)


def escudo_energia():
    cx((.12, .12, .34), (0, .03, 0), 'escuro', .03)
    for k in range(6):
        a = k * math.tau / 6
        cx((.4, .04, .05), (math.cos(a) * .4, 0, math.sin(a) * .4), 'metal', .01, (0, -a - L, 0))
        ligar((0, 0, 0), (math.cos(a) * .4, 0, math.sin(a) * .4), .012, .012, M('energia'), 4)
    cone(.36, .36, .015, (0, 0, 0), mat('f_luz_fraca', (.05, .35, .45), 0, .3, emite=.8), 6, (L, 0, 0))


def punhal_energia():
    cil(.045, .26, (0, 0, 0), 'escuro', lados=8); cx((.14, .07, .05), (0, 0, .15), 'metal', .02); cx((.08, .02, .4), (0, 0, .37), 'energia', 0); cone(.045, 0, .12, (0, 0, .62), M('energia'), 4)


def marreta_energia():
    cil(.04, 1.5, (0, 0, .35), 'escuro', lados=8); cx((.52, .26, .26), (0, 0, 1.1), 'metal', .05); cx((.54, .1, .1), (0, 0, 1.1), 'energia', 0); cx((.1, .28, .28), (0, 0, 1.1), 'escuro', .02)


NOMES = [k for k, v in list(globals().items()) if callable(v) and getattr(v, '__code__', None) and v.__code__.co_argcount == 0 and v.__module__ == '__main__' and k not in ('limpar',)]
so = sys.argv[sys.argv.index('--') + 2:]
for nome in NOMES:
    if so and nome not in so:
        continue
    limpar()
    globals()[nome]()
    salvar(nome, PASTA)
    print('PECA', nome)
