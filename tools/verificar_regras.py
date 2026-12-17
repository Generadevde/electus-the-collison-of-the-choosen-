"""Regras do catálogo que o JSON Schema não expressa: IDs únicos, referências e mapas."""
import math

GRUPOS = ('weapons', 'actors', 'items', 'modules', 'loot_tables', 'zones', 'difficulties', 'bot_profiles', 'maps', 'spells')


def regras(d):
    erros = []
    ids = {}
    for grupo in GRUPOS:
        lista = [item['id'] for item in d.get(grupo, [])]
        ids[grupo] = set(lista)
        if len(set(lista)) != len(lista):
            erros.append('ID duplicado em ' + grupo)

    def ref(dono, grupo, r):
        if r not in ids[grupo]:
            erros.append(f'{dono}: referência ausente {r}')

    ref('combat', 'weapons', d['combat']['unarmed_weapon'])
    for w in d['weapons']:
        if w['kind'] == 'projectile' and 'projectile' not in w:
            erros.append(f'{w["id"]}: arma de projétil sem o bloco projectile')
    for a in d['actors']:
        for r in a['weapons']:
            ref(a['id'], 'weapons', r)
        for r in a['spells']:
            ref(a['id'], 'spells', r)
    for t in d['loot_tables']:
        for e in t['entries']:
            ref(t['id'], 'weapons' if e['ref'].startswith('weapon.') else 'items', e['ref'])
    caixas = {m['id']: m['boxes'] for m in d['modules']}
    if 'creation' in d:
        alvo = d['creation']['target']
        ref('creation', 'maps' if alvo.startswith('map.') else 'weapons', alvo)
    for m in d['maps']:
        meio = m['size_m'] / 2
        if 'terrain' in m and len(m['terrain']['heights']) != m['terrain']['size'] ** 2:
            erros.append(f'{m["id"]}: número de alturas diferente de size × size')
        if len({tuple(s) for s in m['spawns']}) != len(m['spawns']):
            erros.append(f'{m["id"]}: inícios coincidentes')
        for x in m['modules']:
            ref(m['id'], 'modules', x['module'])
        for x in m['loot_points']:
            ref(m['id'], 'loot_tables', x['table'])
        for grupo, pontos in (('início', m['spawns']), ('ponto de loot', [p['pos_xz'] for p in m['loot_points']])):
            for x, z in pontos:
                if max(abs(x), abs(z)) > meio - 0.5:
                    erros.append(f'{m["id"]}: {grupo} na borda ({x}, {z})')
                for c in m['cover']:
                    u, v = c['center_xz']
                    w, h, l = c['size_xyz']
                    if abs(u - x) <= w / 2 + .5 and abs(v - z) <= l / 2 + .5:
                        erros.append(f'{m["id"]}: {grupo} bloqueado ({x}, {z})')
                for k in m['modules']:
                    if dentro(x, z, k, caixas.get(k['module'], []), .45):
                        erros.append(f'{m["id"]}: {grupo} bloqueado ({x}, {z}) por {k["module"]}')
        for c in m['cover']:
            u, v = c['center_xz']
            if max(abs(u), abs(v)) > meio:
                erros.append(f'{m["id"]}: cobertura fora do mapa ({u}, {v})')
    return erros


def dentro(x, z, k, caixas, folga):
    """O ponto está dentro de alguma caixa do módulo (com folga), abaixo de 1,8 m?"""
    a = math.radians(k['rot_deg'])
    e = k.get('scale', 1)
    dx, dz = x - k['pos_xz'][0], z - k['pos_xz'][1]
    lx, lz = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
    for b in caixas:
        c, t = b['center_xyz'], b['size_xyz']
        if (c[1] - t[1] / 2) * e > 1.8:
            continue
        if abs(lx - c[0] * e) <= t[0] * e / 2 + folga and abs(lz - c[2] * e) <= t[2] * e / 2 + folga:
            return True
    return False
