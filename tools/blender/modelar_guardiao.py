"""Guardião de pedra (chefe) e sua marreta. Peças rígidas nos ossos do cavaleiro, que traz as animações.
Uso: blender -b -P tools/blender/modelar_guardiao.py -- pasta_de_saida caminho/Knight.glb"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *

PASTA, CAVALEIRO = sys.argv[sys.argv.index('--') + 1:][:2]
os.makedirs(PASTA, exist_ok=True)
random.seed(11)


def M(n):
    return {
        'pedra': lambda: mat('g_pedra', (0.27, 0.26, 0.25), 0, 0.95),
        'clara': lambda: mat('g_clara', (0.42, 0.39, 0.35), 0, 0.95),
        'escura': lambda: mat('g_escura', (0.10, 0.10, 0.115), 0, 0.9),
        'musgo': lambda: mat('g_musgo', (0.13, 0.23, 0.07), 0, 1.0),
        'ouro': lambda: mat('g_ouro', (0.72, 0.45, 0.12), 0.6, 0.45),
        'luz': lambda: mat('g_luz', (0.05, 0.85, 0.70), 0, 0.4, emite=3.5),
    }[n]()


def bloco(t, p, m='pedra', rot=(0, 0, 0), ch=0.05):
    """Bloco de pedra talhado: caixa chanfrada com os cantos um pouco fora do lugar."""
    o = caixa(t, p, M(m), min(ch, min(t) * .3), rot)
    k = min(t) * 0.07
    for v in o.data.vertices:
        v.co += Vector((random.uniform(-k, k), random.uniform(-k, k), random.uniform(-k, k)))
    return o


def runa(p, t, rot=(0, 0, 0)):
    return caixa(t, p, M('luz'), 0, rot)


def cristal(p, r, h, rot=(0, 0, 0)):
    a = cone(r, r * .75, h * .55, p, M('luz'), 6, rot)
    d = Vector((0, 0, 1))
    from mathutils import Euler
    d.rotate(Euler(rot))
    b = cone(r * .75, 0, h * .5, Vector(p) + d * h * .52, M('luz'), 6, rot)
    return a, b


def marreta():
    limpar()
    cone(.045, .05, 1.5, (0, 0, .55), M('escura'), 8)
    for z in (-.1, .25, .6):
        cone(.062, .062, .05, (0, 0, z), M('ouro'), 8)
    bloco((.78, .46, .46), (0, 0, 1.45), 'pedra', ch=.07)
    for s in (-1, 1):
        bloco((.14, .54, .54), (s * .36, 0, 1.45), 'clara', ch=.05)
        runa((0, s * .235, 1.45), (.3, .03, .07))
        runa((0, s * .235, 1.45), (.07, .03, .26))
    cristal((0, 0, 1.72), .07, .26)
    salvar('marreta_pedra', PASTA)


def guardiao():
    limpar()
    bpy.ops.import_scene.gltf(filepath=CAVALEIRO)
    arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    for o in [o for o in bpy.context.scene.objects if o.type != 'ARMATURE']:
        bpy.data.objects.remove(o)
    arm.data.pose_position = 'REST'
    partes = []

    def p(osso, *obs):
        for o in obs:
            o.vertex_groups.new(name=osso).add(range(len(o.data.vertices)), 1.0, 'REPLACE')
            partes.append(o)
    p('hips', bloco((.5, .4, .24), (0, 0, .5), 'escura'), bloco((.2, .1, .26), (0, -.2, .46), 'ouro'), runa((0, -.256, .46), (.07, .02, .12)))
    p('spine', bloco((.44, .36, .24), (0, 0, .7), 'pedra'))
    p('chest', bloco((.82, .56, .5), (0, 0, 1.0), 'pedra', ch=.1), bloco((.36, .1, .3), (-.2, -.28, 1.04), 'clara', (0, 0, .08)), bloco((.36, .1, .3), (.2, -.28, 1.04), 'clara', (0, 0, -.08)),
      bloco((.5, .24, .4), (0, .32, 1.02), 'escura'), *cristal((0, -.3, .9), .085, .16, (math.pi / 2, 0, 0)),
      *cristal((-.2, .4, 1.28), .085, .42, (-.45, -.35, 0)), *cristal((.17, .42, 1.3), .1, .55, (-.5, .25, 0)), *cristal((0, .46, 1.1), .07, .32, (-1.0, 0, 0)),
      bolha(.3, (.2, .06, 1.22), M('musgo'), 3, (1, .8, .3)))
    p('head', bloco((.52, .5, .42), (0, -.04, 1.52), 'pedra', ch=.09), bloco((.58, .16, .13), (0, -.27, 1.64), 'clara'), bloco((.4, .16, .14), (0, -.26, 1.38), 'escura'),
      caixa((.42, .06, .09), (0, -.272, 1.53), M('escura'), 0), runa((-.12, -.31, 1.53), (.11, .03, .05)), runa((.12, -.31, 1.53), (.11, .03, .05)),
      bloco((.14, .16, .34), (-.33, .02, 1.72), 'clara', (0, -.4, 0)), bloco((.14, .16, .34), (.33, .02, 1.72), 'clara', (0, .4, 0)),
      bolha(.22, (-.06, .06, 1.73), M('musgo'), 5, (1.1, 1, .3)), *cristal((0, -.1, 1.75), .06, .2))
    for s, l in ((1, 'l'), (-1, 'r')):
        p('upperarm.' + l, bloco((.3, .46, .42), (s * .34, 0, 1.2), 'clara', (0, s * .15, 0), .08), bloco((.22, .26, .24), (s * .42, 0, 1.1), 'escura'), runa((s * .35, -.235, 1.2), (.05, .03, .2)),
          bolha(.2, (s * .34, .05, 1.41), M('musgo'), 7 + s, (1, 1.1, .3)))
        p('lowerarm.' + l, bloco((.32, .36, .36), (s * .62, 0, 1.107), 'pedra', ch=.07), bloco((.08, .4, .4), (s * .5, 0, 1.107), 'ouro'), runa((s * .63, -.185, 1.107), (.18, .03, .05)))
        p('hand.' + l, bloco((.24, .3, .28), (s * .86, 0, 1.1), 'escura', ch=.06), bloco((.1, .28, .1), (s * .95, -.02, 1.22), 'pedra'))
        p('upperleg.' + l, bloco((.28, .32, .26), (s * .19, 0, .4), 'pedra'))
        p('lowerleg.' + l, bloco((.32, .36, .26), (s * .19, 0, .2), 'clara'), runa((s * .19, -.185, .22), (.05, .03, .14)))
        p('foot.' + l, bloco((.32, .4, .12), (s * .19, -.04, .065), 'escura'))
        p('toes.' + l, bloco((.3, .16, .11), (s * .19, -.26, .06), 'pedra'))
    bpy.ops.object.select_all(action='DESELECT')
    for o in partes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = partes[0]
    bpy.ops.object.join()
    c = bpy.context.object
    c.name = 'Guardiao'
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    c.parent = arm
    c.modifiers.new('Rig', 'ARMATURE').object = arm
    arm.data.pose_position = 'POSE'
    bpy.ops.export_scene.gltf(filepath=f'{PASTA}/guardiao.glb', export_format='GLB', export_animation_mode='ACTIONS', export_force_sampling=True, export_optimize_animation_size=True)


marreta()
guardiao()
