"""Gera (ou refaz) o mapa map.vastidao, de 600 × 600 m, e a zona dele em data/catalogo.json.
Sempre o mesmo resultado para a mesma semente. Uso: python3 tools/gerar_vastidao.py"""
import json, math, random, re
from pathlib import Path
from niveis import *

P = Path(__file__).resolve().parent.parent / 'data' / 'catalogo.json'
R = random.Random(600)
T = 600
mods, loot, livres, areas = [], [], [], []


def m(nome, x, z, rot=0.0, esc=None, y=0):
    d = {'module': 'module.' + nome, 'pos_xz': [round(x, 2), round(z, 2)], 'rot_deg': round(rot % 360, 1)}
    if esc:
        d['scale'] = round(esc, 2)
    if y:
        d['y_m'] = y
    mods.append(d)


def l(x, z, t='comum', y=0):
    loot.append({'pos_xz': [round(x, 2), round(z, 2)], 'table': 'loot.' + t, **({'y_m': y} if y else {})})


def local(cx, cz, rot):
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    return lambda x, z: (cx + x * c + z * s, cz - x * s + z * c)


def recinto(cx, cz, nx, nz, rot, portas, janelas=.22, quebra=.22, some=0.0):
    L = local(cx, cz, rot)
    w, h = nx * 4, nz * 4
    for lado, n in enumerate((nx, nz, nx, nz)):
        for k in range(n):
            o = -n * 2 + 2 + 4 * k
            x, z, g = [(o, -h / 2, 0), (w / 2, o, 90), (o, h / 2, 180), (-w / 2, o, 270)][lado]
            q = R.random()
            if (lado, k) in portas:
                tipo = 'muro_porta'
            elif q < some:
                continue
            else:
                q = R.random()
                tipo = 'muro_janela' if q < janelas else 'muro_quebrado' if q < janelas + quebra else 'muro'
            m(tipo, *L(x, z), g + rot)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m('pilar', *L(sx * w / 2, sz * h / 2), rot)
    return L


def fortaleza(x, z, g):
    recinto(x, z, 10, 10, g, {(0, 4), (0, 5), (2, 4), (2, 5), (1, 5), (3, 4)}, .15, .15)
    L = recinto(x, z, 4, 4, g, {(0, 1), (2, 2), (1, 1), (3, 0)}, .3, .1)
    torreao(m, L, g)
    l(*L(4, 4), 'armas', 4)
    for a, b, t in [(0, 0, 'armas'), (4, -4, 'comum'), (0, 6, 'suprimentos'), (14, 12, 'comum'), (-14, -12, 'armas'), (14, -14, 'suprimentos'), (-14, 14, 'comum'), (0, 14, 'armas')]:
        l(*L(a, b), t)
    for a, b, t, h in [(-12, 8, 'caixas', 10), (12, -8, 'caixas', 40), (-6, -14, 'barricada', 0), (7, 14, 'barricada', 0), (13, 2, 'barris', 90), (-15, -3, 'barril', 0), (10, 8, 'plataforma', 0)]:
        m(t, *L(a, b), h + g)


def vila(x, z, g):
    L0 = local(x, z, g)
    for a, b, nx, nz, h, p in [(-14, -14, 3, 2, 12, {(2, 1), (1, 0)}), (12, -18, 2, 3, -8, {(3, 1), (2, 0)}), (-18, 10, 2, 2, 30, {(1, 0), (0, 1)}), (18, 8, 3, 2, 5, {(0, 1), (3, 1)}), (0, 20, 2, 2, -20, {(0, 0), (2, 1)})]:
        L = recinto(*L0(a, b), nx, nz, g + h, p)
        l(*L(0, 0), R.choice(['comum', 'armas']))
        l(*L(1.2, 1.4), 'comum')
        if nx == 3:
            telhado(m, L, nx, nz, g + h)
            escada_fora(mods, m, L, nx, nz, g + h, *((0, 0) if a < 0 else (2, 2)))
            l(*L(2, 0), 'armas', 4)
        else:
            m('telhado', *L(0, 0), g + h, y=4)
        mobiliar(mods, loot, m, L, nx, nz, g + h, p, R)
    for a, b, t, h in [(0, 0, 'plataforma', 45), (6, -3, 'caixas', 15), (-6, 2, 'barris', 60), (-2, -8, 'barricada', 20)]:
        m(t, *L0(a, b), g + h)
    l(*L0(3, 3), 'suprimentos')


def anel(x, z, g):
    for k in range(20):
        if k % 5:
            a = k * math.tau / 20
            m('pilar' if k % 2 else 'muro_quebrado', x + math.cos(a) * 25, z + math.sin(a) * 25, 90 - math.degrees(a))
    for k in range(8):
        a = k * math.tau / 8 + .2
        m('coluna' if k % 2 else 'barricada', x + math.cos(a) * 13, z + math.sin(a) * 13, 90 - math.degrees(a))
    estrado(m, local(x, z, g), g, 2, 2, escadas=[(0, 0), (2, 0)])
    l(x, z, 'armas', 2)
    for a, t in [(0, 'armas'), (2.1, 'comum'), (4.2, 'suprimentos'), (1, 'comum'), (3.3, 'armas')]:
        l(x + math.cos(a) * 9.6, z + math.sin(a) * 9.6, t)


def acampamento(x, z, g):
    _mirante(x, z)
    for k in range(7):
        a = k * math.tau / 7
        m(R.choice(['caixas', 'barris', 'caixote', 'barril']), x + math.cos(a) * 9, z + math.sin(a) * 9, R.uniform(0, 360))
    for k in range(9):
        a = k * math.tau / 9 + .3
        m('barricada', x + math.cos(a) * 20, z + math.sin(a) * 20, 90 - math.degrees(a) + R.uniform(-15, 15))
    for a, r, t in [(0, 4, 'armas'), (2, 6, 'comum'), (4, 6, 'comum'), (1, 14, 'suprimentos'), (3, 14, 'comum'), (5, 14, 'armas')]:
        l(x + math.cos(a) * r, z + math.sin(a) * r, t)


def _mirante(x, z):
    estrado(m, local(x, z, 0), 0, 1, 1, escadas=[(2, 0)])
    l(x, z, 'suprimentos', 2)


def templo(x, z, g):
    L = local(x, z, g)
    for k in range(6):
        for s in (-1, 1):
            if R.random() < .85:
                m('pilar', *L(s * 8, -20 + k * 8), g)
    for a, b, t, h in [(0, -22, 'muro_porta', 0), (-5, -22, 'muro_janela', 0), (5, -22, 'muro_quebrado', 0), (-14, 2, 'entulho', 80), (14, 8, 'entulho', 100), (-3, -4, 'barricada', 30), (4, 6, 'barricada', -20)]:
        m(t, *L(a, b), h + g)
    estrado(m, L, g, 3, 1, 0, 18, [(0, 0)])
    l(*L(0, 18), 'armas', 2)
    for a, b, t in [(3, -14, 'comum'), (-3, 2, 'comum'), (-13, -8, 'suprimentos'), (13, -4, 'comum')]:
        l(*L(a, b), t)


def posto(x, z, g):
    L = recinto(x, z, 3, 3, g, {(0, 1), (2, 1), (1, 0)}, .2, .25, .12)
    l(*L(0, 0), 'armas'); l(*L(-3, 2.5), 'comum'); l(*L(3.5, -2), 'suprimentos')
    m('caixas', *L(-2.5, -2.5), g); m('barricada', *L(0, 10), g); m('barris', *L(9.5, 2), g + 90)
    telhado(m, L, 3, 3, g)
    escada_fora(mods, m, L, 3, 3, g, 3, 1)
    m('barricada', *L(0, -5.6), g, y=4)
    l(*L(3, 3), 'armas', 4)
    mobiliar(mods, loot, m, L, 3, 3, g, {(0, 1), (2, 1), (1, 0)}, R)


LUGARES = [('Cidadela', fortaleza, 0, 0, 28), ('Burgo do Norte', vila, -20, -180, 33), ('Burgo do Sul', vila, 30, 185, 33), ('Forte do Leste', fortaleza, 190, 20, 28),
           ('Forte do Oeste', fortaleza, -195, -10, 28), ('Coliseu', anel, 110, -110, 31), ('Círculo Velho', anel, -110, 110, 31), ('Templo da Aurora', templo, 120, 120, 30),
           ('Templo do Ocaso', templo, -115, -115, 30), ('Acampamento da Serra', acampamento, 225, -215, 26), ('Acampamento do Lago', acampamento, -225, 220, 26),
           ('Vila Alta', vila, -220, -220, 33), ('Vila Baixa', vila, 225, 215, 33), ('Posto da Encruzilhada', posto, 60, 60, 15), ('Posto do Moinho', posto, -70, 45, 15),
           ('Posto da Ponte', posto, 65, -55, 15), ('Posto do Vau', posto, -60, -60, 15), ('Capela', posto, 110, 225, 15), ('Ermida', posto, -110, -235, 15),
           ('Torre do Leste', posto, 255, -90, 15), ('Torre do Oeste', posto, -258, 95, 15)]
for nome, faz, x, z, r in LUGARES:
    areas.append({'name': nome, 'center_xz': [x, z], 'radius_m': r})
    livres.append((x, z, r + (5 if faz is posto else 1)))
    faz(x, z, R.uniform(-30, 30))

# Trilhas: cada lugar liga aos dois mais próximos, com uma curva no meio.
paths, feitos = [], set()
for i, a in enumerate(LUGARES):
    perto = sorted(range(len(LUGARES)), key=lambda j: math.dist(a[2:4], LUGARES[j][2:4]))[1:4]
    for j in perto:
        if (min(i, j), max(i, j)) in feitos:
            continue
        feitos.add((min(i, j), max(i, j)))
        b = LUGARES[j]
        d = math.dist(a[2:4], b[2:4]); ux, uz = (b[2] - a[2]) / d, (b[3] - a[3]) / d
        p = [[a[2] + ux * a[4] * .8, a[3] + uz * a[4] * .8], None, [b[2] - ux * b[4] * .8, b[3] - uz * b[4] * .8]]
        k = R.uniform(-.12, .12) * d
        p[1] = [(p[0][0] + p[2][0]) / 2 - uz * k, (p[0][1] + p[2][1]) / 2 + ux * k]
        paths.append([[round(v, 1) for v in q] for q in p])


def dist_seg(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz)))
    return math.hypot(x - a[0] - t * dx, z - a[1] - t * dz)


def perto_caminho(x, z, r):
    return any(dist_seg(x, z, p[i], p[i + 1]) < r for p in paths for i in range(2))


trilhas = [(*[a + (b - a) * k / 12 for a, b in zip(p[i], p[i + 1])], 1.6) for p in paths for i in range(2) for k in range(13)]
COISAS = {fortaleza: (8, ['caixotes', 'tenda', 'carroca', 'banca', 'feno', 'fogueira', 'tonel', 'bau']), vila: (9, ['banca', 'poco', 'carroca', 'tonel', 'feno', 'fogueira']),
          anel: (4, ['obelisco', 'entulho', 'coluna', 'bau']), acampamento: (9, ['tenda', 'tenda', 'fogueira', 'carroca', 'caixotes', 'feno']), templo: (6, ['obelisco', 'coluna', 'lapide', 'bau'])}
for nome, faz, x, z, r in LUGARES:
    if faz in COISAS:
        encher(mods, loot, m, x, z, r - 3, *COISAS[faz], R, trilhas)
plat, aguas = cenas(T, 54, mods, loot, m, l, local, recinto, livres, [(x, z, r) for _, _, x, z, r in LUGARES], perto_caminho, natural(23, 4.2, 120), R)

spawns = []
for k in range(24):
    for tent in range(200):
        a = k * math.tau / 24 + R.uniform(-.1, .1)
        r = R.uniform(150, 262)
        x, z = round(math.cos(a) * r, 1), round(math.sin(a) * r, 1)
        if all(math.hypot(x - c[0], z - c[1]) > c[2] + 4 for c in livres):
            break
    spawns.append([x, z])
    g = R.uniform(0, math.tau)
    for passo in range(12):
        lx, lz = x + math.cos(g + passo) * 9, z + math.sin(g + passo) * 9
        if all(math.hypot(lx - c[0], lz - c[1]) > c[2] + 2 for c in livres):
            break
    l(lx, lz, 'armas' if k % 2 else 'comum')
    livres += [(x, z, 3.5), (lx, lz, 2.5)]

postos, grade = [], {}


def cabe(x, z, r):
    if max(abs(x), abs(z)) > T / 2 - 3 or any(dist_seg(x, z, p[i], p[i + 1]) < r + 2.2 for p in paths for i in range(2)):
        return False
    if any(math.hypot(x - c[0], z - c[1]) < c[2] + r for c in livres):
        return False
    gx, gz = int(x // 8), int(z // 8)
    return all(math.hypot(x - p[0], z - p[1]) > r + p[2] for i in (-1, 0, 1) for j in (-1, 0, 1) for p in grade.get((gx + i, gz + j), ()))


bosques = [(R.uniform(-270, 270), R.uniform(-270, 270), R.uniform(16, 30)) for _ in range(42)]
for _ in range(40000):
    if len(postos) >= 2050:
        break
    if R.random() < .75:
        b = R.choice(bosques)
        x, z = R.gauss(b[0], b[2] * .6), R.gauss(b[1], b[2] * .6)
    else:
        x, z = R.uniform(-296, 296), R.uniform(-296, 296)
    q = R.random()
    nome, r = ('arvore_a', 1.9) if q < .22 else ('arvore_b', 1.9) if q < .4 else ('pinheiro', 1.5) if q < .66 else ('pedra_a', 2.0) if q < .76 else ('pedra_b', 3.2) if q < .82 else ('arbusto', .8) if q < .93 else ('pedra_c', .8)
    if cabe(x, z, r):
        m(nome, x, z, R.uniform(0, 360), R.uniform(.85, 1.4) if 'pedra' not in nome else R.uniform(.8, 1.2))
        postos.append((x, z, r))
        grade.setdefault((int(x // 8), int(z // 8)), []).append((x, z, r))

POR_TIPO = {fortaleza: 7, vila: -1, anel: -4.5, acampamento: 4, templo: 5, posto: 3}
ALTURAS = [(x, z, r + 2, POR_TIPO[faz] + (1.5 if 'Alta' in nome or 'Torre' in nome else 0)) for nome, faz, x, z, r in LUGARES] + plat
terreno = relevo(T, conciliar(ALTURAS, T / 150), 23, 4.2, 120, 24)

d = json.loads(P.read_text(encoding='utf-8'))
mapa = {'id': 'map.vastidao', 'name': 'Vastidão', 'size_m': T, 'floor': 'grama', 'border': 'montanha', 'zone': 'zone.vasta', 'spawns': spawns, 'cover': [],
        'terrain': terreno, 'water': por_agua(terreno, aguas, plat), 'modules': mods, 'loot_points': loot, 'areas': areas, 'paths': paths}
mapa['weather'] = next((x['weather'] for x in d['maps'] if x['id'] == 'map.vastidao' and 'weather' in x), {'base': 'weather.limpo'})
d['maps'] = [x for x in d['maps'] if x['id'] != 'map.vastidao'] + [mapa]
zona = {'id': 'zone.vasta', 'name': 'Vasta', 'phases': [{'wait_s': a, 'shrink_s': b, 'radius_m': c, 'dps': e} for a, b, c, e in
        [(80, 60, 190, 2), (50, 45, 105, 3), (40, 35, 52, 5), (30, 25, 22, 8), (25, 20, 8, 12), (20, 15, 0, 20)]]}
d['zones'] = [x for x in d['zones'] if x['id'] != 'zone.vasta'] + [zona]
gravar(P, d)
print(len(mods), 'módulos,', len(loot), 'pontos de loot,', len(spawns), 'inícios,', len(paths), 'trilhas')
