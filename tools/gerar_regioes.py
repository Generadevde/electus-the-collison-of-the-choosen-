"""Gera data/regioes/: uma região explorável por célula do mundo e uma arena de luta por bioma.
Lê data/mundo.json (tools/dados_mundo.py). Uso: python3 tools/gerar_regioes.py"""
import json, math, random
from pathlib import Path
from niveis import *
from niveis import natural

RAIZ = Path(__file__).resolve().parent.parent
MUNDO = json.loads((RAIZ / 'data' / 'mundo.json').read_text(encoding='utf-8'))
T, N = 220, 89
PASSO = T / (N - 1)

# bioma -> chão, céu, mistura da natureza (nome, raio, peso), quantidade, cenas pequenas
A, B, P = ('arvore_a', 1.9), ('arvore_b', 1.9), ('pinheiro', 1.5)
PA, PB, PC, AR = ('pedra_a', 2.0), ('pedra_b', 3.2), ('pedra_c', .8), ('arbusto', .8)
BIOMA = {
    'campo': (dict(grass_a='#4d6e24', grass_b='#6e8733', soil='#94734d', foliage='#ffffff', grass=1), [(A, 4), (B, 4), (P, 2), (PA, 1), (AR, 3), (PC, 1)], 260, [feira, lago, fazenda, lenhadores, caravana]),
    'neve': (dict(grass_a='#c3d0da', grass_b='#e2eaf1', soil='#9aa3ab', foliage='#cfe0ea', hills='#a9bccb', water='#9fd3ea', grass=.15), [(P, 9), (PA, 2), (PB, 1), (PC, 1)], 250, [lago, lenhadores, vigia, circulo, lago]),
    'planalto': (dict(grass_a='#76907a', grass_b='#a3b48f', soil='#a39a86', foliage='#d3e6c8', hills='#7f9a94', grass=.7), [(P, 2), (B, 2), (PA, 3), (PB, 2), (PC, 2), (AR, 2)], 170, [vigia, circulo, ruina, lago, vigia]),
    'tempestade': (dict(grass_a='#3f4552', grass_b='#565d6b', soil='#6b6670', foliage='#8d92b4', hills='#3d4158', water='#4b5a86', grass=.4, sky=dict(sky_top='#39405e', sky_horizon='#7d7f9e', fog='#6f7391', sun='#c9ccff')), [(P, 4), (PA, 3), (PB, 2), (PC, 2)], 190, [ruina, vigia, circulo, lago, ruina]),
    'santuario': (dict(grass_a='#93924a', grass_b='#c0ad5c', soil='#d3c5a0', foliage='#f3dc8e', hills='#b3a878', grass=.8, sky=dict(sky_horizon='#f6dfb0', fog='#ecdcb4', sun='#ffe7b0')), [(A, 4), (B, 4), (AR, 3), (PC, 1)], 190, [circulo, cemiterio, lago, circulo, feira]),
    'vulcao': (dict(grass_a='#2d2524', grass_b='#453735', soil='#63483c', foliage='#5d4440', hills='#3a2826', water='#ff5a14', glow=2.2, grass=0, sky=dict(sky_top='#4a3038', sky_horizon='#c8714a', fog='#8c5442', sun='#ffb27a', ambient='#b58a7c')), [(PA, 5), (PB, 4), (PC, 4), (P, 1)], 190, [lago, ruina, lago, circulo, lago]),
    'deserto': (dict(grass_a='#c79f5e', grass_b='#dcbb7c', soil='#b48a52', foliage='#c9b878', hills='#c29a64', grass=.03, sky=dict(sky_horizon='#f0d8a8', fog='#e4c896', sun='#ffe2a8')), [(PA, 4), (PB, 3), (PC, 4), (AR, 2)], 130, [caravana, ruina, lago, cemiterio, caravana]),
    'pantano': (dict(grass_a='#39402e', grass_b='#4d5238', soil='#4f4436', foliage='#8e86a6', hills='#3f4050', water='#3d5a3a', grass=.9, sky=dict(sky_top='#4b4a66', sky_horizon='#8a8798', fog='#7b7a86', sun='#d4cbe6')), [(A, 4), (B, 3), (P, 2), (AR, 4), (PC, 1)], 270, [lago, lago, cemiterio, lago, lenhadores])}


def local(cx, cz, rot):
    a = math.radians(rot)
    c, s = math.cos(a), math.sin(a)
    return lambda x, z: (cx + x * c + z * s, cz - x * s + z * c)


class Terra:
    def __init__(self, semente):
        self.R = random.Random(semente)
        self.mods, self.loot, self.areas, self.pontos, self.plat, self.livres = [], [], [], [], [], []

    def m(self, nome, x, z, rot=0, esc=None, y=0):
        d = {'module': 'module.' + nome, 'pos_xz': [round(x, 2), round(z, 2)], 'rot_deg': round(rot % 360, 1)}
        if esc:
            d['scale'] = round(esc, 2)
        if y:
            d['y_m'] = y
        self.mods.append(d)

    def l(self, x, z, t='comum', y=0):
        self.loot.append({'pos_xz': [round(x, 2), round(z, 2)], 'table': 'loot.' + t, **({'y_m': y} if y else {})})

    def ponto(self, tipo, x, z, olha):
        """Onde alguém espera o jogador; olha = direção (x, z)."""
        self.pontos.append({'kind': tipo, 'pos': [round(x, 2), round(z, 2)], 'face': round(math.degrees(math.atan2(-olha[0], -olha[1])), 1)})
        self.l(x, z)  # só para nada ocupar o lugar; some no fim

    def area(self, nome, x, z, r, h):
        self.areas.append({'name': nome, 'center_xz': [round(x, 2), round(z, 2)], 'radius_m': r})
        self.plat.append((x, z, r + 2, h))
        self.livres.append((x, z, r))

    def recinto(self, cx, cz, nx, nz, rot, portas, janelas=.25, quebra=.2, some=0.0):
        L, R = local(cx, cz, rot), self.R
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
                self.m(tipo, *L(x, z), g + rot)
        for sx in (-1, 1):
            for sz in (-1, 1):
                self.m('pilar', *L(sx * w / 2, sz * h / 2), rot)
        return L


def casa(t, x, z, g, nx=2, nz=2):
    """Casa inteira, com a porta no lado sul dela."""
    porta = {(2, nx // 2)}
    L = t.recinto(x, z, nx, nz, g, porta, .35, 0)
    if (nx, nz) == (2, 2):
        t.m('telhado', *L(0, 0), g, y=4)
    else:
        telhado(t.m, L, nx, nz, g)
    mobiliar(t.mods, t.loot, t.m, L, nx, nz, g, porta, t.R)
    return L


def cidade(t, x, z, nome):
    R, r = t.R, 35
    t.area(nome, x, z, r, R.uniform(-1, 2))
    servicos = ['mercado', 'laboratorio', 'ferreiro', 'taverna', 'missoes', 'salao', None]
    fase = R.uniform(0, math.tau)
    R.shuffle(servicos)
    for k, s in enumerate(servicos):
        a = fase + k * math.tau / 7 + R.uniform(-.05, .05)
        nx = nz = 2
        if s in ('taverna', 'salao'):
            nx = nz = 3
        d = 25 + (2 if nx == 3 else R.uniform(-1, 2))
        dx, dz = math.cos(a), math.sin(a)
        g = math.degrees(math.atan2(-dx, -dz))
        L = casa(t, x + dx * d, z + dz * d, g, nx, nz)
        if s == 'mercado':
            t.m('banca', *L(3.6, nz * 2 + 3), g); t.m('banca', *L(-3.6, nz * 2 + 3), g)
        if s == 'ferreiro':
            t.m('fogueira', *L(-3.4, nz * 2 + 2.6), g); t.m('tonel', *L(4, nz * 2 + 2.4), g)
        if s == 'laboratorio':
            t.m('obelisco', *L(4, nz * 2 + 2.6), g)
        if s == 'missoes':
            t.m('estandarte', *L(1.6, nz * 2 + 1.2), g)
        if s:
            t.ponto(s, *L(0, nz * 2 + 3), (-dx, -dz))
    t.m('poco', x, z)
    for k in range(6):
        a = fase + (k + .5) * math.tau / 6
        t.m('tocha', x + math.cos(a) * 12, z + math.sin(a) * 12, 0)
    for k in range(3):
        a = fase + (k + .25) * math.tau / 3
        t.ponto('morador', x + math.cos(a) * 6.5, z + math.sin(a) * 6.5, (-math.cos(a), -math.sin(a)))
    encher(t.mods, t.loot, t.m, x, z, 16, 8, ['banca', 'feno', 'carroca', 'banca', 'barris', 'caixotes'], R, [(x, z, 8)], 1.8)
    encher(t.mods, t.loot, t.m, x, z, r - 2, 14, ['tonel', 'caixotes', 'cerca', 'feno', 'barril', 'carga', 'mesa'], R, [(x, z, 12)], 1.5)


def estadio(t, x, z, nome):
    R = t.R
    t.area('Estádio', x, z, 27, R.uniform(-3, -1))
    c = math.atan2(-z, -x) if (x or z) else 0
    for k in range(20):
        a = c + k * math.tau / 20
        px, pz = x + math.cos(a) * 23, z + math.sin(a) * 23
        if k % 10 == 0:
            for s in (-1, 1):
                b = a + s * .13
                t.m('estandarte', x + math.cos(b) * 24.5, z + math.sin(b) * 24.5, 90 - math.degrees(b))
            continue
        t.m('pilar' if k % 2 else 'muro_meio', px, pz, 90 - math.degrees(a))
    for k in range(6):
        a = c + (k + .5) * math.tau / 6
        estrado(t.m, local(x + math.cos(a) * 17, z + math.sin(a) * 17, 90 - math.degrees(a)), 90 - math.degrees(a), 2, 1)
    t.ponto('estadio', x + math.cos(c) * 21, z + math.sin(c) * 21, (math.cos(c), math.sin(c)))


def acampamento(t, x, z, nome):
    t.area('Acampamento', x, z, 17, t.R.uniform(-1, 3))
    t.m('fogueira', x, z)
    for k in range(5):
        a = k * math.tau / 5 + .4
        t.m('tenda', x + math.cos(a) * 9, z + math.sin(a) * 9, math.degrees(math.atan2(-math.cos(a), -math.sin(a))))
    t.ponto('acampamento', x + 2.6, z + .6, (1, .2))
    encher(t.mods, t.loot, t.m, x, z, 15, 7, ['carroca', 'caixotes', 'feno', 'barris', 'mesa', 'tronco'], t.R, [(x, z, 4)])


def laboratorio(t, x, z, nome):
    t.area('Laboratório', x, z, 18, t.R.uniform(1, 4))
    g = math.degrees(math.atan2(-x, -z)) if (x or z) else 0
    L = casa(t, x, z, g, 3, 3)
    estrado(t.m, L, g, 1, 1, 0, -11, [(1, 0)])
    for k in range(6):
        a = k * math.tau / 6 + .3
        px, pz = L(math.cos(a) * 14, math.sin(a) * 14)
        if folga_de(t.mods, px, pz) > 2.5:
            t.m('obelisco', px, pz, k * 60)
    t.ponto('laboratorio', *L(0, 9), L(0, 1) if False else (math.sin(math.radians(g)), math.cos(math.radians(g))))


def covil(t, x, z, nome):
    R = t.R
    t.area('Covil', x, z, 20, R.uniform(-4, 4))
    c = math.atan2(-z, -x) if (x or z) else 0
    for k in range(14):
        a = c + k * math.tau / 14
        if k in (0, 1, 13):
            continue
        t.m('pedra_b', x + math.cos(a) * 17, z + math.sin(a) * 17, R.uniform(0, 360), R.uniform(1, 1.35))
    for k in range(5):
        a = c + math.pi + (k - 2) * .5
        t.m('lapide', x + math.cos(a) * 10, z + math.sin(a) * 10, 90 - math.degrees(a))
    for s in (-1, 1):
        t.m('obelisco', x + math.cos(c + s * 1.3) * 10, z + math.sin(c + s * 1.3) * 10)
    t.ponto('covil', x, z, (math.cos(c), math.sin(c)))


def ruinas(t, x, z, nome):
    R = t.R
    t.area('Ruínas', x, z, 20, R.uniform(-1, 4))
    g = R.uniform(0, 360)
    L = t.recinto(x, z, 4, 3, g, {(0, 1), (2, 2), (1, 1)}, .2, .4, .25)
    t.m('entulho', *L(12, 0), g + 80)
    for k in range(4):
        t.m('coluna' if k % 2 else 'pilar', *L(-12 + k * 8, 12), g)
    t.ponto('bando', *L(0, 0), (0, 1))
    encher(t.mods, t.loot, t.m, x, z, 17, 6, ['entulho', 'caixotes', 'coluna', 'bau', 'lapide'], R, [(x, z, 3)])


def bando(t, x, z):
    t.area('Esconderijo', x, z, 10, t.R.uniform(-1, 2))
    t.m('fogueira', x, z)
    t.m('tenda', x + 5, z + 4, 230); t.m('caixotes', x - 5, z + 4, 20); t.m('barricada', x, z - 7, 0)
    t.ponto('bando', x + 2.5, z - 1, (0, -1))


FAZ = {'cidade': cidade, 'estadio': estadio, 'acampamento': acampamento, 'laboratorio': laboratorio, 'covil': covil, 'ruinas': ruinas}


def dist_seg(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz)))
    return math.hypot(x - a[0] - t * dx, z - a[1] - t * dz)


def natureza(t, tam, mistura, quantas, caminhos):
    R, postos = t.R, []
    nomes, pesos = [q[0] for q in mistura], [q[1] for q in mistura]
    bosques = [(R.uniform(-.42, .42) * tam, R.uniform(-.42, .42) * tam, R.uniform(.05, .09) * tam) for _ in range(11)]
    for _ in range(quantas * 14):
        if len(postos) >= quantas:
            break
        if R.random() < .7:
            b = R.choice(bosques)
            x, z = R.gauss(b[0], b[2]), R.gauss(b[1], b[2])
        else:
            x, z = R.uniform(-.48, .48) * tam, R.uniform(-.48, .48) * tam
        nome, r = R.choices(nomes, pesos)[0]
        if max(abs(x), abs(z)) < tam / 2 - 3 and all(math.hypot(x - c[0], z - c[1]) > c[2] + r for c in t.livres) and all((x - p[0]) ** 2 + (z - p[1]) ** 2 > (r + p[2]) ** 2 for p in postos) \
                and not any(dist_seg(x, z, p[i], p[i + 1]) < r + 2.2 for p in caminhos for i in range(len(p) - 1)):
            t.m(nome, x, z, R.uniform(0, 360), R.uniform(.85, 1.35) if 'pedra' not in nome else R.uniform(.8, 1.2))
            postos.append((x, z, r))


def mapa(id_, nome, tam, t, bioma, terreno, agua, caminhos, inicios):
    return {'id': id_, 'name': nome, 'size_m': tam, 'floor': 'grama', 'border': 'montanha', 'spawns': inicios, 'cover': [], 'terrain': terreno, 'water': agua, 'modules': t.mods, 'loot_points': [],
            'areas': t.areas, 'paths': caminhos, 'weather': {'base': next(b['weather'] for b in MUNDO['biomes'] if b['id'] == bioma)}, 'ground': BIOMA[bioma][0]}


def vizinhas(c, r):
    k, l = r % 2, {tuple(x['pos']): x for x in MUNDO['cells']}
    for p, g in [((c - 1, r), 180), ((c + 1, r), 0), ((c - 1 + k, r - 1), 240), ((c + k, r - 1), 300), ((c - 1 + k, r + 1), 120), ((c + k, r + 1), 60)]:
        if p in l:
            yield l[p], math.radians(g)


def regiao(cel):
    c, r = cel['pos']
    semente = 100 + c * 31 + r * 977
    t = Terra(semente)
    R = t.R
    lugares = sorted(cel['places'], key=lambda p: p != 'cidade')
    centro = lugares[0]
    FAZ[centro](t, 0, 0, cel['name'])
    portas = []
    for v, g in vizinhas(c, r):
        e = (T / 2 - 11) / max(abs(math.cos(g)), abs(math.sin(g)))
        x, z = math.cos(g) * e, math.sin(g) * e
        portas.append({'to': v['pos'], 'pos': [round(x, 2), round(z, 2)]})
        t.livres.append((x, z, 7))
        t.plat.append((x, z, 5, 0))
        for s in (-1, 1):
            t.m('estandarte', x + math.cos(g + math.pi / 2) * 4 * s, z + math.sin(g + math.pi / 2) * 4 * s, 90 - math.degrees(g))
            t.m('tocha', x + math.cos(g + math.pi / 2) * 5.4 * s, z + math.sin(g + math.pi / 2) * 5.4 * s, 0)
    # os outros lugares e o esconderijo ficam num anel, longe das saídas e uns dos outros
    outros = lugares[1:] + (['esconderijo'] if 'ruinas' not in lugares else [])
    postos = []
    for o in outros:
        raio = {'estadio': 27, 'acampamento': 17, 'laboratorio': 18, 'covil': 20, 'ruinas': 20, 'esconderijo': 10}[o]
        melhor = (-1e9, 0, 0)
        for k in range(72):
            a = k * math.tau / 72
            for d in (62, 66, 70, 74):
                x, z = math.cos(a) * d, math.sin(a) * d
                if max(abs(x), abs(z)) + raio > T / 2 - 10:
                    continue
                f = min([math.hypot(x - p['pos'][0], z - p['pos'][1]) - raio - 8 for p in portas] + [math.hypot(x - p[0], z - p[1]) - raio - p[2] - 6 for p in postos] + [d - raio - t.areas[0]['radius_m'] - 6])
                melhor = max(melhor, (min(f, 12) + R.random(), x, z))
        assert melhor[0] > -4, (cel['name'], o, melhor)
        (bando(t, *melhor[1:]) if o == 'esconderijo' else FAZ[o](t, *melhor[1:], cel['name']))
        postos.append((*melhor[1:], raio))
    caminhos = []
    for p in [q['pos'] for q in portas] + [list(q[:2]) for q in postos]:
        d = math.hypot(*p)
        ini = 14 if centro in ('cidade', 'estadio', 'acampamento', 'covil') else 10
        u = (p[0] / d, p[1] / d)
        k = R.uniform(-9, 9)
        m1 = (u[0] * d * .6 - u[1] * k, u[1] * d * .6 + u[0] * k)
        caminhos.append([[round(u[0] * ini, 1), round(u[1] * ini, 1)], [round(m1[0], 1), round(m1[1], 1)], [round(p[0], 1), round(p[1], 1)]])
    perto = lambda x, z, q: any(dist_seg(x, z, p[i], p[i + 1]) < q for p in caminhos for i in range(len(p) - 1))
    lug = [(*a['center_xz'], a['radius_m']) for a in t.areas] + [(*p['pos'], 7) for p in portas]
    chao, mistura, quantas, lista = BIOMA[cel['biome']]
    tam = {feira: 10.5, vigia: 10, lago: 9, fazenda: 13.5, caravana: 9, cemiterio: 10, lenhadores: 9, ruina: 10, circulo: 8.5}
    pl, aguas = cenas(T, 5, t.mods, t.loot, t.m, t.l, local, t.recinto, t.livres, lug, perto, natural(semente), R, [(f, tam[f]) for f in lista], PASSO)
    natureza(t, T, mistura, quantas, caminhos)
    terreno = relevo(T, conciliar(t.plat + pl, PASSO), semente, n=N)
    # entradas: ao lado do centro e junto de cada saída
    inicios = []
    for p in [(t.pontos[0]['pos'][0] * .55, t.pontos[0]['pos'][1] * .55)] + [(q['pos'][0] * .93, q['pos'][1] * .93) for q in portas]:
        for k in range(900):
            x, z = p[0] + math.cos(k * 2.4) * .3 * math.sqrt(k), p[1] + math.sin(k * 2.4) * .3 * math.sqrt(k)
            if folga_de(t.mods, x, z) > 1.3 and all(math.hypot(x - q['pos'][0], z - q['pos'][1]) > 3.5 for q in t.pontos):
                break
        inicios.append([round(x, 2), round(z, 2)])
    for q in t.pontos:
        assert folga_de(t.mods, *q['pos']) > .55, (cel['name'], q)
    for q in portas:
        assert folga_de(t.mods, *q['pos']) > 1, (cel['name'], q)
    return {'map': mapa(f'map.regiao_{c}_{r}', cel['name'], T, t, cel['biome'], terreno, por_agua(terreno, aguas, pl), caminhos, inicios), 'points': t.pontos, 'gates': portas}


def arena(bioma, nome, k):
    """Arena de 60 m para desafios, torneios e chefes, com a cara do bioma."""
    t, tam, n = Terra(5000 + k), 60, 51
    t.area('Arena', 0, 0, 20, 0)
    t.livres = [(0, 0, 10), (0, -19, 4), (0, 19, 4)]
    fila = {'campo': 'muro_quebrado', 'neve': 'pedra_b', 'planalto': 'coluna', 'tempestade': 'obelisco', 'santuario': 'coluna', 'vulcao': 'pedra_b', 'deserto': 'muro_quebrado', 'pantano': 'tronco'}[bioma]
    for i in range(8):
        a = i * math.tau / 8 + math.tau / 16
        t.m(fila, math.cos(a) * 11.5, math.sin(a) * 11.5, 90 - math.degrees(a))
    for i in range(12):
        a = i * math.tau / 12
        t.m('tocha' if i % 3 == 0 else 'pilar' if i % 3 == 1 else 'estandarte', math.cos(a) * 23, math.sin(a) * 23, 90 - math.degrees(a))
    encher(t.mods, t.loot, t.m, 0, 0, 20, 6, ['entulho', 'caixotes', 'barris'] if bioma not in ('neve', 'vulcao', 'deserto') else ['pedra_a', 'entulho', 'pedra_a'], t.R, t.livres, 1.8)
    t.livres = [(0, 0, 23.5)]
    natureza(t, tam, BIOMA[bioma][1], 34, [])
    return {'map': mapa('map.luta_' + bioma, nome, tam, t, bioma, relevo(tam, [(0, 0, 23, 0)], 5000 + k, 1.6, 40, 6, n), [], [], [[0, -16], [0, 16]]), 'points': [], 'gates': []}


if __name__ == '__main__':
    pasta = RAIZ / 'data' / 'regioes'
    pasta.mkdir(exist_ok=True)
    for velho in pasta.glob('*.json'):
        velho.unlink()
    total = 0
    for cel in MUNDO['cells']:
        d = regiao(cel)
        total += len(d['map']['modules'])
        (pasta / f"{cel['pos'][0]}_{cel['pos'][1]}.json").write_text(json.dumps(d, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
    for k, b in enumerate(MUNDO['biomes']):
        (pasta / f"luta_{b['id']}.json").write_text(json.dumps(arena(b['id'], 'Arena — ' + b['name'], k), ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
    print(len(MUNDO['cells']), 'regiões,', total // len(MUNDO['cells']), 'peças em média')
