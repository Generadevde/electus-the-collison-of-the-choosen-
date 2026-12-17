DOCUMENTO DE DESIGN • VERSÃO 0.4

ELECTUS

Battle Royale 3D + modos de jogo + criação de conteúdo

Nome definitivo: Electus --- projeto independente de Leges Mundi e
Forja. 16 de dezembro de 2026.

## A visão

Criar um jogo 3D de combate em arenas que permita jogar partidas
rápidas, observar confrontos de bots e criar novas armas, mapas, regras
e temas dentro do próprio jogo. Um projeto pessoal expansível por
conteúdo, feito para ser usado durante meses ou anos, não uma engine
universal.

Diretriz expressa pelo autor: Electus existe para proporcionar diversão
e um hobby duradouro, sem obrigação de vender, impressionar terceiros ou
terminar o projeto em prazo artificial. A escrita autoral continua como
atividade independente, e não precisa ser subordinada ao jogo.

## Pilares

-   Partidas divertidas e completas, inclusive em sessões de 20 minutos.

-   Combate compartilhado entre temas e modos, com movimentação
    responsiva, impacto e estratégias diferentes.

-   HUD limpo, menus simples, editor de cenário e editor de armas
    acessíveis.

-   Temas intercambiáveis: fantasia medieval, contemporâneo, futurista e
    possíveis pacotes adicionais.

-   Autonomia: jogar e criar offline, inicialmente contra bots, sem
    depender de IA generativa durante o uso.

-   Escopo deliberadamente menor que os projetos anteriores.

## Estado das decisões

3D, HUD limpo, Battle Royale, modos, temas e editores foram solicitados
pelo autor. Terceira pessoa, controles, quantidades de bots, visual
estilizado, perfis de desempenho e fases são recomendações iniciais,
sujeitas a validação.

# 01 O jogo na prática

O jogador abre o jogo, escolhe o tema, o mapa e o modo de partida.
Depois seleciona seu personagem ou o modo espectador. A partida possui
começo, objetivo, tensão crescente e resultado. Não é necessário
construir nada para se divertir.

## Exemplo de sessão de 20 minutos

-   0--2 min: escolher uma arena medieval, ajustar regras ou carregar
    uma configuração salva.

-   2--5 min: iniciar em um ponto do mapa, buscar equipamentos no chão e
    escolher uma estratégia.

-   5--15 min: lutar, procurar cobertura, combinar equipamentos,
    enfrentar bots ou evitar confrontos.

-   15--20 min: fase final da partida, resultado, estatísticas resumidas
    e opção de repetir, modificar ou observar.

## Ciclo criativo

Quando inspirado por uma ideia, o usuário pode criar uma arma, definir
um efeito de magia ou montar uma arena. Um botão de teste abre um
confronto rapidamente. A criação é salva em uma biblioteca e pode ser
reutilizada em outras partidas e temas.

## Arenas, loot e regras

-   Mapas predefinidos com áreas de interesse, caminhos alternativos,
    cobertura, obstáculos e pontos de partida coerentes.

-   Distribuição de itens no chão definida por pontos e tabelas de loot;
    variação por partida e por tema, com raridades opcionais.

-   Battle Royale: eliminação definitiva por partida, última pessoa ou
    equipe vence; zona de pressão configurável, visualmente legível e
    opcional em partidas personalizadas.

-   Outros modos usam os mesmos mapas, ajustando pontos de surgimento,
    regras de equipe, objetivos e condições de vitória.

## Sem mundo aberto obrigatório

Cada mapa é uma arena delimitada; não precisamos simular civilizações,
planetas ou um mundo persistente para oferecer boas partidas. A
persistência está na biblioteca de armas, mapas, personagens, regras e
resultados.

# 02 Combate 3D compartilhado

Proposta inicial: ação em terceira pessoa, câmera sobre o ombro ou um
pouco afastada, movimentação WASD, mira e câmera pelo mouse. A câmera em
primeira pessoa pode ser avaliada futuramente, não é exigência de
estreia.

## Mecânicas fundamentais

  -----------------------------------------------------------------------
  **Combate**                         **Funcionamento proposto**
  ----------------------------------- -----------------------------------
  Corpo a corpo                       Ataque leve, ataque pesado, defesa,
                                      esquiva, alcance da arma, janela de
                                      impacto e recuperação.

  À distância                         Mira, disparo/projétil, dispersão
                                      fictícia, munição ou energia, tempo
                                      entre ações e recarga.

  Magia                               Habilidade instantânea, projétil,
                                      área, invocação limitada, proteção
                                      ou deslocamento; custo e
                                      recuperação.

  Movimento                           Corrida, salto, agachamento quando
                                      útil, esquiva e movimentação
                                      especial por habilidade.

  Proteção                            Vida, armadura/escudo, resistência
                                      a tipos de dano e efeitos
                                      temporários.

  Feedback                            Animação legível, som, partículas
                                      moderadas, reação no alvo e
                                      confirmação discreta do impacto.
  -----------------------------------------------------------------------

## Um único núcleo

Ataques, projéteis, áreas, efeitos e estados usam um sistema comum de
alvos, colisões, dano, cura, proteção, duração, custo e consequências. A
arma medieval, o cajado e a arma de energia especializam o mesmo
conjunto de ações. Evitar três sistemas de combate isolados.

## Balanceamento e sensação

-   Ataques têm preparação, janela ativa e recuperação; defesa e esquiva
    precisam responder de modo previsível.

-   Diferenças qualitativas, não só aumento de dano: alcance,
    mobilidade, área, controle, proteção e custo.

-   Separar partidas equilibradas, que usam limites e verificações, de
    partidas livres, onde poderes absurdos e confrontos desproporcionais
    são permitidos.

-   Combate jogador contra bot e bot contra bot deve usar as mesmas
    regras. Dificuldade não deve depender de bots oniscientes.

# 03 Temas --- pacotes intercambiáveis

Tema não é apenas uma troca de cores. É um pacote de conteúdo: cenários,
personagens, armas, itens, animações compatíveis, efeitos, sons,
distribuição de loot e regras opcionais. Todos usam o mesmo motor de
combate.

  -----------------------------------------------------------------------
  **Tema**                            **Identidade e conteúdo**
  ----------------------------------- -----------------------------------
  Medieval                            Castelos, vilas, florestas;
                                      espadas, machados, escudos, arcos e
                                      armaduras.

  Fantasia mágica                     Ruínas místicas, templos, monstros,
                                      cajados, feitiços, artefatos e
                                      invocações.

  Contemporâneo                       Ambientes urbanos ou industriais;
                                      equipamentos fictícios modernos,
                                      proteção, cobertura e utilitários.

  Futurista                           Instalações tecnológicas,
                                      estruturas modulares, armas de
                                      energia, escudos e robôs
                                      estilizados.

  Pós-apocalíptico (futuro)           Ruínas, equipamentos recuperados,
                                      ambientes degradados e adversários
                                      adaptados.

  Misto / crossover                   Permite combinar bibliotecas de
                                      temas, com regras livres ou presets
                                      para equilíbrio.
  -----------------------------------------------------------------------

## Como escolher

Menu de criação de partida: selecionar tema (ou misto), mapa, modo,
lista de armas e personagens permitidos. O tema filtra os catálogos e o
loot, sem obrigar a alterar a geometria do mapa. Um cenário de castelo
pode receber regras futuristas e armas de energia se o autor permitir.

## Reutilização de conteúdo

-   Pacotes definidos por metadados e identificadores de recursos, com
    compatibilidade de ações e animações.

-   Armas personalizadas podem ser marcadas para um ou vários temas.

-   O editor deve permitir salvar presets completos de tema + arena +
    regras e abrir novamente com um clique.

-   Evitar gerar modelos aleatórios de baixa qualidade. Cada pacote usa
    um conjunto curado de assets e variações coerentes.

## Primeiro tema

Sugestão: validar o jogo com um tema medieval/fantasia, que combina com
a preferência do autor por magia e cenas épicas. Somente após o núcleo
ser divertido, adicionar o tema futurista ou contemporâneo como um
pacote de conteúdo.

# 04 Modos e inteligência dos bots

  -----------------------------------------------------------------------
  **Modo**                            **Condição de vitória**
  ----------------------------------- -----------------------------------
  Battle Royale                       Último jogador ou equipe restante;
                                      saque e risco crescente.

  Duelo                               Um contra um, melhor de rodadas ou
                                      eliminação simples.

  Mata-mata                           Respawn opcional, limite de
                                      eliminações ou tempo.

  Equipes                             Objetivo compartilhado, pontos ou
                                      eliminação.

  Sobrevivência                       Resistir a ondas de inimigos; solo
                                      ou equipe.

  Caçada ao chefe                     Derrotar um adversário especial;
                                      competição ou cooperação.

  Sandbox livre                       Sem vitória obrigatória; testar
                                      equipamentos e observar confrontos.
  -----------------------------------------------------------------------

## Editor de configuração da partida

-   Número de bots, equipes, dificuldade, duração, reaparecimento,
    condição de vitória, zona, loot e itens permitidos.

-   Presets de regras reutilizam a mesma arena e podem funcionar como
    novos modos sem código específico, dentro das condições
    implementadas.

## Comportamento autônomo

Bots possuem percepção limitada, memória local, necessidade de
equipamentos, avaliação de ameaça, saúde, distância e objetivo atual.
Estados essenciais: procurar item, reposicionar, defender, combater,
procurar segurança, fugir, seguir equipe e cumprir objetivo.

Cada bot pode ter preferências simples (agressivo, cauteloso,
explorador, suporte). Não usar IA generativa para cada decisão.
Navegação, seleção de alvo e uso de armas partilham as regras do
jogador. Ajustar o custo de atualização pela distância e relevância.

## Observação e participação

Câmera livre ou seguindo participante, seleção de bot e opção de assumir
o controle em partidas autorizadas. Ao devolver o controle, a IA
continua do estado atual. Placar e registro resumido de eventos ajudam a
entender o confronto. Partidas livres podem ser salvas como presets;
replay completo é expansão posterior.

# 05 Editor de cenário

O editor é parte do jogo, voltado para quem quer montar uma arena em
minutos, não um editor de engine. Deve utilizar o próprio renderizador e
permitir alternar imediatamente entre editar e testar.

## Ferramentas

-   Escolher uma base vazia ou um mapa pronto; grade opcional e snap;
    duplicação, rotação, escala controlada, mover, apagar,
    desfazer/refazer.

-   Biblioteca de cenários por tema: paredes, pisos, ruínas, portas,
    torres, estruturas industriais, vegetação, rochas e decorações.

-   Pintar chão/vegetação e ajustar relevo onde o sistema permitir, com
    modelos e materiais reutilizáveis.

-   Marcar pontos de loot, origem de participantes/equipes, áreas de
    objetivo, zonas de risco, áreas protegidas e limites do mapa.

-   Configurar iluminação básica, hora do dia e atmosfera, sem editor
    universal de shaders.

-   Salvar e duplicar mapas, nome, descrição, miniatura, tema e versão.
    Exportação/importação local em fase futura.

## Validação antes de jogar

-   Verificar pontos de surgimento dentro do mapa, ausência de
    sobreposição crítica, caminhos alcançáveis, navegação dos bots e
    posição de itens.

-   Informar regiões inacessíveis ou pontos perigosos e oferecer teste
    rápido, sem obrigar a programar.

-   Gerar ou atualizar navegação depois de alterações relevantes, não a
    cada frame da edição.

## Exemplo de uso

Escolher terreno de vale, posicionar duas ruínas, uma ponte, uma torre e
pontos de loot; criar uma região final de combate; apertar Testar. Em
seguida, ajustar a distribuição depois de observar como os bots usam o
cenário.

## Limite deliberado

Não incluir física de destruição universal, modelador 3D complexo nem
geração de cidades no primeiro protótipo. A variedade vem da composição
de peças bonitas e dos mapas criados pelo usuário.

# 06 Editor de armas e personagens

## Armas: criação funcional

Escolher uma classe-base: lâmina, arma contundente, arco, arma à
distância fictícia, cajado, artefato ou lançador de energia. Montar
componentes compatíveis, selecionar aparência, animações previstas, cor,
sons e efeitos; escolher comportamento e configurar seus parâmetros de
jogo.

  -----------------------------------------------------------------------
  **Área**                            **Opções**
  ----------------------------------- -----------------------------------
  Identidade                          Nome, descrição, tema, categoria,
                                      ícone e raridade.

  Visual                              Modelo-base, acessórios
                                      compatíveis, material, cores e
                                      efeito visual.

  Ação                                Ataque corpo a corpo, projétil,
                                      área, defesa, cura ou movimento.

  Comportamento                       Custo, intervalo, duração, alcance
                                      de jogo, impacto, tipo de dano e
                                      estado aplicado.

  Sinergia                            Efeitos que reagem a estados
                                      existentes: congelado, queimando,
                                      eletrizado, escudo etc.

  Teste e salvar                      Arena de teste com alvos e bots;
                                      validar compatibilidade e guardar
                                      na biblioteca.
  -----------------------------------------------------------------------

## Magias

Magias são habilidades configuráveis e podem ser equipamentos, poderes
de personagem ou itens de uso. Combinar gatilhos, alvo, efeito, custo,
duração e visual dentro das operações já suportadas. Poderes totalmente
novos podem exigir novas operações no código; não prometer uma linguagem
que represente tudo desde o início.

## Personagens

Editor simples opcional: nome, visual modular, equipe, personalidade do
bot, atributos, armas iniciais e poderes. Personagens autorais podem ser
reutilizados em todos os modos, com equipamentos de temas compatíveis.
Usar esqueletos compartilhados e peças encaixáveis; não construir cada
personagem do zero.

## Não criar um arsenal infinito manualmente

O editor gera variações por componentes e comportamento. A biblioteca
inicial precisa de poucas armas bem animadas e realmente distintas antes
de aumentar o catálogo.

# 07 HUD, interface e arte

## HUD minimalista

-   Vida e proteção discretas no canto inferior esquerdo;
    stamina/energia somente quando pertinentes.

-   Arma ativa, munição/energia ou habilidade com recuperação perto do
    canto inferior direito; barra pequena de atalhos se o modo exigir.

-   Retículo pequeno, informações contextuais para apanhar itens e uma
    indicação clara de perigo; mapa e placar por tecla, evitando painel
    permanente.

-   Durante Battle Royale, mostrar apenas sobreviventes e estado da zona
    no topo; outros modos exibem o objetivo relevante. HUD pode ocultar
    elementos opcionais e ajustar tamanho.

## Menus

Início: Jogar, Criações, Configurações e Sair. Jogar abre seleção de
tema, modo, mapa e regras. Criações abre Arenas, Armas, Personagens e
Meus presets. Editor com ferramentas contextuais e botão Testar.
Preferir português, nomes diretos e organização simples.

## Gráficos realizáveis

Visual 3D estilizado low/mid-poly, com formas bem resolvidas, textura
moderada, iluminação simples, materiais coerentes e silhuetas legíveis.
A identidade dos temas deve surgir de kits artísticos, não de efeitos
excessivos. A terceira pessoa é sugestão, com controle de distância da
câmera.

## Modelos e animações

-   Personagem humanoide de base e rig compartilhado; peças de roupa e
    armadura compatíveis.

-   Animações reutilizáveis por classe de arma: locomover, esquivar,
    atacar, defender, disparar, recarregar, reagir e cair.

-   Criaturas com anatomia diferente exigem rigs próprios. A Tripo pode
    auxiliar nos assets-base, mas não substitui preparação, rigging e
    animação.

-   Um modelo de referência e um kit visual simples já permitem testar o
    jogo. Não iniciar com centenas de modelos.

# 08 Desempenho e implementação

## Processamento

-   Perfis Fluidez, Equilibrado e Detalhado. Meta inicial de 60 FPS, com
    opção de 30 FPS, a validar no hardware do autor (Ryzen 7
    7735HS/Radeon 680M/24 GB).

-   IA por intervalos e relevância; navegação e decisões distribuídas
    entre quadros; física e controles prioritários.

-   Reutilização de projéteis/efeitos, níveis de detalhe de modelos,
    instâncias de vegetação, iluminação moderada e limites de
    partículas.

-   Medir tempo de quadro, memória, picos de atualização, número de bots
    e efeitos simultâneos; não prometer 100 bots sem medir.

## Ordem de desenvolvimento recomendada

  -----------------------------------------------------------------------
  **Marco**                           **Entregável jogável**
  ----------------------------------- -----------------------------------
  1 • Núcleo                          Uma arena simples, personagem
                                      controlável, 2--3 armas, um bot,
                                      câmera, impactos e fim de partida.

  2 • Battle Royale                   Loot, bots independentes, zona
                                      opcional, resultado; começar com
                                      8--16 participantes e medir.

  3 • Criação                         Editor de arena e de armas básico,
                                      salvar/abrir/testar conteúdo.

  4 • Modos                           Duelo, equipes e mata-mata usando
                                      configurações compartilhadas.

  5 • Temas                           Segundo pacote temático; validar
                                      compatibilidade sem duplicar o
                                      motor.

  6 • Expansão                        Bosses, hordas, novos kits,
                                      personagens, espectador avançado,
                                      replay e exportação.
  -----------------------------------------------------------------------

## Limites da primeira versão

Sem multiplayer online, mundo aberto planetário, simulação de
civilizações, estúdio cinematográfico completo, engine universal ou
editor avançado de modelos. Prioridade: jogar uma partida inteira que
seja divertida e criar conteúdo sem programar.

## Critérios de aprovação

Controles responsivos; partidas completas; bots que procuram itens e
lutam; HUD legível; mapas e armas salvos/reutilizáveis; desempenho
mensurado. O projeto cresce somente após esses fundamentos satisfazerem
o autor.

# 09 Perfil, personagens e evolução

A progressão persistente dá continuidade às partidas e proporciona um
motivo para voltar ao Electus. O jogador deve poder acompanhar
personagens criados por ele durante meses, sem tornar obrigatória uma
grind artificial nem exigir que a partida competitiva seja injusta.

## Perfil do jogador --- progresso da conta local

-   Nome, avatar, nível, experiência, títulos e conquistas.

-   Partidas, vitórias, eliminações, sobrevivência, desempenho por modo
    e por tema.

-   Registro de arenas, armas e personagens criados; favoritos e acesso
    rápido aos últimos conteúdos utilizados.

-   Histórico de partidas com data, regras, mapa, personagens, resultado
    e estatísticas relevantes.

## Progressão individual de personagens

-   Cada personagem possui identificador, nome, aparência, atributos,
    equipamentos, poderes e personalidade do bot.

-   Nível, experiência, maestria, vitórias, derrotas e histórico por
    modo; conquistas e aparências opcionais.

-   Habilidades e atributos desbloqueáveis, quando o modo permitir. O
    nível deve representar uma trajetória e não apenas dano maior.

-   Bots e personagem controlado podem utilizar a mesma ficha,
    respeitando as regras selecionadas.

## Dois regimes de partida

  -----------------------------------------------------------------------
  **Regime**                          **Regras**
  ----------------------------------- -----------------------------------
  Equilibrado                         Nível persistente não dá vantagem
                                      obrigatória. Limites e presets
                                      equiparam atributos e equipamentos;
                                      progressão recompensa identidade,
                                      maestria e recursos cosméticos.

  Livre                               Aplicar atributos, evolução,
                                      poderes e equipamentos
                                      personalizados integralmente.
                                      Permitir confrontos
                                      desproporcionais, claramente
                                      identificados como livres.
  -----------------------------------------------------------------------

## Recompensas e autonomia

O sistema de recompensas deve ser simples, local e configurável. A
criação de conteúdo não deve depender de moedas premium, pagamentos
adicionais ou desbloqueios aleatórios. A opção de testar livremente uma
criação permanece disponível.

# 10 Biblioteca 3D e pipeline de modelos

Electus deve reutilizar recursos em vez de gerar cada objeto do zero. O
usuário poderá adicionar conteúdo com ferramentas internas, kits
modulares e importação de modelos, sem precisar programar.

  -----------------------------------------------------------------------
  **Categoria**                       **Estratégia de produção**
  ----------------------------------- -----------------------------------
  Personagens                         Corpos humanoides-base bem
                                      modelados; esqueleto e animações
                                      compartilhadas; variantes por
                                      cabelo, roupas, cores e
                                      equipamentos.

  Armaduras e roupas                  Partes compatíveis com o
                                      corpo-base, encaixes padronizados;
                                      verificar deformação e interseções.

  Armas                               Silhuetas e classes-base,
                                      acessórios intercambiáveis,
                                      materiais e animações apropriadas.

  Arquitetura                         Paredes, pisos, escadas, portas,
                                      janelas, pilares, torres, telhados
                                      e módulos por tema; não gerar casas
                                      inteiras variáveis na IA.

  Natureza                            Poucas árvores, arbustos e pedras
                                      de alta reutilização, com escala e
                                      rotação limitadas para variedade.

  Objetos especiais                   Criaturas, artefatos, máquinas,
                                      estátuas e adereços de alta
                                      identidade visual --- bons
                                      candidatos à Tripo.
  -----------------------------------------------------------------------

## Pipeline após obter um modelo

-   1\. Conferir silhueta, escala, orientação, malha e qualidade do
    asset antes de gastar em pós-processamento.

-   2\. Reduzir geometria e preparar materiais/UV quando necessário.
    Usar colisões simples e evitar físicas complexas para decoração.

-   3\. Para personagens, verificar rigging, pesos, pontos de encaixe,
    compatibilidade das animações e deformações.

-   4\. Exportar/importar GLB ou glTF, testar no Godot, revisar
    renderização e gerar miniatura para o catálogo.

-   5\. Registrar tema, categoria, tamanho, pivô, colisão, origem e
    licença; salvar o recurso com identificador estável.

## Diretriz visual

Modelos prontos precisam ser bonitos, coerentes e leves. Não criar
criaturas e construções juntando cubos aleatórios. Peças simples podem
ser modeladas com ferramentas básicas; a aparência vem de forma correta,
texturas, proporções e direção artística.

# 11 Texturas e materiais reutilizáveis

O material é um recurso independente do modelo 3D. Uma espada, parede ou
armadura pode assumir uma nova aparência sem gerar outra malha. Isso
reduz custo artístico, permite personalização e evita duplicar assets.

## Biblioteca de materiais

-   Naturais: terra, grama, rocha, neve, areia, madeira e água.

-   Medievais: pedra lavrada, madeira trabalhada, couro, ferro, aço,
    tecido e telhas.

-   Contemporâneos: concreto, asfalto, vidro, metal pintado e plástico.

-   Futuristas e mágicos: ligas estilizadas, painéis, material emissivo,
    cristais, superfícies energéticas.

## Editor de materiais

Selecionar um material-base, escolher textura repetível, cor,
rugosidade, metalicidade, escala da textura, emissão e transparência
quando compatíveis. Propriedades visuais ficam separadas das
propriedades de combate do objeto; por exemplo, pintar uma espada de aço
não altera seu dano automaticamente.

## Metas iniciais de resolução

  -----------------------------------------------------------------------
  **Uso**                             **Referência inicial**
  ----------------------------------- -----------------------------------
  Objetos pequenos, decoração         512 × 512 px, ou materiais
                                      compartilhados.

  Construções, superfícies e props    512--1024 px, textura repetível ou
  comuns                              atlas.

  Personagem principal e equipamentos 1024--2048 px quando a diferença
  próximos                            visual justificar.

  Grandes planos repetidos            Material reutilizável, em vez de
                                      textura individual 4K em cada
                                      parede.
  -----------------------------------------------------------------------

## Implementação e desempenho

-   Bancos de materiais e texturas compartilhados, atlas/trim sheets
    para muitos módulos e paleta de cores consistente.

-   LOD em objetos relevantes, instanciamento de vegetação e variantes
    com limites visuais. Converter texturas para formatos eficientes no
    jogo.

-   Importação de imagens para materiais com prévia imediata; não
    prometer criar qualquer shader no editor.

-   As resoluções são sugestões para validação: aumentar somente quando
    o teste visual demonstrar necessidade.

# 12 Criador de cenários --- ferramentas

O criador deve permitir montar arenas completas dentro do jogo e ir
diretamente para o teste. É uma ferramenta para criação de conteúdo, não
um editor de engine.

## Terreno e ambiente

-   Escolher base vazia ou mapa-modelo; elevar, rebaixar, suavizar e
    nivelar terreno dentro de limites definidos.

-   Pintar materiais, vegetação, rochas e decoração; rios e lagos
    simples quando a ferramenta estiver disponível.

-   Escolher céu, neblina, hora do dia, iluminação e atmosfera por
    presets leves e coerentes com o tema.

## Construção modular

-   Posicionar, rotacionar, mover, redimensionar com limites, encaixar
    na grade, duplicar, agrupar, desfazer/refazer e excluir.

-   Catálogo por tema e categoria, busca, favoritos, miniaturas e
    modelos externos importados.

-   Salvar estruturas completas como conjuntos reutilizáveis: uma torre,
    uma casa, uma fortificação ou um galpão.

-   Manter escala coerente: mesma unidade para personagem, portas,
    paredes, obstáculos e objetos. Proposta: 1 unidade de jogo equivale
    a 1 metro.

## Marcação de jogo

-   Pontos iniciais, equipes, loot, áreas de objetivo, zonas de risco,
    áreas finais, coberturas e limites.

-   Definir tabelas de loot e regras específicas por mapa; geração da
    partida escolhe itens dentro dessa configuração.

-   Validar pontos fora do mapa, objetos sobrepostos, caminhos
    inacessíveis, navegação dos bots e regiões sem saída.

## Fluxo criativo

Abrir arena → posicionar terreno e peças → adicionar pontos de jogo →
validar → testar com bots → ajustar → salvar. O usuário deve ser capaz
de desenvolver uma pequena arena em uma sessão curta e expandi-la em
outras.

## Limite de escopo

Terreno editável simples e módulos montáveis são prioridade. Escultura
avançada, modelagem poligonal completa, destructibilidade universal e
simulação de fluidos não são requisitos da primeira versão.

# 13 Tamanhos, escala e qualidade das arenas

Mapas podem ser configurados por dimensões e reutilizados em modos
diferentes. O tamanho da arena deve ser escolhido pela experiência de
jogo, densidade de loot, caminhos e número de participantes, não pelo
tamanho em si.

  -----------------------------------------------------------------------
  **Classe**              **Área sugerida**       **Uso inicial**
  ----------------------- ----------------------- -----------------------
  Micro                   50 × 50 m               Duelo ou teste de arma.

  Pequena                 150 × 150 m             Mata-mata e equipes
                                                  pequenas.

  Média                   300 × 300 m             Battle Royale inicial,
                                                  com poucos
                                                  participantes.

  Grande                  600 × 600 m             Battle Royale expandido
                                                  após validar
                                                  desempenho.

  Gigante                 1.000 × 1.000 m         Partidas maiores e
                                                  personalizadas, futuro.
  -----------------------------------------------------------------------

## Medidas e distribuição

-   As dimensões são pontos de partida; autor pode criar outros
    tamanhos, sujeitos a limites de memória e navegação.

-   Evitar espaços gigantes vazios: alternar áreas de confronto,
    cobertura, caminhos alternativos e regiões de interesse, mantendo
    leitura visual.

-   Configurar posição e densidade de loot, pontos iniciais justos,
    áreas seguras e perigos. Distâncias devem favorecer partidas no
    tempo desejado.

-   Testar rotas a pé, linha de visão, acesso à cobertura e posições de
    bots; corrigir regiões que produzem confrontos impossíveis ou
    repetitivos.

## Escala física e desempenho

O editor trabalha em escala consistente. Como referência, usar
personagens adultos de aproximadamente 1,75--1,90 m e portas em torno de
2,10 m; não são restrições para personagens extraordinários. Mapas
grandes não precisam renderizar toda a geometria na mesma qualidade.
Dividir áreas, limitar visibilidade e otimizar a atualização de bots e
efeitos.

## Arenas como conteúdo de longo prazo

O usuário pode salvar versões, duplicar e criar variantes de mapas, como
uma fortaleza medieval transformada em arena mágica. Cada mapa tem nome,
tema, miniatura, dimensões, modos compatíveis e descrição. O mesmo mapa
pode ser usado em duelos, equipes e Battle Royale.

# 14 Sons, músicas e editor de áudio

Áudio é parte do combate: ele comunica impactos, aproximação de inimigos
e estado da partida. Os sons devem ser claros, não apenas numerosos.

  -----------------------------------------------------------------------
  **Categoria**                       **Exemplos**
  ----------------------------------- -----------------------------------
  Movimentação                        Passos por superfície: terra,
                                      madeira, pedra, metal; corrida,
                                      salto e pouso.

  Combate                             Ataque, impacto, bloqueio, reação,
                                      disparos fictícios, desaparecimento
                                      de projétil e recarga.

  Magia e tecnologia                  Conjuração, escudo, energia,
                                      teleporte, ativação e término de
                                      efeitos.

  Ambiente                            Vento, chuva, pássaros, água,
                                      máquinas e ruídos de cenário.

  Interface e eventos                 Seleção, loot, notificações,
                                      início, zona, vitória, derrota.
  -----------------------------------------------------------------------

## Reutilização e mixagem

-   Categorias de volume separadas: música, ambiente, combate, interface
    e vozes. Controles gerais e por categoria.

-   Som posicional 3D para fontes do cenário e combate; variações
    discretas de amostras, volume e tonalidade para reduzir repetição.

-   Amostras curtas e otimização da reprodução simultânea; áudio
    ambiente e trilhas mais longas podem usar formato comprimido.

-   Limite de sons simultâneos por prioridade; impactos próximos e
    avisos críticos não podem ser mascarados pelo restante.

## Trilha sonora por tema e estado

Medieval: cordas e percussão; mágico: orquestral atmosférico;
contemporâneo: instrumental eletrônico; futurista: sintetizadores. Uma
trilha épica pode entrar durante os últimos confrontos. Transições
suaves entre menu, início, exploração, combate, fase final e resultado,
evitando mudanças frenéticas.

## Editor simples de áudio

Importar arquivo, ouvir prévia, definir categoria, volume, repetição,
faixa de variação, tema e gatilho de reprodução. Permitir escolher
músicas pessoais para partidas e associar efeitos a ações de armas. Não
criar uma DAW ou gerador musical no início. Para distribuir conteúdo,
guardar autoria, origem e licença; não incluir faixas sem autorização.

# 15 Orçamento e produção independente

O autor estima possuir cerca de 2.000 créditos na Tripo. A proposta é
preservar esse orçamento, sem comprar créditos adicionais antes de
validar um protótipo jogável. Os valores abaixo são alocação de
planejamento, não garantia de quantidade de modelos.

  -----------------------------------------------------------------------
  **Reserva de créditos**             **Limite sugerido**
  ----------------------------------- -----------------------------------
  Personagens e equipamentos          400

  Armas                               400

  Objetos especiais de cenário        350

  Texturas, rigging e correções       350

  Reserva não comprometida            500

  TOTAL                               2.000
  -----------------------------------------------------------------------

## Custos de referência da Tripo Studio

A documentação consultada em 16/12/2026 informa geração HD de 15--30
créditos, Smart Mesh P1 de 35 e P2 de 100; texturização tem custo
variável e outros processos, como rigging, podem ser cobrados à parte.
Conferir o custo mostrado no painel e o saldo efetivo antes de gerar.
Uma geração não garante modelo pronto para o jogo.

## Produção sem mais gastos

-   Usar Tripo para formas difíceis e de alto valor visual, não paredes,
    pisos e caixas simples.

-   Reutilizar modelos e animações compatíveis, materiais tiling,
    acessórios, cores e conjuntos temáticos.

-   Registrar licença e origem de cada asset. Recursos gratuitos podem
    substituir parte das gerações e dos sons.

## Fontes técnicas consultadas

Tripo Studio --- referência de custos:
https://www.tripo3d.ai/pt/product-doc/studio/getting-started/pricing-credits

Godot --- formatos 3D e glTF/GLB:
https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html

Kenney --- informações de licença CC0: https://kenney.nl/support \|
Freesound --- licenças por arquivo: https://freesound.org/help/faq/

## Histórico e continuidade

V0.1 --- concepção da arena 3D, combate, modos, temas, editores e
desempenho. V0.2 --- nome Electus, diversão pessoal como finalidade,
perfis, modelos, materiais, escala de mapas, áudio e orçamento.

V0.3 --- detalhamento do combate, controles, inventário, magias, bots,
treinamento, VFX e critérios de aprovação. As decisões anteriores são
preservadas; os novos parâmetros são propostas para prototipagem.

# 16 Combate --- experiência e controles

O combate precisa ser prazeroso antes de adicionar temas e grandes
bibliotecas. A proposta é ação em terceira pessoa, responsiva e legível,
tanto para lutar com espada quanto para utilizar habilidades mágicas e
equipamentos futuristas fictícios.

  -----------------------------------------------------------------------
  **Entrada sugerida**                **Ação**
  ----------------------------------- -----------------------------------
  WASD / mouse                        Movimentação e câmera livre.

  Espaço / Shift / Ctrl               Salto / correr / agachar quando
                                      habilitado.

  Alt                                 Esquiva ou deslocamento defensivo.

  Mouse esquerdo                      Ataque principal; segurar pode
                                      executar versão pesada quando a
                                      classe permitir.

  Mouse direito                       Defesa em armas corpo a corpo; mira
                                      ou ação secundária em armas à
                                      distância.

  E / R                               Interagir, apanhar item /
                                      recarregar ou recuperar recurso da
                                      arma.

  1--2 / 3--4                         Trocar arma principal/secundária /
                                      usar utilitários.

  Q, F, G                             Ativar até três habilidades quando
                                      o modo permitir.

  Tab / M                             Inventário, placar contextual /
                                      mapa da arena.
  -----------------------------------------------------------------------

## Câmera e movimento

-   Câmera acompanha o personagem sem atrasos excessivos, evita
    atravessar obstáculos e permite ajuste de sensibilidade e distância.

-   Direção do ataque e mira coerente com orientação da câmera; não
    obrigar travamento de alvo. Travamento opcional no corpo a corpo
    pode ser testado.

-   Movimento tem aceleração, recuperação e animações adequadas, sem
    tornar os comandos pesados. Teclas remapeáveis.

## Regra fundamental do ataque

Toda ação tem condição, preparação, momento ativo, recuperação, custo e
efeitos. Animações comunicam cada etapa. O resultado de um golpe deve
corresponder à sua janela de interação, não simplesmente ao toque da
tecla.

As teclas e o número de slots são propostas iniciais. O teste jogável
deve determinar o esquema definitivo.

# 17 Armas, defesa, impactos e sinergias

## Classes de combate

  -----------------------------------------------------------------------
  **Classe**                          **Identidade funcional**
  ----------------------------------- -----------------------------------
  Espada / lâmina                     Alcance e arco de ataque; versões
                                      rápidas ou pesadas; defesa ou
                                      esquiva como resposta.

  Contundente / pesada                Ações mais lentas, área e impacto
                                      maiores; risco de recuperação.

  Escudo / defesa                     Bloqueio, custo e quebra de guarda;
                                      posicionamento e resposta a
                                      ataques.

  Arma à distância                    Mira, alcance efetivo de jogo,
                                      projétil ou acerto instantâneo
                                      fictício e recurso próprio.

  Magia / artefato                    Efeitos diretos, áreas, proteção,
                                      controle, cura, deslocamento ou
                                      invocação limitada.
  -----------------------------------------------------------------------

## Regras compartilhadas

-   Vida, proteção/escudo e armadura; stamina e energia apenas quando o
    modo ou equipamento as utilizar. Sem fome ou sistemas de
    sobrevivência desnecessários.

-   Ações verificam alcance, alvo, obstáculos, janela ativa e estado do
    participante. Ataques não atravessam paredes sem uma regra especial
    explícita.

-   Impacto visual e sonoro, reação do alvo e pausa sutil do impacto em
    ações apropriadas. Ragdoll é visual opcional de eliminação, com
    limite de objetos ativos.

-   Dano físico, energético e mágico podem constituir categorias
    iniciais; ampliar somente quando houver interação relevante.
    Resistências e proteção devem ser legíveis.

## Sinergias qualitativas

Exemplo: habilidade que aplica lentidão, arma pesada que se beneficia de
um alvo imobilizado, proteção que absorve parte da energia, ou artefato
que consome um estado para criar outro efeito. A combinação deve alterar
decisões de jogo, não apenas multiplicar o dano.

## Equilíbrio e modo livre

Em partidas equilibradas, as classes possuem contrapartidas e limites de
efeitos sucessivos. Em modo livre, o usuário pode criar confrontos
épicos e personagens deliberadamente desiguais. As duas configurações
utilizam o mesmo núcleo de combate.

# 18 Inventário, loot e fluxo da partida

O inventário precisa permitir escolhas rápidas durante o confronto. A
partida deve funcionar sem menus pesados, preservando uma experiência 3D
ágil.

## Equipamento sugerido

  -----------------------------------------------------------------------
  **Categoria**                       **Limite inicial proposto**
  ----------------------------------- -----------------------------------
  Armas                               Duas equipadas; uma ativa por vez.

  Utilitários                         Dois atalhos para cura, proteção,
                                      munição/energia ou instrumentos
                                      especiais.

  Habilidades                         Até três ações equipadas se o modo
                                      permitir.

  Armadura / aparência                Uma configuração de proteção e
                                      aparência, com peças apenas se
                                      houver função clara.

  Reserva                             Pequena mochila para itens
                                      adicionais, opcional conforme o
                                      modo.
  -----------------------------------------------------------------------

## Coleta e troca

-   Loot aparece nos pontos e tabelas definidos pelo criador de cenário.
    Ao aproximar-se, mostrar nome, classe e informação essencial.

-   E apanha; se não houver espaço, oferecer troca rápida ou descarte.
    Comparar item encontrado e equipado, evitando interromper a partida.

-   Itens consumidos, eliminados ou abandonados devem seguir regras da
    partida. Itens descartados podem ser apanhados por outro
    participante.

-   Raridade é opcional; distinguir utilidade e comportamento de
    simplesmente aumentar atributos. Modo livre permite tabelas de loot
    personalizadas.

## Do começo ao resultado

Configurar tema, mapa e modo → iniciar com equipamento inicial ou vazio
→ explorar e coletar → tomar decisões de combate → enfrentar pressão e
objetivos → finalizar → mostrar resultado e progresso. A zona de Battle
Royale é opcional e possui aviso antecipado, limite legível e
comportamento configurável.

## Persistência após a partida

Perfil, nível, histórico, biblioteca de equipamentos criados e
recompensas autorizadas persistem. Loot da partida é temporário por
padrão, evitando que um jogador antigo comece uma partida equilibrada
mais poderoso. Modos livres podem salvar loadouts e aplicar atributos
persistentes.

# 19 Magias, habilidades e efeitos

Habilidades e armas especiais utilizam uma composição comum de ações. O
editor deve gerar resultados qualitativamente diferentes --- e não
somente ataques iguais com números modificados.

  -----------------------------------------------------------------------
  **Componente**                      **Exemplos de configuração**
  ----------------------------------- -----------------------------------
  Ativação                            Instantânea, carregada, canalizada
                                      ou reação a um evento suportado.

  Alvo                                Próprio personagem, entidade
                                      visível, ponto no chão, direção,
                                      projétil ou área.

  Efeito                              Dano, proteção, cura, força,
                                      movimento, estado temporário ou
                                      invocação de entidade predefinida.

  Limites                             Custo, alcance de jogo, intervalo,
                                      duração, condição de uso e número
                                      de alvos.

  Visual e som                        Modelo, cor, rastro, partículas,
                                      impacto e áudio já cadastrados;
                                      prévia.

  Interação                           Resposta a estados compatíveis,
                                      resistência e regras de imunidade
                                      disponíveis.
  -----------------------------------------------------------------------

## Exemplos de poderes do Electus

-   Pulso: ação direcionada que empurra e interrompe quando autorizado
    pelas regras de defesa.

-   Proteção: cria escudo por tempo limitado, com custo e recuperação.

-   Deslocamento: movimentação especial do personagem, respeitando
    colisão e área permitida.

-   Invocação: insere uma criatura ou entidade predefinida, com duração,
    controle e limite de quantidade. A criatura usa modelos e animações
    disponíveis.

-   Efeito composto: disparo que aplica um estado visual e funcional,
    habilitando uma interação posterior.

## Como obter habilidades

Em partidas competitivas, escolher loadouts permitidos ou coletar
poderes em pontos de loot, conforme o preset. Em duelos e modo livre,
utilizar diretamente a ficha do personagem, podendo criar poderes
originais e testá-los sem desbloqueio.

## Limites do editor

Operações novas exigem desenvolvimento deliberado. O editor não executa
código arbitrário nem gera qualquer poder imaginável. Um conjunto de
ações e estados bem definido, expansível por dados, é mais viável e
confiável.

# 20 Bots, equipes e espectador

Bots precisam disputar o mesmo objetivo do jogador. É importante serem
adversários interessantes, suficientemente eficientes e capazes de usar
os equipamentos personalizados sem regras exclusivas.

## Ciclo de decisão

-   Perceber: visão, alcance de percepção, ruídos, eventos conhecidos e
    memória temporária de alvos. Não conhecer adversários escondidos ou
    loot invisível sem motivo.

-   Avaliar: saúde, arma equipada, ameaça, distância, posição do
    objetivo, proteção disponível, zona e aliados.

-   Decidir: procurar item, equipar, movimentar, atacar, defender,
    abandonar confronto, recuperar-se ou cumprir objetivo.

-   Executar a ação usando a mesma interface de movimento, inventário e
    combate do jogador. Reavaliar quando ocorre evento relevante.

## Personalidade e dificuldade

  -----------------------------------------------------------------------
  **Perfil**                          **Comportamento predominante**
  ----------------------------------- -----------------------------------
  Agressivo                           Procura confrontos e prioriza
                                      oportunidades de ataque.

  Cauteloso                           Busca proteção, preserva recursos e
                                      evita risco desfavorável.

  Caçador                             Segue pistas e aproveita
                                      oportunidades de aproximação.

  Suporte                             Prioriza proteção, cura ou
                                      assistências em equipe.
  -----------------------------------------------------------------------

Dificuldade deve alterar percepção, tempo de decisão, precisão de jogo e
capacidade de planejamento, sem tornar bots oniscientes ou conceder
vantagem escondida. Comportamentos são preferências, não scripts
rígidos.

## Equipes e objetivos

Bots podem acompanhar aliados, dividir alvos, proteger posições, buscar
equipamento e reagir a perdas. A mesma IA recebe o objetivo do modo de
jogo: sobreviver, pontuar, defender, eliminar chefe ou vencer rodada.
Não é necessário simular uma inteligência humana completa.

## Espectador

Câmera livre e seguimento de participante; menu discreto com nomes,
saúde e equipe. Em partidas pessoais autorizadas, clicar e assumir
controle de um bot. Ao liberar, a IA retoma sua situação sem reiniciar a
partida. Replay integral permanece expansão posterior.

# 21 Treinamento, VFX e editor de modos

## Campo de treinamento

Uma arena pequena pronta para testar qualquer arma, poder ou personagem
em segundos. Controlar número e comportamento de bots, ativar alvos
estáticos, reiniciar recursos, eliminar cooldown para testes e alternar
rapidamente entre presets equilibrados e livres.

-   Testar alcance, preparação e recuperação de ações.

-   Mostrar registro simples de dano, defesa, efeitos e acertos durante
    o treinamento, sem poluir o HUD normal.

-   Permitir testar uma criação diretamente do editor e voltar ao ponto
    de edição.

## Editor de efeitos visuais

Não iniciar com um editor universal de partículas. Fornecer modelos
reaproveitáveis: rastro, projétil, pulso, impacto e aura. O autor pode
ajustar cor, tamanho, intensidade, duração, som, posição de origem e
densidade dentro de limites seguros de desempenho.

## Criador de modos

Combinar regras existentes, sem exigir programação: equipes, duração,
participantes, reaparecimento, equipamentos, progressão, loot, zona,
placar e condição de vitória. Salvar como preset para qualquer mapa
compatível. Exemplo: duelo mágico de três rodadas, mata-mata futurista
com reaparecimento, ou Battle Royale medieval sem magia.

## Critérios de aprovação do núcleo

-   O personagem responde imediatamente e o combate possui feedback
    legível; ataques, esquivas, defesa e mira parecem consistentes.

-   Ao menos três ações qualitativamente diferentes funcionam com bots e
    jogador. O sistema de loot permite coleta, troca e uso.

-   O modo Battle Royale termina com resultado válido; treinamento
    possibilita testar criações sem reiniciar o jogo.

-   Medir tempo de quadro e picos com poucos bots e depois 8--16
    participantes; não ampliar antes de validar a fluidez.

-   Uma partida deve ser agradável mesmo com poucas armas e um único
    mapa. Se não divertir, refinar o núcleo antes de acrescentar
    conteúdo.

Estas especificações são orientações de prototipagem. O autor pode
simplificar, alterar ou rejeitar mecânicas após experimentar o jogo; não
são obrigações de implementar simultaneamente.

# 22 Inventário --- especificação final

Esta seção fecha os requisitos do inventário, complementando a seção 18.
Os valores são configurações-padrão propostas para implementação e podem
ser modificados por presets de partida.

  -----------------------------------------------------------------------
  **Slot / categoria**                **Regra-padrão**
  ----------------------------------- -----------------------------------
  Armas 1 e 2                         Duas armas equipadas; apenas uma
                                      ativa. Troca por tecla ou roda;
                                      ação respeita animação e
                                      recuperação.

  Utilitários 3 e 4                   Até dois consumíveis ou
                                      dispositivos. Exibir quantidade e
                                      recuperação quando aplicável.

  Habilidades Q, F e G                Até três poderes equipados conforme
                                      o modo, com custo e disponibilidade
                                      visíveis.

  Proteção                            Um conjunto de armadura/escudo
                                      definido pelo modo. Variações
                                      cosméticas não alteram proteção.

  Reserva                             Oito espaços opcionais para
                                      recursos e itens extras;
                                      desativável em modos rápidos.
  -----------------------------------------------------------------------

## Operações e interface

-   E: apanhar item contextual; se houver espaço, equipar/guardar
    conforme a categoria. Se a arma estiver ocupada, comparar e trocar
    mediante confirmação rápida.

-   Inventário em Tab: ícone, nome, categoria, quantidade e propriedades
    relevantes; arrastar/trocar, selecionar, usar ou descartar. HUD
    permanece limpo quando fechado.

-   Recursos empilháveis por categoria; armas e armaduras
    individualizadas. Munição/energia deve ser compatível com a arma;
    itens não aplicáveis não são consumidos.

-   Itens descartados retornam ao cenário com a identidade e quantidade
    atuais. Eliminação pode disponibilizar o equipamento, segundo o
    preset. Nunca duplicar itens por troca, descarte ou eliminação
    simultânea.

## Loot e persistência

O criador seleciona tabelas por tema, região e categoria, peso de
sorteio e pontos permitidos. A distribuição é registrada por partida. A
raridade é opcional e deve comunicar propriedades úteis, não apenas
números. O loot da partida não altera automaticamente a biblioteca
permanente; peças criadas e loadouts salvos persistem. Modos livres
podem permitir equipamentos iniciais.

## Aprovação

Apanhar, equipar, trocar, usar, descartar e reaproveitar um item com
jogador e bot; validar limites, recursos e ausência de duplicação.
Testar a mesma arma em dois temas sem duplicar lógica.

# 23 Magias --- especificação final

Magias são habilidades com efeitos funcionais. O editor interno permite
composições a partir de operações suportadas, não execução de código
arbitrário. Cada magia existe na biblioteca, com nome, tema, ícone,
visual, parâmetros e comportamento.

  -----------------------------------------------------------------------
  **Camada**                          **Opções de implementação**
  ----------------------------------- -----------------------------------
  Forma de ativar                     Instantânea, carregada, canalizada,
                                      reação configurável.

  Seleção de alvo                     Próprio personagem, entidade,
                                      direção, ponto, projétil, área;
                                      filtros de alvo e obstáculos.

  Operações                           Dano, cura, proteção, impulso,
                                      deslocamento, estado temporário,
                                      conjuração de entidade predefinida.

  Condições                           Estado, distância, recurso, equipe,
                                      imunidade, ação anterior ou contato
                                      válido.

  Limites                             Custo, tempo de preparação,
                                      duração, recuperação, alcance de
                                      jogo, quantidade de alvos e
                                      instâncias.

  Apresentação                        Animação compatível, som, cor,
                                      partículas, rastro e impacto;
                                      valores apenas estéticos não mudam
                                      efeitos.
  -----------------------------------------------------------------------

## Editor e interação

-   Selecionar uma forma-base e até três efeitos encadeados no primeiro
    recorte; nomear, configurar alvo, custo, duração e componentes
    visuais; prévia e teste com alvo/bot.

-   Exemplos: esfera de energia (projétil + impacto); pulso (área +
    impulso); escudo (proteção + duração); invocação (entidade
    cadastrada + limite e expiração).

-   Sinergias seguem estados explícitos e ordem de resolução: aplicar
    estado → testar condição → efeito. Limitar encadeamentos, impedir
    ciclos infinitos e definir prioridade para imunidade, cancelamento e
    efeitos incompatíveis.

-   Invocações usam modelos, animações e IA de entidades cadastradas;
    não geram um novo modelo ou espírito arbitrário. Controle,
    quantidade, destino, duração e remoção precisam ser definidos.

## Regimes de uso

Modo equilibrado valida custo, quantidade de alvos e limites definidos
pelo preset; modo livre permite poderes enormes, sempre respeitando
estabilidade técnica. O personagem pode equipar a magia ou encontrá-la
como loot. A magia usa as mesmas regras de colisão, recursos e estados
das armas.

## Aprovação

Criar e salvar três magias distintas: projétil, defesa e invocação;
equipar, usar por jogador e bot, testar custo, efeito, término e
feedback sem criar scripts específicos por magia.

# 24 Bots --- especificação final

A IA funciona offline, por regras e avaliação de ações. O mesmo
personagem pode ser controlado por jogador ou bot sem mudar atributos
nem equipamento. Não usar um modelo generativo para tomar decisões a
cada quadro.

## Decisões e estados

  -----------------------------------------------------------------------
  **Estado**                          **Comportamento**
  ----------------------------------- -----------------------------------
  Explorar / procurar                 Avaliar objetivo, pontos conhecidos
                                      de interesse e itens percebidos;
                                      navegar por caminhos válidos.

  Coletar / preparar                  Comparar utilidade e
                                      compatibilidade dos itens; apanhar,
                                      trocar, curar e preparar
                                      habilidades.

  Combater                            Selecionar alvo percebido, avaliar
                                      distância e arma, executar ações
                                      com custos e recuperação reais.

  Defender / retirar                  Reagir a ameaça, buscar posição
                                      segura, esquivar ou abandonar
                                      confronto desfavorável.

  Objetivo / equipe                   Cumprir condição do modo,
                                      acompanhar aliados, cooperar e
                                      reagir a eventos.

  Encerrar                            Ao ser eliminado, abandonar ações e
                                      produzir resultado/loot conforme
                                      regra; espectador pode observar.
  -----------------------------------------------------------------------

## Percepção, personalidade e dificuldade

-   Usar visão, obstáculos, ruídos e memória temporária. Um bot não
    conhece automaticamente alvos ocultos nem o mapa inteiro de loot.

-   Preferências: agressivo, cauteloso, caçador e suporte. Adicionar
    pequenas variações para evitar decisões idênticas, preservando
    objetivo e coerência.

-   Dificuldade inicial: fácil, normal e difícil; ajustar reação,
    seleção de ações, precisão virtual e planejamento. Não conceder
    vida, dano ou informação extra sem regra visível do modo.

-   Se a ação falhar, reconsiderar após intervalo; evitar tremores entre
    estados, tentativa de caminho impossível e decisão repetida sem
    progresso.

## Desempenho e espectador

Movimentação e colisões relevantes permanecem prioritárias; decisão,
percepção e caminhos são atualizados por intervalos escalonados,
evitando picos com todos os bots no mesmo quadro. Ao assumir um bot,
preservar vida, posição e inventário; ao devolvê-lo, retomar decisões do
estado atual.

## Aprovação

Em uma arena de teste, bots devem apanhar e trocar itens, procurar
adversários percebidos, usar armas/magias, defender/reagir, cumprir
objetivo e produzir um vencedor legítimo. Testar partida sem intervenção
do jogador, depois com 8--16 participantes conforme desempenho.

# 25 Progressão --- especificação final

A finalidade é acompanhar a trajetória do jogador e dos seus
personagens, não obrigar uma rotina de grind. O progresso é local e
persistente. A partida equilibrada conserva condições justas; a partida
livre permite aplicar evolução autoral.

  -----------------------------------------------------------------------
  **Progresso**                       **O que representa**
  ----------------------------------- -----------------------------------
  Perfil do jogador                   Nível global, XP, partidas,
                                      vitórias, estatísticas, títulos,
                                      conquistas e conteúdos criados.

  Personagem                          Nível e XP individuais, histórico
                                      de confrontos, maestria de classes
                                      de arma e habilidades.

  Partida                             Loot, condições temporárias,
                                      eliminações, objetivos e recursos
                                      obtidos; reiniciados por padrão.

  Biblioteca                          Mapas, armas, poderes, personagens,
                                      presets, favoritos e suas versões
                                      locais.
  -----------------------------------------------------------------------

## Experiência e recompensas

-   XP a partir de participação válida, conclusão de partida, objetivos
    e desempenho; vitória é apenas parte da recompensa. Não conceder XP
    repetida por reiniciar o mesmo teste.

-   Curva inicial simples e configurável; exemplo ilustrativo: níveis
    iniciais rápidos, requisitos progressivos depois. Não estabelecer
    dezenas de moedas, passes ou penalidades.

-   Recompensas: títulos, aparências, estatísticas, catálogo pessoal e
    novas opções de personalização. O acesso ao editor e ao campo de
    treinamento independe de nível.

-   Conquistas por feitos reais do jogo e marcos criativos: primeira
    vitória, domínio de uma arma, arena concluída. Evitar recompensas
    exclusivamente por tempo gasto.

## Equilíbrio vs. liberdade

Em modo equilibrado, personagens usam limites e equipamentos permitidos;
a evolução persistente não concede poder obrigatório. No modo livre,
níveis e atributos podem alterar capacidades definidas pelo autor. O
perfil registra os modos separados quando necessário, evitando misturar
estatísticas sem contexto.

## Salvamento e aprovação

Salvar perfil e personagem quando a partida termina, e criações ao
confirmar edição; preservar histórico e recuperar de falhas sem duplicar
recompensa. Testar fechamento/reabertura e evolução de dois personagens.
Permitir começar outro perfil local sem apagar o anterior.

# 26 Personagens --- especificação final

O editor de personagens deve permitir criar heróis autorais,
competidores comuns e bots dentro de um tempo curto, sem depender de
gerar um modelo completo para cada pessoa. A identidade lógica é
independente da aparência e do tema.

  -----------------------------------------------------------------------
  **Aba**                             **Conteúdo**
  ----------------------------------- -----------------------------------
  Identidade                          Nome, retrato, descrição breve,
                                      tema(s), identificador único e
                                      versão.

  Aparência                           Corpo-base, cabelo, pele, olhos,
                                      roupa, armadura visual, acessórios
                                      e cores compatíveis.

  Atributos                           Vida, proteção, mobilidade,
                                      energia, stamina e resistência
                                      apenas quando usados pelo modo.

  Equipamento                         Armas, utilitários e habilidades
                                      disponíveis ou loadout inicial
                                      permitido.

  Comportamento                       Personalidade do bot, preferências
                                      de arma, distância e prioridade de
                                      objetivo.

  História e evolução                 Biografia opcional, feitos, nível,
                                      XP, maestria, partidas e
                                      conquistas.
  -----------------------------------------------------------------------

## Criação e teste

-   Selecionar um corpo-base com rig e animações compartilhadas; montar
    peças compatíveis e visualizar em rotação 3D. Evitar mudanças
    anatômicas que invalidem animações.

-   Escolher ficha equilibrada ou livre. Classes opcionais são presets
    de atributos e habilidades, não profissões rígidas. Permitir
    personalizar a partir de uma ficha existente.

-   Importar modelo GLB e associar a uma família compatível quando o
    asset estiver pronto. Rigging, pesos e animações especiais precisam
    ser validados; não prometer animação automática de qualquer modelo.

-   Salvar na biblioteca, escolher em qualquer partida compatível ou
    atribuir a bots. Duplicar como versão alternativa sem alterar o
    original.

## Poderes autorais e regras

Um herói pode receber poderes criados no editor e condições especiais já
suportadas. Imunidades explícitas ou exceções podem ser aplicadas em
modos livres. Comportamentos verdadeiramente novos podem exigir ampliar
as operações disponíveis. Não simular todo o universo do autor para
representar um personagem em arena.

## Aprovação

Criar dois personagens com aparência, atributos e equipamentos
distintos; salvar, reabrir, jogar com um e atribuir o outro a um bot.
Alterar a aparência sem alterar acidentalmente a ficha de combate.

# 27 Efeitos especiais --- especificação final

Os efeitos são dados visuais e sonoros ligados a ações, não um motor
universal de efeitos. O objetivo é permitir criar magias, armas e
momentos épicos usando uma biblioteca leve e reutilizável.

  -----------------------------------------------------------------------
  **Modelo-base**                     **Aplicação**
  ----------------------------------- -----------------------------------
  Projétil / feixe                    Esfera, raio visual, disparo de
                                      energia, rastro de movimento.

  Impacto                             Faíscas, poeira, onda, clarão e
                                      partículas breves no ponto de
                                      contato.

  Área                                Anel, círculo, onda e indicador de
                                      alcance; distinguir aviso, efeito
                                      ativo e término.

  Aura / escudo                       Efeito preso ao personagem ou
                                      entidade, com duração e intensidade
                                      limitadas.

  Rastro / corte                      Rastro de arma ou movimento,
                                      sincronizado com a janela ativa.

  Invocação / portal                  Efeito de aparecimento e término de
                                      entidade, com transição visual
                                      legível.
  -----------------------------------------------------------------------

## Editor de VFX

-   Selecionar modelo-base; ajustar cor, opacidade, tamanho, duração,
    densidade, velocidade visual, emissão, forma e som dentro de faixas
    seguras.

-   Configurar fase de preparação, execução, impacto e término; pontos
    de origem (mão, arma, corpo, posição atingida). Prévia em loop ou
    teste em arena.

-   Salvar preset reutilizável e associar a arma, magia, personagem ou
    evento. Um mesmo efeito pode ter variantes medievais, mágicas e
    futuristas.

-   Separar efeito visual de interação física: aumentar o brilho ou a
    densidade não aumenta dano; indicadores de área seguem a área real
    de jogo.

## Fluidez e conforto

Limitar partículas, luzes dinâmicas e transparências sobrepostas;
reutilizar instâncias; priorizar indicadores de ataque e área. Perfis
Fluidez, Equilibrado e Detalhado reduzem qualidade de efeitos, não
regras. Permitir reduzir flashes, tremor de câmera e intensidade visual.

## Aprovação e encerramento da especificação

Criar um efeito de projétil, um de impacto e um de aura; ajustar, salvar
e usar em pelo menos duas ações. Testar múltiplos bots e efeitos
simultâneos. V0.4 fecha os sistemas principais de design. O próximo
passo é prototipar o núcleo jogável; mudanças devem nascer de testes,
não de ampliar o escopo especulativamente.
