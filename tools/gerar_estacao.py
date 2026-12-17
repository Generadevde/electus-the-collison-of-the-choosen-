"""Gera (ou refaz) o mapa map.estacao dentro de data/catalogo.json: estação modular de 100 m, simétrica por giro de 180°.
Uso: python3 tools/gerar_estacao.py"""
import json, re
from pathlib import Path
from niveis import gravar, encher
import random

P = Path(__file__).resolve().parent.parent / 'data' / 'catalogo.json'
mods, loot, spawns, areas = [], [], [], []


def m(n, x, z, g=0, y=0):
    for s in (1, -1):
        mods.append({'module': 'module.' + n, 'pos_xz': [s * x, s * z], 'rot_deg': (g + (0 if s == 1 else 180)) % 360, **({'y_m': y} if y else {})})


def um(n, x, z, g=0):
    mods.append({'module': 'module.' + n, 'pos_xz': [x, z], 'rot_deg': g})


def l(x, z, t='comum', y=0):
    for s in (1, -1):
        loot.append({'pos_xz': [s * x, s * z], 'table': 'loot.' + t, **({'y_m': y} if y else {})})


def ini(x, z):
    spawns.extend([[x, z], [-x, -z]])


def parede(x0, z0, n, eixo, tipos):
    """n módulos de 4 m a partir de x0,z0 no eixo x ou z; uma letra por módulo."""
    T = {'M': 'muro', 'J': 'muro_janela', 'P': 'muro_porta', 'Q': 'muro_quebrado'}
    for k, c in enumerate(tipos[:n]):
        if c != '.':
            o = 2 + 4 * k
            m(T[c], x0 + (o if eixo == 'x' else 0), z0 + (o if eixo == 'z' else 0), 0 if eixo == 'x' else 90)


def canto(*pts):
    for x, z in pts:
        m('pilar', x, z)


# Núcleo do reator, no centro: duas metades espelhadas
parede(-12, -12, 6, 'x', 'MJPPJM')
parede(-12, -12, 6, 'z', 'MPJMPM')
canto((-12, -12), (12, -12))
# Estrado do reator, com escada ao norte e ao sul
m('terraco', 2, 2); m('terraco', 2, -2); m('escada', 0, 6, 0)
m('coluna', 3, 3, y=2)
m('barricada', 6, 3, 90); m('caixas', 8, -8, 20); m('coluna', -4, -8)
l(1, 0, 'armas', 2); l(-3, 9, 'suprimentos'); l(9.5, 6)
areas.append(['Reator', 0, 0, 14])

# Hangar (noroeste) e o espelho no sudeste
parede(-44, -40, 5, 'x', 'MPJPM'); parede(-44, -40, 4, 'z', 'M.JM'); parede(-24, -40, 4, 'z', 'JPMJ'); parede(-44, -24, 5, 'x', 'JMPQM')
canto((-44, -40), (-24, -40), (-44, -24), (-24, -24))
m('caixas', -38, -34, 10); m('caixote', -35.4, -34.5, 35); m('barris', -28, -28, 90); m('barricada', -33, -29, 0)
l(-40, -28, 'armas'); l(-28, -36); l(-34, -26.5, 'suprimentos'); l(-31, -36)
for x, z, n in [(-34, -32, 'Hangar Norte'), (34, 32, 'Hangar Sul')]:
    areas.append([n, x, z, 13])

# Laboratório (nordeste) e o espelho no sudoeste
parede(24, -40, 5, 'x', 'JMPMJ'); parede(24, -40, 4, 'z', 'MPJM'); parede(44, -40, 4, 'z', 'JMPM'); parede(24, -24, 5, 'x', 'MPMJQ')
canto((24, -40), (44, -40), (24, -24), (44, -24))
m('coluna', 30, -35); m('coluna', 34, -35); m('coluna', 38, -35); m('caixote', 40, -28, 15); m('barril', 28, -27); m('barricada', 35, -31, 0)
l(32, -37, 'suprimentos'); l(41, -36, 'armas'); l(30, -29); l(37, -28)
for x, z, n in [(34, -32, 'Laboratório'), (-34, 32, 'Oficina')]:
    areas.append([n, x, z, 13])

# Telhados do hangar e do laboratório, com escada por fora, e a passarela entre eles
for i in range(5):
    for k in range(4):
        m('piso', -42 + 4 * i, -38 + 4 * k, 0, 4); m('piso', 26 + 4 * i, -38 + 4 * k, 0, 4)
m('escada_alta', -41, -19.5, 0); m('escada_alta', 41, -19.5, 0)
for i in range(12):
    m('piso', -22 + 4 * i, -32, 0, 4)
for x in (-12, 0, 12):
    m('pilar', x, -32)
for x, z, g in [(-34, -24.6, 0), (34, -24.6, 0), (-30, -39.4, 0), (30, -39.4, 0), (-6, -33.6, 0), (6, -30.4, 0)]:
    m('barricada', x, z, g, 4)
l(-36, -34, 'armas', 4); l(36, -34, 'armas', 4); l(2, -32, 'suprimentos', 4)

# Pátios de carga a leste e oeste
for x, z, n, g in [(32, -10, 'caixas', 5), (36, 2, 'caixas', 40), (30, 10, 'caixote', 15), (40, -6, 'caixote', 70), (24, 0, 'barricada', 90), (38, 12, 'barris', 20), (44, 4, 'barril', 0)]:
    m(n, x, z, g)
l(34, -4, 'armas'); l(41, 8); l(28, 6, 'suprimentos')
areas += [['Carga Leste', 35, 0, 13], ['Carga Oeste', -35, 0, 13]]

# Corredores norte e sul
for x, z, n, g in [(0, -22, 'barricada', 0), (-8, -30, 'caixote', 10), (8, -34, 'caixas', 30), (0, -42, 'entulho', 0), (14, -20, 'caixote', 45), (-16, -18, 'barris', 0)]:
    m(n, x, z, g)
l(0, -28, 'armas'); l(-6, -38); l(12, -28, 'suprimentos'); l(16, -44)
areas += [['Corredor Norte', 0, -32, 14], ['Corredor Sul', 0, 32, 14]]

# Postes de luz e painéis, sem colisão
for x, z in [(18, -18), (-18, -18), (20, -6), (-20, -30), (20, -34), (6, -24), (-6, -24), (46, -14), (-46, -14)]:
    m('tocha', x, z)
for x, z, g in [(-20, -44, 0), (20, -46, 0), (47, -20, 90), (-47, -18, 90)]:
    m('estandarte', x, z, g)

for x, z in [(-47, -47), (47, -47), (-15, -46), (9, -46), (47, -13), (-47, -12), (-20, -26), (20, -27), (21, 13), (-21, 12)]:
    ini(x, z)

# Veículos, cargas e máquinas: enchem o espaço deixando sempre passagem. Cada uma sai com o seu espelho.
R = random.Random(77)
mr = lambda n, x, z, g: m(n, round(x, 2), round(z, 2), g)
perto = [(*s, 2.5) for s in spawns] + [(0, 0, 9)]
encher(mods, loot, mr, 0, 0, 45, 6, ['carga', 'carroca', 'poco'], R, perto, 2.2, True, 15)
print(encher(mods, loot, mr, 0, 0, 46, 30, ['caixotes', 'carroca', 'tonel', 'feno', 'bau', 'banca', 'mesa', 'caixotes', 'fogueira', 'cama'], R, perto, 1.5, True, 15), 'pares')

d = json.loads(P.read_text(encoding='utf-8'))
mapa = {'id': 'map.estacao', 'name': 'Estação Cobalto', 'size_m': 100, 'theme': 'theme.futurista', 'floor': 'pedra', 'border': 'muro', 'spawns': spawns, 'cover': [],
        'modules': mods, 'loot_points': loot, 'areas': [{'name': n, 'center_xz': [x, z], 'radius_m': r} for n, x, z, r in areas], 'paths': []}
mapa['weather'] = next((x['weather'] for x in d['maps'] if x['id'] == 'map.estacao' and 'weather' in x), {'base': 'weather.limpo'})
d['maps'] = [x for x in d['maps'] if x['id'] != 'map.estacao'] + [mapa]
gravar(P, d)
print(len(mods), 'módulos,', len(loot), 'pontos de loot,', len(spawns), 'inícios')
