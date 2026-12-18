"""Escreve data/forja.json: marcas, raridades, famílias, componentes, modos de uso e habilidades das peças forjadas.
Uso: python3 tools/dados_forja.py"""
import json, pathlib

# Raridade: peso no sorteio, fator de preço, fama para criar, tem passiva, tem ativa.
RAR = [('comum', 'Comum', '#b9c0c4', 50, 1, 0, 0, 0, 1), ('incomum', 'Incomum', '#5fd36a', 28, 1.6, 0, 0, 0, 1), ('rara', 'Rara', '#4d9dff', 14, 2.6, 1, 0, 0, 2), ('epica', 'Épica', '#b45cff', 6, 4.5, 2, 1, 0, 2), ('lendaria', 'Lendária', '#ffb02e', 2, 8, 3, 1, 1, 2)]
# Marca: tema, cores (a, b, cabo, brilho) e o jeito dela. O efeito vale inteiro na peça principal e um terço nas outras.
MARCAS = [
    ('urso', 'Urso', 'medieval', 'Ferro grosso. Bate devagar e forte.', ('#7a2f22', '#3b2a20', '#3a2012', '#ff9a3d'), {'ritmo': 1.18, 'poder': 1.04, 'passo': -2, 'prot': 1.25, 'coice': 1.2}),
    ('falcao', 'Falcão', 'medieval', 'Leve e veloz. Cada golpe dói menos, mas vem outro.', ('#2f6f8f', '#c9b27a', '#4a3a28', '#7fe3ff'), {'ritmo': .84, 'passo': 2, 'prot': .85, 'vel': 1.12, 'recarga': .85}),
    ('carvalho', 'Carvalho', 'medieval', 'Cabos longos e arcos abertos: alcança mais.', ('#4b6b34', '#8a6a3c', '#5b3a1e', '#b8ff6a'), {'alcance': 1.1, 'arco': 1.08, 'guarda': .9, 'disp': .85}),
    ('aurora', 'Aurora', 'medieval', 'Bênção nas lâminas: ajuda quem vive de magia.', ('#d9b648', '#e9e2cf', '#6b2f4a', '#fff0a0'), {'energia': 5, 'regen': .4, 'arco': 1.05, 'prep': .92}),
    ('tiburcio', 'Tibúrcio', 'contemporaneo', 'Calibre grande e coice de mula.', ('#8f1f1f', '#26282b', '#2a1a12', '#ff6a3d'), {'ritmo': 1.22, 'poder': 1.05, 'coice': 1.5, 'pente': .8, 'prot': 1.2}),
    ('vespa', 'Vespa', 'contemporaneo', 'Cospe bala. Gasta o pente num piscar.', ('#e0a81e', '#1d1f22', '#202224', '#ffe14d'), {'ritmo': .78, 'pente': 1.3, 'disp': 1.25, 'coice': .8, 'passo': 2, 'prot': .9}),
    ('norte', 'Norte', 'contemporaneo', 'Precisão fria: tiro reto, longe e rápido.', ('#e7ebee', '#3a5a78', '#2b3036', '#7fd0ff'), {'disp': .5, 'vel': 1.3, 'alcance': 1.1, 'prep': .95}),
    ('marreco', 'Marreco', 'contemporaneo', 'Barata e feita em casa. Recarrega ligeiro e nunca trava.', ('#3f7d4a', '#8a5a34', '#5a3a22', '#9dff8a'), {'recarga': .65, 'arco': 1.1, 'preco': .7, 'disp': 1.1}),
    ('tita', 'Titã', 'futurista', 'Blocos pesados de fábrica orbital.', ('#c4552d', '#3a3f46', '#23262b', '#ff8a2b'), {'ritmo': 1.2, 'poder': 1.05, 'prot': 1.3, 'passo': -2, 'coice': 1.2}),
    ('orion', 'Órion', 'futurista', 'Óptica de observatório. Nada escapa na distância.', ('#dfe6ee', '#2c4f9e', '#20262e', '#59c8ff'), {'disp': .4, 'vel': 1.35, 'alcance': 1.1}),
    ('kaida', 'Kaida', 'futurista', 'Reflexo puro: gatilho curto, passo leve.', ('#1f2430', '#e0336a', '#15181e', '#ff4d9d'), {'ritmo': .8, 'passo': 3, 'recarga': .85, 'prot': .85}),
    ('nebula', 'Nébula', 'futurista', 'Células vivas que devolvem energia.', ('#5a3a9a', '#1f7f86', '#231c34', '#9d7bff'), {'energia': 6, 'regen': .5, 'pente': 1.2, 'arco': 1.06}),
]
M, C, F = 'medieval', 'contemporaneo', 'futurista'
T = (M, C, F)
# Peça: (forma, nome, temas, efeito). O primeiro nome de cada principal entra no nome do item.
PECAS = {
    'lamina': [('reta', 'Espada', (M,), {}), ('larga', 'Montante', (M,), {'ritmo': 1.25, 'alcance': 1.1, 'arco': 1.1, 'modo': 'pesado'}), ('ondulada', 'Flamejante', (M,), {'poder': 1.04, 'modo': 'rapido'}), ('curva', 'Cimitarra', (M,), {'arco': 1.25, 'ritmo': .95, 'modo': 'giro'}), ('quebrada', 'Espada partida', (M,), {'alcance': .88, 'ritmo': .85, 'modo': 'onda'}),
               ('taco', 'Taco', (C,), {}), ('pregos', 'Taco de pregos', (C,), {'ritmo': 1.08, 'poder': 1.04, 'modo': 'pesado'}), ('cano', 'Cano', (C,), {'ritmo': 1.15, 'arco': .9, 'modo': 'arremesso'}), ('katana', 'Katana', (C,), {'ritmo': .9, 'alcance': 1.08, 'modo': 'estocada'}), ('serra', 'Motosserra', (C,), {'ritmo': .7, 'alcance': .92, 'arco': .8, 'modo': 'giro'}),
               ('energia', 'Sabre', (F,), {}), ('dupla', 'Lâmina dupla', (F,), {'ritmo': .88, 'modo': 'rapido'}), ('vibro', 'Vibrolâmina', (F,), {'ritmo': 1.12, 'arco': 1.1, 'modo': 'onda'}), ('cristal', 'Lâmina de cristal', (F,), {'poder': 1.04, 'modo': 'onda'}), ('segmentada', 'Lâmina-chicote', (F,), {'alcance': 1.25, 'arco': .75, 'modo': 'giro'})],
    'curta': [('reta', 'Punhal', (M,), {}), ('folha', 'Adaga de folha', (M,), {'arco': 1.15, 'modo': 'giro'}), ('garra', 'Garra', (M,), {'ritmo': .88, 'alcance': .92, 'modo': 'rapido'}), ('tridente', 'Sai', (M,), {'guarda': .8, 'modo': 'estocada'}), ('rompe', 'Rompe-malha', (M,), {'ritmo': 1.1, 'poder': 1.04, 'modo': 'arremesso'}),
              ('facao', 'Facão', (C,), {'alcance': 1.12, 'ritmo': 1.12, 'modo': 'pesado'}), ('tatica', 'Faca tática', (C,), {'modo': 'arremesso'}), ('karambit', 'Karambit', (C,), {'ritmo': .85, 'alcance': .92, 'modo': 'rapido'}), ('chave', 'Chave inglesa', (C,), {'ritmo': 1.18, 'poder': 1.04, 'modo': 'arremesso'}), ('gelo', 'Picador', (C,), {'arco': .7, 'poder': 1.05, 'modo': 'estocada'}),
              ('energia', 'Punhal de luz', (F,), {}), ('laser', 'Estilete laser', (F,), {'ritmo': .88, 'arco': .85, 'modo': 'estocada'}), ('agulha', 'Agulhas', (F,), {'ritmo': .82, 'modo': 'arremesso'}), ('plasma', 'Faca de plasma', (F,), {'ritmo': 1.1, 'arco': 1.15, 'modo': 'onda'}), ('cristal', 'Estilhaço', (F,), {'poder': 1.04, 'modo': 'rapido'})],
    'pesada': [('martelo', 'Martelo', (M,), {}), ('machado', 'Machado', (M,), {'ritmo': .88, 'arco': 1.15, 'modo': 'giro'}), ('machado_duplo', 'Machado duplo', (M,), {'ritmo': 1.08, 'arco': 1.2, 'modo': 'giro'}), ('maca', 'Maça', (M,), {'ritmo': .92, 'modo': 'pesado'}), ('picareta', 'Picareta', (M,), {'arco': .7, 'poder': 1.05, 'modo': 'estocada'}),
               ('marreta', 'Marreta', (C,), {}), ('bombeiro', 'Machado de bombeiro', (C,), {'ritmo': .9, 'arco': 1.15, 'modo': 'giro'}), ('hidrante', 'Hidrante', (C,), {'ritmo': 1.2, 'poder': 1.05, 'modo': 'pesado'}), ('engrenagem', 'Engrenagem', (C,), {'arco': 1.1, 'modo': 'arremesso'}), ('bloco', 'Bloco de concreto', (C,), {'ritmo': 1.12, 'modo': 'pesado'}),
               ('pulso', 'Martelo de pulso', (F,), {'modo': 'onda'}), ('foice', 'Foice de plasma', (F,), {'arco': 1.3, 'ritmo': .92, 'modo': 'giro'}), ('gravidade', 'Esmagador', (F,), {'ritmo': 1.15, 'poder': 1.05, 'modo': 'pesado'}), ('pistao', 'Pistão', (F,), {'ritmo': .85, 'arco': .85, 'modo': 'rapido'}), ('lamina', 'Alabarda', (F,), {'alcance': 1.12, 'modo': 'onda'})],
    'cabo': [('couro', 'Cabo de couro', (M, C), {'ritmo': .97}), ('reto', 'Cabo de madeira', (M, C), {'poder': 1.02}), ('trancado', 'Cabo trançado', (M, C, F), {'prep': .92}), ('anatomico', 'Cabo anatômico', (C, F), {'ritmo': .95, 'arco': .97}), ('tecnico', 'Cabo de circuito', (F,), {'energia': 4})],
    'haste': [('madeira', 'Haste de madeira', (M, C), {'ritmo': .97}), ('ferro', 'Haste de ferro', (M, C, F), {'ritmo': 1.06, 'poder': 1.03}), ('torcida', 'Haste torcida', (M,), {'arco': 1.08}), ('grossa', 'Haste grossa', (C, F), {'guarda': .88, 'ritmo': 1.04}), ('tecnica', 'Haste de circuito', (F,), {'energia': 5, 'alcance': 1.04})],
    'guarda': [('cruz', 'Guarda em cruz', (M,), {'guarda': .9}), ('disco', 'Guarda de disco', (M, C), {'ritmo': .97}), ('asas', 'Guarda de asas', (M, F), {'energia': 4}), ('gancho', 'Guarda de gancho', (M, C), {'arco': 1.06}), ('cesto', 'Guarda de cesto', (M, C), {'guarda': .8, 'ritmo': 1.03}), ('anel', 'Anel simples', T, {'ritmo': .95, 'guarda': 1.1}), ('tecnica', 'Guarda magnética', (C, F), {'guarda': .86, 'prep': .96})],
    'pomo': [('esfera', 'Pomo redondo', T, {'ritmo': .98}), ('anel', 'Pomo de anel', T, {'prep': .93}), ('gema', 'Pomo de gema', (M, F), {'regen': .5}), ('garra', 'Pomo de garra', (M, C, F), {'poder': 1.02}), ('peso', 'Contrapeso', T, {'ritmo': 1.05, 'poder': 1.03})],
    'amarra': [('fita', 'Fita', T, {'passo': 1}), ('corrente', 'Corrente', T, {'alcance': 1.03}), ('pena', 'Penas', (M, C), {'ritmo': .98}), ('amuleto', 'Amuleto', T, {'energia': 4}), ('pano', 'Bandagem', T, {'prep': .95})],
    'placa': [('redonda', 'Broquel', (M,), {'ritmo': .9}), ('heraldica', 'Escudo heráldico', (M,), {}), ('torre', 'Escudo-torre', (M,), {'guarda': .75, 'arcog': 1.15, 'passo': -4, 'ritmo': 1.15}), ('tabuas', 'Escudo de tábuas', (M, C), {'poder': 1.05}),
              ('tatica', 'Escudo tático', (C,), {'arcog': 1.1, 'passo': -2}), ('porta', 'Porta de carro', (C,), {'guarda': .8, 'ritmo': 1.15}), ('transito', 'Placa de trânsito', (C,), {'ritmo': .88, 'modo': 'arremesso'}),
              ('hexagonal', 'Barreira', (F,), {}), ('aletas', 'Escudo de aletas', (F,), {'ritmo': .9, 'modo': 'onda'}), ('meia_lua', 'Meia-lua', (F,), {'arcog': 1.1, 'modo': 'giro'})],
    'borda': [('lisa', 'Borda lisa', T, {'ritmo': .96}), ('espinhos', 'Borda de espinhos', T, {'poder': 1.08}), ('rebites', 'Rebites', T, {'guarda': .92}), ('garras', 'Garras', T, {'arco': 1.1}), ('luz', 'Borda de luz', (F, M), {'energia': 5})],
    'umbo': [('cupula', 'Umbo', (M, C), {'guarda': .93}), ('espigao', 'Espigão', T, {'poder': 1.08, 'modo': 'estocada'}), ('gema', 'Gema', (M, F), {'regen': .5}), ('cruz', 'Reforço em cruz', (M, C), {'arcog': 1.06}), ('farol', 'Farol', (C,), {'prep': .9}), ('projetor', 'Projetor', (F,), {'arcog': 1.08})],
    # corpo: ciclo entre tiros, pente, dispersão; auto = segura o botão
    'corpo_p': [('pistola', 'Pistola', (C,), {'ciclo': .34, 'mag': 12}), ('revolver', 'Revólver', (C,), {'ciclo': .62, 'mag': 6, 'prep': 1.3, 'modo': 'leque'}), ('compacta', 'Submetralhadora', (C,), {'ciclo': .12, 'mag': 26, 'auto': 1, 'disp': 2.4, 'modo': 'rajada'}),
                ('pistola_laser', 'Pistola laser', (F,), {'ciclo': .3, 'mag': 14, 'modo': 'sobrecarga'}), ('pistola_orbe', 'Orbe de mão', (F,), {'ciclo': .55, 'mag': 8, 'splash': 1.4, 'modo': 'leque'})],
    'corpo_f': [('fuzil', 'Fuzil', (C,), {'ciclo': .15, 'mag': 28, 'auto': 1, 'disp': 1.6, 'modo': 'preciso'}), ('bullpup', 'Carabina', (C,), {'ciclo': .5, 'mag': 24, 'rajada': 3, 'modo': 'automatico'}), ('ferrolho', 'Rifle de ferrolho', (C,), {'ciclo': 1.25, 'mag': 5, 'disp': .2, 'vel': 1.5}), ('tambor', 'Lança-granadas', (C,), {'ciclo': 1.1, 'mag': 5, 'splash': 2.4, 'grav': 9, 'vel': .45, 'modo': 'leque'}),
                ('rifle_laser', 'Rifle laser', (F,), {'ciclo': .42, 'mag': 18, 'modo': 'sobrecarga'}), ('trilhos', 'Canhão de trilhos', (F,), {'ciclo': 1.35, 'mag': 4, 'disp': .1, 'vel': 1.9}), ('reator', 'Reator', (F,), {'ciclo': .13, 'mag': 34, 'auto': 1, 'disp': 2, 'modo': 'granada'})],
    'corpo_e': [('escopeta', 'Escopeta', (C,), {'ciclo': .85, 'mag': 6, 'tiros': 7, 'disp': 5, 'modo': 'preciso'}), ('tambor', 'Escopeta de tambor', (C,), {'ciclo': .42, 'mag': 10, 'tiros': 6, 'disp': 7, 'modo': 'rajada'})],
    'corpo_c': [('besta', 'Besta', (M,), {'ciclo': 1.2, 'mag': 1}), ('besta_ferro', 'Besta de repetição', (M,), {'ciclo': .5, 'mag': 5, 'disp': 1.6, 'modo': 'rajada'}), ('besta_entalhada', 'Besta rúnica', (M,), {'ciclo': 1.1, 'mag': 2, 'splash': 1.3, 'modo': 'leque'})],
    'arco': [('simples', 'Arco de teixo', (M,), {}), ('recurvo', 'Arco recurvo', (M,), {'vel': 1.25, 'ritmo': 1.06}), ('chifre', 'Arco de chifre', (M,), {'poder': 1.05, 'coice': 1.2}), ('duplo', 'Arco duplo', (M,), {'tiros': 2, 'disp': 1.8})],
    'cano': [('curto', 'Cano curto', (C,), {'ritmo': .92, 'alcance': .7, 'disp': 1.35}), ('medio', 'Cano médio', (C,), {}), ('longo', 'Cano longo', (C,), {'alcance': 1.3, 'vel': 1.2, 'disp': .6, 'ritmo': 1.06}), ('duplo', 'Cano duplo', (C,), {'tiros': 2, 'disp': 1.5}), ('largo', 'Cano largo', (C,), {'calibre': 1.6, 'vel': .85, 'alcance': .85}), ('silenciado', 'Cano silenciado', (C,), {'coice': .6, 'disp': .85, 'quieto': 1}), ('rotativo', 'Canos rotativos', (C,), {'ritmo': .78, 'disp': 1.5, 'pente': 1.3}),
             ('emissor', 'Emissor', (F,), {}), ('bobinas', 'Bobinas', (F,), {'vel': 1.4, 'alcance': 1.25, 'ritmo': 1.08}), ('prisma', 'Prisma', (F,), {'tiros': 3, 'disp': 2}), ('boca_dupla', 'Boca dupla', (F,), {'tiros': 2, 'calibre': 1.2, 'disp': 1.3})],
    'punho': [('liso', 'Punho liso', (C,), {'ritmo': .98}), ('madeira', 'Punho de madeira', (C,), {'coice': .85}), ('borracha', 'Punho emborrachado', (C, F), {'disp': .85}), ('vazado', 'Punho vazado', (C, F), {'passo': 1.5}), ('luz', 'Punho de circuito', (F,), {'energia': 5})],
    'pente': [('reto', 'Pente reto', (C,), {}), ('curvo', 'Pente curvo', (C,), {'pente': 1.25, 'recarga': 1.1}), ('tambor', 'Tambor', (C,), {'pente': 1.9, 'recarga': 1.5, 'passo': -2}), ('curto', 'Pente curto', (C, F), {'pente': .7, 'recarga': .65}), ('duplo', 'Pente duplo', (C,), {'pente': 1.1, 'recarga': .8}), ('celula', 'Célula', (F,), {}), ('tanque', 'Tanque', (F,), {'pente': 1.7, 'recarga': 1.4})],
    'coronha': [('madeira', 'Coronha de madeira', (M, C), {'coice': .75}), ('tatica', 'Coronha tática', (C, F), {'coice': .7, 'disp': .9}), ('vazada', 'Coronha vazada', (C, F), {'ritmo': .97, 'passo': 1}), ('curta', 'Sem coronha', T, {'passo': 3, 'coice': 1.4, 'disp': 1.2}), ('arame', 'Coronha dobrável', (C,), {'passo': 2, 'recarga': .92}), ('propulsor', 'Coronha propulsora', (F,), {'passo': 2, 'coice': .8})],
    'mira': [('ferro', 'Mira de ferro', T, {'zoom': 48}), ('ponto', 'Ponto vermelho', (C, F), {'zoom': 42, 'disp': .9}), ('holo', 'Mira holográfica', (C, F), {'zoom': 36, 'disp': .92}), ('luneta', 'Luneta', T, {'zoom': 22, 'disp': .8, 'ritmo': 1.02}), ('longa', 'Luneta longa', T, {'zoom': 11, 'disp': .65, 'ritmo': 1.06})],
    'acess': [('nenhum', 'Trilho livre', (C, F), {'passo': 1}), ('laser', 'Mira laser', (C, F), {'disp': .7}), ('empunhadura', 'Empunhadura', (C, F), {'coice': .65}), ('baioneta', 'Baioneta', (C,), {'modo': 'baioneta'}), ('granada', 'Lança-granada', (C, F), {'modo': 'granada', 'ritmo': 1.04}), ('bateria', 'Bateria extra', (F,), {'pente': 1.15, 'energia': 4})],
    # armaduras e relíquias
    'casco': [('redondo', 'Elmo', (M,), {'prot': 10}), ('conico', 'Elmo cônico', (M,), {'prot': 9, 'resist': 1}), ('capuz', 'Capuz', (M, C), {'prot': 5, 'passo': 2}), ('tatico', 'Capacete', (C,), {'prot': 10}), ('angular', 'Capacete neural', (F,), {'prot': 9, 'energia': 6})],
    'viseira': [('nenhuma', 'Rosto livre', T, {'passo': 1}), ('grade', 'Grade', (M,), {'prot': 3}), ('bico', 'Bico de corvo', (M,), {'resist': 2}), ('oculos', 'Óculos', (C,), {'recarga_magia': 4}), ('visor', 'Visor', (C, F), {'energia': 6})],
    'crista': [('nenhuma', 'Sem enfeite', T, {'prot': 1}), ('pluma', 'Plumas', (M,), {'esquiva': .95}), ('chifres', 'Chifres', (M,), {'dano': 2}), ('moicano', 'Moicano', (C,), {'dano': 2}), ('antena', 'Antena', (C, F), {'regen': .5})],
    'forro': [('la', 'Forro de lã', (M, C), {'vida': 5}), ('malha', 'Cota de malha', (M,), {'prot': 5, 'passo': -1}), ('couro', 'Forro de couro', (M, C), {'passo': 1.5}), ('fibra', 'Fibra balística', (C, F), {'prot': 4}), ('gel', 'Gel cinético', (F,), {'resist': 2, 'vida': 2})],
    'placa_peito': [('lisa', 'Couraça', (M,), {'prot': 18, 'passo': -1}), ('escamas', 'Cota de escamas', (M,), {'prot': 14}), ('tiras', 'Arreio', T, {'prot': 7, 'passo': 3, 'dano': 2}), ('colete', 'Colete', (C,), {'prot': 16}), ('exo', 'Exoplaca', (F,), {'prot': 15, 'energia': 8})],
    'ombro': [('placas', 'Ombreiras de placa', (M,), {'prot': 6}), ('espinhos', 'Ombreiras de espinhos', (M, C), {'prot': 3, 'dano': 2}), ('quadrado', 'Ombreiras táticas', (C, F), {'prot': 5}), ('pele', 'Ombreiras de pele', (M,), {'vida': 5}), ('energia', 'Ombreiras de campo', (F,), {'resist': 2.5})],
    'fecho': [('fivela', 'Fivela', T, {'prot': 2}), ('engate', 'Engate rápido', (C, F), {'esquiva': .94}), ('broche', 'Broche', (M, F), {'regen': .5}), ('cadarco', 'Cadarço', (M, C), {'passo': 1})],
    'bota': [('couro', 'Botas de couro', (M, C), {'prot': 3, 'passo': 4}), ('placa', 'Grevas', (M,), {'prot': 9}), ('tatica', 'Coturnos', (C,), {'prot': 6, 'passo': 2}), ('propulsora', 'Botas propulsoras', (F,), {'passo': 4, 'esquiva': .85, 'prot': 3})],
    'sola': [('lisa', 'Sola lisa', T, {'passo': 1.5}), ('cravos', 'Sola de cravos', T, {'firme': 15}), ('mola', 'Sola de mola', (C, F), {'esquiva': .9}), ('chumbo', 'Sola de chumbo', (M, C), {'prot': 4, 'passo': -1.5, 'firme': 25})],
    'nucleo': [('gema', 'Gema', (M,), {'magia': 6}), ('olho', 'Olho', T, {'magia': 4, 'energia': 8}), ('runa', 'Runa', (M, F), {'recarga_magia': 8}), ('chip', 'Chip', (C, F), {'regen': 1.2}), ('orbe', 'Orbe', T, {'energia': 18})],
    'engaste': [('garras', 'Engaste de garras', T, {'magia': 3}), ('moldura', 'Moldura', T, {'vida': 4}), ('asas', 'Engaste de asas', (M, F), {'passo': 1.5}), ('caixa', 'Caixa', (C, F), {'resist': 1.5})],
    'corrente': [('elos', 'Corrente de elos', T, {'prot': 3}), ('cordao', 'Cordão', (M, C), {'energia': 6}), ('pulseira', 'Pulseira', (C, F), {'recarga_magia': 4})],
}
SEM_MODELO = ['forro', 'fecho', 'sola']
# Encaixes em metros, no espaço do Godot (x, y para cima, z; cano aponta para +Z).
Z = lambda x, y, z: [x, z, -y]
FAM = []
def fam(id, nome, grupo, temas, modelo, principal, base, enc, **k):
    FAM.append({'id': id, 'name': nome, 'group': grupo, 'themes': list(temas), 'model': modelo, 'main': principal, 'base': base, 'slots': enc, **k})
def melee(h=.16, s=1, pomo=-.15): return {'cabo': [0, 0, 0, s], 'guarda': [0, h, 0, s], 'pomo': [0, pomo, 0, s], 'amarra': [0, pomo + .03, 0, s]}
MOD3 = {M: 'espada', C: 'taco', F: 'lamina_energia'}
fam('lamina', 'Lâmina', 'corpo', T, MOD3, 'lamina', 'weapon.espada', {'lamina': [0, .17, 0, 1], **melee()}, reach=[1.6, 2.8], arc=[40, 160])
fam('curta', 'Arma curta', 'corpo', T, {M: 'adaga', C: 'facao', F: 'punhal_energia'}, 'curta', 'weapon.adaga', {'curta': [0, .13, 0, 1], **melee(.12, .8, -.125)}, reach=[1.3, 2.1], arc=[40, 130])
fam('pesada', 'Arma pesada', 'corpo', T, {M: 'martelo', C: 'marreta', F: 'marreta_energia'}, 'pesada', 'weapon.martelo', {'pesada': [0, 1.03, 0, 1], 'haste': [0, 0, 0, 1], 'pomo': [0, -.4, 0, 1], 'amarra': [0, .3, 0, 1.2]}, reach=[1.8, 3], arc=[45, 170])
fam('escudo', 'Escudo', 'corpo', T, {M: 'escudo', C: 'escudo_tatico', F: 'escudo_energia'}, 'placa', 'weapon.escudo', {'placa': [0, 0, 0, 1], 'borda': [0, 0, 0, 1], 'umbo': [0, 0, .02, 1], 'amarra': [.2, .1, .03, 1]}, reach=[1.4, 2.1], arc=[60, 130])
fam('besta', 'Besta', 'distancia', (M,), {M: 'besta'}, 'corpo_c', 'weapon.besta', {'corpo_c': [0, 0, 0, 1], 'arco': Z(0, -.42, .07) + [1], 'coronha': Z(0, .12, .04) + [1], 'mira': Z(0, -.02, .1) + [1], 'amarra': Z(0, -.3, .03) + [1]}, dps=21.5, reload=.9, reach=[25, 60])
PS = {'cano': Z(0, -.22, .1) + [1], 'punho': [0, .0, 0, 1], 'mira': Z(0, -.07, .134) + [.85], 'acess': Z(0, -.17, .049) + [.75]}
fam('pistola', 'Arma de mão', 'distancia', (C, F), {C: 'pistola', F: 'pistola'}, 'corpo_p', 'weapon.pistola', {'corpo_p': [0, 0, 0, 1], **PS, 'pente': Z(0, .042, -.1) + [.62]}, dps=20.5, reload=1.3, reach=[18, 45], one=True)
LG = {'cano': Z(0, -.39, .09) + [1], 'punho': [0, .0, 0, 1], 'pente': Z(0, -.25, .03) + [1], 'coronha': Z(0, .07, .07) + [1], 'mira': Z(0, -.12, .149) + [1], 'acess': Z(0, -.46, .066) + [.9]}
fam('fuzil', 'Arma longa', 'distancia', (C, F), {C: 'fuzil', F: 'rifle'}, 'corpo_f', 'weapon.fuzil', {'corpo_f': [0, 0, 0, 1], **LG}, dps=21.5, reload=1.9, reach=[30, 70])
fam('espingarda', 'Espingarda', 'distancia', (C,), {C: 'espingarda'}, 'corpo_e', 'weapon.espingarda', {'corpo_e': [0, 0, 0, 1], **{k: LG[k] for k in ('cano', 'punho', 'coronha', 'mira')}, 'acess': Z(0, -.46, .064) + [.9]}, dps=27, reload=2.1, reach=[12, 22])
fam('elmo', 'Elmo', 'armadura', T, {}, 'casco', '', {'casco': [0, 0, 0, 1], 'viseira': [0, 0, 0, 1], 'crista': [0, 0, 0, 1], 'forro': None})
fam('peitoral', 'Peitoral', 'armadura', T, {}, 'placa_peito', '', {'placa_peito': [0, 0, 0, 1], 'ombro': [0, 0, 0, 1], 'forro': None, 'fecho': None})
fam('botas', 'Botas', 'armadura', T, {}, 'bota', '', {'bota': [0, 0, 0, 1], 'sola': None, 'fecho': None})
fam('reliquia', 'Relíquia', 'armadura', T, {}, 'nucleo', '', {'nucleo': [0, 0, 0, 1], 'engaste': [0, 0, 0, 1], 'corrente': [0, .13, 0, 1]})
SLOTS = {'lamina': 'Lâmina', 'curta': 'Lâmina', 'pesada': 'Cabeça', 'cabo': 'Cabo', 'haste': 'Haste', 'guarda': 'Guarda', 'pomo': 'Pomo', 'amarra': 'Amarração', 'placa': 'Placa', 'borda': 'Borda', 'umbo': 'Centro', 'corpo_p': 'Corpo', 'corpo_f': 'Corpo', 'corpo_e': 'Corpo', 'corpo_c': 'Corpo', 'arco': 'Arco', 'cano': 'Cano', 'punho': 'Punho', 'pente': 'Pente', 'coronha': 'Coronha', 'mira': 'Mira', 'acess': 'Acessório',
         'casco': 'Casco', 'viseira': 'Viseira', 'crista': 'Crista', 'forro': 'Forro', 'placa_peito': 'Placa', 'ombro': 'Ombreiras', 'fecho': 'Fecho', 'bota': 'Cano da bota', 'sola': 'Sola', 'nucleo': 'Núcleo', 'engaste': 'Engaste', 'corrente': 'Corrente'}
# Modo alternativo: fatores sobre a arma pronta.
MODOS = {
    'estocada': ('Estocada', 'Longe e estreito.', {'reach': 1.22, 'arc_abs': 28, 'cycle': .95, 'damage': 1}), 'giro': ('Giro', 'Acerta em volta de você.', {'reach': .92, 'arc_abs': 340, 'cycle': 1.4, 'damage': 1.1}),
    'pesado': ('Golpe pesado', 'Lento e muito mais forte.', {'cycle': 1.6, 'damage': 1.6}), 'rapido': ('Golpes rápidos', 'Seguidos e mais leves.', {'cycle': .64, 'damage': .62}),
    'onda': ('Onda de corte', 'O golpe voa para a frente.', {'projectile': {'speed_mps': 19, 'radius_m': .45, 'gravity': 0}, 'reach_abs': 13, 'cycle': 1.35, 'damage': .72, 'look': 'onda'}),
    'arremesso': ('Arremesso', 'Lança a arma, que volta à mão.', {'projectile': {'speed_mps': 24, 'radius_m': .2, 'gravity': 4}, 'reach_abs': 18, 'cycle': 1.45, 'damage': .85, 'look': 'arma'}),
    'rajada': ('Rajada', 'Três tiros por toque.', {'burst': 3, 'cycle': 2.6, 'damage': .9}), 'automatico': ('Automático', 'Segure para continuar atirando.', {'auto': True, 'burst': 1, 'cycle': .3, 'damage': .9, 'spread': 1.6}),
    'preciso': ('Tiro preciso', 'Um tiro só, reto e forte.', {'auto': False, 'shots': 1, 'burst': 1, 'cycle_min': .8, 'spread': .15, 'speed': 1.4, 'keep_dps': .95, 'reach': 1.3}),
    'leque': ('Leque', 'Abre vários tiros de uma vez.', {'shots': 5, 'spread_abs': 9, 'cycle': 1.5, 'damage': .3}), 'sobrecarga': ('Sobrecarga', 'Carrega antes e gasta três cargas.', {'windup_abs': .7, 'cycle': 1.3, 'damage': 2.7, 'radius': 2.2, 'ammo': 3, 'splash': 1.2}),
    'granada': ('Granada', 'Explode onde cai e gasta quatro tiros.', {'auto': False, 'shots': 1, 'burst': 1, 'projectile': {'speed_mps': 22, 'radius_m': .12, 'gravity': 11, 'splash_m': 2.6, 'splash_factor': .6}, 'damage_abs': 30, 'cycle_min': 1.1, 'ammo': 4, 'look': 'granada'}),
    'baioneta': ('Baioneta', 'Estocada de perto, sem gastar munição.', {'melee': {'reach_m': 2.2, 'arc_deg': 45, 'windup_s': .25, 'active_s': .1, 'recovery_s': .35, 'damage': 18}, 'look': 'baioneta'}),
}
# Passiva: grupo (corpo, distancia, armas, armadura), efeito. boon = mesmos bônus das magias passivas.
PASSIVAS = [
    ('sede', 'da Sede', 'armas', 'Rouba 10% do dano como vida.', {'boon': {'steal_pct': 10}}), ('passo', 'do Vento', 'armas', 'Você anda 10% mais rápido com ela na mão.', {'boon': {'speed_pct': 10}}), ('muralha', 'da Muralha', 'armas', 'Recebe 10% menos dano com ela na mão.', {'boon': {'resist_pct': 10}}),
    ('brasa', 'da Brasa', 'armas', 'Põe fogo em quem acerta.', {'element': 'fogo'}), ('geada', 'da Geada', 'armas', 'Esfria quem acerta. Dois golpes seguidos congelam.', {'element': 'gelo'}), ('faisca', 'do Trovão', 'armas', 'A corrente salta para quem está perto.', {'element': 'raio'}), ('espinheiro', 'do Espinheiro', 'armas', 'Enraíza quem apanha repetidas vezes.', {'element': 'natureza'}), ('sombra', 'da Sombra', 'armas', 'Atrapalha a visão de quem acerta.', {'element': 'sombra'}), ('tremor', 'do Tremor', 'corpo', 'Cada golpe empurra como terra caindo.', {'element': 'terra'}),
    ('embalo', 'do Embalo', 'armas', 'Cada acerto acelera o próximo golpe, até 30%.', {'haste': 6, 'haste_max': 30, 'haste_s': 4}), ('execucao', 'do Carrasco', 'armas', '35% a mais em quem tem menos de um terço da vida.', {'low_target': 35}), ('furia', 'da Fúria', 'armas', 'Quanto menos vida você tem, mais ela bate: até 30%.', {'low_self': 30}), ('primeiro', 'da Emboscada', 'armas', '40% a mais em quem está com a vida cheia.', {'full_target': 40}),
    ('quarto', 'do Quarto Sino', 'armas', 'O quarto acerto seguido bate em dobro.', {'nth': 4, 'nth_factor': 2}), ('estilhaco', 'do Estilhaço', 'armas', 'O acerto explode em volta com 35% do dano.', {'splash_m': 2.4, 'splash_factor': .35}), ('colheita', 'da Colheita', 'armas', 'Eliminar alguém devolve 25 de vida e enche o pente.', {'kill_heal': 25}), ('fonte', 'da Fonte', 'armas', 'Cada acerto devolve 4 de energia.', {'hit_energy': 4}),
    ('ricochete', 'do Ricochete', 'distancia', 'O tiro bate na parede e volta, até duas vezes.', {'bounce': 2}), ('perfurante', 'da Agulha', 'distancia', 'O tiro atravessa quem acerta.', {'pierce': 3}), ('cacadora', 'da Caçada', 'distancia', 'O tiro faz curva atrás do alvo.', {'homing': 2.2}),
    ('espinhos', 'dos Espinhos', 'armadura', 'Quem bate de perto leva 20% de volta.', {'thorns': 20}), ('regenera', 'da Seiva', 'armadura', 'Recupera 1,5 de vida por segundo.', {'boon': {'regen_hps': 1.5}}), ('conserta', 'do Artesão', 'armadura', 'A proteção se refaz, 2 por segundo, até 40.', {'boon': {'armor_hps': 2, 'armor_cap': 40}}), ('rocha', 'da Rocha', 'armadura', 'Recebe 8% menos dano e quase não é empurrado.', {'boon': {'resist_pct': 8, 'steady_pct': 40}}), ('segunda', 'da Segunda Chance', 'armadura', 'Uma vez por luta, o golpe fatal deixa você com 1 de vida e um escudo.', {'second': 35}),
    ('folego', 'do Último Fôlego', 'armadura', 'Com menos de 30% da vida, ganha um escudo de 35. Volta a valer depois de 30 s.', {'last': 35, 'last_s': 30}), ('mago', 'do Mago', 'armadura', 'Magias recarregam 20% mais rápido.', {'boon': {'recharge_pct': 20}}), ('lebre', 'da Lebre', 'armadura', 'Você anda 8% mais rápido.', {'boon': {'speed_pct': 8}}), ('guerra', 'da Guerra', 'armadura', 'Causa 7% mais dano.', {'boon': {'damage_pct': 7}}),
]
# Ativa lendária: uma magia pronta, sem gastar energia, com recarga própria.
ATIVAS = [
    ('meteoros', 'Chuva de Brasas', 'armas', 'fogo', 'chuva', '', .7, 26), ('sopro', 'Sopro do Dragão', 'armas', 'fogo', 'cone', '', .75, 18), ('lanca', 'Lança Glacial', 'armas', 'gelo', 'projetil', 'carregar', .85, 18), ('inverno', 'Fim de Inverno', 'armas', 'gelo', 'onda', 'paralisar', .7, 28), ('tempestade', 'Tempestade Presa', 'armas', 'raio', 'feixe', '', .75, 22), ('salto', 'Salto do Trovão', 'armas', 'raio', 'avanco', '', .8, 14), ('cerco', 'Cerco de Espinhos', 'armas', 'natureza', 'area', 'durar', .7, 24), ('matilha', 'Matilha', 'armas', 'natureza', 'invocacao', '', .7, 34),
    ('ciclone', 'Ciclone', 'armas', 'vento', 'area', '', .75, 22), ('lamina_vento', 'Três Ventos', 'armas', 'vento', 'projetil', 'dividir', .8, 16), ('terremoto', 'Terremoto', 'armas', 'terra', 'onda', 'paralisar', .75, 28), ('golem', 'Golem de Bolso', 'armas', 'terra', 'invocacao', 'durar', .75, 38), ('juizo', 'Juízo', 'armas', 'luz', 'chuva', '', .75, 26), ('sentinela', 'Sentinela', 'armas', 'raio', 'torreta', 'durar', .7, 34), ('eclipse', 'Eclipse', 'armas', 'sombra', 'cone', '', .8, 20), ('fenda', 'Fenda Sombria', 'armas', 'sombra', 'armadilha', 'explodir', .85, 20),
    ('egide', 'Égide', 'armadura', 'luz', 'escudo', '', .8, 30), ('casca', 'Casca de Pedra', 'armadura', 'terra', 'escudo', '', .85, 30), ('fuga', 'Passo do Vento', 'armadura', 'vento', 'avanco', '', .7, 12), ('bencao', 'Torre de Campo', 'armadura', 'luz', 'torre', '', .7, 36), ('brasao', 'Manto de Chamas', 'armadura', 'fogo', 'escudo', '', .75, 30), ('muro', 'Muro de Gelo', 'armadura', 'gelo', 'parede', '', .7, 24), ('repulsa', 'Repulsa', 'armadura', 'vento', 'onda', '', .7, 18),
]
# Tudo do mundo: preços, quanto cada luta deixa cair, estoque do ferreiro.
# Módulos: instalados numa arma pronta, um por encaixe. Grupo: armas (todas), corpo ou distancia. Todo módulo troca uma coisa por outra.
# (id, nome, grupo, texto, efeitos, preço, extra). extra: element = efeito do elemento em cada acerto; part = troca a peça que aparece; color = brilho na arma.
MODULOS = [
    ('flamejante', 'Módulo flamejante', 'armas', 'Cada acerto queima o alvo. Bate um pouco mais fraco.', {'poder': .94}, 1.4, {'element': 'fogo', 'color': '#ff7a24'}),
    ('gelido', 'Módulo gélido', 'armas', 'Cada acerto deixa o alvo lento. Bate um pouco mais fraco.', {'poder': .94}, 1.4, {'element': 'gelo', 'color': '#7fdcff'}),
    ('eletrico', 'Módulo elétrico', 'armas', 'O acerto salta para outro inimigo perto. Bate um pouco mais fraco.', {'poder': .94}, 1.4, {'element': 'raio', 'color': '#9d8bff'}),
    ('sombrio', 'Módulo sombrio', 'armas', 'Cada acerto rouba um pouco de vida e encurta a visão do alvo. Bate mais fraco.', {'poder': .92}, 1.6, {'element': 'sombra', 'color': '#a24be0'}),
    ('radiante', 'Módulo radiante', 'armas', 'Cada acerto dá um pouco de escudo e mostra o alvo no minimapa. Bate mais fraco.', {'poder': .92}, 1.6, {'element': 'luz', 'color': '#ffd45a'}),
    ('vendaval', 'Módulo de vendaval', 'armas', 'Cada acerto empurra o alvo. Bate um pouco mais fraco.', {'poder': .95}, 1.2, {'element': 'vento', 'color': '#bff0df'}),
    ('sismico', 'Módulo sísmico', 'armas', 'Cada acerto quebra a guarda e interrompe. Golpeia e atira mais devagar.', {'ritmo': 1.1}, 1.5, {'element': 'terra', 'color': '#c98d4f'}),
    ('espinhoso', 'Módulo de raízes', 'armas', 'Cada acerto pode prender o alvo no lugar. Bate um pouco mais fraco.', {'poder': .94}, 1.4, {'element': 'natureza', 'color': '#6fdc5a'}),
    ('holografica', 'Mira holográfica', 'distancia', 'Aponta rápido e espalha menos os tiros. Zoom curto.', {'disp': .78, 'zoom': 36}, 1, {'part': ['mira', 'holo']}),
    ('luneta', 'Luneta', 'distancia', 'Zoom longo e mais alcance. Demora mais para o primeiro tiro.', {'zoom': 16, 'alcance': 1.15, 'prep': 1.2}, 1.2, {'part': ['mira', 'luneta']}),
    ('pente_estendido', 'Pente estendido', 'distancia', 'Quase metade a mais de tiros no pente. Recarrega mais devagar.', {'pente': 1.45, 'recarga': 1.18}, 1, {}),
    ('silenciador', 'Silenciador', 'distancia', 'Os tiros não chamam a atenção de quem está longe. Alcança menos.', {'quieto': 1, 'alcance': .9}, 1, {}),
    ('cano_longo', 'Cano longo', 'distancia', 'Tiro mais rápido e mais longe. Você anda um pouco mais devagar.', {'alcance': 1.18, 'vel': 1.15, 'passo': -3}, 1, {}),
    ('gatilho', 'Gatilho leve', 'distancia', 'Atira mais depressa e espalha mais.', {'ritmo': .9, 'disp': 1.25}, 1, {}),
    ('compensador', 'Compensador', 'distancia', 'Bem menos coice e tiros mais juntos. Bate um pouco mais fraco.', {'coice': .55, 'disp': .9, 'poder': .97}, 1, {}),
    ('contrapeso', 'Contrapeso', 'corpo', 'Golpes mais rápidos, com um pouco menos de alcance.', {'ritmo': .9, 'alcance': .95}, 1, {}),
    ('gume_longo', 'Gume longo', 'corpo', 'Mais alcance, golpes um pouco mais lentos.', {'alcance': 1.12, 'ritmo': 1.06}, 1, {}),
    ('guarda_reforcada', 'Guarda reforçada', 'corpo', 'A guarda segura mais dano. Golpes um pouco mais lentos.', {'guarda': .85, 'ritmo': 1.04}, 1, {}),
    ('fio_serrilhado', 'Fio serrilhado', 'corpo', 'Bate mais forte num arco mais estreito.', {'poder': 1.06, 'arco': .88}, 1, {})]
ECONOMIA = {'module': 70, 'blueprint_module': 120, 'module_chance': .1, 'piece': 18, 'passive': 140, 'active': 260, 'blueprint': 45, 'blueprint_ability': 220, 'sell': .4, 'scrap': .12, 'edit_fee': 10, 'stock_weapons': 4, 'stock_armor': 2, 'stock_pieces': 4,
            'drop': {'bandits': .55, 'boss': 1, 'duel': .4, 'pairs': .5, 'together': .4, 'tournament': 1}, 'drop_luck': {'bandits': 0, 'duel': .5, 'pairs': .5, 'together': 0, 'boss': 2.2, 'tournament': 1.6}, 'br_weapons': 18, 'max_items': 24}

d = {'rarities': [dict(zip(('id', 'name', 'color', 'weight', 'price', 'fame', 'passive', 'active', 'sockets'), r)) for r in RAR],
     'brands': [{'id': i, 'name': n, 'theme': t, 'text': x, 'colors': dict(zip(('a', 'b', 'c', 'luz'), c)), 'mods': m} for i, n, t, x, c, m in MARCAS],
     'slots': SLOTS, 'no_model': SEM_MODELO,
     'pieces': {s: [{'id': i, 'name': n, 'themes': list(t), 'mods': m} for i, n, t, m in l] for s, l in PECAS.items()}, 'families': FAM,
     'modes': {k: {'name': n, 'text': t, **v} for k, (n, t, v) in MODOS.items()},
     'passives': [{'id': i, 'name': n, 'group': g, 'text': t, 'effect': e} for i, n, g, t, e in PASSIVAS],
     'actives': [{'id': i, 'name': n, 'group': g, 'recipe': {'element': 'element.' + e, 'form': 'form.' + f, 'touch': 'touch.' + t if t else '', 'power': p}, 'cooldown_s': c} for i, n, g, e, f, t, p, c in ATIVAS],
     'modules': [{'id': i, 'name': n, 'group': g, 'text': t, 'mods': m, 'price': p, **x} for i, n, g, t, m, p, x in MODULOS],
     'economy': ECONOMIA}
# Conferência: toda peça com modelo existe no pacote, e toda família tem peça de cada encaixe em cada tema.
import re
fonte = pathlib.Path('tools/blender/modelar_pecas.py').read_text()
tem = set(re.findall(r"@peca\('(\w+)'\)", fonte))
nome3d = lambda s, p: ('corpo' if s.startswith('corpo') else s) + '_' + p
faltam = [nome3d(s, p['id']) for s, l in d['pieces'].items() if s not in SEM_MODELO for p in l if nome3d(s, p['id']) not in tem]
assert not faltam, faltam
assert not (tem - {nome3d(s, p['id']) for s, l in d['pieces'].items() for p in l}), tem - {nome3d(s, p['id']) for s, l in d['pieces'].items() for p in l}
total = 0
for f in FAM:
    for t in f['themes']:
        n = 1
        for s in f['slots']:
            k = sum(t in p['themes'] for p in d['pieces'][s]) * sum(b['theme'] == t for b in d['brands'])
            assert k, (f['id'], t, s); n *= k
        total += n; print(f"{f['id']:11}{t:14}{n:>16,}")
print(f'{total:,} combinações, sem contar raridade, passivas e ativas')
pathlib.Path('data/forja.json').write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n')
