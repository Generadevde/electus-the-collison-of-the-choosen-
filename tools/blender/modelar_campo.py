"""Peças de campo e vila (medieval): telhado, tenda, banca, carroça, poço, fogueira, cerca, torre, plantas.
As medidas cabem nas caixas de data/catalogo.json.
Uso: blender -b -P tools/blender/modelar_campo.py -- assets/electus/campo"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *

PASTA = sys.argv[sys.argv.index('--') + 1]
random.seed(5)
MAD = lambda: mat('c_madeira', (.33, .17, .085))
ESC = lambda: mat('c_madeira_escura', (.17, .085, .045))
PED = lambda: mat('c_pedra', (.30, .33, .38))
TEL = lambda: mat('c_telha', (.50, .13, .07))
PAN = lambda: mat('c_pano', (.72, .62, .46))
VER = lambda: mat('c_vermelho', (.60, .08, .06))
PAL = lambda: mat('c_palha', (.72, .50, .14))
VDE = lambda: mat('c_folha', (.13, .30, .06))
FOGO = lambda: mat('c_fogo', (1.0, .35, .05), 0, .5, 4.0)


def b(t, p, m, ch=.02, rot=(0, 0, 0)):
    return caixa(t, p, m(), ch, rot)


def malha(nome, vs, fs, m):
    me = bpy.data.meshes.new(nome)
    me.from_pydata(vs, [], fs)
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(m())
    return o


def telhado():
    """Duas águas sobre 8 × 8 m; a base fica no alto da parede."""
    a = math.atan2(2.8, 4.9)
    comp = math.hypot(2.8, 4.9)
    for s in (-1, 1):
        for k in range(6):  # fiadas de telha
            f = (k + .5) / 6
            b((9.8, comp / 6 + .12, .16), (0, s * 4.9 * (1 - f), 2.8 * f + .05), TEL, .03, (-s * a - s * .06, 0, 0))
    b((10, .3, .22), (0, 0, 2.9), ESC, .03)
    for x in (-4.5, 4.5):
        malha('oitao', [(x, -4.4, 0), (x, 4.4, 0), (x, 0, 2.5)], [(0, 1, 2) if x > 0 else (0, 2, 1)], MAD)
        b((.16, 8.8, .25), (x, 0, .12), ESC)
        b((.16, .22, 2.4), (x, 0, 1.2), ESC)
    b((.9, .9, 1.9), (2.6, 1.7, 2.7), PED, .05)
    b((1.1, 1.1, .2), (2.6, 1.7, 3.7), PED, .04)


def tenda():
    for s in (-1, 1):
        malha('lona', [(-1.9, s * 1.7, 0), (1.9, s * 1.7, 0), (1.7, 0, 2.3), (-1.7, 0, 2.3)], [(0, 1, 2, 3), (3, 2, 1, 0)], PAN)
        malha('faixa', [(-1.85, s * 1.36, .5), (1.85, s * 1.36, .5), (1.81, s * 1.16, .77), (-1.81, s * 1.16, .77)], [(0, 1, 2, 3), (3, 2, 1, 0)], VER)
    malha('fundo', [(-1.85, -1.7, 0), (-1.85, 1.7, 0), (-1.7, 0, 2.3)], [(0, 1, 2), (2, 1, 0)], PAN)
    ligar((-1.9, 0, 2.3), (1.9, 0, 2.3), .05, .05, ESC())
    ligar((1.8, 0, 0), (1.75, 0, 2.45), .05, .05, ESC())
    b((1.9, .8, .18), (-.2, .6, .1), VER, .05); b((.4, .7, .2), (-1.2, .6, .22), PAN, .06)
    b((.5, .5, .5), (.9, -.8, .25), MAD)


def banca():
    b((3, 1, .12), (0, 0, .95), MAD); b((2.9, .9, .9), (0, 0, .45), ESC)
    for x in (-1.5, 1.5):
        for y, h in ((-.9, 2.3), (.7, 2.7)):
            ligar((x, y, 0), (x, y, h), .06, .05, ESC())
    for k in range(6):
        b((.57, 2.2, .06), (-1.43 + .572 * k, -.1, 2.52), VER if k % 2 else PAN, 0, (.24, 0, 0))
    for k in range(9):
        x, y = -1.2 + .3 * k, random.uniform(-.25, .25)
        bolha(.13, (x, y, 1.1), (VER, PAL, VDE)[k // 3](), k, sub=1, amp=.1)


def roda(x, y, r):
    cone(r, r, .1, (x, y, r), ESC(), 12, (0, math.pi / 2, 0), .02)
    cone(r * .78, r * .78, .12, (x, y, r), MAD(), 12, (0, math.pi / 2, 0), 0)
    cone(.12, .12, .2, (x, y, r), PED(), 8, (0, math.pi / 2, 0), 0)


def carroca():
    b((1.4, 2.6, .12), (0, .2, .8), MAD)
    for s in (-1, 1):
        b((.08, 2.6, .5), (s * .7, .2, 1.1), MAD); roda(s * .84, -.5, .5); roda(s * .84, .95, .5)
        ligar((s * .4, -1.0, .75), (s * .35, -1.7, .4), .05, .04, ESC())
    b((1.4, .08, .5), (0, 1.5, 1.1), MAD); b((1.4, .08, .5), (0, -1.1, 1.1), MAD)
    for x, y, r in ((-.3, .9, .42), (.3, .5, .45), (-.2, -.2, .42), (.3, -.5, .36)):
        bolha(r, (x, y, 1.15), (PAL if y > 0 else PAN)(), int(x * 10 + y * 7), (1, 1, .8), 1, .2)


def poco():
    for k in range(10):
        a = k * math.tau / 10
        b((.62, .28, .9), (math.cos(a) * .85, math.sin(a) * .85, .45), PED, .05, (0, 0, a + math.pi / 2))
    cone(.75, .75, .05, (0, 0, .55), mat('c_agua', (.05, .22, .32), 0, .1), 12)
    for s in (-1, 1):
        b((.14, .14, 2.3), (s * .9, 0, 1.15), ESC)
        b((2.4, 1.0, .08), (0, s * .42, 2.45), TEL, .02, (-s * .6, 0, 0))
    ligar((-.9, 0, 1.6), (.9, 0, 1.6), .07, .07, MAD()); ligar((0, 0, 1.6), (0, 0, 1.0), .02, .02, PAN())
    cone(.14, .18, .28, (0, 0, .95), MAD(), 8)


def fogueira():
    for k in range(9):
        a = k * math.tau / 9
        bolha(.17, (math.cos(a) * .6, math.sin(a) * .6, .1), PED(), k, sub=1)
    for k in range(5):
        a = k * math.tau / 5
        ligar((math.cos(a) * .42, math.sin(a) * .42, .05), (-math.cos(a) * .06, -math.sin(a) * .06, .5), .07, .05, ESC())
    for x, y, h, r in ((0, 0, .85, .2), (.14, .08, .55, .13), (-.12, .1, .6, .13), (.02, -.14, .5, .12)):
        cone(r, 0, h, (x, y, h / 2 + .08), FOGO(), 6)


def cerca():
    for x in (-1.9, 0, 1.9):
        b((.15, .15, 1.1), (x, 0, .55), ESC, .03)
    for z in (.45, .85):
        b((3.95, .08, .14), (0, .06, z), MAD, .02, (0, random.uniform(-.02, .02), 0))


def tronco():
    cone(.42, .34, 3.8, (0, 0, .38), ESC(), 9, (0, math.pi / 2, 0))
    for x in (-1.91, 1.91):
        cone(.31, .31, .03, (x, 0, .38), PAL(), 9, (0, math.pi / 2, 0))
    ligar((.5, 0, .5), (.8, -.3, 1.0), .12, .07, ESC()); bolha(.3, (-.8, .1, .66), VDE(), 3, (1.6, .8, .35), 1)


def lapide():
    b((.8, .22, .8), (0, 0, .4), PED, .04); cone(.4, .4, .22, (0, 0, .8), PED(), 12, (math.pi / 2, 0, 0))
    b((.12, .26, .5), (0, 0, .7), ESC, 0); b((.36, .26, .1), (0, 0, .78), ESC, 0)
    bolha(.5, (0, -.65, 0), mat('c_terra', (.22, .13, .07)), 4, (.9, 1.4, .35), 1)


def feno():
    cone(.75, .75, 1.4, (0, 0, .75), PAL(), 14, (0, math.pi / 2, 0), .05)
    for x in (-.35, .35):
        cone(.77, .77, .06, (x, 0, .75), ESC(), 14, (0, math.pi / 2, 0))


def obelisco():
    b((2, 2, .4), (0, 0, .2), PED, .06); b((1.5, 1.5, .5), (0, 0, .65), PED, .06)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=.68, radius2=.42, depth=3.2, location=(0, 0, 2.5), rotation=(0, 0, math.pi / 4))
    fim(bpy.context.object, PED(), .03)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=.42, radius2=0, depth=.5, location=(0, 0, 4.35), rotation=(0, 0, math.pi / 4))
    fim(bpy.context.object, mat('c_ouro', (.80, .50, .12), .4, .4))
    for k in range(4):
        a = k * math.pi / 2
        b((.16, .03, 1.2), (math.sin(a) * .40, -math.cos(a) * .40, 2.2), lambda: mat('c_runa', (.1, .8, .75), 0, .5, 2.5), 0, (0, 0, a))


def torre():
    """Plataforma a 4 m, aberta para -Y, onde encosta a escada alta."""
    for x in (-1.8, 1.8):
        for y in (-1.8, 1.8):
            b((.35, .35, 4), (x, y, 2), ESC, .03)
            b((.16, .16, 2.9), (x, y, 5.4), ESC, .02)
        ligar((x, -1.8, .4), (x, 1.8, 3.5), .08, .08, MAD()); ligar((x, 1.8, .4), (x, -1.8, 3.5), .08, .08, MAD())
        b((.1, 3.6, .9), (x * 1.05, 0, 4.5), MAD)
    ligar((-1.8, 1.8, .4), (1.8, 1.8, 3.5), .08, .08, MAD())
    for k in range(8):
        b((.49, 4, .14), (-1.75 + .5 * k, 0, 3.93), MAD)
    b((3.6, .1, .9), (0, 1.89, 4.5), MAD)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=3.3, radius2=.1, depth=1.5, location=(0, 0, 7.5), rotation=(0, 0, math.pi / 4))
    fim(bpy.context.object, TEL())


def tufos(n, raio, h, larg, m, curva=.3, m2=None, cabeca=0):
    for mm, parte in ((m, 0), (m2, 1)):
        if mm is None:
            continue
        vs, fs = [], []
        random.seed(9)
        for k in range(n):
            a, r, g = random.random() * math.tau, random.random() ** .5 * raio, random.random() * math.tau
            x, y, hh = math.cos(a) * r, math.sin(a) * r, h * random.uniform(.7, 1.1)
            dx, dy = math.cos(g) * larg, math.sin(g) * larg
            tx, ty = x + math.sin(g) * curva * hh, y - math.cos(g) * curva * hh
            i = len(vs)
            if parte == 0:
                vs += [(x - dx, y - dy, 0), (x + dx, y + dy, 0), (tx, ty, hh)]
                fs += [(i, i + 1, i + 2), (i + 2, i + 1, i)]
            else:
                c = cabeca
                vs += [(tx - c, ty, hh), (tx, ty - c, hh), (tx + c, ty, hh), (tx, ty + c, hh), (tx, ty, hh + c * .9), (tx, ty, hh - c * .5)]
                fs += [(i, i + 1, i + 4), (i + 1, i + 2, i + 4), (i + 2, i + 3, i + 4), (i + 3, i, i + 4), (i + 1, i, i + 5), (i + 2, i + 1, i + 5), (i + 3, i + 2, i + 5), (i, i + 3, i + 5)]
        malha('t', vs, fs, mm)


def trigo():
    vs, fs = [], []
    random.seed(2)
    for _ in range(190):
        x, y, g, h = random.uniform(-2, 2), random.uniform(-2, 2), random.random() * math.tau, random.uniform(.75, 1.05)
        dx, dy = math.cos(g) * .07, math.sin(g) * .07
        i = len(vs)
        vs += [(x - dx * .4, y - dy * .4, 0), (x + dx * .4, y + dy * .4, 0), (x + dx, y + dy, h * .7), (x + dy * .6, y - dx * .6, h), (x - dx, y - dy, h * .7)]
        fs += [(i, i + 1, i + 2, i + 3, i + 4), (i + 4, i + 3, i + 2, i + 1, i)]
    malha('t', vs, fs, PAL)


def flor_a(): tufos(9, .4, .42, .025, VDE, .15, lambda: mat('c_flor_a', (.85, .75, .95)), .07)
def flor_b(): tufos(8, .38, .5, .025, VDE, .15, lambda: mat('c_flor_b', (.95, .55, .05)), .08)
def flor_c(): tufos(8, .35, .38, .025, VDE, .15, lambda: mat('c_flor_c', (.75, .06, .12)), .075)
def samambaia(): tufos(14, .12, .75, .10, VDE, .9)


def cogumelo():
    for x, y, h in ((0, 0, .32), (.2, .1, .2), (-.13, .17, .16)):
        cone(.05, .035, h, (x, y, h / 2), PAN(), 6); cone(h * .55, .02, h * .5, (x, y, h * 1.15), VER(), 8)


def toco():
    cone(.45, .36, .5, (0, 0, .25), ESC(), 9); cone(.33, .33, .02, (0, 0, .51), PAL(), 9)
    for k in range(4):
        a = k * 1.7
        ligar((math.cos(a) * .3, math.sin(a) * .3, .2), (math.cos(a) * .75, math.sin(a) * .75, 0), .12, .04, ESC())


for f in (telhado, tenda, banca, carroca, poco, fogueira, cerca, tronco, lapide, feno, obelisco, torre, trigo, flor_a, flor_b, flor_c, samambaia, cogumelo, toco):
    limpar()
    f()
    salvar(f.__name__, PASTA)
    print('PECA', f.__name__)
