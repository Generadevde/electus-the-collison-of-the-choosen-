"""Grava no catálogo os temas contemporâneo e futurista completos: armas, adversários, saque e modelos por classe.
Pode ser rodado de novo: substitui só o que é daqui. Uso: python3 tools/dados_temas.py"""
import json, copy
from pathlib import Path
from niveis import gravar

P = Path(__file__).resolve().parent.parent / 'data' / 'catalogo.json'
d = json.loads(P.read_text(encoding='utf-8'))
arma = {w['id']: w for w in d['weapons']}


def copia(de, id_, nome, modelo, classe, **mais):
    w = {k: v for k, v in copy.deepcopy(arma['weapon.' + de]).items() if k not in ('color', 'class', 'balance', 'vfx')}
    w.update(id='weapon.' + id_, name=nome, model=modelo, **mais)
    if classe:
        w.update({'class': 'class.' + classe, 'balance': 'equilibrado'})
    return w


# Mesmos números da arma medieval que faz o mesmo papel: muda o tema, não o equilíbrio.
novas = [copia('espada', 'taco', 'Taco de beisebol', 'taco', 'lamina'), copia('martelo', 'marreta', 'Marreta de obra', 'marreta', 'contundente'), copia('adaga', 'facao', 'Facão', 'facao', 'adaga'),
         copia('escudo', 'escudo_tatico', 'Escudo tático', 'escudo_tatico', 'escudo'),
         copia('rifle', 'fuzil', 'Fuzil', 'fuzil', 'distancia', projectile={'speed_mps': 60, 'radius_m': .07, 'gravity': 0}),
         copia('rifle', 'pistola', 'Pistola', 'pistola', 'distancia', damage=16, recovery_s=.45, reach_m=32, projectile={'speed_mps': 50, 'radius_m': .07, 'gravity': 1}),
         copia('besta', 'espingarda', 'Espingarda', 'espingarda', 'distancia', damage=34, windup_s=.4, recovery_s=1.0, reach_m=16, projectile={'speed_mps': 42, 'radius_m': .22, 'gravity': 0}),
         copia('adaga', 'punhal_energia', 'Punhal de energia', 'punhal_energia', 'adaga'), copia('espada', 'lamina_energia', 'Lâmina de energia', 'lamina_energia', 'lamina'),
         copia('martelo', 'marreta_energia', 'Marreta de pulso', 'marreta_energia', 'contundente'), copia('escudo', 'escudo_energia', 'Escudo de energia', 'escudo_energia', 'escudo')]
for pre, l in {'c': [('taco', 'Taco velho'), ('marreta', 'Marreta enferrujada'), ('pistola', 'Pistola gasta'), ('espingarda', 'Espingarda serrada')],
               'f': [('lamina_energia', 'Lâmina falha'), ('marreta_energia', 'Martelo de sucata'), ('rifle', 'Rifle de sucata'), ('feixe', 'Prisma instável')]}.items():
    for papel, (modelo, nome) in zip(['lamina_osso', 'machado_osso', 'besta_osso', 'cajado_osso'], l):
        w = copia(papel, pre + '_' + papel.split('_')[0], nome, modelo, None, reserved=True)
        novas.append(w)
    w = copia('marreta_guardiao', pre + '_marreta_chefe', 'Marreta do Chefão' if pre == 'c' else 'Martelo do Colosso', l[1][0], None, reserved=True)
    novas.append(w)
ids = {w['id'] for w in novas}
d['weapons'] = [w for w in d['weapons'] if w['id'] not in ids] + novas

ator = {a['id']: a for a in d['actors']}
atores = []
for pre, nomes, corpos, cores in [('c', ['Capanga', 'Brutamontes', 'Pistoleiro', 'Caçador de recompensa', 'Chefão'], ['aventureiro', 'lutador', 'exploradora', 'lutador', 'lutador'], ['#5a3b2a', '#3a3f46', '#6b2f2f', '#2f3d2c', '#7a1f1f']),
                                  ('f', ['Sucata', 'Sentinela', 'Artilheiro', 'Prismático', 'Colosso'], ['androide', 'sentinela', 'androide', 'androide', 'sentinela'], ['#8a5a2a', '#8a2f2a', '#3a6a8a', '#6a4aa0', '#c0392b'])]:
    for papel, arm, nome, corpo, cor in zip(['lacaio', 'guerreiro', 'atirador', 'feiticeiro', 'guardiao'], ['lamina', 'machado', 'besta', 'cajado', 'marreta_chefe'], nomes, corpos, cores):
        a = copy.deepcopy(ator['actor.' + papel])
        a.update(id=f'actor.{pre}_{papel}', name=nome, model=corpo, weapons=[f'weapon.{pre}_{arm}'], colors={'cloth': cor, 'metal': cor})
        atores.append(a)
ids = {a['id'] for a in atores}
d['actors'] = [a for a in d['actors'] if a['id'] not in ids] + atores

modelos = {'lamina': ['taco'], 'contundente': ['marreta', 'marreta_energia'], 'adaga': ['facao', 'punhal_energia'], 'escudo': ['escudo_tatico', 'escudo_energia'], 'distancia': ['pistola', 'fuzil', 'espingarda']}
for c in d['weapon_classes']:
    for m in modelos.get(c['id'][6:], []):
        if m not in c['models']:
            c['models'].append(m)

troca = {'contemporaneo': {'weapon.espada': 'weapon.taco', 'weapon.martelo': 'weapon.marreta', 'weapon.adaga': 'weapon.facao', 'weapon.escudo': 'weapon.escudo_tatico', 'weapon.besta': 'weapon.pistola', 'item.pocao': 'item.kit', 'item.cristal': 'item.celula'}}
tab = {t['id']: t for t in d['loot_tables']}
for t in ('comum', 'armas', 'suprimentos'):
    n = {'id': 'loot.c_' + t, 'name': tab['loot.' + t]['name'] + ' da cidade', 'entries': [{**e, 'ref': troca['contemporaneo'].get(e['ref'], e['ref'])} for e in tab['loot.' + t]['entries']]}
    if t != 'suprimentos':
        n['entries'] += [{'ref': 'weapon.fuzil', 'weight': 1.5, 'qty': 1}, {'ref': 'weapon.espingarda', 'weight': 1.5, 'qty': 1}]
    d['loot_tables'] = [x for x in d['loot_tables'] if x['id'] != n['id']] + [n]
    f = tab['loot.f_' + t]  # a estação deixa de ter adaga e escudo de bronze
    for e in f['entries']:
        e['ref'] = {'weapon.adaga': 'weapon.punhal_energia', 'weapon.escudo': 'weapon.escudo_energia'}.get(e['ref'], e['ref'])
    if t != 'suprimentos' and not any(e['ref'] == 'weapon.lamina_energia' for e in f['entries']):
        f['entries'] += [{'ref': 'weapon.lamina_energia', 'weight': 2, 'qty': 1}, {'ref': 'weapon.marreta_energia', 'weight': 1.5, 'qty': 1}]

temas = {t['id']: t for t in d['themes']}
temas['theme.futurista']['weapons'] = ['weapon.rifle', 'weapon.feixe', 'weapon.punhal_energia', 'weapon.lamina_energia', 'weapon.escudo_energia', 'weapon.marreta_energia']
temas['theme.futurista']['characters'] = ['androide', 'sentinela', 'lutador', 'exploradora']
novo = {'id': 'theme.contemporaneo', 'name': 'Contemporâneo', 'text': 'Ruas, tijolo e armas de hoje.', 'skin': 'contemporaneo', 'include': [],
        'weapons': ['weapon.taco', 'weapon.marreta', 'weapon.facao', 'weapon.escudo_tatico', 'weapon.pistola', 'weapon.fuzil', 'weapon.espingarda'], 'items': ['item.kit', 'item.celula'],
        'characters': ['lutador', 'exploradora', 'aventureiro'], 'loot': [{'from': 'loot.' + t, 'to': 'loot.c_' + t} for t in ('comum', 'armas', 'suprimentos')],
        'palette': {'sun': '#fff1dc', 'sky_top': '#3f6fa8', 'sky_horizon': '#d9cfc0', 'cloud': '#f4f1ec', 'ambient': '#a3abc0', 'fog': '#bdb8b2'}}
d['themes'] = [t for t in d['themes'] if t['id'] != novo['id']]
d['themes'].insert(1, novo)
temas['theme.misto']['include'] = ['theme.medieval', 'theme.contemporaneo', 'theme.futurista']
gravar(P, d)
print(len(novas), 'armas,', len(atores), 'adversários')
