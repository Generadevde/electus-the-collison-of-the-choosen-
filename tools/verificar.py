"""Valida data/catalogo.json fora do jogo.

Usa jsonschema 4.18+ se estiver instalado; senão, um validador próprio que cobre
o subconjunto do JSON Schema usado em catalogo.schema.json (type, required,
properties, additionalProperties, items, min/maxItems, uniqueItems, pattern,
minimum, maximum, const, enum, minLength).
Uso: python3 tools/verificar.py [caminho/do/catalogo.json]
"""
from pathlib import Path
import json
import re
import sys

RAIZ = Path(__file__).resolve().parent.parent


def ler(caminho):
    return json.loads(Path(caminho).read_text(encoding='utf-8'))


TIPOS = {
    'object': dict, 'array': list, 'string': str, 'boolean': bool,
}


def _tipo_ok(v, t):
    if t == 'number':
        return isinstance(v, (int, float)) and not isinstance(v, bool)
    if t == 'integer':
        return (isinstance(v, int) and not isinstance(v, bool)) or (isinstance(v, float) and v.is_integer())
    if t == 'null':
        return v is None
    return isinstance(v, TIPOS[t])


def validar(v, s, caminho='$'):
    """Devolve lista de erros (texto)."""
    erros = []
    if 'const' in s and v != s['const']:
        erros.append(f'{caminho}: deve ser {s["const"]!r}')
    if 'enum' in s and v not in s['enum']:
        erros.append(f'{caminho}: deve ser um de {s["enum"]}')
    if 'type' in s:
        tipos = s['type'] if isinstance(s['type'], list) else [s['type']]
        if not any(_tipo_ok(v, t) for t in tipos):
            return erros + [f'{caminho}: tipo deve ser {s["type"]}']
    if isinstance(v, dict):
        for r in s.get('required', []):
            if r not in v:
                erros.append(f'{caminho}: campo obrigatório ausente "{r}"')
        props = s.get('properties', {})
        for k, x in v.items():
            if k in props:
                erros += validar(x, props[k], f'{caminho}.{k}')
            elif s.get('additionalProperties') is False:
                erros.append(f'{caminho}: campo não permitido "{k}"')
            elif isinstance(s.get('additionalProperties'), dict):
                erros += validar(x, s['additionalProperties'], f'{caminho}.{k}')
    if isinstance(v, list):
        if 'minItems' in s and len(v) < s['minItems']:
            erros.append(f'{caminho}: mínimo de {s["minItems"]} itens')
        if 'maxItems' in s and len(v) > s['maxItems']:
            erros.append(f'{caminho}: máximo de {s["maxItems"]} itens')
        if s.get('uniqueItems'):
            vistos = [json.dumps(x, sort_keys=True) for x in v]
            if len(set(vistos)) != len(vistos):
                erros.append(f'{caminho}: itens repetidos')
        if 'items' in s:
            for i, x in enumerate(v):
                erros += validar(x, s['items'], f'{caminho}[{i}]')
    if isinstance(v, str):
        if 'minLength' in s and len(v) < s['minLength']:
            erros.append(f'{caminho}: texto curto demais')
        if 'pattern' in s and not re.search(s['pattern'], v):
            erros.append(f'{caminho}: não segue o padrão {s["pattern"]}')
    if _tipo_ok(v, 'number'):
        if 'minimum' in s and v < s['minimum']:
            erros.append(f'{caminho}: mínimo {s["minimum"]}')
        if 'maximum' in s and v > s['maximum']:
            erros.append(f'{caminho}: máximo {s["maximum"]}')
    return erros


def validar_esquema(d, schema):
    try:
        from jsonschema import Draft202012Validator
    except ImportError:
        return validar(d, schema)
    Draft202012Validator.check_schema(schema)
    return [f'{"/".join(map(str, e.path))}: {e.message}' for e in Draft202012Validator(schema).iter_errors(d)]


def verificar(d, schema):
    erros = validar_esquema(d, schema)
    if erros:
        return erros
    from verificar_regras import regras
    return regras(d)


if __name__ == '__main__':
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    alvo = sys.argv[1] if len(sys.argv) > 1 else RAIZ / 'data' / 'catalogo.json'
    erros = verificar(ler(alvo), ler(RAIZ / 'data' / 'catalogo.schema.json'))
    if erros:
        for e in erros:
            print('ERRO', e)
        sys.exit(1)
    print('Catálogo válido')
