"""Componentes da forja: cada peça nasce no seu ponto de encaixe (origem) e é pintada no jogo com as cores da marca.
Materiais: p_p (vão escuro), p_a (cor da marca), p_b (segunda cor), p_m (metal claro), p_e (metal escuro), p_c (cabo), p_luz (brilho).
Lâminas crescem em +Z; armas de fogo apontam para -Y. Uso: blender -b -P tools/blender/modelar_pecas.py -- assets/electus/forja/pecas.glb"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *
import bmesh

SAIDA = sys.argv[sys.argv.index('--') + 1]
L = math.pi / 2
MATS = {'a': ((.5, .1, .08), .5, .4), 'b': ((.1, .12, .15), .4, .5), 'm': ((.62, .64, .68), .85, .28), 'e': ((.1, .11, .12), .7, .42), 'c': ((.16, .08, .04), 0, .85), 'w': ((.35, .2, .1), 0, .75)}
M = lambda n: mat('p_p', (.012, .012, .014), .2, .7) if n == 'p' else mat('p_luz', (.2, .85, 1), 0, .4, emite=3) if n == 'luz' else mat('p_' + n, *MATS[n])
P = {}


def peca(nome):
    def d(f):
        P[nome] = f
        return f
    return d


def cx(t, p, m='a', ch=.008, rot=(0, 0, 0)):
    return caixa(t, p, M(m), ch, rot)


def cil(r, h, p, m='a', rot=(0, 0, 0), lados=12, ch=.004, r2=None):
    return cone(r, r if r2 is None else r2, h, p, M(m), lados, rot, ch)


def tubo(r, y0, y1, z=0, m='e', lados=12, r2=None, x=0):
    return cil(r, abs(y1 - y0), (x, (y0 + y1) / 2, z), m, (L, 0, 0), lados, .003, r2)


def anel(r, g, p, m='m', rot=(0, 0, 0), seg=18):
    bpy.ops.mesh.primitive_torus_add(location=p, rotation=rot, major_radius=r, minor_radius=g, major_segments=seg, minor_segments=6)
    return fim(bpy.context.object, M(m))


def esf(r, p, m='luz', sub=2, esc=(1, 1, 1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=p)
    o = bpy.context.object
    o.scale = esc
    return fim(o, M(m))


def perfil(pts, g, m='m', fio=.35, eixo='y', centro=0):
    """Chapa a partir de um contorno (x, z), mais fina na borda: lâmina com gume."""
    me = bpy.data.meshes.new('l'); bm = bmesh.new()
    n = len(pts); cxm = sum(p[0] for p in pts) / n
    meio = lambda p: (cxm + (p[0] - cxm) * (1 - fio), p[1] if fio == 0 else p[1] - (.0 if p[1] < .02 else .03 * fio))
    b = [bm.verts.new((p[0], centro, p[1])) for p in pts]
    f = [bm.verts.new((meio(p)[0], centro - g / 2, meio(p)[1])) for p in pts]
    t = [bm.verts.new((meio(p)[0], centro + g / 2, meio(p)[1])) for p in pts]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((b[i], b[j], f[j], f[i])); bm.faces.new((b[j], b[i], t[i], t[j]))
    bm.faces.new(f); bm.faces.new(t[::-1])
    bmesh.ops.triangulate(bm, faces=[x for x in bm.faces if len(x.verts) > 4])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('l', me); bpy.context.collection.objects.link(o)
    for x in bpy.context.selected_objects:
        x.select_set(False)
    return fim(o, M(m))


def chapa(pts, g, m='a', y=0):
    return perfil(pts, g, m, .12, centro=y)


# --- Acabamento: quinas chanfradas marcadas para o desgaste, superfícies curvas lisas
import comum
_bev = bpy.data.materials.new('_quina')


def fim(o, m, chanfro=0.0, suave=False):
    """Como em comum.py, mas a quina chanfrada fica marcada (cor do vértice) para o material mostrar o metal gasto."""
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.data.materials.clear(); o.data.materials.append(m)
    if chanfro:
        o.data.materials.append(_bev)
        b = o.modifiers.new('c', 'BEVEL')
        b.width = chanfro * .6; b.segments = 1; b.limit_method = 'ANGLE'; b.angle_limit = math.radians(38); b.material = 1
        bpy.ops.object.modifier_apply(modifier='c')
    marca(o)
    return o


def marca(o, gume=None):
    c = o.data.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
    for p in o.data.polygons:
        v = 1.0 if p.material_index == 1 or gume and gume(p) else 0.0
        for k in p.loop_indices:
            c.data[k].color = (v, v, v, 1)
        p.material_index = 0
    if len(o.data.materials) > 1:
        o.data.materials.pop(index=1)


comum.fim = fim


def malha(vs, fs, m, gume=None, ch=0):
    me = bpy.data.meshes.new('g'); me.from_pydata(vs, [], fs); me.update()
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('g', me); bpy.context.collection.objects.link(o)
    for x in bpy.context.selected_objects:
        x.select_set(False)
    if gume:
        o.data.materials.append(M(m)); marca(o, gume); return o
    return fim(o, M(m), ch)


def torno(pts, m='e', pos=(0, 0, 0), eixo='y', lados=16):
    """Peça torneada: pts = [(raio, posição no eixo)]. Cano, luneta, pomo, taco. Raio menor no fim faz o furo da boca."""
    vs, fs = [], []
    for r, y in pts:
        for k in range(lados):
            a = k * math.tau / lados
            u, v = math.cos(a) * r, math.sin(a) * r
            p = (u, -y, v) if eixo == 'y' else (u, v, y) if eixo == 'z' else (y, u, v)
            vs.append(tuple(p[i] + pos[i] for i in range(3)))
    for i in range(len(pts) - 1):
        for k in range(lados):
            j = (k + 1) % lados
            fs.append((i * lados + k, i * lados + j, (i + 1) * lados + j, (i + 1) * lados + k))
    for i in (0, len(pts) - 1):
        if pts[i][0] > 0:
            fs.append(tuple(i * lados + k for k in range(lados)))
    return malha(vs, fs, m, ch=.0)


def lado(pts, larg, m='e', ch=.005, x=0):
    """Contorno lateral (frente, altura) com a largura dada: caixa do ferrolho, coronha, punho."""
    n = len(pts)
    vs = [(x + s * larg / 2, -p[0], p[1]) for s in (-1, 1) for p in pts]
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return malha(vs, fs, m, ch=ch)


def trilho(y0, y1, z, m='e', larg=.026):
    """Trilho de encaixe, com os dentes."""
    cx((larg * .7, y1 - y0, .006), (0, -(y0 + y1) / 2, z + .003), m, 0)
    n = int((y1 - y0) / .02)
    for k in range(n):
        cx((larg, .011, .007), (0, -(y0 + (k + .5) * (y1 - y0) / n), z + .009), m, 0)


def gatilho(y=.065, z=.012, m='e', r=.034):
    """Guarda-mato e gatilho."""
    pts = [(y - r, z + .03), (y - r * .8, z - r * .55), (y, z - r * .85), (y + r * .85, z - r * .6), (y + r * 1.15, z + .03)]
    for a, b in zip(pts, pts[1:]):
        ligar((0, -a[0], a[1]), (0, -b[0], b[1]), .0055, .0055, M(m), 6)
    lado([(y - .004, z + .03), (y + .006, z + .03), (y + .004, z + .008), (y + .012, z - .012), (y + .004, z - .014), (y - .006, z + .006)], .009, 'm', .001)


def parafusos(l, x, r=.005):
    for y, z in l:
        for s in (-1, 1):
            cil(r, .004, (s * x, -y, z), 'm', (0, L, 0), 8, .001)


def estrias(y0, y1, z, alt, larg, n, m='e'):
    """Ranhuras verticais dos dois lados."""
    for k in range(n):
        for s in (-1, 1):
            cx((.003, (y1 - y0) / n * .5, alt), (s * larg / 2, -(y0 + (k + .5) * (y1 - y0) / n), z), m, 0)


def janela(y, z, larg, c=.07, h=.028):
    """Janela de ejeção com o ferrolho de aço à vista."""
    cx((.004, c, h), (larg / 2, -y, z), 'p', 0); cx((.005, c * .62, h * .6), (larg / 2, -y - c * .12, z + .001), 'm', .002)


def boca(y, r, z=0, x=0):
    """Fundo preto do furo do cano."""
    cil(r, .002, (x, -y, z), 'p', (L, 0, 0), 12, 0)


def lam(h, w, topo=.16, n=12, f=lambda t: 0, l=lambda t: 1, m='m', g=.026, dentes=0, sulco=.62, costas=False):
    """Lâmina forjada: gume afiado, chanfro, miolo e canaleta até `sulco` da altura. costas=True: um gume só."""
    sec = [(-.5, 0), (-.31, .8), (-.16, 1), (-.09, .5), (.09, .5), (.16, 1), (.31, .8), (.5, 0)]
    if costas:
        sec = [(-.5, .75), (-.44, 1), (-.3, 1), (-.22, .55), (-.1, .55), (-.02, 1), (.12, .95), (.5, 0)]
    if m == 'luz':
        sec = [(-.5, 0), (-.3, .8), (0, 1), (.3, .8), (.5, 0)]
    vs, fs, q = [], [], len(sec)
    for i in range(n + 1):
        t = i / n; z = t * (h - topo); ww = w * l(t)
        for s in (1, -1):
            for x, y in sec:
                e = 1 if .5 < y < .6 and False else y
                if m != 'luz' and abs(y - .5) < .06 and t > sulco:
                    e = 1.0
                d = -.02 if dentes and i % 2 and x == -.5 else 0
                vs.append((f(t) + x * ww + d, s * e * g / 2, z))
    vs.append((f(1.12), 0, h)); fimv = len(vs) - 1
    for i in range(n):
        for s in (0, 1):
            for k in range(q - 1):
                a = (i * 2 + s) * q + k; b = a + 2 * q
                fs.append((a, a + 1, b + 1, b))
        for k in (0, q - 1):
            a = i * 2 * q + k
            fs.append((a, a + q, a + 3 * q, a + 2 * q))
    for s in (0, 1):
        for k in range(q - 1):
            a = (n * 2 + s) * q + k
            fs.append((a, a + 1, fimv))
    for k in (0, q - 1):
        fs.append((n * 2 * q + k, (n * 2 + 1) * q + k, fimv))
    fs.append(tuple(range(q)) + tuple(range(2 * q - 1, q - 1, -1)))
    # O gume polido brilha mais que o miolo.
    xs = lambda p: max(abs(p.center.x - f(max(p.center.z, 0) / (h - topo) if h > topo else 0)) / (w * .5), 0)
    return malha(vs, fs, m, gume=(lambda p: xs(p) > .7 * l(min(max(p.center.z, 0) / (h - topo), 1))) if m != 'luz' else (lambda p: False))


S = math.sin
# --- Lâminas longas
@peca('lamina_reta')
def _(): lam(.98, .07, .12, l=lambda t: 1 - .22 * t)
@peca('lamina_larga')
def _(): lam(.95, .115, .2, l=lambda t: 1 - .12 * t, g=.032, sulco=.45); cx((.1, .038, .08), (0, 0, .04), 'e', .006); [cil(.008, .042, (0, 0, z), 'a', (L, 0, 0), 8) for z in (.025, .055)]
@peca('lamina_ondulada')
def _(): lam(1.02, .075, .14, 34, f=lambda t: .016 * S(t * 24) * min(t * 6, 1), l=lambda t: 1 - .2 * t, sulco=.3)
@peca('lamina_curva')
def _(): lam(.95, .07, .2, 18, f=lambda t: .15 * t * t, l=lambda t: 1 + .28 * S(t * 2.9), costas=True)
@peca('lamina_quebrada')
def _():
    lam(.6, .105, .1, 16, dentes=1, g=.032); perfil([(-.04, .64), (.048, .575), (.05, .78), (.0, .93), (-.038, .8)], .026); esf(.012, (.0, 0, .615), 'luz', 1)
@peca('lamina_taco')
def _(): torno([(.026, 0), (.024, .06), (.025, .3), (.034, .5), (.052, .72), (.058, .88), (.055, .95), (.035, .985), (0, .99)], 'w', eixo='z', lados=20); torno([(.0262, .0), (.0262, .26), (.024, .262)], 'c', eixo='z', lados=20); torno([(.0545, .74), (.0575, .765), (.058, .8), (.056, .805)], 'a', eixo='z', lados=20)
@peca('lamina_pregos')
def _():
    torno([(.026, 0), (.027, .3), (.04, .55), (.058, .8), (.06, .92), (.04, .97), (0, .975)], 'w', eixo='z', lados=18)
    for k in range(18):
        a = k * 2.4; z = .56 + k * .021; q = .05
        cil(.0035, .07, (math.cos(a) * (q + .025), S(a) * (q + .025), z), 'm', (0, L, a), 6, 0); cil(.008, .004, (math.cos(a) * (q + .06), S(a) * (q + .06), z), 'm', (0, L, a), 8, 0)
    [anel(.045 + k * .0015, .0035, (0, 0, .5 + k * .012), 'm', (.15 * (-1) ** k, 0, 0), 14) for k in range(5)]
@peca('lamina_cano')
def _(): torno([(.024, 0), (.024, .9), (.03, .9), (.03, .95), (.022, .95), (.022, .92)], 'm', eixo='z'); torno([(.036, .8), (.036, .86)], 'e', eixo='z', lados=6); torno([(.034, .86), (.04, .87), (.04, .94), (.034, .95)], 'a', eixo='z', lados=16); torno([(.0, .0), (.032, .0), (.032, .1), (.038, .1), (.038, .14), (.026, .14)], 'a', (0, 0, .905), 'x')
@peca('lamina_katana')
def _(): lam(1.02, .046, .07, 20, f=lambda t: -.085 * t * t, g=.02, costas=True, sulco=.8); cx((.04, .026, .04), (0, 0, .02), 'a', .003)
@peca('lamina_serra')
def _():
    lado([(0, 0), (.0, .0)], .01) if False else None
    cx((.085, .022, .86), (0, 0, .45), 'm', .006); torno([(0, -.012), (.043, -.012), (.043, .012), (0, .012)], 'm', (0, 0, .88), 'y', 18); cx((.05, .028, .7), (0, 0, .43), 'e', .003); cx((.13, .08, .14), (0, 0, .05), 'a', .012); parafusos([], 0)
    for k in range(20):
        for s in (-1, 1): cx((.02, .014, .026), (s * .05, 0, .14 + k * .039), 'e', .002, (0, s * .35, 0))
@peca('lamina_energia')
def _(): lado([(-.035, 0), (.035, 0), (.028, .1), (-.028, .1)], .1, 'e', .008); [cx((.012, .05, .16), (s * .042, 0, .12), 'a', .004) for s in (-1, 1)]; lam(.97, .052, .12, m='luz', g=.018)
@peca('lamina_dupla')
def _():
    cx((.16, .05, .1), (0, 0, .05), 'e', .01); cx((.1, .056, .03), (0, 0, .05), 'a', .004)
    for s in (-1, 1): perfil([(s * .035, .1), (s * .078, .1), (s * .078, .8), (s * .038, .97)], .022, 'm'); cx((.006, .02, .68), (s * .036, 0, .46), 'luz', 0)
    [cx((.07, .028, .02), (0, 0, z), 'e', .003) for z in (.35, .62)]
@peca('lamina_vibro')
def _(): lam(.98, .09, .26, 12, l=lambda t: 1 - .25 * t, costas=True); cx((.012, .03, .62), (-.018, 0, .4), 'luz', 0); cx((.11, .05, .09), (0, 0, .04), 'e', .01); cx((.08, .054, .02), (0, 0, .05), 'a', .003)
@peca('lamina_segmentada')
def _(): [(perfil([(-.04, .04 + k * .16), (.04, .04 + k * .16), (.052, .12 + k * .16), (0, .19 + k * .16), (-.052, .12 + k * .16)], .024, 'm'), cil(.012, .036, (0, 0, .06 + k * .16), 'a', (L, 0, 0), 10)) for k in range(6)]; cil(.006, .95, (0, 0, .48), 'luz', ch=0, lados=6)
# --- Lâminas curtas
@peca('curta_reta')
def _(): lam(.42, .05, .1, g=.02)
@peca('curta_folha')
def _(): lam(.44, .06, .12, 14, l=lambda t: .7 + .55 * S(t * 3.0), g=.022)
@peca('curta_garra')
def _(): lam(.4, .055, .12, 14, f=lambda t: -.11 * t * t, g=.02, costas=True)
@peca('curta_rompe')
def _(): lam(.44, .045, .14, 18, dentes=1, g=.024); cx((.05, .04, .05), (0, 0, .025), 'e', .004)
@peca('curta_facao')
def _(): lam(.56, .07, .06, 14, f=lambda t: .02 * t, l=lambda t: .75 + .45 * t, g=.016, costas=True, sulco=.75)
@peca('curta_tatica')
def _(): lam(.4, .052, .12, 10, l=lambda t: 1 - .05 * t, m='e', g=.018, costas=True, sulco=.55); [cx((.01, .02, .006), (-.026, 0, .05 + k * .018), 'm', 0) for k in range(6)]; cx((.056, .03, .03), (0, 0, .012), 'e', .004)
@peca('curta_karambit')
def _(): lam(.36, .052, .12, 18, f=lambda t: .02 - .2 * t * t, g=.018, costas=True, sulco=.5); anel(.022, .006, (0, 0, .015), 'e', (L, 0, 0))
@peca('curta_gelo')
def _(): torno([(.014, 0), (.012, .05), (.009, .3), (.0, .44)], 'm', eixo='z', lados=10); torno([(.02, -.01), (.024, 0), (.024, .03), (.014, .05)], 'a', eixo='z')
# --- Cabo e pomo
@peca('cabo_couro')
def _(): torno([(.02, -.15), (.023, -.08), (.0235, .0), (.021, .15)], 'c', eixo='z'); [anel(.0225, .0028, (0, 0, -.135 + k * .018), 'c', (.28, 0, 0), 14) for k in range(16)]; [torno([(.024, z - .006), (.026, z), (.024, z + .006)], 'm', eixo='z') for z in (-.145, .145)]
@peca('cabo_reto')
def _(): cx((.014, .03, .3), (0, 0, 0), 'm', .002); [cx((.016, .034, .29), (s * .0145, 0, 0), 'w', .008) for s in (-1, 1)]; [cil(.0055, .05, (0, 0, z), 'm', (0, L, 0), 10, .001) for z in (-.1, 0, .1)]
@peca('cabo_trancado')
def _(): torno([(.022, -.15), (.0225, 0), (.022, .15)], 'a', eixo='z'); [cx((.03, .05, .011), (0, 0, -.135 + k * .0208), 'c', .003, (0, .62 if k % 2 else -.62, 0)) for k in range(14)]
@peca('cabo_anatomico')
def _(): torno([(.02, -.15), (.027, -.125), (.021, -.095), (.027, -.055), (.021, -.02), (.027, .02), (.021, .055), (.026, .09), (.022, .13), (.026, .15)], 'c', eixo='z'); [cil(.003, .002, (0, 0, 0), 'e')] if False else None
@peca('cabo_tecnico')
def _(): torno([(.024, -.15), (.024, .15)], 'e', eixo='z', lados=10); [torno([(.0245, z), (.028, z + .004), (.028, z + .014), (.0245, z + .018)], 'e', eixo='z', lados=10) for z in [-.13 + k * .03 for k in range(9)]]; cx((.008, .052, .22), (0, 0, 0), 'luz', 0); [torno([(.026, z - .012), (.031, z - .008), (.031, z + .008), (.026, z + .012)], 'a', eixo='z') for z in (-.14, .14)]
@peca('haste_madeira')
def _(): torno([(.024, -.395), (.0235, 0), (.022, .6), (.021, 1.055)], 'w', eixo='z'); [torno([(.0245, z - .02), (.027, z - .016), (.027, z + .016), (.0245, z + .02)], 'e', eixo='z') for z in (-.36, .92)]; [anel(.0245, .0035, (0, 0, -.12 + k * .02), 'c', (.2, 0, 0), 12) for k in range(13)]
@peca('haste_ferro')
def _(): torno([(.02, -.395), (.02, 1.055)], 'e', eixo='z', lados=10); [torno([(.021, z - .018), (.027, z - .01), (.027, z + .01), (.021, z + .018)], 'm', eixo='z', lados=12) for z in (-.34, .16, .56, .95)]; [anel(.0225, .003, (0, 0, -.2 + k * .016), 'c', (.2, 0, 0), 12) for k in range(20)]
@peca('haste_grossa')
def _(): torno([(.027, -.395), (.029, -.05), (.027, .5), (.029, 1.055)], 'e', eixo='z'); torno([(.031, -.22), (.033, -.2), (.033, .1), (.031, .12)], 'c', eixo='z'); [torno([(.034, -.18 + k * .03), (.035, -.175 + k * .03), (.035, -.165 + k * .03), (.034, -.16 + k * .03)], 'c', eixo='z') for k in range(9)]; torno([(.03, .86), (.034, .87), (.034, 1.0), (.03, 1.01)], 'a', eixo='z')
@peca('guarda_cruz')
def _(): [torno([(.014, 0), (.011, .06), (.013, .13), (.02, .145), (.017, .162), (0, .165)], 'm' if s > 0 else 'm', (0, 0, 0), 'x', 12) if s > 0 else torno([(.014, 0), (.011, -.06), (.013, -.13), (.02, -.145), (.017, -.162), (0, -.165)], 'm', (0, 0, 0), 'x', 12) for s in (-1, 1)]; cx((.06, .04, .035), (0, 0, 0), 'a', .006)
@peca('guarda_disco')
def _(): torno([(.02, -.008), (.07, -.006), (.074, 0), (.07, .006), (.02, .008)], 'e', eixo='z', lados=24); [cx((.02, .006, .02), (math.cos(a) * .05, S(a) * .05, 0), 'a', .003, (0, 0, a)) for a in [k * math.tau / 6 for k in range(6)]]
@peca('pomo_esfera')
def _(): torno([(.014, .005), (.017, -.005), (.028, -.02), (.031, -.034), (.026, -.05), (.012, -.06), (.01, -.066), (0, -.068)], 'm', eixo='z')
@peca('pomo_peso')
def _(): torno([(.02, .004), (.034, -.004), (.036, -.016), (.036, -.04), (.03, -.052), (0, -.054)], 'e', eixo='z', lados=8); torno([(.0365, -.022), (.038, -.025), (.038, -.031), (.0365, -.034)], 'a', eixo='z', lados=8)
# --- Cabeças pesadas
def lados2(f): [f(s) for s in (-1, 1)]
@peca('pesada_martelo')
def _(): cx((.15, .085, .1), (0, 0, 0), 'e', .012); lados2(lambda s: (torno([(.04, s * .07), (.036, s * .1), (.052, s * .13), (.056, s * .145), (.056, s * .19), (.05, s * .2), (0, s * .202)], 'm', (0, 0, 0), 'x', 8))); cx((.07, .092, .13), (0, 0, 0), 'a', .008); torno([(.03, .06), (.03, .08), (0, .085)], 'm', eixo='z')
@peca('pesada_machado')
def _(): perfil([(.03, -.05), (.12, -.07), (.2, -.17), (.245, -.08), (.255, 0), (.24, .09), (.19, .16), (.12, .05), (.03, .05)], .035); cx((.085, .06, .13), (0, 0, 0), 'e', .01); lado([(-.02, -.04), (.02, -.04), (.02, .04), (-.02, .04)], .1, 'a', .004); perfil([(-.04, -.035), (-.14, -.02), (-.14, .02), (-.04, .035)], .04, 'm')
@peca('pesada_marreta')
def _(): torno([(0, -.175), (.07, -.175), (.08, -.165), (.08, -.12), (.07, -.1), (.07, .1), (.08, .12), (.08, .165), (.07, .175), (0, .175)], 'e', eixo='x', lados=8); lados2(lambda s: torno([(.0715, s * .075), (.075, s * .08), (.075, s * .095), (.0715, s * .1)], 'a', eixo='x', lados=8)); cx((.06, .05, .17), (0, 0, 0), 'e', .008)
@peca('pesada_bombeiro')
def _(): perfil([(.03, -.04), (.13, -.05), (.21, -.12), (.225, 0), (.2, .1), (.13, .05), (.03, .045)], .035, 'a'); perfil([(.2, -.13), (.24, -.12), (.262, 0), (.235, .11), (.19, .1), (.215, 0)], .022); perfil([(-.03, -.035), (-.2, -.05), (-.15, .0), (-.03, .04)], .035, 'm'); cx((.08, .055, .12), (0, 0, 0), 'e', .008)
# --- Corpos de arma de fogo (punho na origem; encaixe do cano em -Y). `lado` usa (frente, altura).
@peca('corpo_pistola')
def _():
    lado([(-.07, .078), (-.068, .118), (-.055, .134), (.232, .134), (.24, .126), (.24, .078)], .04, 'm', .005); lado([(-.075, .072), (-.05, .03), (.03, .022), (.1, .045), (.235, .048), (.235, .078), (-.07, .08)], .036, 'a', .004)
    estrias(-.06, -.015, .104, .04, .041, 6); estrias(.18, .215, .104, .04, .041, 4); janela(.085, .116, .041, .06, .03); gatilho(.068, .02); cx((.012, .016, .03), (0, .074, .112), 'e', .003, (-.4, 0, 0)); parafusos([(.02, .062), (.135, .062)], .0185, .0035); cx((.006, .03, .008), (-.02, -.0, .07), 'e', .001)
@peca('corpo_revolver')
def _():
    lado([(-.06, .05), (-.07, .11), (-.04, .135), (.0, .142), (.21, .142), (.215, .132), (.215, .12), (.145, .118), (.145, .036), (.05, .022), (-.02, .03)], .026, 'e', .005)
    torno([(.012, .03), (.036, .031), (.039, .036), (.039, .125), (.034, .132), (.012, .133)], 'm', (0, 0, .08), 'y', 18); [cx((.007, .06, .012), (math.cos(a) * .038, -.1, .08 + S(a) * .038), 'p', 0, (0, -a + L, 0)) for a in [k * math.tau / 6 + .5 for k in range(6)]]
    gatilho(.064, .016); lado([(-.085, .15), (-.06, .13), (-.045, .1), (-.06, .1), (-.072, .12), (-.095, .138)], .012, 'm', .002); cx((.008, .18, .012), (0, -.12, .147), 'e', .002); tubo(.008, -.14, -.21, .085, 'e')
@peca('corpo_compacta')
def _():
    lado([(-.1, .05), (-.1, .13), (.245, .13), (.25, .12), (.25, .06), (.06, .05), (.04, .03), (-.04, .03)], .046, 'e', .006); trilho(-.08, .23, .13); janela(.08, .1, .047); gatilho(.066, .02); lado([(.1, .02), (.2, .035), (.24, .06), (.1, .06)], .04, 'a', .006); parafusos([(-.07, .07), (.04, .07), (.22, .075)], .0235); cx((.02, .03, .014), (-.028, -.16, .112), 'm', .003)
@peca('corpo_pistola_laser')
def _():
    lado([(-.08, .06), (-.09, .12), (-.06, .145), (.1, .14), (.23, .12), (.235, .075), (.1, .035), (-.02, .025)], .044, 'a', .01); lado([(-.02, .1), (.0, .122), (.2, .11), (.2, .095)], .048, 'luz', 0); lado([(-.09, .055), (-.02, .022), (.1, .03), (.22, .07), (.22, .08), (-.085, .078)], .036, 'e', .005); gatilho(.066, .016); estrias(-.07, -.02, .09, .04, .045, 4)
@peca('corpo_pistola_orbe')
def _():
    lado([(-.07, .03), (-.07, .13), (-.03, .14), (.0, .09), (.15, .08), (.17, .11), (.23, .115), (.23, .06), (.08, .035)], .038, 'e', .006); esf(.04, (0, -.075, .125), 'luz', 3); anel(.046, .006, (0, -.075, .125), 'a', (L, 0, 0), 22); anel(.046, .004, (0, -.075, .125), 'm', (0, L, 0), 22); gatilho(.066, .02); parafusos([(-.05, .06), (.19, .085)], .02)
def base_fuzil(m='e', larg=.046):
    lado([(-.07, .05), (-.07, .115), (-.055, .136), (.2, .136), (.2, .075), (.06, .06), (.03, .038), (-.04, .036)], larg, m, .005); trilho(-.05, .38, .136)
    janela(.11, .108, larg + .001, .075, .026); gatilho(.066, .022); parafusos([(-.045, .07), (.18, .085)], larg / 2 + .001); cx((.006, .02, .012), (-larg / 2, -.02, .07), 'm', .002); cx((.05, .025, .012), (0, .06, .128), 'm', .003)
@peca('corpo_fuzil')
def _():
    base_fuzil(); lado([(.2, .055), (.2, .134), (.39, .134), (.395, .126), (.395, .062), (.385, .055)], .052, 'a', .009); [cx((.056, .036, .012), (0, -.235 - k * .05, .108), 'p', 0) for k in range(3)]; [cx((.056, .036, .012), (0, -.235 - k * .05, .08), 'p', 0) for k in range(3)]; lado([(.2, .0), (.21, .07), (.3, .07), (.295, -.0)], .044, 'e', .005)
@peca('corpo_bullpup')
def _():
    lado([(-.22, .02), (-.22, .13), (-.18, .15), (.18, .15), (.36, .128), (.38, .1), (.37, .055), (.28, .05), (.15, .035), (.1, .0), (.04, .03), (-.05, .035), (-.1, -.02), (-.19, -.02)], .05, 'a', .012); trilho(-.08, .26, .15); janela(-.08, .1, .052, .08, .032); gatilho(.07, .018); lado([(.16, .075), (.17, .11), (.35, .1), (.35, .075)], .054, 'e', .004); parafusos([(-.19, .03), (.02, .06), (.14, .06)], .026); cx((.054, .016, .16), (0, .21, .06), 'e', .004)
@peca('corpo_ferrolho')
def _():
    lado([(-.08, .03), (-.08, .075), (-.02, .095), (.36, .095), (.395, .085), (.395, .062), (.3, .045), (.05, .035), (.0, .02), (-.05, .015)], .05, 'w', .012)
    torno([(0, -.09), (.018, -.088), (.02, -.08), (.02, .1), (.0235, .1), (.0235, .4)], 'e', (0, 0, .112)); janela(.06, .118, .042, .09, .02); ligar((.018, .05, .11), (.06, .04, .085), .006, .005, M('m'), 8); esf(.012, (.066, .038, .08), 'm', 2); gatilho(.066, .004); trilho(-.04, .3, .134); [cx((.02, .03, .02), (0, -y, .13), 'e', .003) for y in (-.02, .26)]; lado([(.1, .02), (.1, .05), (.2, .052), (.2, .025)], .03, 'e', .004)
@peca('corpo_tambor')
def _():
    lado([(-.07, .04), (-.07, .12), (-.04, .14), (.34, .142), (.39, .13), (.39, .118), (.12, .115), (.1, .04), (.03, .034)], .046, 'e', .006); trilho(-.04, .36, .141)
    torno([(.015, .115), (.066, .118), (.071, .126), (.071, .27), (.066, .278), (.015, .28)], 'e', (0, 0, .05), 'y', 20); [torno([(.02, .0), (.02, .004), (.014, .004), (.014, -.0)], 'm', (math.cos(a) * .044, -.279, .05 + S(a) * .044), 'y', 12) for a in [k * math.tau / 6 for k in range(6)]]; [cx((.012, .1, .016), (math.cos(a) * .069, -.2, .05 + S(a) * .069), 'a', .002, (0, -a + L, 0)) for a in [k * math.tau / 6 + .52 for k in range(6)]]; cx((.04, .02, .11), (0, -.3, .08), 'a', .006); gatilho(.066, .02)
@peca('corpo_escopeta')
def _():
    lado([(-.08, .035), (-.08, .11), (-.05, .136), (.22, .136), (.24, .12), (.24, .05), (.2, .04), (.03, .034)], .046, 'e', .006); janela(.1, .105, .047, .09, .032); gatilho(.066, .02); torno([(.0, .22), (.02, .22), (.02, .46), (.022, .46), (.022, .48), (0, .482)], 'e', (0, 0, .05)); lado([(.2, .112), (.2, .136), (.31, .136), (.32, .118)], .03, 'e', .004); torno([(.022, .2), (.022, .4)], 'e', (0, 0, .09)); trilho(-.05, .3, .136); lado([(.02, .07), (.02, .11), (.05, .11), (.05, .07)], .049, 'a', .002); cx((.03, .07, .006), (0, -.12, .036), 'm', .001); parafusos([(-.05, .06), (.0, .05), (.2, .06)], .024)
@peca('corpo_rifle_laser')
def _():
    lado([(-.08, .035), (-.09, .12), (-.05, .15), (.3, .15), (.395, .125), (.395, .065), (.3, .045), (.2, .06), (.1, .035), (-.02, .03)], .05, 'a', .012); lado([(.06, .095), (.08, .115), (.36, .11), (.36, .095)], .054, 'luz', 0); lado([(.12, .035), (.2, .062), (.38, .07), (.37, .05), (.3, .03)], .04, 'e', .005); trilho(-.04, .3, .15); gatilho(.066, .02); estrias(-.07, .02, .085, .05, .051, 5); parafusos([(.05, .06), (.22, .13)], .026)
@peca('corpo_trilhos')
def _():
    lado([(-.09, .03), (-.09, .13), (-.02, .145), (.05, .12), (.05, .05), (.0, .03)], .054, 'e', .008); lado([(.04, .04), (.04, .07), (.395, .07), (.395, .055), (.2, .04)], .04, 'e', .005); [lado([(.03, .085), (.03, .13), (.38, .13), (.395, .118), (.395, .085)], .013, 'a', .003, s * .02) for s in (-1, 1)]; cx((.02, .34, .012), (0, -.21, .105), 'luz', 0); [cx((.058, .014, .07), (0, -.1 - k * .075, .1), 'e', .003) for k in range(4)]; gatilho(.066, .02); trilho(-.06, .06, .143)
@peca('corpo_reator')
def _():
    lado([(-.09, .03), (-.09, .12), (-.05, .135), (.0, .075), (.3, .075), (.33, .11), (.395, .11), (.395, .06), (.3, .04), (.03, .03)], .048, 'e', .007); torno([(.01, .02), (.034, .022), (.034, .3), (.01, .302)], 'luz', (0, 0, .118), 'y', 18); [torno([(.035, y), (.042, y + .003), (.042, y + .017), (.035, y + .02)], 'a', (0, 0, .118), 'y', 18) for y in (.02, .09, .16, .23, .285)]; [ligar((s * .03, -.02, .09), (s * .03, -.31, .09), .004, .004, M('m'), 6) for s in (-1, 1)]; gatilho(.066, .02)
# --- Canos (origem no encaixe, crescem em -Y). Raio menor no fim: a boca é furada de verdade.
def furado(pts, r=.008, m='e', z=0, x=0, lados=16, fundo=.03):
    y = pts[-1][1]
    torno(pts + [(r, y), (r, y - fundo)], m, (x, 0, z), lados=lados); boca(y - fundo + .002, r, z, x)
@peca('cano_curto')
def _(): furado([(.0165, -.02), (.0165, .03), (.0145, .03), (.0145, .075), (.0175, .08), (.0175, .105)], .008, 'm')
@peca('cano_medio')
def _():
    furado([(.013, -.02), (.013, .23), (.018, .235), (.018, .305), (.015, .31)], .007); torno([(.016, .0), (.024, .004), (.024, .17), (.02, .175)], 'a', lados=10); [cx((.052, .022, .006), (0, -.03 - k * .034, 0), 'p', 0) for k in range(4)]; [cx((.04, .008, .004), (0, -.25 - k * .016, .0), 'p', 0) for k in range(3)]
@peca('cano_longo')
def _():
    furado([(.015, -.02), (.0145, .2), (.012, .48), (.0185, .49), (.0185, .575), (.016, .58)], .006); [cx((.042, .012, .02), (0, -.505 - k * .024, 0), 'p', 0) for k in range(3)]; torno([(.02, .0), (.026, .01), (.025, .24), (.018, .25)], 'a', lados=12); [cx((.004, .18, .004), (math.cos(a) * .015, -.36, S(a) * .015), 'p', 0) for a in [k * math.tau / 6 for k in range(6)]]; lado([(.47, .012), (.465, .038), (.472, .038), (.485, .012)], .006, 'e', .001)
@peca('cano_duplo')
def _():
    [furado([(.02, -.03), (.019, .05), (.0165, .4), (.0175, .405), (.0175, .42)], .012, 'm', x=x) for x in (-.018, .018)]; cx((.006, .42, .006), (0, -.2, .017), 'e', .001); lado([(.0, -.03), (.0, -.005), (.2, -.005), (.23, -.012), (.2, -.034), (.05, -.04)], .056, 'w', .012); esf(.004, (0, -.41, .022), 'm', 1); cx((.074, .03, .05), (0, .0, 0), 'a', .006)
@peca('cano_largo')
def _():
    furado([(.022, -.02), (.021, .33), (.0245, .335), (.0245, .38)], .015); lado([(.07, -.056), (.07, -.018), (.24, -.018), (.24, -.05), (.22, -.06), (.09, -.062)], .052, 'a', .012); [cx((.055, .006, .03), (0, -.09 - k * .016, -.04), 'p', 0) for k in range(9)]; [cx((.03, .02, .05), (0, -y, -.02), 'e', .004) for y in (.31,)]; esf(.0045, (0, -.36, .026), 'm', 1)
@peca('cano_silenciado')
def _():
    torno([(.013, -.02), (.013, .12)], 'e'); furado([(.013, .11), (.026, .115), (.028, .12), (.028, .4), (.026, .405), (.012, .408)], .008, 'e', lados=20); [torno([(.0282, y), (.0292, y + .003), (.0292, y + .009), (.0282, y + .012)], 'a', lados=20) for y in (.125, .375)]; torno([(.016, .0), (.023, .004), (.023, .09), (.018, .094)], 'a', lados=10)
@peca('cano_rotativo')
def _():
    [furado([(.0095, -.01), (.0095, .4)], .005, 'm', math.sin(a) * .024, math.cos(a) * .024, 10, .02) for a in [k * math.tau / 6 for k in range(6)]]; [torno([(.02, y), (.037, y + .002), (.037, y + .016), (.02, y + .018)], 'e', lados=20) for y in (.03, .2, .35)]; torno([(.03, -.02), (.04, -.015), (.04, .025), (.03, .03)], 'a', lados=20)
@peca('cano_emissor')
def _(): torno([(.02, -.02), (.025, .0), (.025, .17), (.016, .19)], 'e', lados=12); [torno([(.026, .02 + k * .03), (.03, .024 + k * .03), (.03, .036 + k * .03), (.026, .04 + k * .03)], 'a' if k % 2 else 'e', lados=12) for k in range(5)]; tubo(.009, -.18, -.3, m='luz'); [ligar((math.cos(a) * .018, -.17, S(a) * .018), (math.cos(a) * .016, -.31, S(a) * .016), .006, .003, M('m'), 6) for a in (L, L + 2.1, L + 4.2)]; anel(.02, .004, (0, -.305, 0), 'm', (L, 0, 0))
# --- Punhos, pentes, coronhas
def forma_punho(g=0): return [(.028 + g, .035), (.03 + g, .0), (.0 + g * .6, -.15), (-.012, -.165), (-.068 - g, -.155), (-.075 - g, -.14), (-.05 - g, -.05), (-.048 - g, -.01), (-.062 - g, .02), (-.055, .04)]
@peca('punho_liso')
def _(): lado(forma_punho(), .034, 'e', .008); [lado([(.012, -.01), (-.005, -.13), (-.055, -.12), (-.036, -.02)], .003, 'c', .0015, s * .0175) for s in (-1, 1)]; parafusos([(-.03, -.07)], .0195, .005)
@peca('punho_madeira')
def _(): lado(forma_punho(), .024, 'e', .004); [lado([(.02, .01), (.018, -.02), (-.003, -.14), (-.064, -.135), (-.044, -.045), (-.046, .01)], .011, 'w', .005, s * .0165) for s in (-1, 1)]; parafusos([(-.02, -.015), (-.035, -.12)], .0225, .0045)
@peca('punho_borracha')
def _(): lado(forma_punho(.002), .038, 'e', .01); [cx((.0405, .058, .005), (0, .012 + k * .0052, -.03 - k * .0165), 'p', 0, (-.22, 0, 0)) for k in range(7)]; lado([(-.0, -.15), (-.0, -.166), (-.078, -.162), (-.076, -.148)], .042, 'a', .003)
@peca('pente_reto')
def _(): lado([(.032, .01), (.03, -.19), (-.034, -.185), (-.032, .01)], .03, 'e', .004); lado([(.036, -.18), (.036, -.2), (-.04, -.195), (-.038, -.175)], .035, 'a', .003); [cx((.0325, .006, .13), (0, -.016 + k * .016, -.09), 'p', 0) for k in range(3)]
def curvo(z): return -.9 * z * z
@peca('pente_curvo')
def _():
    zs = [.01 - k * .035 for k in range(7)]; lado([(.034 + 2.1 * z * z, z) for z in zs] + [(-.032 + 1.7 * z * z, z) for z in zs[::-1]], .032, 'e', .004); lado([(.034 + 2.1 * .04, -.198), (.034 + 2.1 * .048, -.218), (-.036 + 1.7 * .048, -.208), (-.034 + 1.7 * .04, -.19)], .036, 'a', .003); [cx((.0345, .05, .004), (0, -1.9 * (.05 + k * .035) ** 2, -.05 - k * .035), 'p', 0) for k in range(4)]
@peca('pente_tambor')
def _(): lado([(.03, .01), (.03, -.07), (-.03, -.07), (-.03, .01)], .03, 'e', .004); torno([(0, -.028), (.07, -.028), (.076, -.02), (.076, .02), (.07, .028), (0, .028)], 'e', (0, 0, -.125), 'x', 24); lados2(lambda s: torno([(.045, s * .028), (.045, s * .033), (.02, s * .034), (0, s * .034)], 'a', (0, 0, -.125), 'x', 16)); [cx((.058, .008, .02), (0, math.cos(a) * .0745, -.125 + S(a) * .0745), 'p', 0, (a - L, 0, 0)) for a in [k * math.tau / 12 for k in range(12)]]
@peca('pente_curto')
def _(): lado([(.03, .01), (.03, -.08), (-.032, -.076), (-.03, .01)], .03, 'e', .004); lado([(.034, -.072), (.034, -.09), (-.036, -.086), (-.034, -.068)], .035, 'a', .003)
@peca('pente_duplo')
def _(): [lado([(.03, .01 - (s > 0) * .02), (.028, -.17 - (s > 0) * .02), (-.032, -.165 - (s > 0) * .02), (-.03, .01 - (s > 0) * .02)], .027, 'e', .004, s * .0165) for s in (-1, 1)]; cx((.068, .07, .03), (0, 0, -.09), 'a', .004); parafusos([(0, -.09)], .0345)
@peca('coronha_madeira')
def _(): lado([(.02, .045), (.02, -.02), (-.06, -.028), (-.14, -.05), (-.31, -.115), (-.318, -.11), (-.325, .02), (-.31, .03), (-.1, .03), (-.04, .046)], .042, 'w', .012); lado([(-.318, -.118), (-.335, -.118), (-.342, .022), (-.325, .024)], .044, 'c', .004); parafusos([(-.0, .015)], .0215)
@peca('coronha_tatica')
def _(): torno([(.015, -.03), (.015, .24)], 'e', (0, 0, .03)) and None if False else tubo(.015, 0, .26, .025, 'e'); [torno([(.0152, -y), (.0175, -y - .003), (.0175, -y - .009), (.0152, -y - .012)], 'e', (0, 0, .025)) for y in (.02, .05, .08)]; lado([(-.12, .05), (-.12, .0), (-.17, -.02), (-.25, -.08), (-.29, -.085), (-.3, .045), (-.28, .055)], .036, 'a', .008); lado([(-.29, -.09), (-.308, -.09), (-.318, .05), (-.3, .052)], .04, 'c', .004); cx((.039, .06, .02), (0, .22, -.015), 'p', 0)
@peca('coronha_vazada')
def _(): lado([(.01, .05), (.01, .025), (-.28, .025), (-.28, .05)], .026, 'e', .004); lado([(.0, .0), (.0, -.025), (-.28, -.1), (-.28, -.075)], .024, 'e', .004); lado([(-.265, .052), (-.265, -.105), (-.295, -.108), (-.3, .05)], .034, 'a', .005); lado([(-.08, .06), (-.08, .05), (-.23, .05), (-.23, .064)], .034, 'c', .004)
@peca('coronha_curta')
def _(): lado([(.02, .045), (.02, -.02), (-.07, -.035), (-.085, -.03), (-.09, .04), (-.08, .05)], .04, 'e', .007); lado([(-.085, -.045), (-.1, -.045), (-.106, .048), (-.09, .05)], .042, 'a', .004)
# --- Miras e acessórios
@peca('mira_ferro')
def _(): cx((.022, .024, .012), (0, .09, .012), 'e', .002); lados2(lambda s: cx((.006, .016, .018), (s * .008, .09, .024), 'e', .001)); cx((.018, .02, .01), (0, -.16, .012), 'e', .002); cx((.004, .006, .022), (0, -.16, .024), 'a', 0)
@peca('mira_ponto')
def _(): lado([(-.03, .006), (-.03, .022), (.03, .022), (.03, .006)], .028, 'e', .003); torno([(.017, -.026), (.021, -.024), (.021, .03), (.017, .032), (.0165, .0)], 'e', (0, 0, .042), lados=20); cil(.0165, .002, (0, 0, .042), 'luz', (L, 0, 0), 16, 0); torno([(.0, .0), (.008, .0), (.008, .012), (0, .013)], 'e', (.02, 0, .042), 'x', 10); torno([(.0213, -.02), (.0222, -.018), (.0222, -.01), (.0213, -.008)], 'a', (0, 0, .042), lados=20)
@peca('mira_holo')
def _(): lado([(-.05, .006), (-.05, .028), (.045, .028), (.045, .006)], .036, 'e', .004); lado([(-.03, .028), (-.02, .068), (.0, .074), (.03, .074), (.036, .028), (.028, .028), (.024, .066), (-.012, .062), (-.02, .028)], .04, 'a', .003); cx((.03, .002, .034), (0, -.012, .047), 'luz', 0); cx((.004, .012, .006), (-.019, .03, .018), 'm', .001)
def luneta(y0, y1, r, z, obj, ocul):
    torno([(0, y0), (ocul * .9, y0), (ocul, y0 + .004), (ocul, y0 + .05), (r, y0 + .065), (r, y1 - .09), (obj, y1 - .06), (obj, y1 - .003), (obj * .9, y1), (obj * .84, y1 - .004), (obj * .84, y1 - .02)], 'e', (0, 0, z), lados=22); cil(obj * .84, .002, (0, -y1 + .012, z), 'luz', (L, 0, 0), 18, 0)
    m = (y0 + y1) / 2; torno([(r + .001, m - .014), (r + .006, m - .01), (r + .006, m + .01), (r + .001, m + .014)], 'e', (0, 0, z), lados=16); torno([(.011, r * .8), (.011, r + .016), (.009, r + .018), (0, r + .018)], 'e', (0, -m, z), 'z', 12); torno([(.011, r * .8), (.011, r + .016), (.009, r + .018), (0, r + .018)], 'e', (0, -m, z), 'x', 12)
    for y in (m - .045, m + .045): torno([(r + .0005, y - .008), (r + .004, y - .006), (r + .004, y + .006), (r + .0005, y + .008)], 'a', (0, 0, z), lados=16); cx((.018, .016, z - r + .002), (0, -y, (z - r) / 2 + .004), 'e', .002)
    torno([(ocul + .0004, y0 + .03), (ocul + .002, y0 + .032), (ocul + .002, y0 + .042), (ocul + .0004, y0 + .044)], 'a', (0, 0, z), lados=20)
@peca('mira_luneta')
def _(): luneta(-.11, .12, .0135, .045, .019, .0175)
@peca('mira_longa')
def _(): luneta(-.16, .2, .015, .052, .028, .021)
@peca('acess_laser')
def _(): lado([(-.045, -.002), (-.045, -.03), (.04, -.03), (.048, -.022), (.048, -.002)], .026, 'e', .003); cil(.006, .004, (0, -.049, -.015), 'luz', (L, 0, 0), 10, 0); parafusos([(-.02, -.016), (.02, -.016)], .0135, .003); cx((.028, .02, .012), (0, .02, -.014), 'a', .001)
@peca('acess_empunhadura')
def _(): cx((.026, .06, .012), (0, 0, -.006), 'e', .003); torno([(.015, -.01), (.0145, -.03), (.0175, -.06), (.0165, -.11), (.018, -.12), (.015, -.126), (0, -.127)], 'e', eixo='z', lados=14); [torno([(.0172, -.045 - k * .012), (.0187, -.048 - k * .012), (.0187, -.052 - k * .012), (.0172, -.055 - k * .012)], 'a', eixo='z', lados=14) for k in range(5)]
@peca('acess_granada')
def _(): furado([(.024, -.1), (.024, .05), (.027, .055), (.027, .14)], .02, 'e', -.04, lados=20, fundo=.05); lado([(-.03, -.05), (-.03, -.064), (.05, -.072), (.1, -.07), (.1, -.06)], .03, 'a', .004); cx((.02, .1, .016), (0, .0, -.01), 'e', .003); [torno([(.0242, -.02 + k * .014), (.0255, -.018 + k * .014), (.0255, -.012 + k * .014), (.0242, -.01 + k * .014)], 'e', (0, 0, -.04), lados=20) for k in range(4)]
@peca('acess_baioneta')
def _(): cx((.02, .05, .02), (0, .02, -.014), 'e', .003); o = lam(.28, .03, .07, 8, g=.012, costas=True); o.rotation_euler = (L, 0, 0); o.location = (0, 0, -.022); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.transform_apply(location=True, rotation=True)
# --- Lâminas longas
def _(): lam(.95, .085); cx((.022, .05, .62), (0, 0, .34), 'a', .003)
def _(): lam(.92, .15, .2, l=lambda t: 1 + .12 * t); cx((.05, .052, .55), (0, 0, .3), 'b', .004); cx((.2, .06, .07), (0, 0, .035), 'a')
def _(): lam(1.0, .085, .16, 26, f=lambda t: .022 * S(t * 19)); cx((.016, .05, .5), (0, 0, .27), 'a', .003)
def _(): lam(.95, .09, .2, 16, f=lambda t: .13 * t * t, l=lambda t: 1 + .35 * S(t * 3)); cx((.02, .05, .4), (.015, 0, .22), 'a', .003, (0, .06, 0))
def _():
    lam(.62, .15, .1, 14, dentes=1); perfil([(-.05, .66), (.06, .6), (.07, .8), (.0, .95), (-.05, .82)], .04); cx((.03, .054, .4), (0, 0, .25), 'a', .003); esf(.022, (.01, 0, .63), 'luz', 1)
def _(): cil(.034, .5, (0, 0, .25), 'w', r2=.055, lados=14); cil(.055, .42, (0, 0, .71), 'w', r2=.072, lados=14); [anel(.06, .008, (0, 0, z), 'a') for z in (.5, .58)]; cil(.072, .04, (0, 0, .94), 'b', r2=.05, lados=14)
def _():
    cil(.036, .9, (0, 0, .45), 'w', r2=.07, lados=14)
    for k in range(14):
        a = k * 2.4; z = .5 + k * .028
        cone(.009, 0, .1, (math.cos(a) * .1, math.sin(a) * .1, z), M('m'), 5, (0, L, a))
    anel(.062, .012, (0, 0, .42), 'a')
def _(): cil(.032, .95, (0, 0, .47), 'e'); cil(.05, .12, (0, 0, .88), 'a', lados=6); cil(.03, .22, (.1, 0, .88), 'e', (0, L, 0)); cil(.045, .05, (.2, 0, .88), 'm', (0, L, 0), 6)
def _(): lam(1.02, .055, .1, 16, f=lambda t: .07 * t * t, g=.03); cx((.012, .034, .8), (-.012, 0, .42), 'b', .002, (0, .04, 0)); cx((.06, .05, .05), (0, 0, .025), 'a')
def _():
    cx((.11, .05, .85), (0, 0, .44), 'a', .01); cil(.055, .06, (0, 0, .87), 'b', (L, 0, 0), 14)
    for k in range(15):
        for s in (-1, 1): cx((.03, .02, .03), (s * .062, 0, .08 + k * .056), 'm', .002, (0, math.pi / 4, 0))
    cx((.03, .056, .6), (0, 0, .42), 'e', .004)
def _(): cx((.12, .07, .12), (0, 0, .05), 'a', .015); lam(.95, .07, .14, m='luz', g=.03)
def _():
    cx((.2, .07, .12), (0, 0, .05), 'a', .015)
    for s in (-1, 1): perfil([(s * .045, .1), (s * .095, .1), (s * .095, .8), (s * .05, .98)], .03, 'm'); cx((.012, .034, .68), (s * .045, 0, .46), 'luz', 0)
    cx((.1, .04, .03), (0, 0, .5), 'b')
def _(): lam(.98, .11, .3, 10, l=lambda t: 1 - .25 * t); [cx((.14 - .02 * k, .055, .018), (0, 0, .14 + .13 * k), 'luz', 0) for k in range(5)]; cx((.14, .07, .08), (0, 0, .04), 'a', .012)
@peca('lamina_cristal')
def _():
    cx((.13, .08, .1), (0, 0, .05), 'b', .015)
    for x, h, r, g in ((0, .9, .06, 0), (.05, .5, .035, .22), (-.05, .42, .035, -.25)): cone(r, r * 1.1, h * .7, (x + g * h * .3, 0, .08 + h * .35), M('luz'), 6, (0, g, 0)); cone(r * 1.1, 0, h * .3, (x + g * h * .83, 0, .08 + h * .84), M('luz'), 6, (0, g, 0))
def _(): [perfil([(-.05, .05 + k * .18), (.05, .05 + k * .18), (.065, .13 + k * .18), (0, .2 + k * .18), (-.065, .13 + k * .18)], .05, 'm' if k % 2 else 'a') for k in range(5)]; cil(.012, .95, (0, 0, .48), 'luz', ch=0)
# --- Lâminas curtas
def _(): lam(.45, .065, .12); cx((.014, .05, .24), (0, 0, .14), 'a', .002)
def _(): lam(.46, .07, .14, 12, l=lambda t: .75 + .6 * S(t * 3.1)); cx((.012, .05, .26), (0, 0, .15), 'a', .002)
def _(): lam(.42, .07, .14, 12, f=lambda t: -.11 * t * t); cx((.07, .05, .03), (0, 0, .015), 'a')
@peca('curta_tridente')
def _(): [perfil([(x - .016, .02), (x + .016, .02), (x + .012, h - .08), (x, h), (x - .012, h - .08)], .03) for x, h in ((0, .5), (-.06, .34), (.06, .34))]; cx((.16, .045, .04), (0, 0, .03), 'a')
def _(): lam(.46, .05, .16, 14, dentes=1); cx((.06, .055, .06), (0, 0, .03), 'b')
def _(): lam(.56, .09, .08, 12, f=lambda t: .02 * t, l=lambda t: .8 + .45 * t); cx((.03, .05, .3), (-.015, 0, .18), 'b', .003)
def _(): perfil([(-.035, 0), (.035, 0), (.04, .3), (-.0, .44), (-.035, .33)], .035, 'e'); cx((.07, .045, .04), (0, 0, .02), 'a'); [cx((.02, .04, .012), (.035, 0, .08 + k * .035), 'm', 0) for k in range(5)]
def _(): lam(.4, .06, .12, 14, f=lambda t: .02 - .2 * t * t, g=.03); anel(.03, .008, (0, 0, .03), 'a', (L, 0, 0))
@peca('curta_chave')
def _(): cil(.02, .4, (0, 0, .2), 'm', lados=8); perfil([(-.05, .38), (.05, .38), (.06, .46), (.03, .52), (.025, .45), (-.025, .45), (-.03, .52), (-.06, .46)], .04); cx((.05, .05, .05), (0, 0, .03), 'a')
def _(): cone(.016, .004, .44, (0, 0, .23), M('m'), 8); cx((.05, .05, .05), (0, 0, .02), 'a'); cx((.12, .03, .03), (0, 0, .07), 'b')
@peca('curta_energia')
def _(): cx((.09, .06, .08), (0, 0, .03), 'a', .012); lam(.45, .05, .12, m='luz', g=.025)
@peca('curta_laser')
def _(): cil(.03, .1, (0, 0, .05), 'b', lados=8); cil(.013, .4, (0, 0, .28), 'luz', ch=0); anel(.032, .007, (0, 0, .1), 'a')
@peca('curta_agulha')
def _(): [cone(.012, .002, .42, (x, 0, .25), M('luz' if x == 0 else 'm'), 6) for x in (-.03, 0, .03)]; cx((.11, .06, .06), (0, 0, .03), 'a', .012)
@peca('curta_plasma')
def _(): lam(.4, .09, .14, 8, l=lambda t: 1 - .3 * t, m='e'); lam(.43, .05, .12, 8, m='luz', g=.055); cx((.1, .06, .05), (0, 0, .02), 'a')
@peca('curta_cristal')
def _(): cone(.04, .045, .24, (0, 0, .16), M('luz'), 6); cone(.045, 0, .16, (0, 0, .36), M('luz'), 6); cx((.1, .07, .05), (0, 0, .03), 'b')
# --- Cabeças pesadas (encaixe no alto da haste)
def _(): cx((.4, .2, .2), (0, 0, 0), 'm', .025); lados2(lambda s: cx((.06, .23, .23), (s * .17, 0, 0), 'a', .015)); cil(.04, .1, (0, 0, .13), 'b')
def _(): perfil([(.02, -.08), (.2, -.2), (.28, 0), (.2, .2), (.02, .08)], .06); cx((.12, .09, .18), (0, 0, 0), 'a'); cone(.04, 0, .16, (-.13, 0, 0), M('m'), 6, (0, -L, 0))
@peca('pesada_machado_duplo')
def _(): lados2(lambda s: perfil([(s * .02, -.07), (s * .18, -.21), (s * .27, 0), (s * .18, .21), (s * .02, .07)], .06)); cx((.1, .1, .2), (0, 0, 0), 'a'); cone(.04, 0, .14, (0, 0, .17), M('m'), 6)
@peca('pesada_maca')
def _():
    esf(.12, (0, 0, .02), 'm', 2); anel(.115, .016, (0, 0, .02), 'a')
    for k in range(12):
        a = k * 2.4; b = math.asin(1 - 2 * (k + .5) / 12); v = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), S(b)))
        cone(.026, 0, .09, v * .15 + Vector((0, 0, .02)), M('m'), 5, v.to_track_quat('Z', 'Y').to_euler())
@peca('pesada_picareta')
def _(): lados2(lambda s: perfil([(s * .02, .05), (s * .2, .02), (s * .34, -.1), (s * .18, -.04), (s * .02, -.05)], .06)); cx((.1, .1, .15), (0, 0, 0), 'a')
def _(): cil(.095, .36, (0, 0, 0), 'e', (0, L, 0), 8, .015); lados2(lambda s: anel(.098, .012, (s * .13, 0, 0), 'a', (0, L, 0)))
def _(): perfil([(.03, -.06), (.21, -.15), (.25, 0), (.22, .12), (.03, .07)], .05, 'a'); perfil([(.2, -.15), (.26, -.14), (.285, 0), (.26, .13), (.21, .12)], .03); cone(.045, 0, .2, (-.13, 0, .01), M('m'), 4, (0, -L, 0)); cx((.1, .08, .16), (0, 0, 0), 'b')
@peca('pesada_hidrante')
def _(): cil(.09, .2, (0, 0, .02), 'a', lados=10); esf(.09, (0, 0, .13), 'a', 2, (1, 1, .7)); lados2(lambda s: cil(.05, .12, (s * .12, 0, .03), 'm', (0, L, 0), 6)); cil(.11, .03, (0, 0, -.07), 'm', lados=10)
@peca('pesada_engrenagem')
def _(): cil(.15, .07, (0, 0, .03), 'm', (L, 0, 0), 16); [cx((.06, .07, .06), (math.cos(k * L / 2) * .17, 0, .03 + S(k * L / 2) * .17), 'm', .008, (0, -k * L / 2, 0)) for k in range(8)]; cil(.06, .1, (0, 0, .03), 'a', (L, 0, 0), 10)
@peca('pesada_bloco')
def _(): cx((.34, .22, .22), (0, 0, .02), 'b', .02); cx((.36, .06, .24), (0, -.06, .02), 'a'); cx((.36, .06, .24), (0, .06, .02), 'a'); cil(.012, .24, (.1, 0, .06), 'm', (L, 0, 0)); cil(.012, .24, (-.1, 0, .06), 'm', (L, 0, 0))
@peca('pesada_pulso')
def _(): cx((.36, .2, .2), (0, 0, 0), 'a', .03); lados2(lambda s: cil(.08, .04, (s * .19, 0, 0), 'luz', (0, L, 0), 12, 0)); cx((.1, .22, .22), (0, 0, 0), 'e', .015)
@peca('pesada_foice')
def _(): perfil([(0, -.05), (.18, .03), (.32, -.06), (.4, -.24), (.28, .08), (.12, .14), (0, .08)], .04, 'luz'); cx((.1, .09, .18), (0, 0, .01), 'a', .015)
@peca('pesada_gravidade')
def _(): esf(.08, (0, 0, .04), 'luz', 2); anel(.14, .015, (0, 0, .04), 'm', (L, 0, 0)); anel(.14, .015, (0, 0, .04), 'a', (0, L, .6)); cx((.07, .07, .08), (0, 0, -.06), 'b')
@peca('pesada_pistao')
def _(): cx((.2, .2, .24), (0, 0, 0), 'b', .025); lados2(lambda s: (cil(.05, .1, (s * .13, 0, 0), 'm', (0, L, 0)), cil(.09, .06, (s * .2, 0, 0), 'a', (0, L, 0), 8))); cx((.12, .22, .03), (0, 0, .05), 'luz', 0)
@peca('pesada_lamina')
def _(): lados2(lambda s: perfil([(s * .03, -.12), (s * .19, -.22), (s * .23, .0), (s * .12, .22), (s * .03, .12)], .035, 'luz')); cx((.1, .1, .3), (0, 0, 0), 'a', .02)
# --- Cabo, haste, guarda, pomo, amarração
def _(): cil(.025, .3, (0, 0, 0), 'c'); [anel(.026, .005, (0, 0, -.12 + k * .04), 'c', (.35, 0, 0)) for k in range(7)]
def _(): cx((.048, .04, .3), (0, 0, 0), 'w', .012); [cil(.008, .05, (0, 0, z), 'm', (L, 0, 0), 8) for z in (-.08, .08)]
def _(): cil(.024, .3, (0, 0, 0), 'a'); [cx((.034, .054, .02), (0, 0, -.125 + k * .042), 'c', .004, (0, .7 if k % 2 else -.7, 0)) for k in range(7)]
def _(): [esf(.034, (0, 0, -.11 + k * .073), 'c', 2, (1, .85, 1.25)) for k in range(4)]; cil(.02, .3, (0, 0, 0), 'e')
def _(): cil(.028, .3, (0, 0, 0), 'e', lados=8); [cx((.062, .03, .03), (0, 0, z), 'a', .005) for z in (-.1, 0, .1)]; cx((.012, .062, .2), (0, 0, 0), 'luz', 0)
def _(): cil(.027, 1.45, (0, 0, .33), 'w'); [anel(.03, .006, (0, 0, z), 'a') for z in (-.25, -.05, .9)]
def _(): cil(.024, 1.45, (0, 0, .33), 'e', lados=8); [cil(.032, .05, (0, 0, z), 'm', lados=8) for z in (-.3, .12, .55, .95)]
@peca('haste_torcida')
def _(): [ligar((math.cos(k) * .016, S(k) * .016, -.39 + k * .12), (math.cos(k + 1) * .016, S(k + 1) * .016, -.27 + k * .12), .024, .024, M('w'), 8) for k in range(12)]; cil(.034, .2, (0, 0, 0), 'c')
def _(): cil(.034, 1.45, (0, 0, .33), 'b', lados=10); cil(.04, .34, (0, 0, -.05), 'c'); cil(.042, .1, (0, 0, .95), 'a', lados=10)
@peca('haste_tecnica')
def _(): cil(.026, 1.45, (0, 0, .33), 'e', lados=8); lados2(lambda s: cx((.012, .02, .7), (s * .03, 0, .5), 'luz', 0)); [cx((.085, .06, .05), (0, 0, z), 'a') for z in (.12, .9)]
def _(): cx((.3, .05, .045), (0, 0, 0), 'a', .012); lados2(lambda s: esf(.03, (s * .15, 0, 0), 'm', 1))
def _(): cil(.085, .022, (0, 0, 0), 'a', lados=18); anel(.085, .009, (0, 0, 0), 'm')
@peca('guarda_asas')
def _(): lados2(lambda s: perfil([(s * .02, -.025), (s * .12, 0), (s * .2, .1), (s * .13, .05), (s * .02, .035)], .045, 'a')); esf(.028, (0, -.022, .005), 'luz', 1)
@peca('guarda_gancho')
def _(): cx((.2, .045, .04), (0, 0, 0), 'a'); ligar((.1, 0, 0), (.13, 0, .09), .016, .008, M('m'), 6); ligar((-.1, 0, 0), (-.13, 0, -.1), .016, .012, M('m'), 6)
@peca('guarda_cesto')
def _(): cil(.07, .02, (0, 0, 0), 'm', lados=14); [anel(.085, .007, (0, 0, -.1), 'a', (L, 0, k * 1.05)) for k in range(3)]
@peca('guarda_anel')
def _(): cil(.042, .05, (0, 0, 0), 'b', lados=8); cil(.048, .015, (0, 0, 0), 'a', lados=8)
@peca('guarda_tecnica')
def _(): cx((.2, .07, .05), (0, 0, 0), 'b', .015); lados2(lambda s: cx((.06, .05, .09), (s * .1, 0, .02), 'a', .012)); cx((.1, .075, .012), (0, 0, .005), 'luz', 0)
def _(): esf(.038, (0, 0, -.02), 'a', 2)
@peca('pomo_anel')
def _(): anel(.036, .01, (0, 0, -.035), 'm', (L, 0, 0))
@peca('pomo_gema')
def _(): cil(.034, .035, (0, 0, -.01), 'a', lados=8); cone(0, .03, .045, (0, 0, -.045), M('luz'), 6)
@peca('pomo_garra')
def _(): cil(.03, .03, (0, 0, -.01), 'm'); [cone(.011, 0, .07, (math.cos(a) * .022, S(a) * .022, -.05), M('a'), 5, (math.pi, 0, 0)) for a in (0, 2.1, 4.2)]
def _(): cil(.046, .05, (0, 0, -.025), 'e', lados=6); cil(.05, .012, (0, 0, -.025), 'a', lados=6)
@peca('amarra_fita')
def _(): anel(.03, .008, (0, 0, 0), 'a'); [cx((.028, .006, .16), (.012 + k * .022, .03, -.085), 'a', .001, (.15, .25 * k + .1, 0)) for k in range(2)]
@peca('amarra_corrente')
def _(): [anel(.013, .004, (0, .035 + (k % 2) * .004, -.012 - k * .021), 'm', (L if k % 2 else 0, L, 0), 10) for k in range(7)]; esf(.016, (0, .037, -.17), 'a', 1)
@peca('amarra_pena')
def _(): anel(.03, .006, (0, 0, 0), 'c'); [perfil([(x, -.02), (x + .02, -.07), (x + .004, -.17), (x - .016, -.07)], .006, 'a' if x else 'b', centro=.035) for x in (-.02, .02)]
@peca('amarra_amuleto')
def _(): anel(.03, .006, (0, 0, 0), 'b'); cil(.003, .08, (0, .035, -.045), 'm'); cil(.026, .01, (0, .035, -.1), 'a', (L, 0, 0), 12); esf(.012, (0, .03, -.1), 'luz', 1)
@peca('amarra_pano')
def _(): [cil(.031, .022, (0, 0, .03 - k * .024), 'b', (.2 * (-1) ** k, 0, 0)) for k in range(4)]
# --- Escudos (face para -Y, centro na origem)
def contorno(n, rx, rz, f=lambda a: 1): return [(math.cos(k * math.tau / n) * rx * f(k * math.tau / n), S(k * math.tau / n) * rz * f(k * math.tau / n)) for k in range(n)]
HER = [(-.3, .36), (0, .4), (.3, .36), (.31, .05), (.2, -.25), (0, -.46), (-.2, -.25), (-.31, .05)]
@peca('placa_redonda')
def _(): chapa(contorno(22, .38, .38), .05, 'a')
@peca('placa_heraldica')
def _(): chapa(HER, .05, 'a'); chapa([(-.05, .36), (.05, .36), (.05, -.38), (-.05, -.38)], .06, 'b')
@peca('placa_torre')
def _(): chapa([(-.3, -.5), (.3, -.5), (.3, .42), (.18, .52), (-.18, .52), (-.3, .42)], .05, 'a'); [cx((.6, .062, .04), (0, 0, z), 'm') for z in (-.3, .3)]
@peca('placa_tabuas')
def _(): [cx((.145, .045, h), (-.225 + k * .15, 0, 0), 'w', .008) for k, h in enumerate((.66, .78, .78, .66))]; [cx((.62, .062, .05), (0, 0, z), 'a') for z in (-.2, .2)]
@peca('placa_tatica')
def _(): cx((.58, .04, .95), (0, 0, 0), 'b', .02); cx((.4, .05, .18), (0, 0, .3), 'luz', .005); cx((.5, .05, .12), (0, 0, -.12), 'a')
@peca('placa_porta')
def _(): cx((.56, .05, .85), (0, 0, 0), 'a', .015); cx((.4, .06, .26), (0, 0, .2), 'e', .01); cx((.4, .06, .26), (0, 0, -.18), 'e', .01); esf(.025, (.22, -.04, 0), 'm', 1)
@peca('placa_transito')
def _(): chapa(contorno(8, .42, .42), .035, 'a'); chapa(contorno(8, .37, .37), .042, 'b'); cx((.5, .05, .09), (0, 0, 0), 'm', .003)
@peca('placa_hexagonal')
def _(): chapa(contorno(6, .42, .42), .035, 'b'); chapa(contorno(6, .34, .34), .042, 'luz')
@peca('placa_aletas')
def _(): [chapa([(math.cos(a) * .06 - S(a) * .05, S(a) * .06 + math.cos(a) * .05), (math.cos(a - .25) * .42, S(a - .25) * .42), (math.cos(a + .3) * .42, S(a + .3) * .42), (math.cos(a) * .06 + S(a) * .05, S(a) * .06 - math.cos(a) * .05)], .04, 'a') for a in [k * math.tau / 5 + L for k in range(5)]]; cil(.1, .05, (0, 0, 0), 'luz', (L, 0, 0), 14, 0)
@peca('placa_meia_lua')
def _(): chapa([(math.cos(a) * .42, S(a) * .42 + .05) for a in [math.pi + k * math.pi / 12 for k in range(13)]] + [(.2, .18), (-.2, .18)], .04, 'a'); cx((.5, .05, .03), (0, 0, .1), 'luz', 0)
@peca('borda_lisa')
def _(): anel(.385, .018, (0, 0, 0), 'm', (L, 0, 0), 28)
@peca('borda_espinhos')
def _(): [cone(.03, 0, .13, (math.cos(a) * .42, 0, S(a) * .42), M('m'), 5, (0, L - a, 0)) for a in [k * math.tau / 10 for k in range(10)]]
@peca('borda_rebites')
def _(): [esf(.02, (math.cos(a) * .3, -.03, S(a) * .3), 'm', 1) for a in [k * math.tau / 12 for k in range(12)]]
@peca('borda_garras')
def _(): [perfil([(s * .3, z - .08), (s * .42, z - .02), (s * .46, z + .12), (s * .38, z + .05), (s * .3, z + .06)], .04, 'm') for s in (-1, 1) for z in (-.2, .15)]
@peca('borda_luz')
def _(): anel(.4, .01, (0, 0, 0), 'luz', (L, 0, 0), 6)
@peca('umbo_cupula')
def _(): esf(.09, (0, -.03, 0), 'm', 2, (1, .6, 1)); anel(.095, .012, (0, -.03, 0), 'b', (L, 0, 0))
@peca('umbo_espigao')
def _(): cil(.07, .04, (0, -.03, 0), 'b', (L, 0, 0)); cone(.045, 0, .22, (0, -.14, 0), M('m'), 6, (L, 0, 0))
@peca('umbo_gema')
def _(): cil(.075, .04, (0, -.03, 0), 'm', (L, 0, 0), 8); esf(.048, (0, -.055, 0), 'luz', 1)
@peca('umbo_cruz')
def _(): cx((.36, .03, .07), (0, -.035, .05), 'm'); cx((.07, .03, .5), (0, -.035, 0), 'm')
@peca('umbo_farol')
def _(): cil(.065, .08, (0, -.05, 0), 'e', (L, 0, 0)); cil(.05, .02, (0, -.095, 0), 'luz', (L, 0, 0), 12, 0)
@peca('umbo_projetor')
def _(): cx((.16, .09, .16), (0, -.02, 0), 'b', .03); cx((.08, .1, .08), (0, -.025, 0), 'luz', .01)
# --- Corpos de arma de fogo (punho na origem; encaixe do cano em -Y)
def _(): cx((.05, .3, .07), (0, -.09, .1), 'm', .01); cx((.046, .26, .05), (0, -.08, .045), 'a', .01); [cx((.054, .008, .05), (0, .02 + k * .014, .1), 'e', 0) for k in range(3)]; anel(.03, .005, (0, -.07, .0), 'e', (0, L, 0), 12)
def _(): cx((.04, .24, .05), (0, -.07, .12), 'm', .012); cil(.05, .11, (0, -.09, .075), 'a', (L, 0, 0), 6, .008); cx((.04, .08, .12), (0, .02, .07), 'm', .012); cx((.015, .04, .05), (0, .07, .13), 'e', .004, (-.5, 0, 0)); anel(.03, .005, (0, -.06, .0), 'e', (0, L, 0), 12)
def _(): cx((.06, .34, .12), (0, -.08, .085), 'b', .015); cx((.064, .18, .03), (0, -.1, .12), 'a', .005); cx((.05, .05, .04), (.02, -.02, .12), 'e'); anel(.03, .005, (0, -.06, .0), 'e', (0, L, 0), 12)
def _(): cx((.06, .28, .1), (0, -.08, .085), 'a', .03); cx((.064, .16, .02), (0, -.1, .095), 'luz', 0); cx((.04, .12, .03), (0, .02, .14), 'b', .01)
def _(): cx((.05, .26, .06), (0, -.07, .06), 'b', .015); esf(.052, (0, -.08, .125), 'luz', 2); anel(.056, .009, (0, -.08, .125), 'a', (L, 0, 0)); cx((.05, .06, .09), (0, .03, .1), 'a', .015)
def _(): cx((.065, .46, .11), (0, -.16, .085), 'e', .014); cx((.07, .26, .05), (0, -.22, .06), 'a', .008); cx((.05, .42, .02), (0, -.16, .15), 'b', .004); cx((.07, .07, .035), (.004, -.12, .115), 'm', .003); anel(.032, .006, (0, -.06, .005), 'e', (0, L, 0), 12)
def _(): cx((.075, .58, .13), (0, -.08, .085), 'a', .03); cx((.05, .34, .04), (0, -.16, .165), 'b', .01); cx((.08, .16, .04), (0, .1, .07), 'e', .006); anel(.032, .006, (0, -.06, .005), 'e', (0, L, 0), 12)
def _(): cx((.06, .5, .08), (0, -.16, .075), 'w', .025); tubo(.027, -.4, .08, .12, 'm'); cil(.008, .08, (.05, .02, .12), 'm', (0, L, 0)); esf(.016, (.095, .02, .12), 'a', 1); anel(.032, .006, (0, -.06, .005), 'e', (0, L, 0), 12)
def _(): cx((.07, .46, .09), (0, -.16, .09), 'b', .014); cil(.085, .12, (0, -.2, .05), 'a', (L, 0, 0), 8, .01); [cil(.015, .13, (math.cos(a) * .05, -.2, .05 + S(a) * .05), 'm', (L, 0, 0), 8, 0) for a in [k * 1.047 for k in range(6)]]
def _(): cx((.06, .4, .1), (0, -.13, .08), 'e', .012); cx((.064, .16, .05), (0, -.12, .09), 'm', .004); cx((.05, .2, .03), (0, -.05, .14), 'a', .006); anel(.032, .006, (0, -.06, .005), 'e', (0, L, 0), 12)
def _(): cx((.07, .5, .12), (0, -.15, .085), 'a', .03); cx((.075, .34, .022), (0, -.18, .1), 'luz', 0); cx((.05, .4, .03), (0, -.14, .155), 'b', .008); cx((.078, .1, .07), (0, .03, .075), 'e', .012)
def _(): cx((.05, .5, .05), (0, -.15, .05), 'b', .01); lados2(lambda s: cx((.02, .52, .05), (s * .035, -.17, .11), 'a', .006)); cx((.035, .46, .03), (0, -.17, .11), 'luz', 0); cx((.08, .12, .12), (0, .04, .08), 'e', .015)
def _(): cx((.06, .48, .07), (0, -.15, .06), 'b', .015); cil(.065, .2, (0, -.14, .115), 'luz', (L, 0, 0), 12, 0); [anel(.068, .01, (0, y, .115), 'a', (L, 0, 0)) for y in (-.24, -.14, -.04)]; cx((.07, .1, .1), (0, .05, .09), 'a', .015)
# --- Canos (origem no encaixe, crescem em -Y)
def _(): tubo(.02, 0, -.1); tubo(.024, -.08, -.11, m='a')
def _(): tubo(.019, 0, -.28); tubo(.03, -.02, -.16, m='a', lados=8); tubo(.025, -.25, -.3, m='m')
def _(): tubo(.017, 0, -.55); tubo(.028, -.02, -.26, m='a', lados=8); tubo(.024, -.5, -.57, m='m', lados=8); cx((.006, .02, .03), (0, -.48, .03), 'e', 0)
def _(): [tubo(.022, 0, -.42, x=x) for x in (-.023, .023)]; cx((.1, .14, .05), (0, -.12, -.015), 'a', .012); cx((.1, .02, .05), (0, -.4, 0), 'm', .005)
def _(): tubo(.034, 0, -.34); tubo(.05, -.3, -.4, m='a', r2=.036); cx((.07, .2, .06), (0, -.14, -.03), 'w', .015)
def _(): tubo(.017, 0, -.14); tubo(.034, -.12, -.4, m='b'); [tubo(.036, y, y - .015, m='a') for y in (-.16, -.36)]
def _(): [tubo(.011, 0, -.4, x=math.cos(a) * .028, z=S(a) * .028) for a in [k * 1.047 for k in range(6)]]; [tubo(.046, y, y - .03, m='a') for y in (-.04, -.22, -.38)]
def _(): tubo(.028, 0, -.2, m='b', lados=8); tubo(.018, -.18, -.3, m='luz'); [anel(.034, .007, (0, y, 0), 'a', (L, 0, 0)) for y in (-.2, -.25, -.3)]
@peca('cano_bobinas')
def _(): tubo(.014, 0, -.5, m='luz'); [tubo(.036, -.03 - k * .085, -.07 - k * .085, m='a' if k % 2 else 'b', lados=8) for k in range(6)]
@peca('cano_prisma')
def _(): [ligar((math.cos(a) * .03, 0, S(a) * .03), (math.cos(a) * .045, -.3, S(a) * .045), .009, .009, M('a'), 6) for a in (L, L + 2.1, L + 4.2)]; cone(.03, 0, .14, (0, -.2, 0), M('luz'), 4, (L, 0, 0)); cone(0, .03, .1, (0, -.08, 0), M('luz'), 4, (L, 0, 0))
@peca('cano_boca_dupla')
def _(): [cx((.02, .36, .06), (s * .03, -.18, 0), 'a', .006) for s in (-1, 1)]; cx((.03, .3, .02), (0, -.17, 0), 'luz', 0); cx((.09, .05, .075), (0, -.04, 0), 'b', .01)
# --- Punhos, pentes, coronhas
RT = (-.28, 0, 0)
def _(): cx((.042, .065, .2), (0, .025, -.06), 'c', .014, RT)
def _(): cx((.044, .07, .2), (0, .025, -.06), 'w', .02, RT); lados2(lambda s: cil(.012, .004, (s * .023, .02, -.05), 'a', (0, L, 0)))
def _(): cx((.044, .062, .2), (0, .025, -.06), 'e', .014, RT); [cx((.048, .03, .012), (0, -.002 + k * .009, -.02 - k * .032), 'a', .003, RT) for k in range(5)]
@peca('punho_vazado')
def _(): cx((.036, .02, .2), (0, .0, -.06), 'a', .006, RT); cx((.036, .02, .2), (0, .055, -.06), 'a', .006, RT); cx((.04, .08, .03), (0, .055, -.15), 'b', .008)
@peca('punho_luz')
def _(): cx((.044, .066, .2), (0, .025, -.06), 'b', .02, RT); cx((.048, .012, .14), (0, .025, -.06), 'luz', 0, RT)
def _(): cx((.038, .065, .2), (0, 0, -.1), 'e', .008); cx((.042, .07, .025), (0, 0, -.2), 'a', .005)
def _(): [cx((.038, .07, .075), (0, -.008 * k * k, -.03 - k * .06), 'a' if k == 3 else 'e', .008, (.12 * k, 0, 0)) for k in range(4)]
def _(): cx((.036, .06, .07), (0, 0, -.03), 'e', .006); cil(.085, .06, (0, 0, -.13), 'b', (0, L, 0), 18, .01); cil(.05, .068, (0, 0, -.13), 'a', (0, L, 0), 12)
def _(): cx((.038, .062, .09), (0, 0, -.045), 'e', .008); cx((.042, .068, .018), (0, 0, -.09), 'a', .004)
def _(): [cx((.034, .062, .19), (s * .02, 0, -.09 - (.02 if s > 0 else 0)), 'e', .006) for s in (-1, 1)]; cx((.082, .07, .04), (0, 0, -.1), 'a', .005)
@peca('pente_celula')
def _(): cx((.046, .07, .13), (0, 0, -.065), 'b', .012); cx((.05, .04, .08), (0, 0, -.07), 'luz', .004)
@peca('pente_tanque')
def _(): cil(.045, .16, (0, 0, -.06), 'luz', (L, 0, 0), 12, 0); [cil(.05, .025, (0, y, -.06), 'a', (L, 0, 0), 12) for y in (-.08, 0, .08)]
def _(): cx((.05, .34, .09), (0, .18, -.015), 'w', .025, (-.14, 0, 0)); cx((.054, .03, .13), (0, .35, -.045), 'b', .01, (-.14, 0, 0))
def _(): tubo(.018, 0, .28, .02, 'e'); cx((.05, .16, .11), (0, .24, -.01), 'a', .015); cx((.054, .025, .14), (0, .33, -.02), 'e', .008)
def _(): cx((.03, .3, .025), (0, .15, .035), 'a', .006); cx((.03, .28, .025), (0, .16, -.06), 'a', .006, (-.25, 0, 0)); cx((.04, .03, .16), (0, .3, -.03), 'b', .008)
def _(): cx((.045, .1, .08), (0, .05, .01), 'b', .015); cx((.05, .02, .1), (0, .11, .0), 'a', .006)
@peca('coronha_arame')
def _(): lados2(lambda s: ligar((s * .022, 0, .02), (s * .022, .28, .0), .007, .007, M('m'), 6)); ligar((-.022, .28, 0), (.022, .28, 0), .007, .007, M('m'), 6); cx((.052, .02, .12), (0, .285, -.02), 'a', .006)
@peca('coronha_propulsor')
def _(): cx((.06, .22, .1), (0, .11, .01), 'a', .025); [cil(.022, .08, (s * .025, .25, .01), 'b', (L, 0, 0)) for s in (-1, 1)]; [cil(.015, .02, (s * .025, .295, .01), 'luz', (L, 0, 0), 10, 0) for s in (-1, 1)]
# --- Miras (apoiadas no trilho) e acessórios (sob o cano)
def _(): cx((.03, .02, .022), (0, .1, .01), 'e', .003); cx((.006, .015, .028), (0, -.08, .012), 'a', 0)
def _(): cx((.04, .06, .014), (0, 0, .008), 'e', .004); anel(.024, .006, (0, -.01, .04), 'a', (L, 0, 0), 14); cil(.02, .003, (0, -.01, .04), 'luz', (L, 0, 0), 12, 0)
def _(): cx((.05, .1, .02), (0, 0, .01), 'b', .005); lados2(lambda s: cx((.006, .05, .05), (s * .024, -.01, .04), 'a', .002)); cx((.05, .05, .006), (0, -.01, .066), 'a', .002); cx((.036, .004, .036), (0, -.01, .042), 'luz', 0)
def _(): tubo(.02, .1, -.1, .045, 'e'); tubo(.028, -.08, -.14, .045, 'a'); tubo(.026, .08, .12, .045, 'a'); [cx((.02, .02, .04), (0, y, .015), 'e', .003) for y in (-.05, .05)]; cil(.023, .004, (0, -.141, .045), 'luz', (L, 0, 0), 12, 0)
def _(): tubo(.022, .14, -.16, .05, 'b'); tubo(.036, -.12, -.24, .05, 'a'); tubo(.03, .12, .18, .05, 'a'); cil(.012, .03, (0, 0, .08), 'm'); [cx((.02, .02, .04), (0, y, .015), 'e', .003) for y in (-.08, .08)]; cil(.03, .004, (0, -.241, .05), 'luz', (L, 0, 0), 12, 0)
@peca('acess_nenhum')
def _(): cx((.03, .06, .012), (0, 0, -.004), 'e', .003)
def _(): cx((.03, .09, .03), (0, 0, -.018), 'b', .005); cil(.009, .006, (0, -.048, -.018), 'luz', (L, 0, 0), 10, 0)
def _(): cil(.02, .13, (0, 0, -.07), 'a', lados=8); cil(.024, .02, (0, 0, -.135), 'b', lados=8)
def _(): cx((.03, .06, .03), (0, .02, -.02), 'a', .004); o = perfil([(-.018, 0), (.018, 0), (.018, .22), (0, .3), (-.018, .22)], .014); o.rotation_euler = (L, 0, 0); o.location = (0, 0, -.025); bpy.ops.object.transform_apply(location=True, rotation=True)
def _(): tubo(.032, .1, -.12, -.04, 'e'); tubo(.036, -.02, -.06, -.04, 'a'); cx((.03, .1, .02), (0, .02, -.005), 'b', .004)
@peca('acess_bateria')
def _(): cx((.05, .12, .045), (0, 0, -.028), 'b', .01); [cx((.054, .014, .03), (0, -.035 + k * .035, -.028), 'luz', 0) for k in range(3)]
# --- Besta
def arco(pts, m='m', g=.018): [ligar((s * a[0], a[1], 0), (s * b[0], b[1], 0), g, g * .8, M(m), 8) for s in (-1, 1) for a, b in zip(pts, pts[1:])]
def corda(x, y): [ligar((s * x, y, 0), (0, .04, .01), .004, .004, M('c'), 5) for s in (-1, 1)]
@peca('arco_simples')
def _(): arco([(0, -.06), (.16, -.04), (.3, .04)], 'w', .02); corda(.3, .04); cx((.05, .06, .05), (0, -.05, 0), 'a')
@peca('arco_recurvo')
def _(): arco([(0, -.08), (.14, -.08), (.27, .0), (.35, -.06)], 'm'); corda(.35, -.06); cx((.06, .07, .05), (0, -.07, 0), 'a')
@peca('arco_chifre')
def _(): arco([(0, -.04), (.12, -.12), (.26, -.06), (.36, .06)], 'a', .024); corda(.36, .06); lados2(lambda s: cone(.018, 0, .08, (s * .38, .09, 0), M('m'), 6, (-L, 0, 0)))
@peca('arco_duplo')
def _(): arco([(0, -.02), (.16, 0), (.28, .07)], 'm'); arco([(0, -.12), (.14, -.1), (.24, -.03)], 'a'); corda(.28, .07)
@peca('corpo_besta')
def _(): cx((.05, .56, .06), (0, -.14, .06), 'w', .014); cx((.02, .5, .012), (0, -.16, .094), 'm', .002); anel(.03, .005, (0, -.05, .01), 'm', (0, L, 0), 12)
@peca('corpo_besta_ferro')
def _(): cx((.045, .54, .05), (0, -.14, .065), 'e', .008); lados2(lambda s: cx((.01, .4, .04), (s * .027, -.18, .065), 'a', .004)); anel(.03, .005, (0, -.05, .01), 'm', (0, L, 0), 12)
@peca('corpo_besta_entalhada')
def _(): cx((.056, .56, .07), (0, -.14, .06), 'w', .02); [cx((.06, .03, .076), (0, -.36 + k * .1, .06), 'a', .006) for k in range(5)]; esf(.016, (0, -.43, .07), 'luz', 1)
# --- Elmo (origem no centro da cabeça; rosto para -Y), peitoral, ombreira, botas
def casca(pts, m='a', a0=-math.pi, a1=math.pi, lados=24, esp=.008, esc=(1, 1), pos=(0, 0, 0), corte=None, ch=None):
    """Chapa curva: o perfil [(raio, altura)] gira em volta de Z do ângulo a0 ao a1 (0 = frente, -Y) e ganha espessura.
    `corte(a, z)` abre janelas (rosto, fresta). É com isto que se faz casco, viseira, couraça, ombreira e greva."""
    inteiro = a1 - a0 >= math.tau - 1e-4
    n = lados if inteiro else lados + 1
    vs, fs = [], []
    for r, z in pts:
        for k in range(n):
            a = a0 + (a1 - a0) * k / lados
            vs.append((pos[0] + math.sin(a) * r * esc[0], pos[1] - math.cos(a) * r * esc[1], pos[2] + z))
    for i in range(len(pts) - 1):
        for k in range(lados):
            j = (k + 1) % n
            am = a0 + (a1 - a0) * (k + .5) / lados
            if corte and corte(am, (pts[i][1] + pts[i + 1][1]) / 2):
                continue
            fs.append((i * n + k, i * n + j, (i + 1) * n + j, (i + 1) * n + k))
    me = bpy.data.meshes.new('k'); me.from_pydata(vs, [], fs); me.update()
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=esp)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('k', me); bpy.context.collection.objects.link(o)
    for x in bpy.context.selected_objects:
        x.select_set(False)
    return fim(o, M(m), esp * .45 if ch is None else ch)


EL = (1.0, 1.1)                                            # a cabeça é mais funda que larga
DOMO = [(0, .19), (.06, .183), (.11, .16), (.145, .115), (.158, .06), (.16, 0)]
rosto = lambda larg, ate=.05, de=-9: (lambda a, z: abs(a) < larg and de < z < ate)
def aro(r, z0, z1, m='m', a0=-math.pi, a1=math.pi, esp=.007, lados=24, esc=EL, pos=(0, 0, 0)): return casca([(r, z1), (r, z0)], m, a0, a1, lados, esp, esc, pos)
def rebites(r, z, n, a0=-math.pi, a1=math.pi, esc=EL, tam=.007, pos=(0, 0, 0)): [esf(tam, (pos[0] + math.sin(a) * r * esc[0], pos[1] - math.cos(a) * r * esc[1], pos[2] + z), 'm', 1) for a in [a0 + (a1 - a0) * (k + .5) / n for k in range(n)]]

@peca('casco_redondo')
def _():
    casca(DOMO + [(.16, -.07), (.168, -.115), (.185, -.13)], 'a', esc=EL, corte=rosto(.78, .045))
    aro(.166, .04, .062, 'm', -.95, .95); lado([(.15, .1), (.1, .168), (0, .2), (-.11, .168), (-.16, .09), (-.11, .155), (0, .186), (.1, .155)], .014, 'm', .003)
    rebites(.169, .051, 7, -.9, .9)
@peca('casco_conico')
def _():
    casca([(0, .255), (.02, .235), (.07, .19), (.12, .13), (.15, .06), (.157, -.005)], 'a', esc=EL, lados=20)
    aro(.163, -.012, .022, 'm'); [casca([(.012, .245), (.03, .225), (.075, .185), (.125, .128), (.154, .06), (.161, .02)], 'm', a - .09, a + .09, 2, .006, EL) for a in (0, L, math.pi, -L)]
    cx((.03, .014, .13), (0, -.176, -.055), 'm', .004); rebites(.168, .005, 12)
    casca([(.158, -.005), (.165, -.09), (.19, -.14)], 'e', .95, math.tau - .95, 18, .006, EL)   # cota de malha na nuca
@peca('casco_capuz')
def _():
    casca([(0, .195), (.07, .187), (.125, .16), (.158, .11), (.168, .03), (.165, -.07), (.175, -.13), (.215, -.17)], 'c', esc=(1, 1.1), lados=18, esp=.01, corte=rosto(1.0, .1, -.125))
    cil(.014, .01, (0, -.19, -.135), 'm', (L, 0, 0), 10)
@peca('casco_tatico')
def _():
    casca(DOMO + [(.162, -.045)], 'a', esc=EL, lados=22, corte=lambda a, z: z < .002 and abs(a) < 2.05)
    [lado([(.09, .045), (.09, .07), (-.06, .07), (-.06, .045)], .012, 'e', .003, x=s * .162) for s in (-1, 1)]
    lado([(.165, .075), (.165, .125), (.185, .12), (.185, .08)], .05, 'e', .004); aro(.164, .002, .016, 'e', -2.05, 2.05, .005)
    [ligar((s * .15, -.02, 0), (s * .08, -.1, -.14), .006, .006, M('e'), 6) for s in (-1, 1)]; cx((.07, .03, .022), (0, -.12, -.15), 'e', .008)
@peca('casco_angular')
def _():
    casca([(0, .195), (.09, .178), (.155, .1), (.166, 0), (.16, -.08), (.125, -.14)], 'a', esc=EL, lados=10, esp=.01, corte=rosto(.66, .05, -.075))
    lado([(.13, .12), (.05, .188), (-.12, .15), (-.165, .04), (-.12, .13), (.04, .17)], .03, 'b', .005)
    [casca([(.171, .03), (.171, .012)], 'luz', s * 1.0, s * 2.3, 6, .004, EL) for s in (-1, 1)]
@peca('viseira_nenhuma')
def _(): aro(.167, .046, .06, 'm', -.5, .5, .006, 8)
@peca('viseira_grade')
def _():
    casca([(.166, .058), (.17, 0), (.166, -.06), (.15, -.11)], 'm', -.86, .86, 16, .007, EL, corte=lambda a, z: abs(a) < .62 and (.0 < z < .03 or -.085 < z < -.03 and int((a + 2) * 16) % 2 == 0))
    [cil(.012, .016, (s * .147, -.02, .03), 'e', (0, L, 0), 10) for s in (-1, 1)]
@peca('viseira_bico')
def _():
    casca([(.166, .058), (.17, 0), (.166, -.06), (.15, -.11)], 'm', -.86, .86, 14, .007, EL, corte=lambda a, z: abs(a) < .6 and .008 < z < .03); torno([(.075, .15), (.06, .19), (.03, .245), (.008, .275), (0, .277)], 'm', (0, 0, -.045), 'y', 10)
    [cil(.012, .016, (s * .147, -.02, .03), 'e', (0, L, 0), 10) for s in (-1, 1)]
@peca('viseira_oculos')
def _():
    aro(.164, .0, .03, 'e', esp=.005); [(torno([(.04, .0), (.043, .012), (.043, .03), (.038, .036)], 'e', (s * .052, -.165, .015), 'y', 14), cil(.036, .004, (s * .052, -.201, .015), 'luz', (L, 0, 0), 14, 0)) for s in (-1, 1)]
    cx((.03, .02, .016), (0, -.182, .018), 'e', .004)
@peca('viseira_visor')
def _(): casca([(.168, .05), (.172, .0), (.166, -.04)], 'luz', -.8, .8, 14, .005, EL); aro(.171, .048, .062, 'e', -.9, .9, .006); [cx((.016, .04, .05), (s * .128, -.12, .01), 'e', .005) for s in (-1, 1)]
@peca('crista_nenhuma')
def _(): torno([(.02, 0), (.022, .008), (.012, .018), (0, .02)], 'm', (0, .01, .19), 'z', 10)
@peca('crista_pluma')
def _(): lado([(.13, .13), (.1, .22), (.02, .29), (-.1, .3), (-.2, .24), (-.25, .13), (-.2, .05), (-.17, .09), (-.12, .15), (0, .19), (.09, .15)], .045, 'b', .016); lado([(.14, .1), (.1, .168), (0, .2), (-.11, .168), (-.16, .09), (-.11, .15), (0, .182), (.1, .15)], .022, 'm', .004)
@peca('crista_chifres')
def _(): lados2(lambda s: [ligar(a, b, r1, r2, M('m' if k else 'e'), 8) for k, (a, b, r1, r2) in enumerate([((s * .13, .0, .08), (s * .21, .0, .11), .034, .03), ((s * .21, .0, .11), (s * .27, -.02, .19), .03, .02), ((s * .27, -.02, .19), (s * .26, -.05, .3), .02, .002)])])
@peca('crista_moicano')
def _(): lado([(.15, .11), (.14, .17), (.11, .16), (.09, .23), (.05, .2), (.02, .26), (-.02, .21), (-.06, .26), (-.09, .2), (-.13, .22), (-.15, .15), (-.18, .13), (-.17, .07), (-.1, .15), (0, .185), (.1, .15)], .026, 'b', .006)
@peca('crista_antena')
def _(): cx((.05, .07, .035), (.12, .06, .12), 'e', .008); cil(.005, .24, (.12, .06, .25), 'e', lados=6); esf(.012, (.12, .06, .375), 'luz', 1)

# Tronco: origem 6 cm para dentro do peito; a couraça é um arco em volta de um eixo que passa atrás dela.
PE = (1.0, .72); PC = (0, .085, 0)
COURACA = [(.135, .15), (.185, .135), (.212, .08), (.217, .01), (.2, -.09), (.185, -.2)]
def peito(m='a', pts=COURACA, abre=1.38, lados=18, esp=.012, corte=None, folga=0.0): return casca([(r + folga, z) for r, z in pts], m, -abre, abre, lados, esp, PE, PC, corte)
def no_peito(a, z, folga=.012): r = [q[0] for q in COURACA if q[1] <= z][0] if z < .15 else .135; return (math.sin(a) * (r + folga) * PE[0], PC[1] - math.cos(a) * (r + folga) * PE[1], z)
def alcas(m='c'): [lado([(.07, .12), (.045, .185), (-.12, .195), (-.19, .13), (-.19, .1), (-.12, .165), (.03, .158), (.05, .11)], .055, m, .008, x=s * .115) for s in (-1, 1)]

@peca('placa_peito_lisa')
def _():
    peito('a'); peito('m', [(.185, -.175), (.183, -.215)], folga=.004, esp=.01); peito('m', [(.13, .165), (.17, .14)], folga=.006, esp=.01, abre=1.2)
    casca([(.17, .14), (.219, .08), (.225, .01), (.2, -.17)], 'm', -.07, .07, 2, .01, PE, PC); alcas('c'); rebites(.2, -.195, 9, -1.2, 1.2, PE, .008, PC)
@peca('placa_peito_escamas')
def _():
    peito('e', esp=.008); alcas('c')
    R = [.185, .21, .217, .21, .2, .19, .185]
    [peito('a' if k % 2 else 'm', [(R[k] + .003, .145 - k * .05), (R[k] + .014, .085 - k * .05)], esp=.006) for k in range(7)]
@peca('placa_peito_tiras')
def _():
    peito('c', esp=.008, lados=14); alcas('c'); peito('b', [(.222, .03), (.226, -.03)], folga=.006, esp=.008)
    [peito('b', COURACA[1:5], abre=1.0, esp=.008, folga=.006, corte=lambda a, z, s=s: not (.22 < s * a < .5)) for s in (-1, 1)]
    cil(.05, .02, no_peito(0, 0, .016), 'm', (L, 0, 0), 14, .006); cil(.02, .03, no_peito(0, 0, .02), 'a', (L, 0, 0), 10, .004)
    [cx((.04, .014, .03), no_peito(s * .36, -.0, .014), 'm', .004) for s in (-1, 1)]
@peca('placa_peito_colete')
def _():
    peito('a', [(.15, .16), (.2, .135), (.213, .08), (.213, -.08), (.203, -.2)], lados=8, esp=.02); alcas('e')
    peito('e', [(.217, .11), (.217, .05)], abre=.75, lados=6, esp=.006, folga=.012)
    for k in (-1, 0, 1):
        o = cx((.085, .04, .1), (0, 0, 0), 'b', .01); p = no_peito(k * .47, -.11, .03); o.location = p; o.rotation_euler = (0, 0, -k * .47)
        o = cx((.089, .02, .03), (0, 0, 0), 'e', .004); p = no_peito(k * .47, -.07, .05); o.location = p; o.rotation_euler = (0, 0, -k * .47)
    [peito('e', [(.222, z + .012), (.222, z)], abre=1.3, lados=8, esp=.005, folga=.012) for z in (.03, 0, -.03)]
@peca('placa_peito_exo')
def _():
    peito('a', [(.135, .16), (.2, .135), (.222, .07), (.213, .0)], lados=10, esp=.016); alcas('b')
    [peito('b', [(.205 - k * .008, -.015 - k * .065), (.2 - k * .008, -.07 - k * .065)], lados=8, esp=.012, abre=1.2 - k * .08) for k in range(3)]
    cil(.045, .02, no_peito(0, .06, .02), 'luz', (L, 0, 0), 16, 0); o = anel(.05, .01, no_peito(0, .06, .02), 'm', (L, 0, 0))
    [peito('luz', [(.226, .12), (.228, .02)], folga=.004, esp=.004, lados=12, abre=1.0, corte=lambda a, z, s=s: not (.42 < s * a < .5)) for s in (-1, 1)]

# Ombreira: origem no alto do ombro, braço para baixo.
OMB = [(0, .07), (.045, .064), (.082, .04), (.1, .0), (.104, -.045)]
@peca('ombro_placas')
def _(): casca(OMB[:4], 'a', lados=14, esp=.01); [casca([(.092 + k * .003, -.0 - k * .038), (.108 + k * .002, -.05 - k * .038)], 'm' if k == 1 else 'a', lados=14, esp=.008) for k in range(3)]; rebites(.104, -.03, 8, esc=(1, 1), tam=.005)
@peca('ombro_espinhos')
def _(): casca(OMB, 'a', lados=14, esp=.01); casca([(.106, -.03), (.11, -.055)], 'm', lados=14, esp=.008); [ligar((x, 0, z), (x * 2.0, 0, z + .085), .02, .002, M('m'), 8) for x, z in ((0, .066), (.052, .042), (-.052, .042))]
@peca('ombro_quadrado')
def _(): casca([(0, .07), (.07, .062), (.11, .02), (.115, -.06)], 'a', lados=6, esp=.016); casca([(.118, -.045), (.122, -.11)], 'b', lados=6, esp=.012); cx((.07, .012, .035), (0, -.108, -.02), 'e', .003)
@peca('ombro_pele')
def _(): [bolha(.062, (math.cos(a) * .058, S(a) * .058, .01 - (k % 2) * .03), M('c'), k, (1, 1, .8), 2, .55) for k, a in enumerate([j * .9 for j in range(7)])]; bolha(.07, (0, 0, .045), M('c'), 9, (1, 1, .7), 2, .5); casca([(.08, -.05), (.1, -.09)], 'c', lados=10, esp=.01)
@peca('ombro_energia')
def _(): casca([(0, .08), (.06, .07), (.105, .03), (.112, -.03)], 'a', lados=8, esp=.012); casca([(.118, -.012), (.118, -.03)], 'luz', lados=8, esp=.004); casca([(.106, -.04), (.1, -.1)], 'b', lados=8, esp=.01)

# Bota: origem no meio da canela, joelho em +Z, frente em -Y.
CAN = [(.082, .125), (.072, .03), (.064, -.07), (.066, -.125)]
@peca('bota_couro')
def _(): casca(CAN, 'c', lados=14, esp=.012); casca([(.096, .135), (.092, .075), (.084, .07)], 'c', lados=14, esp=.01); [casca([(.071 + k * .006, -.02 + k * .07), (.07 + k * .006, -.045 + k * .07)], 'b', lados=14, esp=.006) for k in range(2)]; [cx((.03, .01, .03), (0, -.078 - k * .006, -.032 + k * .07), 'm', .003) for k in range(2)]
@peca('bota_placa')
def _():
    casca(CAN, 'e', lados=14, esp=.008); casca([(.092, .13), (.082, .03), (.074, -.07), (.078, -.125)], 'a', -1.75, 1.75, 12, .011)
    casca([(.094, .12), (.088, .03), (.08, -.1)], 'm', -.09, .09, 2, .008); [casca([(.086 - k * .012, .06 - k * .1), (.084 - k * .012, .035 - k * .1)], 'm', lados=14, esp=.006) for k in range(2)]
    casca([(0, .21), (.05, .2), (.075, .16), (.085, .11)], 'a', -1.3, 1.3, 8, .011, pos=(0, .02, 0)); rebites(.09, .145, 4, -1.0, 1.0, (1, 1), .006)
@peca('bota_tatica')
def _(): casca(CAN, 'e', lados=14, esp=.012); casca([(.094, .11), (.086, .02), (.08, -.06)], 'a', -1.0, 1.0, 6, .014); [casca([(.09 - k * .012, .07 - k * .1), (.088 - k * .012, .045 - k * .1)], 'b', lados=14, esp=.006) for k in range(2)]; [cx((.028, .012, .028), (s * .085 - k * s * .012, 0, .057 - k * .1), 'e', .003) for s in (-1, 1) for k in range(2)]
@peca('bota_propulsora')
def _():
    casca([(.09, .125), (.082, .03), (.078, -.125)], 'a', lados=8, esp=.014); casca([(.088, .05), (.087, .035)], 'luz', lados=8, esp=.004)
    [(torno([(.028, .0), (.032, .02), (.032, .11), (.024, .13)], 'b', (s * .045, .085, -.07), 'z', 10), cil(.022, .006, (s * .045, .085, -.073), 'luz', lados=10, ch=0)) for s in (-1, 1)]
    casca([(0, .2), (.05, .19), (.078, .15), (.088, .11)], 'b', -1.2, 1.2, 6, .012, pos=(0, .02, 0))
# --- Relíquia (peça de mão: só aparece no ícone e na oficina)
@peca('nucleo_gema')
def _(): cone(.09, 0, .1, (0, 0, .05), M('luz'), 8); cone(0, .09, .14, (0, 0, -.07), M('luz'), 8)
@peca('nucleo_olho')
def _(): esf(.1, (0, 0, 0), 'm', 3); cil(.055, .02, (0, -.09, 0), 'luz', (L, 0, 0), 16, 0); cil(.022, .025, (0, -.1, 0), 'e', (L, 0, 0))
@peca('nucleo_runa')
def _(): cx((.15, .05, .2), (0, 0, 0), 'b', .03); cx((.02, .055, .13), (0, 0, 0), 'luz', 0); cx((.08, .055, .02), (.01, 0, .03), 'luz', 0, (0, .6, 0))
@peca('nucleo_chip')
def _(): cx((.17, .03, .17), (0, 0, 0), 'e', .008); cx((.09, .04, .09), (0, 0, 0), 'luz', .004); [cx((.012, .025, .03), (-.06 + k * .04, 0, s * .095), 'm', 0) for k in range(4) for s in (-1, 1)]
@peca('nucleo_orbe')
def _(): esf(.075, (0, 0, 0), 'luz', 3); anel(.11, .008, (0, 0, 0), 'a', (.6, .3, 0)); anel(.11, .008, (0, 0, 0), 'm', (-.6, 1.2, 0))
@peca('engaste_garras')
def _(): [ligar((math.cos(a) * .12, 0, S(a) * .12), (math.cos(a) * .085, -.05, S(a) * .085), .018, .006, M('a'), 6) for a in [k * math.tau / 6 for k in range(6)]]; anel(.125, .014, (0, .01, 0), 'a', (L, 0, 0))
@peca('engaste_moldura')
def _(): anel(.135, .02, (0, 0, 0), 'a', (L, 0, 0), 8); anel(.135, .008, (0, -.018, 0), 'm', (L, 0, 0), 8)
@peca('engaste_asas')
def _(): lados2(lambda s: perfil([(s * .1, -.06), (s * .2, .0), (s * .28, .13), (s * .18, .09), (s * .1, .06)], .03, 'a')); anel(.115, .012, (0, 0, 0), 'm', (L, 0, 0))
@peca('engaste_caixa')
def _(): [cx((.02, .07, .26), (s * .13, 0, 0), 'a', .006) for s in (-1, 1)]; [cx((.26, .07, .02), (0, 0, s * .13), 'b', .006) for s in (-1, 1)]
@peca('corrente_elos')
def _(): [anel(.02, .006, (0, 0, .03 + k * .032), 'm', (L, 0, L if k % 2 else 0), 10) for k in range(6)]
@peca('corrente_cordao')
def _(): anel(.07, .008, (0, 0, .08), 'c', (L, 0, 0)); esf(.016, (0, 0, .01), 'a', 1)
@peca('corrente_pulseira')
def _(): [cx((.05, .03, .03), (math.cos(a) * .09, 0, .1 + S(a) * .09), 'a' if k % 2 else 'b', .006, (0, L - a, 0)) for k, a in enumerate([j * math.tau / 10 for j in range(10)])]

limpar()
_bev = bpy.data.materials.new('_quina')
for nome, f in P.items():
    antes = set(bpy.data.objects)
    f()
    novos = [o for o in bpy.data.objects if o not in antes]
    bpy.ops.object.select_all(action='DESELECT')
    for o in novos:
        o.select_set(True)
    bpy.context.view_layer.objects.active = novos[0]
    if len(novos) > 1:
        bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(32))
    bpy.context.object.name = nome
    bpy.context.object.data.name = nome
print('PECAS', len(P), sum(len(o.data.polygons) for o in bpy.data.objects))
os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', export_apply=True, export_vertex_color='ACTIVE')
