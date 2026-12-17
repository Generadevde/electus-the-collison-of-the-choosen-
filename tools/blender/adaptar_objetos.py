"""Prepara armas, itens e objetos do Tripo nas medidas do jogo.
Uso: blender -b -P tools/blender/adaptar_objetos.py -- pasta_dos_originais pasta_assets_electus"""
import bpy, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from brilho import acender
from mathutils import Matrix, Vector

DE, PARA = sys.argv[sys.argv.index('--') + 1:][:2]
Z90 = -90  # a frente do Tripo (+X) vira a frente do jogo (-Y)


def trazer(nome, giro, aprumar=False, tris=0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'{DE}/{nome}.glb')
    o = max((x for x in bpy.data.objects if x.type == 'MESH'), key=lambda x: len(x.data.vertices))
    m = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = Matrix()
    o.data.transform(m)
    for x in list(bpy.data.objects):
        if x != o:
            bpy.data.objects.remove(x)
    if nome == 'besta':
        # veio de pé, com o arco para cima: deita com a frente em -Y e o gatilho para baixo
        o.data.transform(Matrix(((0, -1, 0, 0), (0, 0, -1, 0), (1, 0, 0, 0), (0, 0, 0, 1))))
    if aprumar:
        # endireita a peça comprida: o eixo entre as duas pontas vira o eixo Z
        v = sorted((p.co.copy() for p in o.data.vertices), key=lambda p: p.z)
        n = max(len(v) // 12, 1)
        meio = lambda l: sum(l, Vector()) / len(l)
        a, b = meio(v[:n]), meio(v[-n:])
        o.data.transform((b - a).rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4())
    o.data.transform(Matrix.Rotation(math.radians(giro), 4, 'Z'))
    if tris:
        bpy.context.view_layer.objects.active = o
        # O Tripo separa os vértices nas emendas da textura; sem soldar, a redução rasga a peça.
        solda = o.modifiers.new('s', 'WELD')
        solda.merge_threshold = 1e-4
        bpy.ops.object.modifier_apply(modifier='s')
        d = o.modifiers.new('d', 'DECIMATE')
        d.ratio = min(1, tris / sum(len(p.vertices) - 2 for p in o.data.polygons))
        bpy.ops.object.modifier_apply(modifier='d')
    return o


def caixa(o):
    v = [p.co for p in o.data.vertices]
    return [Vector([f(p[i] for p in v) for i in range(3)]) for f in (min, max)]


def salvar(o, nome, pasta, luz):
    for m in o.data.materials:
        m.name = 'r_' + m.name
        if luz:
            acender(m, 2.5)
    o.name = nome
    o.select_set(True)
    os.makedirs(f'{PARA}/{pasta}', exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=f'{PARA}/{pasta}/{nome}.glb', export_format='GLB', export_image_format='JPEG', export_jpeg_quality=88)
    lo, hi = caixa(o)
    print('PECA', nome, [round(x, 2) for x in (*lo, *hi)], sum(len(p.vertices) - 2 for p in o.data.polygons), 'tri')


def arma(de, nome, total, punho, luz=False, larg=1.0, giro=Z90):
    """total: comprimento; punho: altura da mão, de 0 (base) a 1 (ponta)."""
    o = trazer(de, giro, True)
    lo, hi = caixa(o)
    k = total / (hi.z - lo.z)
    p = [v.co for v in o.data.vertices if abs(v.co.z - lo.z - punho * (hi.z - lo.z)) < .03 * (hi.z - lo.z)]
    c = sum((x for x in p), Vector()) / len(p)
    o.data.transform(Matrix.Diagonal((k * larg, k * larg, k, 1)) @ Matrix.Translation((-c.x, -c.y, -lo.z - punho * (hi.z - lo.z))))
    salvar(o, nome, 'armas', luz)


def fogo(de, nome, total, y, z, luz, giro=0):
    """Arma de disparo, com o cano em -Y depois do giro. (y, z) = punho da pistola."""
    o = trazer(de, giro)
    o.data.transform(Matrix.Scale(total, 4) @ Matrix.Translation((0, -y, -z)))
    salvar(o, nome, 'armas', luz)


def escudo(nome, altura, larg):
    o = trazer('escudo', Z90)
    lo, hi = caixa(o)
    c = (lo + hi) / 2
    o.data.transform(Matrix.Translation((0, .03, 0)) @ Matrix.Diagonal((altura * larg, altura, altura, 1)) @ Matrix.Translation((-c.x, -hi.y, -c.z)))
    salvar(o, nome, 'armas', False)


def encaixar(de, nome, pasta, lo2, hi2, giro=Z90, tris=0, luz=False):
    """Estica a peça até a caixa pedida, que é a da colisão do catálogo."""
    o = trazer(de, giro, tris=tris)
    lo, hi = caixa(o)
    e = [(b - a) / (d - c) for a, b, c, d in zip(lo2, hi2, lo, hi)]
    o.data.transform(Matrix.Translation(lo2) @ Matrix.Diagonal((*e, 1)) @ Matrix.Translation(-lo))
    salvar(o, nome, pasta, luz)


def avermelhar(o):
    """Troca o verde-água da textura por vermelho: na poção, vida é vermelha e proteção é azul."""
    import numpy as np
    no = next(n for n in o.data.materials[0].node_tree.nodes if n.type == 'TEX_IMAGE' and 'basecolor' in n.image.name)
    img = no.image
    p = np.empty(len(img.pixels), np.float32)
    img.pixels.foreach_get(p)
    p = p.reshape(-1, 4)
    r, g, b = p[:, 0].copy(), p[:, 1].copy(), p[:, 2].copy()
    m = np.clip((np.minimum(g, b) - r) / np.maximum(g, .01) * 4, 0, 1)
    for i, novo in enumerate((np.maximum(g, b), r * .35, r * .45)):
        p[:, i] = p[:, i] * (1 - m) + novo * m
    img.pixels.foreach_set(p.ravel())
    img.pack()
    return m


def item(de, nome, altura):
    o = trazer(de, Z90)
    lo, hi = caixa(o)
    c = (lo + hi) / 2
    o.data.transform(Matrix.Scale(altura / (hi.z - lo.z), 4) @ Matrix.Translation((-c.x, -c.y, -lo.z)))
    if nome == 'pocao':
        avermelhar(o)
    salvar(o, nome, 'itens', True)


arma('espada', 'espada', 1.5, .19)
arma('espada', 'espada_larga', 2.1, .20, larg=.95)
arma('martelo', 'martelo', 1.9, .30, True)
arma('adaga', 'adaga', .8, .20)
arma('cajado', 'cajado', 2.15, .42, True)
escudo('escudo', 1.15, 1.0)
escudo('escudo_torre', 1.5, .85)
fogo('rifle', 'rifle', 1.5, .27, .16, False)
fogo('feixe', 'feixe', 1.4, .23, .14, True)
arma('machado', 'machado', 1.05, .22, giro=90)
arma('machado', 'machado_duplo', 1.5, .25, giro=90)
fogo('besta', 'besta', 1.05, -.30, -.03, False)
fogo('besta', 'besta_leve', .8, -.30, -.03, False)
item('pocao', 'pocao', .77)
item('cristal', 'cristal', .84)
item('celula', 'celula', .62)
item('kit_medico', 'kit_medico', .40)
encaixar('caixote', 'caixote', 'objetos', (-.75, -.75, 0), (.75, .75, 1.5), tris=1600)
encaixar('barril', 'barril', 'objetos', (-.82, -.82, 0), (.82, .82, 2.0), tris=1400)
encaixar('barreira', 'barreira', 'objetos', (-1.0, -.3, 0), (1.0, .3, 1.1), tris=1200)
encaixar('pedra', 'pedra_a', 'objetos', (-1.8, -1.7, -.25), (1.64, 1.4, 1.36), tris=1200)
encaixar('pedra', 'pedra_b', 'objetos', (-4.0, -2.65, -.5), (2.5, 2.2, 3.1), giro=90, tris=1800)
encaixar('pedra', 'pedra_c', 'objetos', (-.94, -.55, -.1), (.73, .61, .66), giro=180, tris=700)
