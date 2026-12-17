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
# Beiradas: feira e acampamento da plateia. Nada entra no círculo central de 15 m.
m('banca', 21.5, -14, 270); m('tonel', 21.5, 4, 90); m('carroca', 19.5, 17.5, 30); m('obelisco', -17.5, -17.5); m('caixotes', -22, -8, 10)
m('bau', -22.5, -3, 90); m('fogueira', -20, 14.5); m('feno', 22.5, -4.5); m('tenda', -20.5, 18.5, 40)
for x, z in [(10, -20.5), (-10, -20.5), (23.5, 9), (-23.5, 9)]:
    m('tocha', x, z)
m('mesa', 4, -23, 90, 2); m('bau', -4.5, -23.8, 0, 2); m('estandarte', 12, -24.4, 0, 2); m('estandarte', -12, -24.4, 0, 2)

d = json.loads(P.read_text(encoding='utf-8'))
next(x for x in d['maps'] if x['id'] == 'map.patio')['modules'] = mods
gravar(P, d)
print(len(mods), 'módulos')
