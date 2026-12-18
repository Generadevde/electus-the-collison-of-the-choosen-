# Adições ao design depois da v0.4

Decisões do autor que ainda não estão no `DESIGN_v0.4.md`. Cada uma indica em que marco entra. Nada daqui faz parte do Marco 1.

## Minimapa opcional (17/12/2026)

Complementa a seção 07 do design, que previa mapa só por tecla.

- Zoom ajustável.
- Mostra a zona segura e o fechamento.
- Mostra aliados e objetivos.
- Mostra inimigos somente quando detectados, pela mesma regra de percepção que vale para os bots (visão, ruído, memória temporária). Nada de inimigos escondidos.
- Pode ser desativado por completo nas opções.

**Quando entra:** Marco 2, junto com a zona do Battle Royale (posição do jogador, zona e zoom). Aliados e objetivos entram no Marco 4, com os modos de equipe.

**A decidir ao implementar:** canto da tela (o HUD de referência já ocupa os dois cantos de baixo e o topo) e se vem ligado ou desligado por padrão.

## Modelos, animações e efeitos de verdade desde o Marco 1 (17/12/2026)

O autor decidiu, durante a execução, que o jogo não deve usar formas simples: modelos, animações e efeitos bem feitos desde já. Liberou baixar modelos base, com aviso. Isto substitui as regras "formas primitivas" e "não baixar modelos" do `CLAUDE.md`, do Marco 1 e de `MARCOS_2_A_6.md`.

- Somente assets de licença livre, conferida no próprio pacote e registrada em `docs/ASSETS.md`.
- Tripo pago continua exigindo autorização do autor para cada operação.
- A leitura do golpe continua obrigatória: preparo, janela ativa e recuperação seguem os tempos do catálogo, e a animação se ajusta a eles.

## Modos de início da partida (17/12/2026)

O autor pediu que a nova partida permita escolher como os participantes começam:

| Tipo | Funcionamento |
|---|---|
| Aleatório inteligente | Todos espalhados pelo mapa, mantendo distância mínima. |
| Pontos predefinidos | O criador posiciona os pontos no editor. |
| Por equipes | Aliados começam próximos e adversários separados. |
| Livre | O jogador escolhe onde nascer pelo mapa. |
| Queda aérea | Todos começam no céu e escolhem onde aterrissar. |
| Centralizado | Todos começam ao redor de uma área central cheia de equipamentos. |

**Quando entra:** o pedido chegou durante o Marco 3 e entra nele, como sessão própria. "Por equipes" depende das equipes do Marco 4: a distribuição dos pontos fica pronta agora e a opção aparece no menu quando houver equipes.

## Modelos realistas e reforma dos mapas

Em 17/12/2026, depois do Marco 6, o autor pediu personagens mais realistas pelo Tripo, com animação e variações, e autorizou até 1.000 créditos no total. Pediu também nova tentativa com os plugins de efeitos visuais e uma reforma dos mapas, com relevo e escadas.

## Magias por receita (17/12/2026)

O autor pediu um sistema simples e amplo, com magias diferentes, coerentes e bonitas, e depois acrescentou congelar, invocar, paralisar, torretas, torres de bônus, passivas e automáticas. A magia é elemento + forma + toque especial + força; os números saem dessa receita. Substitui a montagem por blocos da seção de magias, que continua valendo para as criações antigas.

## Mundo principal (ideia do autor, aprovada em 17/12/2026)

- Mapa 2D dividido em células. Cada célula é uma região grande do mundo, com bioma, cidades, comércio, laboratórios de magia, acampamentos e estádios para torneios, onde também se pode jogar como RPG.
- Outros lutadores andam pelo mundo e podem ser desafiados para duelo ou outros modos.
- Pontuação em moedas, para comprar magias, criar ou liberar equipamentos e equipamentos iniciais.

Sugestões minhas, a confirmar: elemento dominante por região; moedas separadas de fama; comprar peças de magia (elemento, forma, toque) em vez de magias prontas; mapa com névoa; rivais com memória, já que o jogo é offline; perder custa só parte das moedas. Primeira versão pequena: uma cidade, um laboratório, um acampamento, um estádio e cerca de oito rivais.

### Decisões do mundo

Aprovado pelo autor: células hexagonais, derrota custa só parte das moedas, peças de magia compradas aos poucos. Nas partidas avulsas tudo continua liberado.

Detalhes propostos por mim, em resposta à pergunta do autor sobre o começo e a cidade (a conferir com ele):

- **Começo:** escolher 1 entre 3 kits sorteados, cada um com 2 elementos, 3 formas (ao menos uma de ataque), 1 toque, uma arma simples e 100 moedas. A região inicial combina com um dos elementos.
- **Cidade:** mercado (estoque muda por dia), escola de magia (peças; o elemento da região é mais barato), ferreiro (melhorias; depois a aba de armas e armaduras), taverna (descanso, boatos que revelam células, aliado contratado), quadro de missões e arena (torneios por fama).
- **Ciclo:** lutas dão moedas e fama; moedas compram peças e equipamento; fama abre torneios e regiões; regiões novas trazem elementos e rivais mais fortes.
- **Primeira versão:** uma região completa e as vizinhas simples.

### Pedidos de 17/12/2026, já com o mundo em construção

- **Tamanho do mundo:** pequeno, médio, grande ou enorme, escolhido ao começar.
- **Tema por região:** medieval, contemporâneo ou futurista. Numa região só se luta com armas, rivais e saqueadores do tema dela.
- **O mundo é o jogo:** "Jogar" abre o mundo. Duelos, arenas e partida rápida ficam na cidade, no Salão de partidas, cada modo do seu jeito. Torneios no estádio.
- **Gerador de armas, armaduras e itens por componentes** (referência: Borderlands):
  - cada arma é feita de vários componentes (espada: lâmina, guarda, cabo, amarração, pomo; pistola: cano, corpo, punho, carregador, mira…), sorteados, com muitas combinações;
  - cada componente é de uma marca, e a marca dá o jeito dele;
  - raridades: comum, incomum, rara, épica e lendária. Lendária: uma habilidade ativa e uma passiva. Épica: uma passiva. As outras só mudam o jeito de usar;
  - algumas armas têm mais de um modo de uso, e algumas dão zoom;
  - criar e editar também na cidade; tudo tem preço; o jogador descobre componentes e marcas pelo mundo;
  - vale também para armaduras e outros itens.

## Forja: armas, armaduras e relíquias por componentes (pedido de 17/12/2026, feito)

- Cada peça é montada com componentes de marcas (12 marcas, 4 por tema; 194 formas; 12 famílias; 1,4 bilhão de combinações sem contar raridade e habilidades). Sorteada no mundo ou criada e editada no Ferreiro, com preço para tudo.
- Comum, incomum e rara mudam só o jeito de usar; épica tem uma passiva; lendária, uma passiva e uma ativa. Algumas armas têm um segundo modo de uso e as de fogo têm zoom conforme a mira.
- Regras em `scripts/forja/forja.gd` e `scripts/mundo/ferraria.gd`, dados em `data/forja.json` (gerado por `tools/dados_forja.py`), modelo montado em `scripts/forja/forja_visual.gd` e tela em `scripts/forja/bancada.gd`.
- Armas mais reais (pedido do mesmo dia): aço com desgaste nas quinas, madeira com veio, couro, lâminas com canaleta e gume, armas de fogo com ferrolho, trilho e cano furado. As armas comuns contemporâneas e três de energia usam as mesmas peças.

## Mistura de dois elementos e módulos de arma (17/12/2026)

- **Mistura**: uma magia pode ter um segundo elemento. Cada um entra com 60% da força, por 25% mais energia; dez pares têm nome e regra próprios (magma, nevasca, trovão…). Entrou junto com o sistema de magias por receita.
- **Módulos**: peças extras que se instalam numa arma pronta (mira holográfica, luneta, silenciador, módulo flamejante…). Um ou dois encaixes conforme a raridade, um só de elemento por arma. Compram-se como projeto na ferraria ou aprendem-se desmontando uma arma que tenha. Entrou junto com a forja.


## Som (17/12/2026)

- Todo o som do jogo é sintetizado por programas do projeto (`tools/audio/`), sem gravação externa: efeitos com variações, três temas musicais em camadas (medieval, contemporâneo, futurista), menu, mapa do mundo, vitória, derrota, ambientes e clima.
- Regra de uso: cada arma escolhe o som pelo que ela é (família, tema, peças e módulos, como o silenciador); cada magia soma o som da forma ao do elemento; o passo sai do chão do mapa. Bots e jogador soam pela mesma regra.

## Câmera (18/12/2026)

- Terceira pessoa sobre o ombro com zoom (+ e −) e primeira pessoa (P, ou aproximando além do mínimo). A primeira pessoa usa o mesmo corpo, sem cabeça; não muda nenhuma regra de combate.

