"""Relevo e andares para os geradores de mapa: colinas, platôs, telhados e escadas."""
import json, math, random, re

INCLINACAO = .46  # subida por metro; acima de ~1,0 ninguém anda


def relevo(T, plataos, semente, ondas=2.6, onda_m=70.0, margem=16.0):
    """Grade de 151 × 151. plataos: (x, z, raio plano, altura). Borda em zero."""
    n, passo = 151, T / 150
    R = random.Random(semente)
    comp = []
    for k, (f, a) in enumerate([(1, 1), (1.9, .5), (3.3, .22)]):
        for _ in range(3):
            g = R.uniform(0, math.tau)
            comp.append((math.cos(g) * math.tau * f / onda_m, math.sin(g) * math.tau * f / onda_m, R.uniform(0, math.tau), a / 2.2))

    def bruto(x, z):
        return ondas * sum(a * math.sin(x * fx + z * fz + c) for fx, fz, c, a in comp)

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


def gravar(caminho, d):
    txt = json.dumps(d, ensure_ascii=False, indent=1)
    # listas só de números numa linha, para o arquivo continuar legível
    txt = re.sub(r'\[\s+(-?[\d.]+(?:,\s+-?[\d.]+)*)\s+\]', lambda k: '[' + re.sub(r'\s+', ' ', k.group(1)) + ']', txt)
    caminho.write_text(txt, encoding='utf-8')
