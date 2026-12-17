"""Grava no catálogo os números calculados por tools/compor_magias.gd. Uso: python3 tools/gravar_magias.py arquivo.json"""
import json, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import niveis
F = pathlib.Path('data/catalogo.json'); d = json.loads(F.read_text()); r = json.load(open(sys.argv[1]))
limpo = lambda v: {k: limpo(x) for k, x in v.items()} if isinstance(v, dict) else [limpo(x) for x in v] if isinstance(v, list) else int(v) if isinstance(v, float) and v == int(v) else round(v, 3) if isinstance(v, float) else v
d['spells'] = [limpo(r[s['id']]) if s['id'] in r else s for s in d['spells']]
niveis.gravar(F, d)
