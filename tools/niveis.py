"""Relevo e andares para os geradores de mapa: colinas, platôs, telhados e escadas."""
import json, math, random, re
from pathlib import Path

INCLINACAO = .46  # subida por metro; acima de ~1,0 ninguém anda


def natural(semente, ondas=2.6, onda_m=70.0):
    """Altura do terreno antes dos platôs."""
    R = random.Random(semente)
    comp = []
    for f, a in [(1, 1), (1.9, .5), (3.3, .22)]:
        for _ in range(3):
            g = R.uniform(0, math.tau)
            comp.append((math.cos(g) * math.tau * f / onda_m, math.sin(g) * math.tau * f / onda_m, R.uniform(0, math.tau), a / 2.2))
    return lambda x, z: ondas * sum(a * math.sin(x * fx + z * fz + c) for fx, fz, c, a in comp)


def relevo(T, plataos, semente, ondas=2.6, onda_m=70.0, margem=16.0, n=151):
    """Grade de n × n. plataos: (x, z, raio plano, altura). Borda em zero."""
    passo = T / (n - 1)
    bruto = natural(semente, ondas, onda_m)

    for i, a in enumerate(plataos):
        for b in plataos[i + 1:]:
            folga = math.hypot(a[0] - b[0], a[1] - b[1]) - a[2] - b[2] - 4 * passo
            assert abs(a[3] - b[3]) <= INCLINACAO * max(folga, 0) + 1e-6, ('platôs perto demais', a, b)
    h, fixo = [0.0] * (n * n), [False] * (n * n)
    for j in range(n):
        for i in range(n):
            x, z = -T / 2 + i * passo, -T / 2 + j * passo
            d = max(0.0, min(T / 2 - abs(x), T / 2 - abs(z)) - margem * .25) * INCLINACAO * .7
            baixo, alto = -d, d
            for px, pz, r, a in plataos:
                q = math.hypot(x - px, z - pz) - r - 2 * passo
                if q <= 0:
                    fixo[j * n + i] = True
                    baixo = alto = a
                    break
                baixo, alto = max(baixo, a - INCLINACAO * q), min(alto, a + INCLINACAO * q)
            h[j * n + i] = min(max(bruto(x, z), baixo), alto)
    for _ in range(3):  # tira as quinas
        v = h[:]
        for j in range(1, n - 1):
            for i in range(1, n - 1):
                p = j * n + i
                if not fixo[p]:
                    h[p] = sum(v[p + dj * n + di] for dj in (-1, 0, 1) for di in (-1, 0, 1)) / 9
    return {'origin_xz': [-T / 2, -T / 2], 'step_m': passo, 'size': n, 'heights': [round(min(max(v, -6), 10), 2) for v in h]}


def conciliar(plataos, passo):
    """Aproxima as alturas de platôs vizinhos até a encosta entre eles ficar andável."""
    ps = [list(p) for p in plataos]
    for _ in range(300):
        for i, a in enumerate(ps):
            for b in ps[i + 1:]:
                pode = INCLINACAO * max(math.hypot(a[0] - b[0], a[1] - b[1]) - a[2] - b[2] - 4 * passo, 0) * .98
                sobra = abs(a[3] - b[3]) - pode
                if sobra > 0:
                    s = math.copysign(sobra / 2, a[3] - b[3])
                    a[3] -= s
                    b[3] += s
    return [(x, z, r, round(h, 3)) for x, z, r, h in ps]


def telhado(m, L, nx, nz, g, sem=(), y=4):
    """Piso de nx × nz módulos por cima das paredes."""
    for i in range(nx):
        for k in range(nz):
            if (i, k) not in sem:
                m('piso', *L(-nx * 2 + 2 + 4 * i, -nz * 2 + 2 + 4 * k), g, y=y)


def escada_fora(mods, m, L, nx, nz, g, lado, k):
    """Escada de 4 m de altura encostada por fora, no módulo k do lado (0 norte, 1 leste, 2 sul, 3 oeste)."""
    n = (nx, nz, nx, nz)[lado]
    o, dx, dz = -n * 2 + 2 + 4 * k, nx * 2 + 4.5, nz * 2 + 4.5
    x, z, r = [(o, -dz, 180), (dx, o, 90), (o, dz, 0), (-dx, o, 270)][lado]
    # A parede onde ela encosta tem de existir e ser inteira, senão sobra um vão no alto.
    px, pz = L(*[(o, -nz * 2), (nx * 2, o), (o, nz * 2), (-nx * 2, o)][lado])
    mods[:] = [q for q in mods if not (q['module'].startswith('module.muro') and math.dist(q['pos_xz'], (px, pz)) < .5)]
    m('muro', px, pz, g + r)
    m('escada_alta', *L(x, z), g + r)


def estrado(m, L, g, nx, nz, cx=0, cz=0, escadas=()):
    """Bloco de 2 m de altura com escadas em (lado, deslocamento)."""
    for i in range(nx):
        for k in range(nz):
            m('terraco', *L(cx - nx * 2 + 2 + 4 * i, cz - nz * 2 + 2 + 4 * k), g)
    for lado, o in escadas:
        dx, dz = nx * 2 + 2, nz * 2 + 2
        x, z, r = [(o, -dz, 180), (dx, o, 90), (o, dz, 0), (-dx, o, 270)][lado]
        m('escada', *L(cx + x, cz + z), g + r)


def torreao(m, L, g):
    """Segundo andar do recinto 4 × 4, com a escada por dentro, junto à parede oeste."""
    telhado(m, L, 4, 4, g, {(0, 1), (0, 2)})
    m('escada_alta', *L(-6, 0), g + 180)
    for x, z, r in [(2, -7.6, 0), (7.6, 2, 90), (-2, 7.6, 0)]:
        m('barricada', *L(x, z), g + r, y=4)


# ---- mobília, cenas pequenas e preenchimento
CAIXAS = {m['id'][7:]: m['boxes'] for m in json.loads((Path(__file__).resolve().parent.parent / 'data' / 'catalogo.json').read_text(encoding='utf-8'))['modules']}


def mobiliar(mods, loot, m, L, nx, nz, g, portas, R, quantos=2):
    """Móveis nos cantos sem porta ao lado, longe do loot e do que já está lá."""
    o, ex, ez = L(0, 0), L(1, 0), L(0, 1)
    ux, uz = (ex[0] - o[0], ex[1] - o[1]), (ez[0] - o[0], ez[1] - o[1])

    def dentro(p):
        dx, dz = p[0] - o[0], p[1] - o[1]
        return dx * ux[0] + dz * ux[1], dx * uz[0] + dz * uz[1]

    obst = [(*dentro(p['pos_xz']), .6) for p in loot if not p.get('y_m')] + [(*dentro(k['pos_xz']), 2.0) for k in mods if k['module'] == 'module.caixas']
    obst = [q for q in obst if abs(q[0]) < 8 and abs(q[1]) < 8]
    cantos = [(sx, sz) for sx in (-1, 1) for sz in (-1, 1)]
    R.shuffle(cantos)
    moveis = [('cama', 1.3, 1.5), ('mesa', 1.05, 2), ('bau', .85, .7), ('caixotes', 1.05, 1.1), ('tonel', 1.75, 1)]
    R.shuffle(moveis)
    for sx, sz in cantos:
        kx, kz = 0 if sx < 0 else nx - 1, 0 if sz < 0 else nz - 1
        if quantos <= 0 or (0 if sz < 0 else 2, kx) in portas or (1 if sx > 0 else 3, kz) in portas:
            continue
        for mv in moveis:
            x, z = sx * (nx * 2 - .55 - mv[1]), sz * (nz * 2 - .55 - mv[2])
            if all(abs(q[0] - x) > mv[1] + q[2] or abs(q[1] - z) > mv[2] + q[2] for q in obst):
                m(mv[0], *L(x, z), g + (180 if sz > 0 else 0))
                obst.append((x, z, max(mv[1:]) + .9))
                moveis.remove(mv)
                quantos -= 1
                break


def folga_de(mods, x, z):
    """Distância de um ponto à caixa mais próxima ao nível do chão."""
    d = 99.0
    for k in mods:
        dx, dz = x - k['pos_xz'][0], z - k['pos_xz'][1]
        if abs(dx) > 14 or abs(dz) > 14:
            continue
        a, e = math.radians(k['rot_deg']), k.get('scale', 1)
        lx, lz = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
        for b in CAIXAS[k['module'][7:]]:
            c, t = b['center_xyz'], b['size_xyz']
            if (c[1] - t[1] / 2) * e + k.get('y_m', 0) < 1.9:
                d = min(d, math.hypot(max(abs(lx - c[0] * e) - t[0] * e / 2, 0), max(abs(lz - c[2] * e) - t[2] * e / 2, 0)))
    return d


def encher(mods, loot, m, cx, cz, raio, n, nomes, R, evitar=(), passagem=1.5, quadrado=False, giro=None):
    """Espalha n peças num lugar, sempre deixando passagem para andar em volta."""
    postas = 0
    for _ in range(n * 60):
        if postas >= n:
            break
        nome = nomes[postas % len(nomes)]
        r = max(math.hypot(b['size_xyz'][0], b['size_xyz'][2]) / 2 for b in CAIXAS[nome])
        if quadrado:
            x, z = cx + R.uniform(-raio, raio), cz + R.uniform(-raio, raio)
        else:
            a, q = R.uniform(0, math.tau), raio * math.sqrt(R.random())
            x, z = cx + math.cos(a) * q, cz + math.sin(a) * q
        if any(math.hypot(x - p['pos_xz'][0], z - p['pos_xz'][1]) < r + .9 for p in loot if not p.get('y_m')):
            continue
        if any(math.hypot(x - p[0], z - p[1]) < r + p[2] for p in evitar) or folga_de(mods, x, z) < r + passagem:
            continue
        m(nome, x, z, R.uniform(0, 360) if giro is None else giro * R.randrange(int(360 / giro)))
        postas += 1
    return postas


def fazenda(m, l, L, g, R, casa):
    p = {(2, 1), (1, 0)}
    H = casa(*L(-6, -6), 2, 2, g, p)
    m('telhado', *L(-6, -6), g, y=4)
    l(*H(0, 0), 'comum')
    for x in (5, 9):
        m('cerca', *L(x, -8.3), g)
        for z in (-6, -2):
            m('trigo', *L(x, z), g)
    for z in (-6, -2):
        m('cerca', *L(11.3, z), g + 90)
    m('feno', *L(-2, 6), g + 20); m('feno', *L(1, 8), g + 80); m('carroca', *L(6, 6), g + 40); m('poco', *L(-8, 5), g)
    l(*L(8, 2.5), 'suprimentos')
    return H, p


def vigia(m, l, L, g, R, casa):
    m('torre', *L(0, -3), g); m('escada_alta', *L(0, 3), g)
    m('fogueira', *L(6, 3), g); m('tenda', *L(6, -3), g + 200); m('caixotes', *L(-5.5, -4), g + 15); m('barricada', *L(-6, 4), g + 80)
    l(*L(0, -3), 'armas', 4); l(*L(-4, 1), 'comum')


def cemiterio(m, l, L, g, R, casa):
    for x in (-5, -2.5, 0, 2.5, 5):
        for z in (-4.5, -1):
            if R.random() < .85:
                m('lapide', *L(x, z), g + R.uniform(-9, 9))
    m('obelisco', *L(0, 5), g)
    for x in (-4, 0, 4):
        m('cerca', *L(x, -7.5), g)
    for x in (-7.3, 7.3):
        m('cerca', *L(x, -5), g + 90); m('cerca', *L(x, -1), g + 90); m('pilar', *L(x, 5.5), g)
    l(*L(3.8, 3), 'suprimentos')


def feira(m, l, L, g, R, casa):
    for x, z, r in ((-6, -2, 90), (6, -2, 270), (-3, -7, 0), (3, -7, 0)):
        m('banca', *L(x, z), g + r)
    m('poco', *L(0, 0), g); m('carroca', *L(6, 5), g + 50); m('tonel', *L(-6, 5), g + 20); m('carga', *L(0, 8), g)
    l(*L(0, -3.8), 'comum'); l(*L(2.5, 4), 'suprimentos')


def lenhadores(m, l, L, g, R, casa):
    m('tronco', *L(-3, -4), g + 8); m('tronco', *L(-3, -6.4), g - 4); m('tronco', *L(3.5, -6), g + 70)
    m('tenda', *L(6, 1), g + 200); m('fogueira', *L(0, 1), g); m('caixotes', *L(-6, 2), g); m('feno', *L(4.5, 6.5), g + 30)
    l(*L(0, 4), 'comum'); l(*L(2, -2.8), 'armas')


def lago(m, l, L, g, R, casa):
    m('pedra_a', *L(3.5, 2.5), g); m('pedra_c', *L(-2, 3), g); m('tronco', *L(-5, -3), g + 35); m('pedra_a', *L(-6, 5), g + 70); m('pedra_c', *L(5, -5), g)
    l(*L(0, -1), 'armas')


def circulo(m, l, L, g, R, casa):
    m('obelisco', *L(0, 0), g)
    for k in range(8):
        a = k * math.tau / 8 + .2
        if R.random() < .85:
            m('coluna' if k % 2 else 'pedra_a', *L(math.cos(a) * 6.5, math.sin(a) * 6.5), g + k * 45)
    l(*L(3, 0), 'armas')


def caravana(m, l, L, g, R, casa):
    m('carroca', *L(-4, -3), g + 20); m('carroca', *L(3.5, -2.5), g - 35); m('caixotes', *L(-1, 4.5), g + 30); m('barricada', *L(0, -6.8), g)
    m('feno', *L(6, 3), g); m('fogueira', *L(-5, 3), g); m('carga', *L(3, 6.5), g + 12)
    l(*L(0, 0), 'comum'); l(*L(3, 2.5), 'suprimentos')


def ruina(m, l, L, g, R, casa):
    p = {(2, 1), (1, 0)}
    H = casa(*L(0, 0), 3, 2, g, p, .2, .4, .25)
    m('entulho', *H(0, -1.6), g + 5); m('tronco', *L(0, 8), g + 12); m('estandarte', *L(9, 5), g)
    l(*H(3, 2), 'armas'); l(*H(-4, 2.2), 'comum')


CENAS = [(feira, 10.5), (vigia, 10), (lago, 9), (fazenda, 13.5), (caravana, 9), (cemiterio, 10), (lenhadores, 9), (ruina, 10), (circulo, 8.5)]


def cenas(T, n, mods, loot, m, l, local, casa, livres, lugares, perto_caminho, nat, R, lista=None, passo=None):
    """Distribui n cenas entre os lugares grandes. Devolve os platôs e os lagos."""
    lista, passo = lista or CENAS, passo or T / 150
    plat, aguas, ocup = [], [], [(x, z, r + 2) for x, z, r in lugares]
    for i in range(n):
        faz, r = lista[i % len(lista)]
        melhor = None
        for _ in range(900):
            x, z = R.uniform(-T / 2 + r + 8, T / 2 - r - 8), R.uniform(-T / 2 + r + 8, T / 2 - r - 8)
            espaco = min(math.hypot(x - o[0], z - o[1]) - o[2] - r for o in ocup)
            if espaco > 4 * passo + 4 and not perto_caminho(x, z, r + 2.5) and (melhor is None or espaco < melhor[0]):
                melhor = (espaco, x, z)
                if R.random() < .04:
                    break
        if melhor is None:
            continue
        _, x, z = melhor
        g = R.uniform(0, 360)
        borda = [nat(x + math.cos(k) * (r + 2 * passo + 4), z + math.sin(k) * (r + 2 * passo + 4)) for k in range(7)]
        h = max(min(borda) - 1.5, -5.5) if faz is lago else max(min(nat(x, z), 8), -5)
        L = local(x, z, g)
        feito = faz(m, l, L, g, R, casa)
        if feito:
            mobiliar(mods, loot, m, feito[0], 2, 2, g, feito[1], R)
        plat.append((x, z, r, h))
        ocup.append((x, z, r))
        livres.append((x, z, r + (2 * passo + 3 if faz is lago else 1)))
        if faz is lago:
            aguas.append((x, z, r + 2 * passo + 2))
    return plat, aguas


def por_agua(terreno, aguas, plat):
    """Nível da água de cada lago: 35 cm acima do fundo, e o disco cortado onde a margem já subiu."""
    n, p, (ox, oz) = terreno['size'], terreno['step_m'], terreno['origin_xz']

    def alt(x, z):
        i, j = (x - ox) / p, (z - oz) / p
        a, b = max(0, min(int(i), n - 2)), max(0, min(int(j), n - 2))
        u, v = i - a, j - b
        H = lambda q, w: terreno['heights'][w * n + q]
        return (H(a, b) * (1 - u) + H(a + 1, b) * u) * (1 - v) + (H(a, b + 1) * (1 - u) + H(a + 1, b + 1) * u) * v

    r = []
    for x, z, raio in aguas:
        nivel = alt(x, z) + .35
        while raio > 4 and min(alt(x + math.cos(k / 8) * raio, z + math.sin(k / 8) * raio) for k in range(51)) < nivel:
            raio += .5
            if raio > 30:
                break
        if raio <= 30:
            r.append({'center_xz': [round(x, 2), round(z, 2)], 'radius_m': round(raio, 1), 'level_m': round(nivel, 2)})
    return r


def gravar(caminho, d):
    txt = json.dumps(d, ensure_ascii=False, indent=1)
    # listas só de números numa linha, para o arquivo continuar legível
    txt = re.sub(r'\[\s+(-?[\d.]+(?:,\s+-?[\d.]+)*)\s+\]', lambda k: '[' + re.sub(r'\s+', ' ', k.group(1)) + ']', txt)
    caminho.write_text(txt, encoding='utf-8')
