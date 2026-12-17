"""Leva um personagem com esqueleto "mixamo" do Tripo para o esqueleto e as animações que o jogo usa.
Uso: blender -b -P tools/blender/adaptar_tripo.py -- entrada_rig.glb caminho/Knight.glb saida.glb [altura_m] [luz]
O segundo arquivo dá as animações: Knight.glb ou um dos esqueletos (que também trazem surgir e provocar). "luz" acende o verde-água vivo.

1. Fecha os dedos em volta do punho da arma. 2. Junta os pesos nos ossos do jogo.
3. Transfere cada animação por rotação, com a pose em A alinhada à pose em T do original.
4. Corrige a altura do quadril quadro a quadro, para o pé (ou o corpo caído) tocar o chão como no original.
5. Nos golpes de duas mãos, leva a mão esquerda ao cabo."""
import bpy, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from brilho import acender
import numpy as np
from mathutils import Matrix, Quaternion, Vector

ENTRADA, CAVALEIRO, SAIDA, *resto = sys.argv[sys.argv.index('--') + 1:]
ALTURA = float(resto[0]) if resto else 1.85
ESCALA_JOGO = 0.75  # Aparencia.ESCALA_PERSONAGEM
P = 'mixamorig:'

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=CAVALEIRO)
org = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
corpo_org = [o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith(('Knight_', 'Skeleton_')) and len(o.vertex_groups) and 'Cape' not in o.name]
antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=ENTRADA)
novos = [o for o in bpy.data.objects if o not in antes]
tri = next(o for o in novos if o.type == 'ARMATURE')
malha = max((o for o in novos if o.type == 'MESH'), key=lambda o: len(o.data.vertices))

PALMA = {}
# --- dedos fechados, na pose original do Tripo (frente em +X, esquerda em +Y)
for lado, s in (('Left', 1), ('Right', -1)):
    # Direção da palma, pela posição dos dedos: cada modelo chega com a mão virada de um jeito.
    b = lambda n: tri.pose.bones[f'{P}{lado}Hand{n}'].head.copy()
    dedos = (b('Middle1') - tri.pose.bones[f'{P}{lado}Hand'].head).normalized()
    dentro = dedos.cross(b('Index1') - b('Pinky1')).normalized() * s
    PALMA[lado[0].lower()] = (dedos, dentro)
    lateral = (b('Index1') - b('Pinky1')).normalized()
    for dedo, angs in (('Index', (62, 78, 55)), ('Middle', (66, 80, 55)), ('Ring', (68, 80, 55)), ('Pinky', (70, 80, 55)), ('Thumb', (12, 28, 30))):
        for i, g in enumerate(angs, 1):
            pb = tri.pose.bones.get(f'{P}{lado}Hand{dedo}{i}')
            if pb is None:
                continue
            d = (pb.tail - pb.head).normalized()
            if i == 1:
                n = (dentro - lateral * .4 if dedo == 'Thumb' else dentro)
                eixo = d.cross((n - d * n.dot(d)).normalized())
            h = pb.head.copy()
            pb.matrix = Matrix.Translation(h) @ Matrix.Rotation(math.radians(g), 4, eixo) @ Matrix.Translation(-h) @ pb.matrix
            bpy.context.view_layer.update()


def osso(n):
    return tri.pose.bones[P + n]


G = Matrix.Scale(ALTURA / ESCALA_JOGO, 4) @ Matrix.Rotation(-math.pi / 2, 4, 'Z')
cab = lambda n: G @ osso(n).head
cau = lambda n: G @ osso(n).tail
punho = {l: G @ ((osso(L + 'HandMiddle1').head + osso(L + 'HandMiddle3').head + osso(L + 'HandRing1').head + osso(L + 'HandRing3').head) / 4) for l, L in (('l', 'Left'), ('r', 'Right'))}
J = {'root': (Vector(), Vector((0, 0, .3)), None), 'hips': (cab('Hips'), cab('Spine'), 'root'), 'spine': (cab('Spine'), cab('Spine2'), 'hips'),
     'chest': (cab('Spine2'), cab('Neck'), 'spine'), 'head': (cab('Neck'), cau('Head'), 'chest')}
for l, L in (('l', 'Left'), ('r', 'Right')):
    m = cab(L + 'Hand')
    dedo = G @ osso(L + 'HandMiddle1').head
    J |= {'upperarm.' + l: (cab(L + 'Arm'), cab(L + 'ForeArm'), 'chest'), 'lowerarm.' + l: (cab(L + 'ForeArm'), m, 'upperarm.' + l),
          'hand.' + l: (m, dedo, 'lowerarm.' + l), 'handslot.' + l: (punho[l], punho[l] + Vector((0, -.11, 0)), 'hand.' + l),
          'upperleg.' + l: (cab(L + 'UpLeg'), cab(L + 'Leg'), 'hips'), 'lowerleg.' + l: (cab(L + 'Leg'), cab(L + 'Foot'), 'upperleg.' + l),
          'foot.' + l: (cab(L + 'Foot'), cab(L + 'ToeBase'), 'lowerleg.' + l), 'toes.' + l: (cab(L + 'ToeBase'), cau(L + 'ToeBase'), 'foot.' + l)}

# --- malha: aplica os dedos, junta os pesos
bpy.context.view_layer.objects.active = malha
for md in [m for m in malha.modifiers if m.type == 'ARMATURE']:
    bpy.ops.object.modifier_apply(modifier=md.name)
PARA = {'Hips': 'hips', 'Spine': 'spine', 'Spine1': 'spine', 'Spine2': 'chest', 'Neck': 'chest', 'Head': 'head', 'HeadTop_End': 'head'}
for l, L in (('l', 'Left'), ('r', 'Right')):
    PARA |= {L + 'Shoulder': 'chest', L + 'Arm': 'upperarm.' + l, L + 'ForeArm': 'lowerarm.' + l, L + 'UpLeg': 'upperleg.' + l, L + 'Leg': 'lowerleg.' + l,
             L + 'Foot': 'foot.' + l, L + 'ToeBase': 'toes.' + l, L + 'Toe_End': 'toes.' + l}
nomes = {g.index: g.name.replace(P, '') for g in malha.vertex_groups}
pesos = []
for v in malha.data.vertices:
    w = {}
    for g in v.groups:
        n = nomes[g.group]
        n = PARA.get(n) or ('hand.' + ('l' if n.startswith('Left') else 'r') if 'Hand' in n else 'hips')
        w[n] = w.get(n, 0) + g.weight
    t = sum(w.values()) or 1
    pesos.append({n: x / t for n, x in w.items()} or {'hips': 1})
malha.vertex_groups.clear()
grupos = {n: malha.vertex_groups.new(name=n) for n in J if n != 'root' and not n.startswith('handslot')}
for i, w in enumerate(pesos):
    for n, x in w.items():
        grupos[n].add([i], x, 'REPLACE')
mw = malha.matrix_world.copy()
malha.parent = None
malha.matrix_world = Matrix()
malha.data.transform(G @ mw)
malha.name = 'Corpo'

# --- esqueleto novo
dados = bpy.data.armatures.new('Rig')
rig = bpy.data.objects.new('RigNovo', dados)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for n, (a, b, pai) in J.items():
    e = dados.edit_bones.new(n)
    e.head, e.tail = a, b
    if pai:
        e.parent = dados.edit_bones[pai]
bpy.ops.object.mode_set(mode='OBJECT')
malha.parent = rig
malha.modifiers.new('Rig', 'ARMATURE').object = rig

# --- alinhamento da pose de descanso
R0 = {n: rig.data.bones[n].matrix_local.copy() for n in J}
S0 = {n: org.data.bones[n].matrix_local.copy() for n in J}
I = Quaternion()
dir_de = lambda b: (b.tail_local - b.head_local).normalized()
A = {n: I for n in J}
for l in 'lr':
    ant = I
    for n in ('upperarm.', 'lowerarm.', 'hand.'):
        d = ant @ dir_de(rig.data.bones[n + l])
        ant = A[n + l] = d.rotation_difference(dir_de(org.data.bones[n + l])) @ ant
    # A mão inteira é alinhada (dedos para fora, palma para baixo). O antebraço acompanha metade do giro.
    de, pa = (G.to_3x3() @ v for v in PALMA[l])
    quadro = lambda f, n: Matrix((f.normalized(), n.normalized(), f.normalized().cross(n.normalized()))).transposed().to_quaternion()
    mao = quadro(dir_de(org.data.bones['hand.' + l]), Vector((0, 0, -1))) @ quadro(de, pa - de.normalized() * pa.dot(de.normalized())).inverted()
    eixo = dir_de(org.data.bones['lowerarm.' + l])
    dif = mao @ ant.inverted()
    giro = 2 * math.atan2(Vector((dif.x, dif.y, dif.z)).dot(eixo), dif.w)
    giro = (giro + math.pi) % (2 * math.pi) - math.pi
    print('giro do punho', l, round(math.degrees(giro)))
    A['lowerarm.' + l] = Quaternion(eixo, giro / 2) @ A['lowerarm.' + l]
    A['hand.' + l] = mao
    ant = I
    for n in ('upperleg.', 'lowerleg.'):
        d = ant @ dir_de(rig.data.bones[n + l])
        ant = A[n + l] = d.rotation_difference(dir_de(org.data.bones[n + l])) @ ant
    t = dir_de(rig.data.bones['toes.' + l])
    t.z = 0
    A['foot.' + l] = A['toes.' + l] = t.normalized().rotation_difference(Vector((0, -1, 0)))
for l in 'lr':
    # descanso do encaixe da arma: a orientação do original, trazida de volta pela rotação da mão
    b = A['hand.' + l].inverted() @ S0['handslot.' + l].to_quaternion()
    R0['handslot.' + l] = Matrix.Translation(J['handslot.' + l][0]) @ b.to_matrix().to_4x4()
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for l in 'lr':
    e = dados.edit_bones['handslot.' + l]
    e.matrix = R0['handslot.' + l]
bpy.ops.object.mode_set(mode='OBJECT')
R0 = {n: rig.data.bones[n].matrix_local.copy() for n in J}
for l in 'lr':
    A['handslot.' + l] = S0['handslot.' + l].to_quaternion() @ R0['handslot.' + l].to_quaternion().inverted()


# --- vértices por osso dominante, para achar o ponto mais baixo em cada quadro
def por_osso(objs, desc):
    r = {}
    for o in objs:
        g = {x.index: x.name for x in o.vertex_groups}
        for v in o.data.vertices:
            if v.groups:
                n = g[max(v.groups, key=lambda x: x.weight).group]
                r.setdefault(n, []).append((*(o.matrix_world @ v.co), 1))
    return {n: np.array(v) @ np.array(desc(n).inverted()).T for n, v in r.items()}


VS = por_osso(corpo_org, lambda n: org.data.bones[n].matrix_local)
VT = por_osso([malha], lambda n: R0[n])
minimo = lambda V, M: min(float((v @ np.array(M(n))[2]).min()) for n, v in V.items())

perna = lambda b: (b['upperleg.l'].head_local - b['lowerleg.l'].head_local).length + (b['lowerleg.l'].head_local - b['foot.l'].head_local).length
RAZAO = perna(rig.data.bones) / perna(org.data.bones)
ordem = list(J)
pais = {n: J[n][2] for n in J}
REL = {n: (R0[pais[n]].inverted() @ R0[n]) if pais[n] else R0[n] for n in J}


def montar(rot, quadril):
    M = {}
    for n in ordem:
        pos = quadril if n == 'hips' else (M[pais[n]] @ REL[n].translation if pais[n] else Vector())
        M[n] = Matrix.Translation(pos) @ rot[n].to_matrix().to_4x4()
    return M


def ik_braco(rot, M, l, alvo_slot):
    """Leva o punho da mão `l` a alvo_slot girando braço e antebraço; a mão mantém a orientação."""
    ombro, cot, pul = (M[n + l].translation for n in ('upperarm.', 'lowerarm.', 'hand.'))
    alvo = alvo_slot - (M['handslot.' + l].translation - pul)
    a, b = (cot - ombro).length, (pul - cot).length
    d = alvo - ombro
    L = min(d.length, (a + b) * .995)
    d.normalize()
    polo = (cot - ombro) - d * (cot - ombro).dot(d)
    if polo.length < 1e-4:
        polo = Vector((0, .3, -1))
        polo -= d * polo.dot(d)
    polo.normalize()
    x = (a * a - b * b + L * L) / (2 * L)
    nc = ombro + d * x + polo * math.sqrt(max(a * a - x * x, 0))
    np_ = ombro + d * L
    rot['upperarm.' + l] = (cot - ombro).rotation_difference(nc - ombro) @ rot['upperarm.' + l]
    rot['lowerarm.' + l] = (pul - cot).rotation_difference(np_ - nc) @ rot['lowerarm.' + l]


cena = bpy.context.scene
acoes = [a for a in bpy.data.actions]
feitas = []
for pb in rig.pose.bones:
    pb.rotation_mode = 'QUATERNION'
rig.animation_data_create()
for a in acoes:
    org.animation_data.action = a
    org.animation_data.action_slot = a.slots[0]
    nova = bpy.data.actions.new('n_' + a.name)
    slot = nova.slots.new('OBJECT', 'Rig')
    saco = nova.layers.new('Camada').strips.new(type='KEYFRAME').channelbag(slot, ensure=True)
    ini, fim = (int(round(x)) for x in a.frame_range)
    chaves = {n: [] for n in J if n != 'root'}
    for f in range(ini, fim + 1):
        cena.frame_set(f)
        pose = {n: org.pose.bones[n].matrix.copy() for n in J}
        rot = {n: pose[n].to_quaternion() @ S0[n].to_quaternion().inverted() @ A[n] @ R0[n].to_quaternion() for n in J}
        q = R0['hips'].translation + (pose['hips'].translation - S0['hips'].translation) * RAZAO
        M = montar(rot, q)
        if a.name.startswith('2H_'):
            desvio = pose['handslot.r'].inverted() @ pose['handslot.l'].translation
            ik_braco(rot, M, 'l', M['handslot.r'] @ desvio)
            M = montar(rot, q)
        baixo_org = minimo(VS, lambda n: org.pose.bones[n].matrix)
        q.z += max(baixo_org, 0) * RAZAO - minimo(VT, lambda n: M[n])
        M = montar(rot, q)
        for n in chaves:
            b = REL[n].inverted() @ (M[pais[n]].inverted() @ M[n])
            r = b.to_quaternion()
            if chaves[n] and chaves[n][-1][1].dot(r) < 0:
                r = -r
            chaves[n].append((f - ini, r, b.translation.copy()))
    for n, ks in chaves.items():
        for prop, qtd, pega in (('rotation_quaternion', 4, lambda k: k[1]), ('location', 3, lambda k: k[2])):
            if prop == 'location' and n != 'hips':
                continue
            for i in range(qtd):
                fc = saco.fcurves.new(f'pose.bones["{n}"].{prop}', index=i)
                fc.keyframe_points.add(len(ks))
                fc.keyframe_points.foreach_set('co', [x for k in ks for x in (k[0], pega(k)[i])])
                for kp in fc.keyframe_points:
                    kp.interpolation = 'LINEAR'
    feitas.append((nova, a.name))

# --- só o novo fica no arquivo
for o in list(bpy.data.objects):
    if o not in (rig, malha):
        bpy.data.objects.remove(o)
for a in acoes:
    bpy.data.actions.remove(a)
rig.animation_data.action = None
for nova, nome in feitas:
    nova.name = nome
    t = rig.animation_data.nla_tracks.new()
    t.name = nome
    t.strips.new(nome, 0, nova)
rig.name = 'Rig'
for m in malha.data.materials:
    m.name = 'r_' + m.name
    if 'luz' in resto:
        acender(m)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', export_animation_mode='NLA_TRACKS', export_force_sampling=False,
                          export_optimize_animation_size=True, export_image_format='JPEG', export_jpeg_quality=88)
print('PRONTO', SAIDA, len(feitas), 'animações, razão das pernas', round(RAZAO, 2))
