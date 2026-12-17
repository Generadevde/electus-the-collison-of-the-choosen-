"""Modela o martelo de guarda. Uso: blender -b -P tools/blender/modelar_martelo.py -- saida.glb [previa.png]"""
import bpy, sys, math
args = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(nome, cor, metal=0.0, rug=0.6):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rug
    return m


ACO = mat('aco', (0.36, 0.40, 0.47), 0.35, 0.45)
ACO_CLARO = mat('aco_claro', (0.62, 0.67, 0.74), 0.35, 0.35)
OURO = mat('ouro', (0.85, 0.52, 0.13), 0.4, 0.4)
MADEIRA = mat('madeira', (0.25, 0.12, 0.055), 0, 0.8)
COURO = mat('couro', (0.42, 0.10, 0.07), 0, 0.85)


def fim(o, m, chanfro=0.02):
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.data.materials.append(m)
    if chanfro:
        b = o.modifiers.new('chanfro', 'BEVEL')
        b.width = chanfro
        b.segments = 2
        bpy.ops.object.modifier_apply(modifier='chanfro')
    return o


def caixa(tam, pos, m, chanfro=0.03, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.object
    o.scale = tam
    return fim(o, m, chanfro)


def cil(r, h, pos, m, lados=8, r2=None, rot=(0, 0, 0), chanfro=0.0):
    bpy.ops.mesh.primitive_cone_add(vertices=lados, radius1=r, radius2=r if r2 is None else r2, depth=h, location=pos, rotation=rot)
    return fim(bpy.context.object, m, chanfro)


L = math.pi / 2
# Cabo, do pomo (z=-0.45) à cabeça (z=1.55); a mão segura na origem.
cil(0.055, 1.95, (0, 0, 0.55), MADEIRA)
for z in (-0.22, -0.11, 0.0, 0.11, 0.22):
    cil(0.072, 0.085, (0, 0, z), COURO, chanfro=0.01)
cil(0.085, 0.06, (0, 0, 0.32), OURO, chanfro=0.015)
cil(0.10, 0.12, (0, 0, -0.45), OURO, r2=0.065, chanfro=0.02)
cil(0.085, 0.07, (0, 0, 1.12), OURO, chanfro=0.015)
# Cabeça: bloco central e duas faces alargadas.
caixa((0.42, 0.36, 0.40), (0, 0, 1.42), ACO, 0.04)
caixa((0.46, 0.14, 0.46), (0, 0, 1.42), OURO, 0.025)
for s in (-1, 1):
    cil(0.24, 0.22, (s * 0.31, 0, 1.42), ACO, lados=8, r2=0.31, rot=(0, s * L, 0), chanfro=0.02)
    cil(0.315, 0.12, (s * 0.47, 0, 1.42), ACO_CLARO, lados=8, rot=(0, s * L, 0), chanfro=0.03)
cil(0.10, 0.30, (0, 0, 1.76), ACO_CLARO, lados=6, r2=0.0)
for s in (-1, 1):
    caixa((0.13, 0.03, 0.13), (0, s * 0.185, 1.42), COURO, 0.01, rot=(0, math.pi / 4, 0))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.join()
o = bpy.context.object
o.name = 'Martelo'
bpy.context.scene.cursor.location = (0, 0, 0)
bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
bpy.ops.export_scene.gltf(filepath=args[0], export_format='GLB', use_selection=True)
if len(args) > 1:
    bpy.ops.object.light_add(type='SUN', rotation=(0.7, 0.3, 0.4))
    bpy.context.object.data.energy = 4
    bpy.ops.object.camera_add(location=(2.6, -3.6, 1.6), rotation=(math.radians(76), 0, math.radians(36)))
    sc = bpy.context.scene
    sc.camera = bpy.context.object
    sc.world = bpy.data.worlds.new('w')
    sc.world.color = (0.3, 0.3, 0.35)
    sc.render.resolution_x = sc.render.resolution_y = 600
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 24
    sc.render.filepath = args[1]
    bpy.ops.render.render(write_still=True)
