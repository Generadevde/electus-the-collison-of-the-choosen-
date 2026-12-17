"""Pacote futurista: cenário, armas, itens e androides. Segue docs/referencias/05_Gameplay_Futurista.jpg.
Uso: blender -b -P tools/blender/modelar_futurista.py -- pasta_de_saida caminho/Knight.glb
As medidas das peças de cenário cabem nas caixas de colisão de data/catalogo.json."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *

args = sys.argv[sys.argv.index('--') + 1:]
PASTA, CAVALEIRO = args[0], args[1]
os.makedirs(PASTA, exist_ok=True)
L = math.pi / 2


def M(n):
    return {
        'claro': lambda: mat('f_claro', (0.42, 0.44, 0.47), 0.25, 0.5),
        'medio': lambda: mat('f_medio', (0.20, 0.215, 0.24), 0.3, 0.55),
        'escuro': lambda: mat('f_escuro', (0.055, 0.06, 0.075), 0.3, 0.5),
        'laranja': lambda: mat('f_laranja', (0.86, 0.27, 0.035), 0.1, 0.5),
        'luz': lambda: mat('f_luz', (0.12, 0.85, 0.95), 0, 0.4, emite=3.0),
        'branco': lambda: mat('f_branco', (0.72, 0.74, 0.77), 0.15, 0.4),
        'vermelho': lambda: mat('f_vermelho', (1.0, 0.12, 0.06), 0, 0.4, emite=3.0),
    }[n]()


def cx(t, p, m, ch=0.03, rot=(0, 0, 0)):
    return caixa(t, p, M(m), ch, rot)


def cil(r, h, p, m, rot=(0, 0, 0), lados=12, ch=0.02, r2=None):
    return cone(r, r if r2 is None else r2, h, p, M(m), lados, rot, ch)


def placa(x0, x1, z0, z1, faixa=True, luz=False):
    """Pedaço de muro com moldura escura, chapa clara dos dois lados e faixa laranja."""
    w, h, xc, zc = x1 - x0, z1 - z0, (x0 + x1) / 2, (z0 + z1) / 2
    cx((w, 0.72, h), (xc, 0, zc), 'medio', 0.03)
    for s in (-1, 1):
        if w > .5 and h > .5:
            cx((w - .22, 0.12, h - .24), (xc, s * .38, zc), 'claro', 0.05)
        if faixa and h > 1.5:
            cx((w - .22, 0.05, .16), (xc, s * .45, z0 + .62), 'laranja', 0.01)
            cx((w - .22, 0.04, .05), (xc, s * .45, z0 + .78), 'escuro', 0)
        if luz:
            cx((min(w - .8, 1.6), 0.05, .07), (xc, s * .455, z1 - .55), 'luz', 0)


def rodape(x0, x1):
    cx((x1 - x0, 1.0, .22), ((x0 + x1) / 2, 0, .11), 'escuro', 0.04)


def topo(x0, x1, z=4.0):
    cx((x1 - x0, 0.95, .2), ((x0 + x1) / 2, 0, z - .1), 'medio', 0.05)


def muro():
    rodape(-2, 2); placa(-2, 0, .2, 3.85, luz=True); placa(0, 2, .2, 3.85); topo(-2, 2)
    for s in (-1, 1):
        for k in range(4):
            cx((.5, .06, .05), (1.0, s * .45, 2.5 + k * .16), 'escuro', 0)
        cx((.1, .9, 3.6), (0, 0, 2.0), 'escuro', 0.01)


def muro_meio():
    rodape(-1, 1); placa(-1, 1, .2, 3.85, luz=True); topo(-1, 1)


def muro_janela():
    rodape(-2, 2); placa(-2, 2, .2, 1.0, False)
    placa(-2, -.8, 1.0, 3.85); placa(.8, 2, 1.0, 3.85); placa(-.8, .8, 2.8, 3.85, False); topo(-2, 2)
    for x in (-.78, .78):
        cx((.06, .5, 1.8), (x, 0, 1.9), 'luz', 0)
    cx((1.6, .8, .08), (0, 0, 1.03), 'laranja', 0.02)


def muro_porta():
    rodape(-2, -.9); rodape(.9, 2); placa(-2, -.9, .2, 3.85); placa(.9, 2, .2, 3.85); placa(-.9, .9, 2.6, 3.85, False, True); topo(-2, 2)
    for x in (-.9, .9):
        cx((.12, .9, 2.6), (x, 0, 1.3), 'laranja', 0.02)
        cx((.04, .95, 2.2), (x * .93, 0, 1.3), 'luz', 0)


def muro_quebrado():
    rodape(-2, 2); placa(-2, -.6, .2, 3.85, luz=False); placa(-.6, .8, .2, 1.3, False); placa(.8, 2, .2, 3.6)
    random.seed(3)
    for k in range(7):
        x = -.6 + k * .22
        cx((.07, .07, random.uniform(.2, .7)), (x, random.uniform(-.2, .2), 1.45), 'escuro', 0, (random.uniform(-.5, .5), random.uniform(-.5, .5), 0))
    cx((.9, .1, .7), (.1, -.42, .5), 'claro', .03, (.35, .2, 0))


def pilar():
    cil(.72, .35, (0, 0, .175), 'escuro', lados=8, ch=.04)
    cil(.52, 3.4, (0, 0, 2.0), 'claro', lados=8, ch=.03)
    cil(.6, .5, (0, 0, .7), 'medio', lados=8, ch=.04)
    cil(.56, .12, (0, 0, 1.12), 'laranja', lados=8, ch=.01)
    cil(.72, .4, (0, 0, 3.8), 'medio', lados=8, ch=.05)
    for k in range(4):
        a = k * L + L / 2
        cx((.09, .09, 1.7), (math.cos(a) * .5, math.sin(a) * .5, 2.35), 'luz', 0, (0, 0, a))


def coluna():
    cil(.34, .2, (0, 0, .1), 'escuro', lados=8)
    cx((.42, .42, .85), (0, 0, .6), 'claro', .05)
    cx((.6, .5, .14), (0, 0, 1.08), 'medio', .04, (.35, 0, 0))
    cx((.48, .36, .03), (0, -.02, 1.17), 'luz', 0, (.35, 0, 0))
    cx((.44, .05, .12), (0, -.21, .5), 'laranja', .01)


def plataforma():
    cx((2.2, 2.2, 1.7), (0, 0, .85), 'medio', .08)
    cx((2.2, 2.2, .24), (0, 0, 1.88), 'claro', .06)
    for k in range(4):
        a = k * L
        p = lambda r, z: (math.cos(a) * r, math.sin(a) * r, z)
        cx((.06, 1.6, 1.0), p(1.1, .95), 'claro', .03, (0, 0, a))
        cx((.03, 1.6, .16), p(1.14, .62), 'laranja', 0, (0, 0, a))
        cx((.03, 1.2, .06), p(1.115, 1.62), 'luz', 0, (0, 0, a))
    cil(.8, .03, (0, 0, 2.0), 'escuro', lados=16, ch=0)


def barricada():
    cx((4, .5, .25), (0, 0, .125), 'escuro', .05)
    for x in (-1.33, 0, 1.33):
        cx((1.22, .34, .78), (x, 0, .62), 'claro', .08)
        for s in (-1, 1):
            cx((.9, .03, .2), (x, s * .18, .45), 'laranja', .01)
        cx((.8, .12, .05), (x, 0, 1.03), 'luz', 0)


def cubo(t, p, g=0):
    """Caixa de carga de aresta t, apoiada em p."""
    x, y, z = p
    c, s = math.cos(g), math.sin(g)
    R = lambda a, b: (x + a * c - b * s, y + a * s + b * c)
    cx((t, t, t), (x, y, z + t / 2), 'medio', t * .05, (0, 0, g))
    for k in range(4):
        a = k * L
        X, Y = R(math.cos(a) * t * .5, math.sin(a) * t * .5)
        cx((t * .05, t * .7, t * .66), (X, Y, z + t / 2), 'claro', t * .025, (0, 0, g + a))
        X, Y = R(math.cos(a) * t * .53, math.sin(a) * t * .53)
        cx((t * .03, t * .7, t * .13), (X, Y, z + t * .34), 'laranja', 0, (0, 0, g + a))
    X, Y = R(0, 0)
    cx((t * .6, t * .6, t * .04), (X, Y, z + t * 1.0), 'escuro', 0, (0, 0, g))


def caixote():
    cubo(1.42, (0, 0, 0))


def caixas():
    cubo(1.0, (-.5, -.5, 0), .05); cubo(1.0, (.52, -.48, 0), -.04); cubo(.98, (0, .52, 0), .1); cubo(.92, (0, -.1, 1.0), .5)


def tanque(r, h, x=0, y=0):
    cil(r, .18, (x, y, .09), 'escuro', ch=.03)
    cil(r * .9, h - .4, (x, y, h / 2), 'claro', ch=.04)
    cil(r * .93, h * .16, (x, y, h * .38), 'laranja', ch=.01)
    cil(r * .92, h * .05, (x, y, h * .72), 'luz', ch=0)
    cil(r, .2, (x, y, h - .14), 'medio', ch=.05)
    cil(r * .3, .12, (x, y, h - .02), 'escuro')


def barril():
    tanque(.76, 2.0)


def barris():
    tanque(.44, 1.5, -.5, 0); tanque(.44, 1.8, .46, .02)


def entulho():
    random.seed(11)
    for k in range(20):
        x = random.uniform(-3, 3)
        a = 1 - abs(x) / 3.6
        t = random.uniform(.4, 1.1)
        cx((t * 1.4, t, t * .35), (x, random.uniform(-.6, .6) * a, random.uniform(.1, 1.45) * a), random.choice(['claro', 'medio', 'medio', 'laranja', 'escuro']), .03,
           (random.uniform(-.7, .7), random.uniform(-.7, .7), random.random() * 6))
    for k in range(7):
        ligar((random.uniform(-2.5, 2.5), 0, .3), (random.uniform(-2.5, 2.5), random.uniform(-.8, .8), random.uniform(1.0, 1.9)), .04, .04, M('escuro'), 6)


def poste():
    cil(.2, .12, (0, 0, .06), 'escuro', lados=8)
    cil(.06, 2.6, (0, 0, 1.4), 'medio', lados=8)
    cx((.3, .3, .5), (0, 0, 2.8), 'escuro', .04)
    cx((.33, .2, .36), (0, 0, 2.8), 'luz', .02); cx((.2, .33, .36), (0, 0, 2.8), 'luz', .02)
    cx((.4, .4, .07), (0, 0, 3.08), 'laranja', .02)


def painel_holo():
    cil(.22, .16, (0, 0, .08), 'escuro', lados=8)
    for x in (-.6, .6):
        cx((.07, .07, 2.7), (x, 0, 1.45), 'medio', .01)
    cx((1.3, .1, .12), (0, 0, 2.82), 'laranja', .02)
    cx((1.1, .03, 1.5), (0, 0, 1.95), 'escuro', 0)
    for s in (-1, 1):  # losango da marca
        for a in (1, -1):
            for b in (1, -1):
                cx((.07, .02, .62), (a * .16, s * .025, 1.95 + b * .24), 'luz', 0, (0, a * b * -.58, 0))


# ---- armas: lâmina cresce em +Z; arma de fogo aponta para -Y, empunhadura na origem
def rifle():
    cx((.12, .95, .2), (0, -.35, .1), 'claro', .035)
    cx((.13, .3, .13), (0, -.12, .12), 'laranja', .02)
    cx((.09, .5, .07), (0, -.35, .23), 'escuro', .02)
    cx((.07, .3, .03), (0, -.35, .275), 'luz', 0)
    cx((.1, .34, .17), (0, .28, .06), 'medio', .04)
    cx((.09, .13, .28), (0, 0, -.06), 'escuro', .03, (-.25, 0, 0))
    cx((.09, .14, .26), (0, -.34, -.08), 'medio', .03, (.2, 0, 0))
    cil(.05, .42, (0, -.98, .12), 'escuro', (L, 0, 0), 10, .01)
    cil(.075, .12, (0, -1.15, .12), 'laranja', (L, 0, 0), 10, .015)
    cil(.04, .02, (0, -1.22, .12), 'luz', (L, 0, 0), 10, 0)
    for s in (-1, 1):
        cx((.01, .4, .035), (s * .064, -.5, .07), 'luz', 0)


def feixe():
    cil(.15, .8, (0, -.4, .1), 'medio', (L, 0, 0), 10, .03)
    for y in (-.15, -.62):
        cil(.17, .1, (0, y, .1), 'claro', (L, 0, 0), 10, .02)
    cil(.155, .22, (0, -.38, .1), 'luz', (L, 0, 0), 10, 0)
    cil(.21, .24, (0, -.88, .1), 'laranja', (L, 0, 0), 10, .03, r2=.15)
    cil(.13, .03, (0, -1.0, .1), 'luz', (L, 0, 0), 10, 0)
    cx((.1, .3, .2), (0, .15, .06), 'claro', .04)
    cx((.09, .13, .28), (0, 0, -.12), 'escuro', .03, (-.25, 0, 0))
    cx((.08, .4, .06), (0, -.35, .31), 'escuro', .02)
    cx((.08, .12, .22), (0, -.6, -.12), 'escuro', .03)


def lamina_energia():
    cil(.06, .5, (0, 0, 0), 'escuro', lados=10)
    for z in (-.15, 0, .15):
        cil(.07, .04, (0, 0, z), 'laranja', lados=10, ch=.01)
    cx((.3, .12, .12), (0, 0, .3), 'claro', .04)
    cx((.12, .05, .9), (0, 0, .82), 'branco', .02)
    cx((.2, .025, .86), (0, 0, .84), 'luz', 0)
    cone(.1, 0, .2, (0, 0, 1.36), M('luz'), 4)


def kit_medico():
    cx((.5, .3, .36), (0, 0, .22), 'branco', .05)
    cx((.2, .03, .07), (0, -.155, .22), 'vermelho', 0); cx((.07, .03, .2), (0, -.155, .22), 'vermelho', 0)
    cx((.26, .08, .05), (0, 0, .44), 'escuro', .02)


def celula():
    cil(.17, .1, (0, 0, .05), 'escuro'); cil(.14, .4, (0, 0, .3), 'luz', ch=0); cil(.17, .1, (0, 0, .54), 'claro')
    for k in range(3):
        a = k * math.tau / 3
        cx((.04, .04, .42), (math.cos(a) * .15, math.sin(a) * .15, .3), 'medio', 0, (0, 0, a))


for nome, f in [(k, v) for k, v in list(globals().items()) if k in (
        'muro muro_meio muro_janela muro_porta muro_quebrado pilar coluna plataforma barricada caixote caixas barril barris entulho poste painel_holo '
        'rifle feixe lamina_energia kit_medico celula').split()]:
    limpar()
    f()
    salvar(nome, PASTA)


# ---- androides: peças rígidas presas aos ossos do cavaleiro, que traz as animações
def androide(nome, corpo, detalhe, olho, pesado):
    limpar()
    bpy.ops.import_scene.gltf(filepath=CAVALEIRO)
    arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    for o in [o for o in bpy.context.scene.objects if o.type != 'ARMATURE']:
        bpy.data.objects.remove(o)
    arm.data.pose_position = 'REST'
    bpy.ops.object.select_all(action='DESELECT')
    partes = []

    def p(osso, *obs):
        for o in obs:
            o.vertex_groups.new(name=osso).add(range(len(o.data.vertices)), 1.0, 'REPLACE')
            partes.append(o)
    k = 1.15 if pesado else 1.0
    p('hips', cx((.36 * k, .28, .2), (0, 0, .5), 'escuro', .05), cx((.14, .06, .14), (0, -.15, .5), detalhe, .02))
    p('spine', cil(.13, .22, (0, 0, .68), 'escuro', lados=10))
    p('chest', cx((.6 * k, .42, .46), (0, 0, .98), corpo, .12), cx((.34 * k, .06, .2), (0, -.215, 1.04), 'medio', .03),
      cil(.07, .05, (0, -.25, 1.04), olho, (L, 0, 0), 12, 0), cx((.4, .05, .05), (0, -.212, .82), detalhe, .01),
      cx((.36, .18, .36), (0, .26, .98), 'medio', .05), cx((.05, .03, .24), (-.1, .36, .98), olho, 0), cx((.05, .03, .24), (.1, .36, .98), olho, 0),
      cil(.11, .12, (0, 0, 1.23), 'escuro', lados=10))
    p('head', cx((.66, .6, .56), (0, 0, 1.6), corpo, .16), cx((.56, .12, .24), (0, -.27, 1.6), 'escuro', .05),
      cx((.44, .03, .07), (0, -.335, 1.61), olho, .01), cx((.12, .5, .08), (0, .02, 1.89), detalhe, .03),
      *[cil(.11, .08, (s * .34, 0, 1.6), 'medio', (0, L, 0), 12) for s in (-1, 1)], cil(.015, .34, (.34, .06, 1.84), 'escuro', lados=6, ch=0),
      cil(.03, .05, (.34, .06, 2.02), olho, lados=8, ch=0))
    if pesado:
        p('head', cx((.1, .3, .2), (-.36, -.02, 1.84), detalhe, .03, (0, -.3, 0)), cx((.1, .3, .2), (.36, -.02, 1.84), detalhe, .03, (0, .3, 0)))
    for s, l in ((1, 'l'), (-1, 'r')):
        q = .2 * k
        p('upperarm.' + l, cil(.085, .26, (s * .33, 0, 1.107), 'escuro', (0, L, 0), 10), cx((q + .04, .32 * k, .28 * k), (s * .27, 0, 1.16), corpo, .08), cx((q, .33 * k, .05), (s * .27, 0, 1.1), detalhe, .01))
        p('lowerarm.' + l, cil(.07, .1, (s * .455, 0, 1.107), 'medio', (0, L, 0), 10), cx((.24, .2 * k, .2 * k), (s * .59, 0, 1.107), corpo, .05), cx((.14, .03, .05), (s * .59, -.105 * k, 1.107), olho, 0))
        p('hand.' + l, cx((.16, .18, .18), (s * .82, 0, 1.1), 'escuro', .05), cx((.05, .19, .19), (s * .75, 0, 1.1), detalhe, .02))
        p('upperleg.' + l, cil(.09, .22, (s * .171, 0, .41), 'escuro', lados=10), cx((.19 * k, .22, .18), (s * .18, -.01, .42), corpo, .05))
        p('lowerleg.' + l, cx((.2 * k, .24, .2), (s * .171, 0, .2), corpo, .06), cx((.12, .05, .1), (s * .171, -.125, .25), detalhe, .02))
        p('foot.' + l, cx((.2, .24, .1), (s * .171, -.02, .055), 'escuro', .03))
        p('toes.' + l, cx((.2, .16, .09), (s * .171, -.18, .05), 'medio', .03))
    bpy.ops.object.select_all(action='DESELECT')
    for o in partes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = partes[0]
    bpy.ops.object.join()
    c = bpy.context.object
    c.name = nome.capitalize()
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    c.parent = arm
    c.modifiers.new('Rig', 'ARMATURE').object = arm
    arm.data.pose_position = 'POSE'
    bpy.ops.export_scene.gltf(filepath=f'{PASTA}/{nome}.glb', export_format='GLB', export_animation_mode='ACTIONS', export_force_sampling=True, export_optimize_animation_size=True)


androide('androide', 'branco', 'laranja', 'luz', False)
androide('sentinela', 'medio', 'laranja', 'vermelho', True)
