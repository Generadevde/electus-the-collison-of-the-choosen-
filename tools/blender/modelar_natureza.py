"""Árvores, pedras, arbustos, capim e itens. Uso: blender -b -P tools/blender/modelar_natureza.py -- pasta [previa.png]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *

args = sys.argv[sys.argv.index('--') + 1:]
PASTA = args[0]
os.makedirs(PASTA, exist_ok=True)


def tronco():
    return mat('tronco', (0.23, 0.125, 0.07))


def folha(i):
    c = [(0.13, 0.30, 0.06), (0.19, 0.38, 0.08), (0.27, 0.44, 0.10)][i]
    return mat(f'folha{i}', c, rug=0.9)


def arvore(sem):
    random.seed(sem)
    t = tronco()
    ponta = (random.uniform(-.3, .3), random.uniform(-.3, .3), 2.6)
    ligar((0, 0, -0.2), ponta, 0.34, 0.2, t, 7)
    for k in range(5):
        a = k * math.tau / 5 + random.random()
        ligar((0, 0, 0.25), (math.cos(a) * .55, math.sin(a) * .55, -0.12), 0.16, 0.05, t, 5)
    for k in range(5):
        a = k * math.tau / 5 + random.uniform(-.4, .4)
        r = random.uniform(1.0, 1.5)
        p = (ponta[0] + math.cos(a) * r, ponta[1] + math.sin(a) * r, random.uniform(3.2, 3.9))
        ligar(ponta, p, 0.13, 0.06, t, 5)
        bolha(random.uniform(1.0, 1.3), p, folha(k % 3), sem * 10 + k, (1, 1, .72), 2, 0.45, 1.8)
    bolha(1.6, (ponta[0], ponta[1], 4.4), folha(1), sem, (1, 1, .75), 2, 0.45, 1.8)
    bolha(0.9, (ponta[0] + .4, ponta[1] - .3, 5.3), folha(2), sem + 5, (1, 1, .7), 2, 0.4, 1.8)


def pinheiro(sem):
    random.seed(sem)
    cone(0.26, 0.1, 5.4, (0, 0, 2.5), tronco(), 7)
    for k in range(5):
        u = k / 4
        o = cone(1.7 - 1.25 * u, 0.06, 1.75 - 0.5 * u, (random.uniform(-.06, .06), random.uniform(-.06, .06), 1.8 + 1.05 * k), mat(f'pinho{k % 2}', [(0.06, 0.20, 0.10), (0.09, 0.27, 0.12)][k % 2], rug=.95), 9, (random.uniform(-.06, .06), random.uniform(-.06, .06), random.random()))
        for v in o.data.vertices:
            if v.co.z < 0 and v.index % 2:
                v.co.z -= 0.22


def pedra(sem, r, esc, n=3):
    random.seed(sem)
    cs = [(0.30, 0.31, 0.34), (0.37, 0.38, 0.41), (0.24, 0.25, 0.28)]
    for k in range(n):
        a = k * 2.2 + random.random()
        q = r * (1 if k == 0 else random.uniform(.35, .6))
        p = (0, 0, q * .35) if k == 0 else (math.cos(a) * r * .95, math.sin(a) * r * .8, q * .25)
        bolha(q, p, mat(f'pedra{k}', cs[k % 3], rug=.95), sem + k, esc, 2, 0.75, 1.1)
    bolha(r * .5, (0.1, 0.05, r * esc[2] * .97), mat('musgo', (0.16, 0.30, 0.08)), sem + 9, (1.1, 1, .22), 2, .4, 2)


def arbusto(sem):
    random.seed(sem)
    for k in range(6):
        a = k * math.tau / 5
        r = 0 if k == 5 else .45
        bolha(random.uniform(.4, .55), (math.cos(a) * r, math.sin(a) * r, .35 + (.3 if k == 5 else 0)), folha(k % 3), sem + k, (1, 1, .85), 2, .5, 2.2)


def capim(sem):
    random.seed(sem)
    import bmesh
    bm = bmesh.new()
    for k in range(16):
        a = random.random() * math.tau
        r = random.random() ** .5 * .42
        x, y = math.cos(a) * r, math.sin(a) * r
        h = random.uniform(.28, .62)
        w = .035
        ox, oy = math.cos(a) * h * .4, math.sin(a) * h * .4
        tx, ty = -math.sin(a) * w, math.cos(a) * w
        v = [bm.verts.new(c) for c in [(x - tx, y - ty, 0), (x + tx, y + ty, 0), (x + tx * .6 + ox * .4, y + ty * .6 + oy * .4, h * .6), (x - tx * .6 + ox * .4, y - ty * .6 + oy * .4, h * .6), (x + ox, y + oy, h)]]
        bm.faces.new([v[0], v[1], v[2], v[3]])
        bm.faces.new([v[3], v[2], v[4]])
    me = bpy.data.meshes.new('capim')
    bm.to_mesh(me)
    o = bpy.data.objects.new('capim', me)
    bpy.context.collection.objects.link(o)
    m = mat('capim', (0.24, 0.40, 0.09), rug=1)
    m.use_backface_culling = False
    fim(o, m)


def pocao():
    vidro = mat('liquido', (0.95, 0.10, 0.14), rug=.15, emite=1.2)
    bolha(.26, (0, 0, .26), vidro, 1, sub=3, amp=0, suave=True)
    cone(.11, .085, .2, (0, 0, .55), mat('vidro', (0.75, 0.85, 0.9), rug=.1), 12)
    cone(.12, .12, .05, (0, 0, .64), mat('ouro', (0.85, 0.52, 0.13), .6, .35), 12)
    cone(.085, .1, .12, (0, 0, .71), mat('rolha', (0.40, 0.24, 0.12)), 10)
    for k in range(3):
        bolha(.035, (math.cos(k * 2) * .24, math.sin(k * 2) * .24, .2 + k * .08), mat('brilho', (1, .7, .7), emite=2), k, sub=1, amp=0)


def cristal(nome_cor, cor):
    random.seed(3)
    m = mat(nome_cor, cor, rug=.15, emite=1.4)
    for k, (h, r) in enumerate([(.85, .16), (.5, .11), (.55, .12), (.38, .09), (.42, .1)]):
        a = k * 1.5
        d = 0 if k == 0 else .2
        x, y = math.cos(a) * d, math.sin(a) * d
        rot = (math.sin(a) * -.45, math.cos(a) * .45, 0) if k else (0, 0, 0)
        cone(r * .75, r, h * .65, (x, y, h * .33), m, 6, rot)
        dx, dy = (math.cos(a) * h * .2, math.sin(a) * h * .2) if k else (0, 0)
        cone(r, 0, h * .35, (x + dx, y + dy, h * .33 + h * .48), m, 6, rot)
    pedra_base = mat('base', (0.30, 0.31, 0.34))
    for k in range(5):
        a = k * math.tau / 5
        bolha(.14, (math.cos(a) * .24, math.sin(a) * .24, .05), pedra_base, k, (1, 1, .7), 1, .5)


MODELOS = {
    'arvore_a': lambda: arvore(1), 'arvore_b': lambda: arvore(4), 'pinheiro': lambda: pinheiro(2),
    'pedra_a': lambda: pedra(3, 1.3, (1.1, .9, .75)), 'pedra_b': lambda: pedra(11, 2.3, (1.15, .85, .8), 4), 'pedra_c': lambda: pedra(21, .6, (1, .9, .7), 2),
    'arbusto': lambda: arbusto(5), 'capim': lambda: capim(6),
    'pocao': pocao, 'cristal_protecao': lambda: cristal('cristal', (0.10, 0.45, 1.0)),
}
for nome, f in MODELOS.items():
    limpar()
    f()
    salvar(nome, PASTA)

if len(args) > 1:
    limpar()
    x = 0
    for i, nome in enumerate(MODELOS):
        bpy.ops.import_scene.gltf(filepath=f'{PASTA}/{nome}.glb')
        for o in bpy.context.selected_objects:
            if o.parent is None:
                o.location = ((i % 5) * 5 - 10, -(i // 5) * 5, 0)
                if i >= 7:
                    o.scale = (3, 3, 3)
    bpy.ops.mesh.primitive_plane_add(size=80)
    fim(bpy.context.object, mat('chao', (0.2, 0.2, 0.2)))
    bpy.ops.object.light_add(type='SUN', rotation=(0.7, 0.3, 0.4))
    bpy.context.object.data.energy = 4
    bpy.ops.object.camera_add(location=(0, -26, 12), rotation=(math.radians(68), 0, 0))
    sc = bpy.context.scene
    sc.camera = bpy.context.object
    sc.camera.data.lens = 38
    sc.world = bpy.data.worlds.new('w')
    sc.world.color = (0.4, 0.45, 0.5)
    sc.render.resolution_x, sc.render.resolution_y = 1200, 600
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 16
    sc.render.filepath = args[1]
    bpy.ops.render.render(write_still=True)
