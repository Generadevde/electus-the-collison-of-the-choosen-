"""Regras do catálogo que o JSON Schema não expressa: IDs únicos, referências e mapas."""


def regras(d):
    erros = []
    ids = {}
    for grupo in ('weapons', 'actors', 'maps', 'spells'):
        lista = [item['id'] for item in d.get(grupo, [])]
        ids[grupo] = set(lista)
        if len(set(lista)) != len(lista):
            erros.append('ID duplicado em ' + grupo)
    for a in d['actors']:
        for grupo in ('weapons', 'spells'):
            for ref in a[grupo]:
                if ref not in ids[grupo]:
                    erros.append(f'{a["id"]}: referência ausente {ref}')
    for m in d['maps']:
        meio = m['size_m'] / 2
        if len({tuple(s) for s in m['spawns']}) != len(m['spawns']):
            erros.append(f'{m["id"]}: inícios coincidentes')
        for x, z in m['spawns']:
            if max(abs(x), abs(z)) > meio - 0.5:
                erros.append(f'{m["id"]}: início na borda ({x}, {z})')
            for c in m['cover']:
                u, v = c['center_xz']
                w, h, l = c['size_xyz']
                if abs(u - x) <= w / 2 + .5 and abs(v - z) <= l / 2 + .5:
                    erros.append(f'{m["id"]}: início bloqueado ({x}, {z})')
        for c in m['cover']:
            u, v = c['center_xz']
            if max(abs(u), abs(v)) > meio:
                erros.append(f'{m["id"]}: cobertura fora do mapa ({u}, {v})')
    return erros
