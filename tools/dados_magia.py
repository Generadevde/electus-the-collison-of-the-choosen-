"""Grava no catálogo os elementos, as formas e os toques das magias, e o formato deles no esquema.
Uso: python3 tools/dados_magia.py  e depois  tools/godot.sh --headless --path . -s res://tools/compor_magias.gd"""
import json, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import niveis

N = lambda a, b: {'type': 'number', 'minimum': a, 'maximum': b}
OBJ = lambda req, props: {'type': 'object', 'required': req, 'properties': props, 'additionalProperties': False}
FAIXA = {'type': 'array', 'items': {'type': 'number'}, 'minItems': 2, 'maxItems': 2}
TXT = {'type': 'string', 'minLength': 1}

ELEMENTOS = [
    {'id': 'element.fogo', 'name': 'Fogo', 'text': 'Queima aos poucos e destrói madeira. A chuva enfraquece.', 'color': '#ff7a24', 'damage_factor': .85,
     'params': {'burn_dps': 4, 'burn_s': 3, 'rain_loss': .5, 'wood_factor': 2},
     'names': {'projectile': 'Bola de Fogo', 'cone': 'Sopro do Dragão', 'pulse': 'Anel de Brasas', 'zone': 'Chão em Chamas', 'wall': 'Cortina de Fogo', 'dash': 'Investida Ígnea', 'beam': 'Jato de Chamas', 'rain': 'Chuva de Meteoros', 'trap': 'Mina Vulcânica', 'shield': 'Manto de Brasas', 'summon': 'Elemental de Fogo', 'turret': 'Torreta de Brasas', 'totem': 'Pira de Guerra', 'passive': 'Sangue Quente'},
     'boon': {'damage_pct': 18}},
    {'id': 'element.gelo', 'name': 'Gelo', 'text': 'Deixa lento. Se insistir, congela. Apaga o fogo.', 'color': '#7fdcff', 'damage_factor': .9,
     'params': {'slow_pct': 35, 'slow_s': 2.5, 'freeze_s': .9, 'immune_s': 5, 'solid': 1},
     'names': {'projectile': 'Lança de Gelo', 'cone': 'Sopro Glacial', 'pulse': 'Nova Congelante', 'zone': 'Campo Gelado', 'wall': 'Muralha Glacial', 'dash': 'Deslize Polar', 'beam': 'Raio Congelante', 'rain': 'Granizo', 'trap': 'Armadilha de Gelo', 'shield': 'Casco de Gelo', 'summon': 'Golem de Gelo', 'turret': 'Canhão de Gelo', 'totem': 'Obelisco Glacial', 'passive': 'Pele de Gelo'},
     'boon': {'resist_pct': 18}},
    {'id': 'element.raio', 'name': 'Raio', 'text': 'Salta para outro inimigo perto. Na chuva, salta mais longe.', 'color': '#9d8bff', 'damage_factor': .9,
     'params': {'jump_m': 5, 'jump_factor': .5, 'rain_jump': .6},
     'names': {'projectile': 'Esfera Elétrica', 'cone': 'Descarga', 'pulse': 'Trovoada', 'zone': 'Campo Elétrico', 'wall': 'Cerca Elétrica', 'dash': 'Passo do Relâmpago', 'beam': 'Corrente Viva', 'rain': 'Tempestade Viva', 'trap': 'Bobina Oculta', 'shield': 'Manto Elétrico', 'summon': 'Elemental do Raio', 'turret': 'Bobina Elétrica', 'totem': 'Pilar do Trovão', 'passive': 'Nervos de Raio'},
     'boon': {'recharge_pct': 35}},
    {'id': 'element.natureza', 'name': 'Natureza', 'text': 'Prende inimigos com raízes e cura você e os aliados na área.', 'color': '#6fdc5a', 'damage_factor': .85,
     'params': {'root_s': .9, 'heal_factor': .4, 'immune_s': 5, 'solid': 1},
     'names': {'projectile': 'Semente Viva', 'cone': 'Vento de Folhas', 'pulse': 'Círculo da Vida', 'zone': 'Jardim Selvagem', 'wall': 'Muro de Espinhos', 'dash': 'Salto da Mata', 'beam': 'Sopro de Pólen', 'rain': 'Chuva de Sementes', 'trap': 'Semente Voraz', 'shield': 'Casca de Carvalho', 'summon': 'Guardião da Mata', 'turret': 'Planta Cuspidora', 'totem': 'Árvore da Vida', 'passive': 'Seiva Viva'},
     'boon': {'regen_hps': 2.5}},
    {'id': 'element.vento', 'name': 'Vento', 'text': 'Empurra quem acerta, suga para o meio das áreas e apaga o fogo.', 'color': '#bff0df', 'damage_factor': 0.85,
     'params': {'push_m': 2.2, 'pull_m': 0.7},
     'names': {'projectile': 'Lâmina de Vento', 'cone': 'Rajada', 'pulse': 'Explosão de Ar', 'zone': 'Redemoinho', 'wall': 'Muro de Vendaval', 'dash': 'Passo do Vento', 'beam': 'Sopro Contínuo', 'rain': 'Chuva de Ciclones', 'trap': 'Armadilha de Ar', 'shield': 'Manto de Vento', 'summon': 'Espírito do Vento', 'turret': 'Torreta de Vento', 'totem': 'Estandarte do Vento', 'passive': 'Pés de Vento'},
     'boon': {'speed_pct': 14}},
    {'id': 'element.terra', 'name': 'Terra', 'text': 'Interrompe golpes e quebra a guarda. Suas paredes são as mais fortes.', 'color': '#c98d4f', 'damage_factor': 1,
     'params': {'guard_break': 1, 'solid': 1, 'wall_factor': 1.6},
     'names': {'projectile': 'Pedregulho', 'cone': 'Onda de Pedras', 'pulse': 'Tremor', 'zone': 'Chão Partido', 'wall': 'Muralha de Rocha', 'dash': 'Investida de Pedra', 'beam': 'Jato de Areia', 'rain': 'Queda de Rochas', 'trap': 'Estacas Ocultas', 'shield': 'Pele de Pedra', 'summon': 'Golem de Pedra', 'turret': 'Catapulta de Pedra', 'totem': 'Menir Antigo', 'passive': 'Raízes de Pedra'},
     'boon': {'steady_pct': 60, 'armor_hps': 3, 'armor_cap': 40}},
    {'id': 'element.luz', 'name': 'Luz', 'text': 'Cada acerto dá um escudo a quem lançou e mostra o inimigo no minimapa.', 'color': '#ffd45a', 'damage_factor': 0.85,
     'params': {'shield_factor': 0.5, 'shield_s': 3, 'shield_cap': 60, 'reveal_s': 5},
     'names': {'projectile': 'Lança Solar', 'cone': 'Clarão', 'pulse': 'Aurora', 'zone': 'Solo Sagrado', 'wall': 'Véu de Luz', 'dash': 'Salto Radiante', 'beam': 'Raio de Sol', 'rain': 'Chuva de Estrelas', 'trap': 'Selo de Luz', 'shield': 'Égide Solar', 'summon': 'Guardião Radiante', 'turret': 'Farol Solar', 'totem': 'Torre Sagrada', 'passive': 'Bênção da Luz'},
     'boon': {'shield': 14, 'shield_every_s': 6}},
    {'id': 'element.sombra', 'name': 'Sombra', 'text': 'Rouba vida e encurta a visão do inimigo.', 'color': '#a24be0', 'damage_factor': 0.85,
     'params': {'steal_factor': 0.35, 'blind_s': 3, 'blind_factor': 0.45},
     'names': {'projectile': 'Orbe Sombrio', 'cone': 'Garras da Noite', 'pulse': 'Eclipse', 'zone': 'Poço Sombrio', 'wall': 'Véu Negro', 'dash': 'Passo Sombrio', 'beam': 'Dreno', 'rain': 'Chuva de Trevas', 'trap': 'Boca da Noite', 'shield': 'Manto Sombrio', 'summon': 'Espectro', 'turret': 'Olho Sombrio', 'totem': 'Altar Sombrio', 'passive': 'Pacto Sombrio'},
     'boon': {'steal_pct': 14}},
]
FORMAS = [
    ('projetil', 'Projétil', 'Voa até o alvo e explode.', 'projectile', ['dividir', 'ricochetear', 'perseguir', 'durar', 'carregar', 'paralisar', 'automatica'], [15, 50], [1.5, 9], [.2, .9],
     {'damage': [12, 44], 'speed_mps': [30, 18], 'radius_m': [.2, .4], 'gravity': [0, 0], 'reach_m': [40, 40], 'splash_m': [.8, 3.2], 'splash_factor': [.5, .5]}),
    ('cone', 'Cone', 'Rajada larga e curta à sua frente.', 'cone', ['explodir', 'durar', 'carregar', 'paralisar', 'automatica'], [18, 50], [2.5, 10], [.2, .75],
     {'damage': [13, 40], 'reach_m': [5, 8], 'arc_deg': [50, 75], 'push_m': [.5, 2]}),
    ('onda', 'Onda', 'Sai de você para todos os lados e empurra.', 'pulse', ['explodir', 'durar', 'carregar', 'paralisar', 'automatica'], [20, 55], [4, 12], [.2, .9],
     {'damage': [10, 34], 'radius_m': [3, 6.5], 'push_m': [1.5, 4]}),
    ('area', 'Área no chão', 'Fica onde você mira e fere quem pisa.', 'zone', ['dividir', 'explodir', 'durar', 'automatica'], [25, 60], [6, 16], [.35, 1],
     {'damage': [3, 7], 'radius_m': [2, 3.8], 'duration_s': [3, 6], 'tick_s': [.5, .5], 'reach_m': [18, 18]}),
    ('parede', 'Parede', 'Ergue uma barreira onde você mira.', 'wall', ['explodir', 'durar'], [25, 55], [8, 18], [.3, .9],
     {'damage': [5, 12], 'length_m': [4, 9], 'height_m': [2.2, 3], 'duration_s': [4, 8], 'hp': [40, 120], 'tick_s': [.5, .5], 'reach_m': [12, 12]}),
    ('avanco', 'Avanço', 'Você dispara para a frente e fere quem estiver no caminho.', 'dash', ['explodir', 'durar', 'carregar', 'paralisar'], [15, 40], [4, 10], [.08, .35],
     {'damage': [10, 32], 'dist_m': [4, 8.5], 'radius_m': [1, 1.3], 'speed_mps': [24, 28]}),
    ('feixe', 'Feixe', 'Jorra das suas mãos enquanto você mira.', 'beam', ['explodir', 'durar'], [25, 55], [5, 13], [.25, .6],
     {'damage': [3, 6], 'reach_m': [12, 18], 'radius_m': [.3, .5], 'duration_s': [1.2, 2.2], 'tick_s': [.2, .2]}),
    ('chuva', 'Chuva do céu', 'Cai do alto, várias vezes, perto de onde você mira.', 'rain', ['perseguir', 'explodir', 'durar', 'automatica'], [30, 65], [8, 20], [.4, 1.1],
     {'damage': [11, 18], 'count': [4, 9], 'radius_m': [2.4, 4.6], 'blast_m': [1.3, 1.9], 'duration_s': [1, 2.2], 'fall_s': [.5, .5], 'reach_m': [24, 24]}),
    ('armadilha', 'Armadilha', 'Fica escondida no chão e estoura quando um inimigo pisa. Até três ao mesmo tempo.', 'trap', ['dividir', 'explodir', 'durar', 'paralisar'], [18, 45], [5, 12], [.25, .6],
     {'damage': [20, 50], 'radius_m': [1.1, 1.5], 'blast_m': [2.2, 3.6], 'arm_s': [.8, .8], 'max': [3, 3], 'duration_s': [25, 40], 'reach_m': [8, 8]}),
    ('escudo', 'Escudo', 'Protege você e os aliados perto. Quem bate nele de perto leva o elemento de volta.', 'shield', ['explodir', 'durar', 'automatica'], [22, 55], [9, 18], [.15, .5],
     {'amount': [20, 55], 'duration_s': [4, 7], 'radius_m': [2, 6], 'retort': [4, 10], 'retort_m': [3.2, 3.2]}),
    ('invocacao', 'Invocação', 'Chama uma criatura que luta ao seu lado.', 'summon', ['dividir', 'explodir', 'durar', 'automatica'], [30, 65], [14, 28], [.5, 1.1],
     {'damage': [5, 10], 'hp': [35, 90], 'duration_s': [12, 20], 'speed_mps': [5.4, 5], 'reach_m': [16, 16], 'hit_m': [1.5, 1.7], 'tick_s': [1.1, 1.1], 'max': [1, 1]}),
    ('torreta', 'Torreta', 'Planta uma arma que atira sozinha em quem chegar perto.', 'turret', ['dividir', 'perseguir', 'explodir', 'durar', 'automatica'], [28, 60], [14, 26], [.4, 1],
     {'damage': [5, 10], 'hp': [40, 100], 'duration_s': [12, 20], 'reach_m': [13, 17], 'tick_s': [1.2, 1.2], 'speed_mps': [24, 24], 'radius_m': [.16, .24], 'splash_m': [.6, 1], 'splash_factor': [.4, .4], 'place_m': [6, 6], 'max': [1, 1]}),
    ('torre', 'Torre', 'Ergue uma torre que fortalece você e os aliados por perto.', 'totem', ['durar', 'automatica'], [25, 55], [16, 28], [.4, 1],
     {'strength': [.8, 1.4], 'radius_m': [4.5, 7], 'hp': [50, 120], 'duration_s': [12, 20], 'place_m': [6, 6], 'max': [1, 1]}),
    ('passiva', 'Passiva', 'Aperte para ligar e de novo para desligar. Ligada, gasta energia sem parar e a energia não volta.', 'passive', [], [6, 12], [1, 1], [.01, .01],
     {'strength': [.6, 1.4], 'drain_ps': [2.5, 7]}),
]
TOQUES = [
    ('dividir', 'Dividir em três', 'Três menores no lugar de uma.', 1.15, {'count': 3, 'spread_deg': 12, 'factor': .5, 'size_factor': .62}),
    ('ricochetear', 'Ricochetear', 'Bate na parede e volta, até três vezes.', 1.1, {'count': 3}),
    ('perseguir', 'Perseguir', 'Curva atrás do inimigo.', 1.2, {'turn_deg': 110, 'factor': .85}),
    ('explodir', 'Explodir no fim', 'Termina com uma segunda explosão.', 1.25, {'radius_m': 2.8, 'factor': .6, 'delay_s': .55}),
    ('durar', 'Durar mais', 'O efeito fica por mais tempo.', 1.15, {'factor': 1.6}),
    ('carregar', 'Carregar', 'Segure o botão para soltar mais forte.', 1.1, {'hold_s': 1.1, 'bonus': .8}),
    ('paralisar', 'Paralisar', 'Quem é atingido fica sem se mexer por um instante.', 1.25, {'stun_s': .8, 'immune_s': 5}),
    ('automatica', 'Automática', 'Sai sozinha quando um inimigo chega ao alcance, sem preparo. Demora mais para recarregar.', 1.1, {'cooldown_factor': 1.5}),
]
# Mistura de dois elementos: cada um entra com `share` da força; `own` fica só com o principal; os pares de `pairs` viram outra coisa.
MISTURA = {'share': .6, 'cost_factor': 1.25,
    'nouns': {'projectile': 'Orbe', 'cone': 'Sopro', 'pulse': 'Onda', 'zone': 'Campo', 'wall': 'Muralha', 'dash': 'Investida', 'beam': 'Jato', 'rain': 'Chuva', 'trap': 'Armadilha', 'shield': 'Manto', 'summon': 'Elemental', 'turret': 'Torreta', 'totem': 'Pilar', 'passive': 'Dom'},
    'scaled': ['burn_s', 'slow_pct', 'slow_s', 'freeze_s', 'root_s', 'push_m', 'pull_m', 'shield_factor', 'steal_factor', 'blind_s', 'jump_factor', 'heal_factor', 'reveal_s'],
    'own': ['solid', 'wall_factor', 'wood_factor', 'guard_break'],
    'pairs': [{'id': 'blend.' + i, 'elements': ['element.' + a, 'element.' + b], 'name': n, 'text': t, 'color': c, 'params': p} for i, a, b, n, c, t, p in [
        ('magma', 'fogo', 'terra', 'Magma', '#ff5a1f', 'Queima por mais tempo e quebra a guarda.', {'burn_s': 4.5, 'guard_break': 1, 'solid': 1}),
        ('incendio', 'fogo', 'vento', 'Incêndio', '#ffb347', 'O fogo passa para quem estiver perto do alvo.', {'burn_s': 2.5, 'burn_spread_m': 3.5}),
        ('vapor', 'fogo', 'gelo', 'Vapor', '#e8f1f4', 'Nuvem quente que encurta a visão de quem é atingido.', {'blind_s': 3, 'blind_factor': .45, 'freeze_s': 0}),
        ('nevasca', 'gelo', 'vento', 'Nevasca', '#d6f4ff', 'Lentidão forte e longa, e suga para o meio das áreas.', {'slow_pct': 35, 'slow_s': 3.5}),
        ('geada', 'gelo', 'terra', 'Geada', '#a9c9d8', 'Deixa lento, quebra a guarda e faz as paredes mais fortes.', {'slow_pct': 30, 'guard_break': 1, 'solid': 1, 'wall_factor': 1.6}),
        ('curto', 'raio', 'gelo', 'Curto-circuito', '#8fc4ff', 'O salto do raio sai quase com a força inteira e deixa lento.', {'jump_factor': .8}),
        ('trovao', 'raio', 'vento', 'Trovão', '#c9c2ff', 'Empurra com força e interrompe golpes.', {'push_m': 2.2, 'guard_break': 1}),
        ('espinheiro', 'natureza', 'terra', 'Espinheiro', '#8fae4a', 'Prende por mais tempo e quebra a guarda.', {'root_s': 1.3, 'guard_break': 1}),
        ('crepusculo', 'luz', 'sombra', 'Crepúsculo', '#e08ad0', 'Rouba vida e ainda vira escudo, os dois com a força inteira.', {'steal_factor': .35, 'shield_factor': .5}),
        ('vazio', 'sombra', 'gelo', 'Vazio', '#6f7fd6', 'Lento e com a visão curta, os dois com a força inteira.', {'slow_pct': 35, 'blind_s': 3})]]}
OPS = ['projectile', 'cone', 'pulse', 'zone', 'wall', 'dash', 'beam', 'rain', 'trap', 'shield', 'summon', 'turret', 'totem', 'passive']
PRONTAS = [('sopro_dragao', 'fogo', 'cone', '', .4), ('chao_chamas', 'fogo', 'area', 'explodir', .4), ('lanca_gelo', 'gelo', 'projetil', 'ricochetear', .35), ('muralha_glacial', 'gelo', 'parede', 'durar', .4),
           ('esfera_eletrica', 'raio', 'projetil', 'perseguir', .35), ('passo_relampago', 'raio', 'avanco', 'explodir', .4), ('jardim_selvagem', 'natureza', 'area', 'durar', .45), ('circulo_vida', 'natureza', 'onda', 'carregar', .4),
           ('redemoinho', 'vento', 'area', '', .4), ('rajada', 'vento', 'cone', 'carregar', .35), ('tremor', 'terra', 'onda', 'explodir', .45), ('estacas_ocultas', 'terra', 'armadilha', '', .4),
           ('raio_de_sol', 'luz', 'feixe', '', .4), ('egide_solar', 'luz', 'escudo', 'explodir', .4), ('dreno', 'sombra', 'feixe', '', .4), ('chuva_trevas', 'sombra', 'chuva', 'perseguir', .4),
           ('congelar', 'gelo', 'projetil', 'paralisar', .35), ('paralisar', 'raio', 'onda', 'paralisar', .4), ('golem_pedra', 'terra', 'invocacao', '', .45), ('guardiao_mata', 'natureza', 'invocacao', 'dividir', .4),
           ('torreta_brasas', 'fogo', 'torreta', '', .4), ('canhao_gelo', 'gelo', 'torreta', '', .4), ('arvore_vida', 'natureza', 'torre', '', .4), ('pira_guerra', 'fogo', 'torre', '', .4),
           ('pes_vento', 'vento', 'passiva', '', .5), ('pacto_sombrio', 'sombra', 'passiva', '', .5), ('faisca_vigia', 'raio', 'projetil', 'automatica', .3), ('reflexo_pedra', 'terra', 'escudo', 'automatica', .35)]
PRONTAS += [('magma', 'fogo', 'projetil', 'dividir', .45, 'terra'), ('nevasca', 'gelo', 'area', '', .4, 'vento'), ('crepusculo', 'luz', 'feixe', '', .4, 'sombra'), ('trovao', 'raio', 'cone', '', .4, 'vento')]
NOMES = {'magma': 'Orbe de Magma', 'nevasca': 'Campo de Nevasca', 'crepusculo': 'Jato de Crepúsculo', 'trovao': 'Sopro de Trovão', 'congelar': 'Congelar', 'paralisar': 'Paralisar', 'guardiao_mata': 'Guardiões da Mata', 'faisca_vigia': 'Faísca Vigia', 'reflexo_pedra': 'Reflexo de Pedra'}


def esquema():
    p = pathlib.Path('data/catalogo.schema.json'); s = json.loads(p.read_text())
    s['properties']['schema_version']['const'] = 13
    params = {k: N(0, 100) for e in ELEMENTOS for k in e['params']}
    params['burn_spread_m'] = N(0, 100)
    tp = {k: N(0, 360) for t in TOQUES for k in t[4]}
    base = {k: FAIXA for f in FORMAS for k in f[8]}
    ide = lambda g: {'type': 'string', 'pattern': f'^{g}[.][a-z0-9_]+$'}
    s['properties']['magic'] = OBJ(['elements', 'forms', 'touches'], {
        'blend': OBJ(['share', 'cost_factor', 'scaled', 'own', 'pairs', 'nouns'], {'nouns': OBJ(OPS, {o: TXT for o in OPS}),'share': N(.1, 1), 'cost_factor': N(1, 3), 'scaled': {'type': 'array', 'items': TXT}, 'own': {'type': 'array', 'items': TXT},
            'pairs': {'type': 'array', 'maxItems': 40, 'items': OBJ(['id', 'elements', 'name', 'text', 'color', 'params'], {'id': ide('blend'), 'elements': {'type': 'array', 'items': ide('element'), 'minItems': 2, 'maxItems': 2},
                'name': TXT, 'text': TXT, 'color': {'type': 'string', 'pattern': '^#[0-9a-f]{6}$'}, 'params': OBJ([], params)})}}),
        'elements': {'type': 'array', 'minItems': 1, 'maxItems': 20, 'items': OBJ(['id', 'name', 'text', 'color', 'damage_factor', 'params', 'names', 'boon'], {
            'id': ide('element'), 'name': TXT, 'text': TXT, 'color': {'type': 'string', 'pattern': '^#[0-9a-f]{6}$'}, 'damage_factor': N(.1, 5), 'params': OBJ([], params), 'names': OBJ(OPS, {o: TXT for o in OPS}), 'boon': OBJ([], {k: N(0, 100) for e in ELEMENTOS for k in e['boon']})})},
        'forms': {'type': 'array', 'minItems': 1, 'maxItems': 20, 'items': OBJ(['id', 'name', 'text', 'operation', 'touches', 'cost', 'cooldown_s', 'cast_s', 'base'], {
            'id': ide('form'), 'name': TXT, 'text': TXT, 'operation': {'enum': OPS}, 'touches': {'type': 'array', 'items': ide('touch'), 'uniqueItems': True}, 'cost': FAIXA, 'cooldown_s': FAIXA, 'cast_s': FAIXA, 'base': OBJ([], base)})},
        'touches': {'type': 'array', 'minItems': 1, 'maxItems': 20, 'items': OBJ(['id', 'name', 'text', 'cost_factor', 'params'], {
            'id': ide('touch'), 'name': TXT, 'text': TXT, 'cost_factor': N(.5, 3), 'params': OBJ([], tp)})}})
    if 'magic' not in s['required']:
        s['required'].append('magic')
    sp = s['properties']['spells']['items']['properties']
    sp['operation'] = {'enum': OPS}
    sp['recipe'] = OBJ(['element', 'form', 'touch', 'power'], {'element2': {'type': 'string', 'pattern': '^(element[.][a-z0-9_]+)?$'}, 'element': ide('element'), 'form': ide('form'), 'touch': {'type': 'string', 'pattern': '^(touch[.][a-z0-9_]+)?$'}, 'power': N(0, 1)})
    lim = {'damage': N(0, 200), 'reach_m': N(1, 60), 'arc_deg': N(10, 360), 'push_m': N(0, 20), 'radius_m': N(.1, 30), 'duration_s': N(.2, 120), 'tick_s': N(.1, 5), 'length_m': N(1, 30), 'height_m': N(.5, 8), 'hp': N(1, 2000), 'dist_m': N(1, 25), 'speed_mps': N(5, 60), 'count': N(1, 30), 'blast_m': N(.3, 12), 'arm_s': N(0, 10), 'max': N(1, 20), 'fall_s': N(0, 5), 'strength': N(0, 5), 'drain_ps': N(0, 50), 'hit_m': N(.5, 5), 'place_m': N(1, 20), 'splash_m': N(0, 12), 'splash_factor': N(0, 1)}
    sp['shield']['properties'].update(retort=N(0, 100), retort_m=N(0, 20))
    for f in FORMAS:
        if f[3] in ('cone', 'zone', 'wall', 'dash', 'beam', 'rain', 'trap', 'summon', 'turret', 'totem', 'passive'):
            sp[f[3]] = OBJ(list(f[8]), {k: lim[k] for k in f[8]})
    p.write_text(json.dumps(s, ensure_ascii=False, indent=2) + '\n')


def dados():
    F = pathlib.Path('data/catalogo.json'); d = json.loads(F.read_text())
    d['schema_version'] = 13
    d['magic'] = {'elements': ELEMENTOS, 'blend': MISTURA,
        'forms': [{'id': 'form.' + a, 'name': b, 'text': c, 'operation': o, 'touches': ['touch.' + t for t in ts], 'cost': cu, 'cooldown_s': re, 'cast_s': pr, 'base': ba} for a, b, c, o, ts, cu, re, pr, ba in FORMAS],
        'touches': [{'id': 'touch.' + a, 'name': b, 'text': c, 'cost_factor': f, 'params': p} for a, b, c, f, p in TOQUES]}
    ids = {'spell.' + p[0] for p in PRONTAS}
    d['spells'] = [s for s in d['spells'] if s['id'] not in ids]
    for i, e, f, t, forca, *mais in PRONTAS:
        el = next(x for x in ELEMENTOS if x['id'] == 'element.' + e); fo = next(x for x in FORMAS if x[0] == f)
        d['spells'].append({'id': 'spell.' + i, 'name': NOMES.get(i, el['names'][fo[3]]), 'text': fo[2], 'operation': fo[3], 'cost': 1, 'cooldown_s': 1, 'cast_s': 1, 'color': el['color'],
            fo[3]: {k: v[0] for k, v in fo[8].items()}, 'recipe': {'element': el['id'], 'form': 'form.' + f, 'touch': 'touch.' + t if t else '', 'power': forca, **({'element2': 'element.' + mais[0]} if mais else {})}, 'balance': 'equilibrado', 'effects': [], 'vfx': []})
    niveis.gravar(F, d)


if __name__ == '__main__':
    esquema(); dados()
