"""Escreve data/mundo.json: regiões, rivais, preços e recompensas do mundo. Uso: python3 tools/dados_mundo.py"""
import json, math, pathlib, random
BIOMAS = {
    'neve': ('Neve', 'gelo', '#cedeea', 'map.patio', 'weather.neve'), 'planalto': ('Planalto', 'vento', '#96baaa', 'map.patio', 'weather.nublado'),
    'tempestade': ('Terras da tempestade', 'raio', '#60648c', 'map.patio', 'weather.tempestade'), 'santuario': ('Santuário', 'luz', '#e2ce8e', 'map.patio', 'weather.limpo'),
    'campo': ('Campo', 'natureza', '#6a964a', 'map.patio', 'weather.limpo'), 'vulcao': ('Vulcão', 'fogo', '#5c3a36', 'map.patio', 'weather.neblina'),
    'deserto': ('Deserto', 'terra', '#d6b26c', 'map.patio', 'weather.limpo'), 'pantano': ('Pântano', 'sombra', '#484660', 'map.patio', 'weather.nevoa')}
TEMA = {'neve': 'medieval', 'campo': 'medieval', 'santuario': 'medieval', 'planalto': 'contemporaneo', 'deserto': 'contemporaneo', 'pantano': 'contemporaneo', 'tempestade': 'futurista', 'vulcao': 'futurista'}
MAPA = ['..nnnn..', '.nnnpt..', '.llncpt.', '.clccvv.', '.cccddv.', '..ssdd..', '...s....']
LETRA = {'n': 'neve', 'p': 'planalto', 't': 'tempestade', 'l': 'santuario', 'c': 'campo', 'v': 'vulcao', 'd': 'deserto', 's': 'pantano'}
# célula -> nome, lugares, nível de fama pedido
C = {(2, 0): ('Pico Branco', ['covil'], 3), (3, 0): ('Geleira Muda', ['ruinas'], 2), (4, 0): ('Lago Vítreo', ['laboratorio'], 1), (5, 0): ('Costa Gelada', ['acampamento'], 1),
     (1, 1): ('Mina Azul', ['ruinas'], 1), (2, 1): ('Passo do Lobo', ['acampamento'], 0), (3, 1): ('Porto Gelado', ['cidade'], 0), (4, 1): ('Alto dos Ventos', ['cidade'], 0), (5, 1): ('Torre Partida', ['cidade'], 0),
     (1, 2): ('Templo do Alvorecer', ['covil'], 3), (2, 2): ('Claraval', ['cidade', 'laboratorio'], 0), (3, 2): ('Bosque Nevado', ['acampamento'], 0), (4, 2): ('Mata Alta', ['ruinas'], 0), (5, 2): ('Garganta do Uivo', ['covil', 'ruinas'], 2), (6, 2): ('Campo dos Raios', ['covil', 'estadio'], 3),
     (1, 3): ('Fazendas do Oeste', ['ruinas'], 0), (2, 3): ('Escola da Aurora', ['laboratorio', 'acampamento'], 0), (3, 3): ('Encruzilhada', ['acampamento'], 0), (4, 3): ('Vale das Ruínas', ['cidade', 'estadio'], 0), (5, 3): ('Forja Vermelha', ['cidade'], 0), (6, 3): ('Boca do Dragão', ['covil'], 4),
     (1, 4): ('Porto Verde', ['acampamento'], 0), (2, 4): ('Carvalho Velho', ['covil', 'ruinas'], 2), (3, 4): ('Arena do Rio', ['estadio'], 1), (4, 4): ('Oásis de Sal', ['cidade'], 0), (5, 4): ('Dunas Altas', ['ruinas'], 1), (6, 4): ('Cinzas', ['laboratorio', 'ruinas'], 2),
     (2, 5): ('Vila do Brejo', ['cidade'], 0), (3, 5): ('Mangue Escuro', ['acampamento', 'ruinas'], 1), (4, 5): ('Desfiladeiro', ['acampamento'], 1), (5, 5): ('Tumba Dourada', ['covil', 'estadio'], 3),
     (3, 6): ('Coração do Pântano', ['covil', 'laboratorio'], 3)}
# O mundo médio é o de cima. Os maiores crescem em volta dele; o pequeno é o miolo.
DX, DY, LARG, ALT = 4, 4, 16, 14
hexa = lambda c, r: (math.sqrt(3) * (c + (r % 2) / 2), 1.5 * r)
longe = lambda a, b: math.dist(hexa(*a), hexa(*b)) / math.sqrt(3)
VALE = (4 + DX, 3 + DY)
CEL = {(c + DX, r + DY): dict(biome=LETRA[MAPA[r][c]], name=v[0], places=v[1], fame=v[2], size=0 if longe((c + DX, r + DY), VALE) < 2.1 else 1) for (c, r), v in C.items()}
NOMES = {'neve': 'Cume do Urso|Vale Branco|Três Pinheiros|Forte da Geada|Rio Parado|Colina Pálida|Sino Congelado|Trilha do Alce|Baía do Degelo|Última Lareira|Passagem Cinzenta|Pedra da Lua|Nevasca Velha|Abrigo do Norte|Monte Surdo',
         'planalto': 'Mirante|Posto Quarenta|Chapada do Vento|Estrada Alta|Moinhos|Pedra Rachada|Quilômetro Zero|Serra Aberta|Ponte Caída|Vila do Trilho|Antenas|Subida Longa|Chapadão|Cruzeiro do Alto',
         'tempestade': 'Estação Relâmpago|Campo Magnético|Torre Nove|Para-raios|Usina do Céu|Vale da Estática|Setor Treze|Nuvem Baixa|Base Trovão|Condensador|Cúpula Partida|Observatório',
         'santuario': 'Colunas Douradas|Jardim do Sol|Mosteiro Alto|Fonte Clara|Altar do Meio-dia|Vila dos Sinos|Bosque Dourado|Santuário Menor|Pedra Santa|Porta da Aurora|Escadaria|Claustro Velho',
         'campo': 'Três Moinhos|Vila do Trigo|Ponte Velha|Colina Verde|Riacho Fundo|Campo Santo|Pomar|Aldeia do Lago|Cerca Longa|Clareira|Pouso da Garça|Morro do Carvalho|Vale Manso|Bosque Claro|Estalagem Velha',
         'vulcao': 'Fundição|Rio de Brasa|Cratera Menor|Setor da Lava|Forno Quebrado|Cinza Alta|Núcleo Quente|Ponte de Obsidiana|Caldeira|Refinaria|Pico Fumegante|Veio Rubro',
         'deserto': 'Posto do Sol|Poço Seco|Miragem|Rota Sem Fim|Cidade de Lata|Duna Grande|Pedreira|Ferro-velho|Salina|Parada do Escorpião|Cânion Vermelho|Motel da Areia|Três Cactos|Oficina Velha',
         'pantano': 'Porto Lodo|Fábrica Afundada|Ponte Torta|Brejo do Sapo|Bairro Alagado|Neblina|Serraria|Cais Podre|Ilha dos Juncos|Esgoto Aberto|Vila Palafita|Lagoa Preta|Desvio|Mata Morta'}
G = random.Random(77)
for b in NOMES:
    NOMES[b] = NOMES[b].split('|')
    G.shuffle(NOMES[b])
ordem = sorted(((c, r) for r in range(ALT) for c in range(LARG) if (c, r) not in CEL), key=lambda p: longe(p, (8, 7)) + abs(p[1] - 7) * .12 + G.uniform(0, .9))
DADO = ['cidade', 'ruinas', 'acampamento', 'cidade', 'covil', 'laboratorio', 'ruinas', 'estadio', 'cidade', 'acampamento']
n = 0
for tam, total in ((2, 64), (3, 116)):
    while len(CEL) < total:
        viz = lambda p: [q for q in CEL if longe(p, q) < 1.1]
        p = next(q for q in ordem if q not in CEL and len(viz(q)) >= 2)
        bs = [CEL[q]['biome'] for q in viz(p)]
        b = max(sorted(set(bs)), key=lambda x: bs.count(x) + G.random() * 1.6)
        if G.random() < .12 or not NOMES[b]:
            b = G.choice([x for x in sorted(NOMES) if NOMES[x]])
        l = DADO[n % len(DADO)]
        l2 = G.choice(['ruinas', 'acampamento', 'estadio', 'laboratorio', 'covil']) if G.random() < .5 else l
        fama = {2: G.choice([0, 1, 1, 2]), 3: G.choice([1, 2, 2, 3])}[tam] + (1 if 'covil' in (l, l2) else 0)
        CEL[p] = dict(biome=b, name=NOMES[b].pop(), places=[l] + ([l2] if l2 != l else []), fame=0 if l == 'cidade' and tam == 2 else fama, size=tam)
        n += 1
R = lambda i, n, modelo, cel, arma, nivel, frase, *m: {'id': i, 'name': n, 'model': modelo, 'cell': [cel[0] + DX, cel[1] + DY], 'weapon': 'weapon.' + arma, 'level': nivel, 'line': frase,
    'recipes': [{'element': 'element.' + e, 'form': 'form.' + f, 'touch': 'touch.' + t if t else '', 'power': p} for e, f, t, p in m]}
RIVAIS = [
    R('brida', 'Brida', 'exploradora', (2, 4), 'adaga', 0, 'Se correr, eu alcanço.', ('natureza', 'projetil', '', .3), ('natureza', 'armadilha', '', .3), ('vento', 'avanco', '', .3)),
    R('ivo', 'Ivo', 'aventureiro', (3, 2), 'espada', 0, 'O frio ensina paciência.', ('gelo', 'projetil', '', .3), ('gelo', 'parede', '', .3), ('gelo', 'passiva', '', .3)),
    R('zuleica', 'Zuleica', 'feiticeira', (4, 3), 'espada', 1, 'O vento já me contou como você luta.', ('vento', 'cone', 'carregar', .35), ('vento', 'area', '', .4), ('vento', 'passiva', '', .4)),
    R('morgado', 'Morgado', 'lutador', (4, 4), 'marreta', 1, 'Pedra não pede licença.', ('terra', 'onda', '', .4), ('terra', 'parede', 'durar', .4), ('terra', 'escudo', '', .4)),
    R('petra', 'Petra', 'sentinela', (5, 3), 'marreta_energia', 2, 'Chegue perto. Eu adoro calor.', ('fogo', 'cone', '', .5), ('fogo', 'torreta', '', .4), ('fogo', 'chuva', '', .4)),
    R('quirino', 'Quirino', 'cavaleiro', (2, 2), 'escudo', 2, 'A luz não escolhe lado. Eu escolho.', ('luz', 'feixe', '', .5), ('luz', 'escudo', 'explodir', .5), ('luz', 'torre', '', .4)),
    R('nara', 'Nara', 'exploradora', (3, 5), 'facao', 3, 'Você nem vai me ver.', ('sombra', 'feixe', '', .5), ('sombra', 'invocacao', 'dividir', .5), ('sombra', 'avanco', 'explodir', .5)),
    R('kael', 'Kael', 'androide', (5, 1), 'lamina_energia', 3, 'Calculei três jeitos de vencer.', ('raio', 'projetil', 'perseguir', .5), ('raio', 'onda', 'paralisar', .5), ('raio', 'torreta', '', .5)),
    R('dalva', 'Dalva', 'exploradora', (4, 1), 'pistola', 0, 'Sou rápida no gatilho. Você é?', ('vento', 'projetil', '', .3), ('vento', 'avanco', '', .3), ('luz', 'escudo', '', .3)),
    R('osvaldo', 'Osvaldo', 'lutador', (2, 5), 'espingarda', 2, 'Aqui no brejo ninguém ouve nada.', ('sombra', 'cone', '', .4), ('natureza', 'armadilha', '', .5), ('terra', 'escudo', '', .4)),
    R('lina', 'Lina', 'androide', (5, 3), 'rifle', 1, 'Alvo adquirido. Brincadeira. Ou não.', ('fogo', 'projetil', '', .4), ('raio', 'torreta', '', .35), ('raio', 'passiva', '', .4)),
    R('xisto', 'Xisto', 'sentinela', (6, 4), 'feixe', 3, 'Meu calor derrete armadura.', ('fogo', 'feixe', '', .5), ('fogo', 'area', 'durar', .5), ('terra', 'invocacao', '', .5))]
d = {'version': 1, 'steps_per_day': 6, 'max_spells': 12, 'max_item_stack': 3,
     'ranks': [[0, 'Novato'], [20, 'Conhecido'], [60, 'Respeitado'], [130, 'Temido'], [230, 'Campeão'], [380, 'Lenda']],
     'start': {'offers': 3, 'coins': 100, 'elements': 2, 'forms': 3, 'touches': 1, 'attack_forms': ['form.projetil', 'form.cone', 'form.onda', 'form.feixe'], 'weapons': {'theme.medieval': ['weapon.adaga', 'weapon.espada', 'weapon.escudo'], 'theme.contemporaneo': ['weapon.facao', 'weapon.taco', 'weapon.pistola'], 'theme.futurista': ['weapon.punhal_energia', 'weapon.lamina_energia', 'weapon.escudo_energia']},
               'power': .35, 'items': {'item.pocao': 1}, 'models': ['cavaleiro', 'aventureiro', 'exploradora', 'lutador', 'feiticeira', 'androide']},
     'prices': {'elements': 260, 'forms': 160, 'touches': 130, 'local_factor': .7, 'city_factor': 1.15, 'sell_factor': .5, 'rest': 15, 'rumor': 25, 'ally': 70, 'tournament': 40, 'toll': 20,
                'items': {'item.pocao': 25, 'item.cristal': 30}, 'armor': [120, 240, 420, 700], 'armor_step': 15,
                'weapons': {'weapon.adaga': 60, 'weapon.espada': 90, 'weapon.escudo': 110, 'weapon.martelo': 160, 'weapon.besta': 180, 'weapon.rifle': 340, 'weapon.feixe': 380, 'weapon.punhal_energia': 60, 'weapon.lamina_energia': 90, 'weapon.escudo_energia': 110, 'weapon.marreta_energia': 160, 'weapon.facao': 60, 'weapon.taco': 90, 'weapon.escudo_tatico': 110, 'weapon.marreta': 160, 'weapon.pistola': 180, 'weapon.espingarda': 260, 'weapon.fuzil': 340}},
     'loss': {'coins_pct': 10, 'coins_max': 60, 'health': 30}, 'camp_rest': 40, 'min_health': 20,
     'rewards': {'duel': {'coins': 70, 'per_level': 30, 'fame': 10}, 'pairs': {'coins': 110, 'per_level': 35, 'fame': 12}, 'together': {'coins': 60, 'per_level': 15, 'fame': 6}, 'bandits': {'coins': 50, 'per_level': 25, 'fame': 6},
                 'boss': {'coins': 300, 'per_level': 60, 'fame': 40}, 'tournament': {'coins': 260, 'per_level': 60, 'fame': 30}},
     'bands': [[['lacaio', 2]], [['lacaio', 2], ['atirador', 1]], [['guerreiro', 1], ['lacaio', 2]], [['guerreiro', 2], ['atirador', 1]], [['guerreiro', 2], ['feiticeiro', 1], ['atirador', 1]]],
     'boss': {'hp': 480, 'per_level': 60, 'guards': [['lacaio', 2], ['atirador', 1]], 'names': {'neve': 'Guardião do Gelo', 'planalto': 'Guardião do Vento', 'tempestade': 'Guardião do Trovão', 'santuario': 'Guardião da Aurora', 'campo': 'Guardião da Mata', 'vulcao': 'Guardião das Brasas', 'deserto': 'Guardião das Dunas', 'pantano': 'Guardião do Brejo'}},
     'events': {'ambush': .16, 'merchant': .1, 'chest': .1, 'chest_coins': [20, 60], 'merchant_factor': .6},
     'missions': {'per_day': 3, 'max': 3, 'bandits': 70, 'rival': 110, 'visit': 50, 'per_level': 25},
     'biomes': [{'id': k, 'name': v[0], 'element': 'element.' + v[1], 'theme': 'theme.' + TEMA[k], 'color': v[2], 'map': v[3], 'weather': v[4]} for k, v in BIOMAS.items()],
     'cells': [{'pos': list(p), **v} for p, v in sorted(CEL.items(), key=lambda q: (q[0][1], q[0][0]))],
     'sizes': [{'name': n, 'cells': sum(v['size'] <= k for v in CEL.values())} for k, n in enumerate(['Pequeno', 'Médio', 'Grande', 'Enorme'])],
     'salon': {'win': 60, 'per_kill': 8, 'place': [0, 25, 10], 'rival_rank_fame': 2},
     'enemy_prefix': {'theme.medieval': '', 'theme.contemporaneo': 'c_', 'theme.futurista': 'f_'},

     'gossip': ['Cada região ensina o próprio elemento mais barato.', 'Dormir na taverna muda as lojas, as missões e onde os rivais estão.', 'Quem vence um guardião aprende duas peças de magia na hora.', 'Os saqueadores voltam todo dia. Infelizmente.',
                'Um rival derrotado treina e volta mais forte.', 'Em dupla se enfrenta melhor um chefe. Procure um aliado na taverna.', 'Dizem que há mercadores raros nas estradas.', 'Sem fama, certas terras não deixam ninguém passar.', 'A magia certa vale mais do que a armadura cara.'],
     'size': [LARG, ALT], 'rivals': RIVAIS}
assert len({v['name'] for v in CEL.values()}) == len(CEL)
pathlib.Path('data/mundo.json').write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n')
print(len(d['cells']), 'regiões')
