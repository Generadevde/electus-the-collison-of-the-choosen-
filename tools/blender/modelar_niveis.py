"""Terraço, escadas e piso do tema futurista. Mesmas medidas das caixas de data/catalogo.json.
Uso: blender -b -P tools/blender/modelar_niveis.py -- assets/electus/futurista"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *

PASTA = sys.argv[sys.argv.index('--') + 1]
CORES = {'claro': ('f_claro', (0.42, 0.44, 0.47), 0.25, 0.5), 'medio': ('f_medio', (0.20, 0.215, 0.24), 0.3, 0.55),
         'escuro': ('f_escuro', (0.055, 0.06, 0.075), 0.3, 0.5), 'laranja': ('f_laranja', (0.86, 0.27, 0.035), 0.1, 0.5),
         'luz': ('f_luz', (0.12, 0.85, 0.95), 0, 0.4, 3.0)}


def cx(t, p, m, ch=0.0, rot=(0, 0, 0)):
    return caixa(t, p, mat(*CORES[m]), ch, rot)


def terraco():
    cx((3.96, 3.96, 1.8), (0, 0, .9), 'medio')
    cx((4, 4, .2), (0, 0, 1.9), 'claro', .04)
    cx((3.3, 3.3, .02), (0, 0, 2.0), 'medio')
    for k in range(4):
        a = k * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        cx((.04, 3.2, .9), (c * 1.99, s * 1.99, 1.0), 'claro', .02, (0, 0, a))
        cx((.03, 3.2, .14), (c * 2.01, s * 2.01, .72), 'laranja', 0, (0, 0, a))
        cx((.03, 2.2, .05), (c * 2.01, s * 2.01, 1.6), 'luz', 0, (0, 0, a))


def lance(y0, z0):
    """Oito degraus de 25 cm, subindo para +Y."""
    for k in range(8):
        h = .25 * (k + 1)
        cx((3.6, .5, h + z0), (0, y0 + .25 + .5 * k, (h + z0) / 2), 'medio')
        cx((3.6, .5, .04), (0, y0 + .25 + .5 * k, h + z0 - .01), 'claro')
        cx((3.4, .05, .04), (0, y0 + .02 + .5 * k, h + z0 - .06), 'luz' if k % 4 == 0 else 'laranja')


def lateral(y0, comp, alto):
    ang = math.atan2(alto, comp)
    for s in (-1, 1):
        cx((.18, math.hypot(comp, alto), .34), (s * 1.9, y0 + comp / 2, alto / 2 + .1), 'escuro', .02, (ang, 0, 0))


def escada():
    lance(-2, 0); lateral(-2, 4, 2)


def escada_alta():
    lance(-4, 0); lance(0, 2); lateral(-4, 8, 4)


def piso():
    cx((4, 4, .3), (0, 0, -.15), 'medio', .03)
    cx((3.7, 3.7, .02), (0, 0, .005), 'claro')
    cx((.1, 3.7, .02), (1.6, 0, .012), 'laranja'); cx((.1, 3.7, .02), (-1.6, 0, .012), 'laranja')
    cx((1.2, 1.2, .02), (0, 0, -.31), 'luz')


for f in (terraco, escada, escada_alta, piso):
    limpar()
    f()
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = f.__name__
    bpy.ops.export_scene.gltf(filepath=f'{PASTA}/{f.__name__}.glb', export_format='GLB', export_apply=True)
    print('PECA', f.__name__)
