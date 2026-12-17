"""Executar com Python 3 e jsonschema 4.18+ para validar dados fora do jogo."""
from pathlib import Path
import json
from jsonschema import Draft202012Validator
def ler(nome):
    return json.loads((Path(__file__).resolve().parent.parent/'data'/(nome+'.json')).read_text(encoding='utf-8'))
d=ler('catalogo')
schema=ler('catalogo.schema')
Draft202012Validator.check_schema(schema)
Draft202012Validator(schema).validate(d)
for grupo in ('weapons','actors','maps','spells'):
    ids=[item['id'] for item in d[grupo]]
    if len(set(ids))!=len(ids): raise ValueError('ID duplicado em '+grupo)
for a in d['actors']:
    for grupo in ('weapons','spells'):
        for ref in a[grupo]:
            if ref not in [v['id'] for v in d[grupo]]: raise ValueError('Referência ausente '+ref)
for m in d['maps']:
    if m['spawns'][0]==m['spawns'][1]: raise ValueError('Inícios coincidentes')
    for x,z in m['spawns']:
        if max(abs(x),abs(z))>24.5: raise ValueError('Início na borda')
        for c in m['cover']:
            u,v=c['center_xz']
            w,h,l=c['size_xyz']
            if abs(u-x)<=w/2+.5 and abs(v-z)<=l/2+.5: raise ValueError('Início bloqueado')
print('Catálogo válido')
