"""Regras do catálogo que o JSON Schema não expressa: IDs únicos, referências e mapas."""
import math

GRUPOS = ('weapons', 'actors', 'items', 'modules', 'loot_tables', 'zones', 'difficulties', 'bot_profiles', 'maps', 'spells', 'weapon_classes', 'match_modes', 'themes', 'vfx', 'weathers')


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
    classes = {c['id']: c for c in d['weapon_classes']}
    for c in d['weapon_classes']:
        ref(c['id'], 'weapons', c['base'])
    for w in d['weapons']:
        if 'class' not in w:
            continue
        ref(w['id'], 'weapon_classes', w['class'])
        c = classes.get(w['class'])
        if c and w.get('balance', 'equilibrado') == 'equilibrado':
            for k, (a, b) in c['limits'].items():
                if not a - 1e-6 <= w[k] <= b + 1e-6:
                    erros.append(f'{w["id"]}.{k}: fora do modo equilibrado ({a} a {b})')
            if w['damage'] / (w['windup_s'] + w['active_s'] + w['recovery_s']) > c['dps_max'] + 1e-6:
                erros.append(f'{w["id"]}: dano por segundo acima de {c["dps_max"]}')
    bases = {v['id']: v['base'] for v in d['vfx']}
    for m in d['spells'] + d['weapons']:
        usadas = []
        for r in m.get('vfx', []):
            ref(m['id'], 'vfx', r)
            usadas.append(bases.get(r))
        if len(usadas) != len(set(usadas)):
            erros.append(f'{m["id"]}: dois efeitos visuais da mesma base')
    for m in d['spells']:
        if m['operation'] not in m:
            erros.append(f'{m["id"]}: falta o bloco {m["operation"]}')
    mg = {g: {x['id']: x for x in d['magic'][g]} for g in ('elements', 'forms', 'touches')}
    for f in mg['forms'].values():
        for t in f['touches']:
            if t not in mg['touches']:
                erros.append(f'{f["id"]}: referência ausente {t}')
    for m in d['spells']:
        r = m.get('recipe')
        if not r:
            continue
        f = mg['forms'].get(r['form'])
        if not f or r['element'] not in mg['elements']:
            erros.append(f'{m["id"]}: receita com elemento ou forma que não existe')
        elif r.get('element2') and (r['element2'] not in mg['elements'] or r['element2'] == r['element']):
            erros.append(f'{m["id"]}: segundo elemento inválido')
        elif r['touch'] and r['touch'] not in f['touches']:
            erros.append(f'{m["id"]}: o toque {r["touch"]} não combina com {f["name"]}')
        elif f['operation'] != m['operation']:
            erros.append(f'{m["id"]}: operação diferente da forma')
    for t in d['themes']:
        for r in t['include']:
            ref(t['id'], 'themes', r)
            if any(x['id'] == r and x['include'] for x in d['themes']):
                erros.append(f'{t["id"]}: só pode incluir temas simples')
        for r in t['weapons']:
            ref(t['id'], 'weapons', r)
        for r in t['items']:
            ref(t['id'], 'items', r)
        for r in t['loot']:
            ref(t['id'], 'loot_tables', r['from'])
            ref(t['id'], 'loot_tables', r['to'])
        if not t['include'] and not (t['weapons'] and t['characters']):
            erros.append(f'{t["id"]}: tema sem armas ou sem personagens')
    for m in d['maps']:
        if 'zone' in m:
            ref(m['id'], 'zones', m['zone'])
        if 'theme' in m:
            ref(m['id'], 'themes', m['theme'])
        if 'weather' in m:
            ref(m['id'], 'weathers', m['weather']['base'])
    for w in d['weathers']:
        for r in w.get('cycle', []):
            ref(w['id'], 'weathers', r)
    for m in d['match_modes']:
        ref(m['id'], 'maps', m['map'])
        ref(m['id'], 'actors', m['actor'])
        if m['zone']:
            ref(m['id'], 'zones', m['zone'])
        for r in m['weapons']:
            ref(m['id'], 'weapons', r)
        if m['victory'] == 'score' and not (m['score_to_win'] or m['time_s']):
            erros.append(f'{m["id"]}: vitória por pontos sem limite de pontos nem de tempo')
        if m['victory'] == 'last' and m['respawn_s'] and not m['time_s']:
            erros.append(f'{m["id"]}: com retorno e último de pé, precisa de tempo')
        if (m['victory'] == 'waves') != ('waves' in m):
            erros.append(f'{m["id"]}: vitória por ondas e lista de ondas andam juntas')
        if 'waves' not in m and m['participants'] < 2:
            erros.append(f'{m["id"]}: precisa de pelo menos dois participantes')
        for onda in m.get('waves', {}).get('list', []):
            for x in onda:
                ref(m['id'], 'actors', x['actor'])
        if m['teams'] > m['participants']:
            erros.append(f'{m["id"]}: mais equipes do que participantes')
    for a in d['actors']:
        if 'profile' in a:
            ref(a['id'], 'bot_profiles', a['profile'])
        if a.get('sheet') == 'equilibrada':
            cr = d['character_rules']
            for k in ('hp', 'speed_mps', 'armor'):
                if not cr[k][0] - 1e-6 <= a[k] <= cr[k][1] + 1e-6:
                    erros.append(f'{a["id"]}.{k}: fora da ficha equilibrada')
            pp = cr['per_point']
            if (a['hp'] - 100) / pp['hp'] + (a['speed_mps'] - 5) / pp['speed_mps'] + a['armor'] / pp['armor'] > cr['points'] + 1e-6:
                erros.append(f'{a["id"]}: pontos acima da ficha equilibrada')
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
        ref('creation', {'map': 'maps', 'weapon': 'weapons', 'mode': 'match_modes', 'actor': 'actors', 'spell': 'spells', 'vfx': 'vfx'}[alvo.split('.')[0]], alvo)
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
        for grupo, pontos in (('início', m['spawns']), ('ponto de loot', [p['pos_xz'] for p in m['loot_points'] if not p.get('y_m')])):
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
        if (c[1] - t[1] / 2) * e + k.get('y_m', 0) > 1.8:
            continue
        if abs(lx - c[0] * e) <= t[0] * e / 2 + folga and abs(lz - c[2] * e) <= t[2] * e / 2 + folga:
            return True
    return False
