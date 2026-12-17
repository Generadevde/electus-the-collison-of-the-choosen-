"""Ferramentas comuns dos modelos próprios (estilo low-poly, cores chapadas)."""
import bpy, math, random, sys
from mathutils import Vector, noise


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


_mats = {}


def mat(nome, cor, metal=0.0, rug=0.8, emite=0.0, alfa=1.0):
    if nome in _mats:
        return _mats[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rug
    if emite:
        b.inputs['Emission Color'].default_value = (*cor, 1)
        b.inputs['Emission Strength'].default_value = emite
    _mats[nome] = m
    return m


def fim(o, m, chanfro=0.0, suave=False):
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.data.materials.append(m)
    if chanfro:
        b = o.modifiers.new('c', 'BEVEL')
        b.width = chanfro
        b.segments = 2
        bpy.ops.object.modifier_apply(modifier='c')
    if suave:
        bpy.ops.object.shade_smooth()
    return o


def caixa(tam, pos, m, chanfro=0.02, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.object
    o.scale = tam
    return fim(o, m, chanfro)


def cone(r1, r2, h, pos, m, lados=8, rot=(0, 0, 0), chanfro=0.0):
    bpy.ops.mesh.primitive_cone_add(vertices=lados, radius1=r1, radius2=r2, depth=h, location=pos, rotation=rot)
    return fim(bpy.context.object, m, chanfro)


def bolha(r, pos, m, semente, esc=(1, 1, 1), sub=2, amp=0.25, freq=1.3, suave=False):
    """Icosfera deformada por ruído: copa, pedra, arbusto."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1, location=pos)
    o = bpy.context.object
    d = Vector((semente * 7.3, semente * 3.1, semente * 5.7))
    for v in o.data.vertices:
        v.co *= 1 + amp * noise.noise(v.co * freq + d)
    o.scale = (r * esc[0], r * esc[1], r * esc[2])
    return fim(o, m, suave=suave)


def ligar(a, b, r1, r2, m, lados=6):
    """Cilindro cônico do ponto a ao ponto b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    q = d.to_track_quat('Z', 'Y').to_euler()
    return cone(r1, r2, d.length, (a + b) / 2, m, lados, tuple(q))


def salvar(nome, pasta):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
    if len(bpy.context.selected_objects) > 1:
        bpy.ops.object.join()
    o = bpy.context.object
    o.name = nome
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.export_scene.gltf(filepath=f'{pasta}/{nome}.glb', export_format='GLB', use_selection=True)
    return o
