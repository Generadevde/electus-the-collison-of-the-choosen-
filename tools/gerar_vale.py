"""Gera (ou refaz) o mapa map.vale dentro de data/catalogo.json. Sempre o mesmo resultado para a mesma semente.
Uso: python3 tools/gerar_vale.py"""
import json, math, random
from pathlib import Path
from niveis import *

P = Path(__file__).resolve().parent.parent / 'data' / 'catalogo.json'
R = random.Random(2026)
T = 300
mods, loot, livres = [], [], []  # livres: círculos onde a natureza não entra


def m(nome, x, z, rot=0, esc=None, y=0):
    d = {'module': 'module.' + nome, 'pos_xz': [round(x, 2), round(z, 2)], 'rot_deg': round(rot % 360, 1)}
    if esc:
        d['scale'] = round(esc, 2)
    if y:
        d['y_m'] = y
    mods.append(d)


def l(x, z, t='comum', y=0):
    loot.append({'pos_xz': [round(x, 2), round(z, 2)], 'table': 'loot.' + t, **({'y_m': y} if y else {})})


def local(cx, cz, rot):
    a = math.radians(rot)
    c, s = math.cos(a), math.sin(a)
    # mesmo sentido de giro do Godot (Y para cima)
    return lambda x, z: (cx + x * c + z * s, cz - x * s + z * c)


def recinto(cx, cz, nx, nz, rot, portas, janelas=.25, quebra=.2, some=0.0):
    """Paredes de nx × nz módulos de 4 m, com portas em (lado, índice)."""
    L = local(cx, cz, rot)
    w, h = nx * 4, nz * 4
    for lado, n in enumerate((nx, nz, nx, nz)):
        for k in range(n):
            o = -n * 2 + 2 + 4 * k
            x, z, g = [(o, -h / 2, 0), (w / 2, o, 90), (o, h / 2, 180), (-w / 2, o, 270)][lado]
            if (lado, k) in portas:
                tipo = 'muro_porta'
            elif R.random() < some:
                continue
            else:
                q = R.random()
                tipo = 'muro_janela' if q < janelas else 'muro_quebrado' if q < janelas + quebra else 'muro'
            m(tipo, *L(x, z), g + rot)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m('pilar', *L(sx * w / 2, sz * h / 2), rot)
    return L


areas = []


def area(nome, x, z, r):
    areas.append({'name': nome, 'center_xz': [x, z], 'radius_m': r})
    livres.append((x, z, r))


# 1. Fortaleza central
area('Fortaleza', 0, -10, 27)
L = recinto(0, -10, 10, 10, 0, {(0, 4), (0, 5), (2, 4), (2, 5), (1, 5), (3, 4)}, .15, .15)
L = recinto(0, -10, 4, 4, 0, {(0, 1), (2, 2), (1, 1), (3, 0)}, .3, .1)
torreao(m, L, 0)
l(4, -6, 'armas', 4)
for x, z, t in [(0, -10, 'armas'), (4, -14, 'comum'), (0, -4, 'suprimentos'), (14, 2, 'comum'), (-14, -22, 'armas'), (14, -24, 'suprimentos'), (-14, 4, 'comum')]:
    l(x, z, t)
for x, z, t, g in [(-12, -2, 'caixas', 10), (12, -18, 'caixas', 40), (-6, -24, 'barricada', 0), (7, 4, 'barricada', 0), (13, -8, 'barris', 90), (-15, -13, 'barril', 0), (2, -23, 'caixote', 20), (-10, 5, 'plataforma', 0), (10, -2, 'plataforma', 0)]:
    m(t, x, z, g)
for x, z in [(-6, -32), (6, -32), (-6, 12), (6, 12)]:
    m('estandarte', x, z, 0)

# 2. Vila dos Mercadores
area('Vila dos Mercadores', -82, -72, 33)
for x, z, nx, nz, g, p in [(-96, -86, 3, 2, 12, {(2, 1), (1, 0)}), (-70, -90, 2, 3, -8, {(3, 1), (2, 0)}), (-100, -62, 2, 2, 30, {(1, 0), (0, 1)}), (-64, -62, 3, 2, 5, {(0, 1), (3, 1)}), (-82, -50, 2, 2, -20, {(0, 0), (2, 1)})]:
    L = recinto(x, z, nx, nz, g, p)
    l(*L(0, 0), R.choice(['comum', 'armas']))
    l(*L(1.2, 1.4), 'comum')
    if nx == 3:
        lado, k = (0, 0) if x < -80 else (2, 2)
        telhado(m, L, nx, nz, g)
        escada_fora(mods, m, L, nx, nz, g, lado, k)
        l(*L(2, 0), 'armas', 4)
    else:
        m('telhado', *L(0, 0), g + (0 if nx == nz else 90), y=4)
    mobiliar(mods, loot, m, L, nx, nz, g, p, R)
for x, z, t, g in [(-82, -72, 'plataforma', 45), (-76, -74, 'caixas', 15), (-88, -70, 'barris', 60), (-84, -80, 'barricada', 20), (-74, -66, 'barricada', 100), (-90, -60, 'caixote', 0)]:
    m(t, x, z, g)
l(-80, -69, 'suprimentos')

# 3. Arena antiga: anel de pilares e muros baixos
area('Arena Antiga', 84, -80, 31)
for k in range(20):
    a = k * math.tau / 20
    x, z = 84 + math.cos(a) * 25, -80 + math.sin(a) * 25
    if k % 5 == 0:
        continue
    m('pilar' if k % 2 else 'muro_quebrado', x, z, 90 - math.degrees(a))
for k in range(8):
    a = k * math.tau / 8 + .2
    m('coluna' if k % 2 else 'barricada', 84 + math.cos(a) * 13, -80 + math.sin(a) * 13, 90 - math.degrees(a))
estrado(m, local(84, -80, 22), 22, 2, 2, escadas=[(0, 0), (2, 0)])
l(84, -80, 'armas', 2)
for a, t in [(0, 'armas'), (2.1, 'comum'), (4.2, 'suprimentos'), (1, 'comum'), (3.3, 'comum')]:
    l(84 + math.cos(a) * 9.6, -80 + math.sin(a) * 9.6, t)

# 4. Acampamento
area('Acampamento', 88, 72, 28)
for k in range(7):
    a = k * math.tau / 7
    m(R.choice(['caixas', 'barris', 'caixote', 'barril']), 88 + math.cos(a) * 9, 72 + math.sin(a) * 9, R.uniform(0, 360))
for k in range(9):
    a = k * math.tau / 9 + .3
    m('barricada', 88 + math.cos(a) * 20, 72 + math.sin(a) * 20, 90 - math.degrees(a) + R.uniform(-15, 15))
for a, r, t in [(0, 4, 'armas'), (2, 6, 'comum'), (4, 6, 'comum'), (1, 14, 'suprimentos'), (3, 14, 'comum'), (5, 14, 'comum')]:
    l(88 + math.cos(a) * r, 72 + math.sin(a) * r, t)

estrado(m, local(88, 72, 0), 0, 1, 1, escadas=[(2, 0)])
l(88, 72, 'suprimentos', 2)

# 5. Templo caído: naves de pilares com entulho
area('Templo Caído', -86, 78, 30)
L = local(-86, 78, -15)
for k in range(6):
    for sx in (-1, 1):
        if R.random() < .85:
            m('pilar', *L(sx * 8, -20 + k * 8), -15)
for x, z, t, g in [(0, -22, 'muro_porta', 0), (-5, -22, 'muro_janela', 0), (5, -22, 'muro_quebrado', 0), (-14, 2, 'entulho', 80), (14, 8, 'entulho', 100), (-3, -4, 'barricada', 30), (4, 6, 'barricada', -20)]:
    m(t, *L(x, z), g - 15)
estrado(m, L, -15, 3, 1, 0, 18, [(0, 0)])
l(*L(0, 18), 'armas', 2)
for x, z, t in [(3, -14, 'comum'), (-3, 2, 'comum'), (-13, -8, 'suprimentos'), (13, -4, 'comum')]:
    l(*L(x, z), t)

# 6. Posto da Estrada, 7 e 8: ruínas menores
for nome, x, z, g in [('Posto da Estrada', 2, 98, 10), ('Vigia do Leste', 122, -4, 70), ('Vigia do Oeste', -124, 2, -40), ('Capela do Norte', 2, -112, 25)]:
    area(nome, x, z, 15)
    L = recinto(x, z, 3, 3, g, {(0, 1), (2, 1), (1, 0)}, .2, .25, .12)
    l(*L(0, 0), 'armas')
    l(*L(-3, 2.5), 'comum')
    l(*L(3.5, -2), 'suprimentos')
    m('caixas', *L(-2.5, -2.5), g)
    m('barricada', *L(0, 10), g)
    m('barris', *L(9.5, 2), g + 90)
    telhado(m, L, 3, 3, g)
    escada_fora(mods, m, L, 3, 3, g, 3, 1)
    m('barricada', *L(0, -5.6), g, y=4)
    m('barricada', *L(5.6, 0), g + 90, y=4)
    l(*L(3, 3), 'armas', 4)
    mobiliar(mods, loot, m, L, 3, 3, g, {(0, 1), (2, 1), (1, 0)}, R, 3)

paths = [
    [[0, 12], [-3, 45], [4, 70], [2, 90]], [[0, -32], [4, -60], [0, -85], [2, -104]],
    [[22, -8], [60, -14], [95, -6], [114, -4]], [[-22, -12], [-60, -4], [-95, 4], [-116, 2]],
    [[-22, -20], [-45, -40], [-62, -66], [-78, -74]], [[22, -22], [45, -45], [62, -66], [70, -72]],
    [[14, 14], [45, 36], [70, 60], [82, 68]], [[-14, 14], [-42, 38], [-68, 56], [-82, 70]],
    [[-96, -40], [-114, -20], [-122, -4]], [[104, 54], [118, 25], [122, 8]], [[60, 80], [30, 94], [10, 98]], [[-60, 84], [-30, 96], [-6, 98]],
    [[-56, -88], [-25, -106], [-6, -112]], [[62, -98], [30, -112], [10, -112]]]


def dist_seg(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz)))
    return math.hypot(x - a[0] - t * dx, z - a[1] - t * dz)


def perto_caminho(x, z, r):
    return any(dist_seg(x, z, p[i], p[i + 1]) < r for p in paths for i in range(len(p) - 1))


# O que enche os lugares grandes, e as cenas pequenas entre eles
trilhas = [(*[a + (b - a) * k / 12 for a, b in zip(p[i], p[i + 1])], 1.6) for p in paths for i in range(len(p) - 1) for k in range(13)]
for nome, n, coisas in [('Fortaleza', 12, ['caixotes', 'tenda', 'carroca', 'banca', 'feno', 'fogueira', 'tonel', 'bau']), ('Vila dos Mercadores', 13, ['banca', 'poco', 'carroca', 'tonel', 'feno', 'banca', 'caixotes', 'fogueira']),
                        ('Arena Antiga', 5, ['obelisco', 'entulho', 'coluna', 'bau']), ('Acampamento', 12, ['tenda', 'tenda', 'fogueira', 'carroca', 'caixotes', 'feno', 'mesa']),
                        ('Templo Caído', 8, ['obelisco', 'coluna', 'lapide', 'entulho', 'bau'])]:
    a = next(a for a in areas if a['name'] == nome)
    encher(mods, loot, m, *a['center_xz'], a['radius_m'] - 3, n, coisas, R, trilhas)
plat, aguas = cenas(T, 20, mods, loot, m, l, local, recinto, livres, [(*a['center_xz'], a['radius_m']) for a in areas], perto_caminho, natural(11), R)

# Inícios num anel, longe uns dos outros, com algo por perto
spawns = []
for k in range(20):
    a = k * math.tau / 20 + .08
    for tent in range(3000):
        r = R.uniform(112, 138)
        b = a + R.uniform(-.14, .14)
        x, z = round(math.cos(b) * r, 1), round(math.sin(b) * r, 1)
        g = math.atan2(-z, -x) + R.uniform(-1.2, 1.2)
        lx, lz = x + math.cos(g) * 9, z + math.sin(g) * 9
        if all(math.hypot(x - c[0], z - c[1]) > c[2] + 1.5 for c in livres) and folga_de(mods, lx, lz) > 1.2 and folga_de(mods, x, z) > 2.5:
            break
    else:
        print('início apertado', k)
    spawns.append([x, z])
    livres.append((x, z, 3.5))
    l(lx, lz, 'comum')
    livres.append((lx, lz, 2.5))

# Natureza espalhada, com bosques
postos = []


def cabe(x, z, r):
    return max(abs(x), abs(z)) < T / 2 - 3 and not perto_caminho(x, z, r + 2.2) and all(math.hypot(x - c[0], z - c[1]) > c[2] + r for c in livres) \
        and all((x - p[0]) ** 2 + (z - p[1]) ** 2 > (r + p[2]) ** 2 for p in postos)


bosques = [(R.uniform(-125, 125), R.uniform(-125, 125), R.uniform(14, 24)) for _ in range(16)]
for _ in range(9000):
    if len(postos) >= 680:
        break
    if R.random() < .72:
        b = R.choice(bosques)
        x, z = R.gauss(b[0], b[2] * .6), R.gauss(b[1], b[2] * .6)
    else:
        x, z = R.uniform(-146, 146), R.uniform(-146, 146)
    q = R.random()
    nome, r = ('arvore_a', 1.9) if q < .22 else ('arvore_b', 1.9) if q < .4 else ('pinheiro', 1.5) if q < .66 else ('pedra_a', 2.0) if q < .76 else ('pedra_b', 3.2) if q < .81 else ('arbusto', .8) if q < .93 else ('pedra_c', .8)
    if cabe(x, z, r):
        e = R.uniform(.85, 1.35) if 'pedra' not in nome else R.uniform(.8, 1.2)
        m(nome, x, z, R.uniform(0, 360), e)
        postos.append((x, z, r))

ALTURA = {'Fortaleza': 6, 'Vila dos Mercadores': -1.5, 'Arena Antiga': -4, 'Acampamento': 3, 'Templo Caído': 4.5, 'Posto da Estrada': 1, 'Vigia do Leste': 4, 'Vigia do Oeste': 4, 'Capela do Norte': 2}
ALTURAS = [(*a['center_xz'], a['radius_m'] + 2, ALTURA[a['name']]) for a in areas] + plat
terreno = relevo(T, conciliar(ALTURAS, T / 150), 11)

d = json.loads(P.read_text(encoding='utf-8'))
vale = {'id': 'map.vale', 'name': 'Vale das Ruínas', 'size_m': T, 'floor': 'grama', 'border': 'montanha', 'spawns': spawns, 'cover': [],
        'terrain': terreno, 'water': por_agua(terreno, aguas, plat), 'modules': mods, 'loot_points': loot, 'areas': areas, 'paths': paths}
vale['weather'] = next((x['weather'] for x in d['maps'] if x['id'] == 'map.vale' and 'weather' in x), {'base': 'weather.limpo'})
d['maps'] = [x for x in d['maps'] if x['id'] != 'map.vale'] + [vale]
gravar(P, d)
print(len(mods), 'módulos,', len(loot), 'pontos de loot,', len(spawns), 'inícios')
