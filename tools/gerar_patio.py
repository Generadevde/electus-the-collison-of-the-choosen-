"""Refaz as galerias elevadas do map.patio. O meio, onde se luta o duelo, continua aberto e plano.
Uso: python3 tools/gerar_patio.py"""
import json
from pathlib import Path
from niveis import gravar

P = Path(__file__).resolve().parent.parent / 'data' / 'catalogo.json'
mods = []


def m(n, x, z, g=0, y=0):
    for s in (1, -1):
        mods.append({'module': 'module.' + n, 'pos_xz': [s * x, s * z], 'rot_deg': (g + (0 if s == 1 else 180)) % 360, **({'y_m': y} if y else {})})


for k in range(7):
    m('terraco', -12 + 4 * k, -23)
m('escada', 0, -19, 0); m('escada', 16, -23, 90); m('escada', -16, -23, 270)
m('barricada', 8, -21.4, 0, 2); m('barricada', -8, -21.4, 0, 2)
m('muro_quebrado', 19, 0, 90); m('pilar', 19, 8); m('pilar', 19, -8); m('caixas', 20, 13, 15)

d = json.loads(P.read_text(encoding='utf-8'))
next(x for x in d['maps'] if x['id'] == 'map.patio')['modules'] = mods
gravar(P, d)
print(len(mods), 'módulos')
