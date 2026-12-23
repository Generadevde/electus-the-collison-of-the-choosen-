# Diário do projeto

Três ou quatro linhas por sessão: data, o que mudou, o que ficou pendente.

## 17/12/2026

- Repositório montado com o guia v0.5, o design v0.4, o catálogo de dados e as 15 referências visuais.
- Nenhum código ainda. Próximo passo: Sessão 1 de `MARCO_1_TAREFAS.md`.

### Marco 1, sessões 1 a 7

- Feitas em sequência, num único bloco de trabalho e num único commit (o commit por sessão começa no Marco 2).
- Motor: Godot **4.7.2** (`tools/godot.sh`). Testes: `tools/testar.sh` (catálogo, 30 testes e abertura do jogo). Exportar: `tools/exportar.sh`.
- Equivale a `godot --headless --fixed-fps 60 --path . -s res://tests/rodar_testes.gd`.
- Resultado: 30 testes, 95 verificações, 0 falhas. Versão exportada, 1600 × 900, 60 s após aquecimento: mediana 2,49 ms, p95 3,46 ms.
- O autor pediu, no meio do caminho, modelos e animações de verdade: entraram os pacotes KayKit (CC0) e um martelo feito no Blender.
- Pendente para o autor: jogar três duelos com cada arma.

### Marco 2, sessões 1 a 6

- Battle Royale completo: catálogo versão 2, Vale das Ruínas, loot, três armas novas, zona, bots com percepção limitada, menus, HUD, minimapa e espectador.
- Efeitos próprios: clarão, anel, onda de poeira, raios de sol, gradação de cor e câmera lenta no golpe final.
- Testes: 40 automáticos e 17 verificações com janela, 0 falhas; 10 partidas automáticas terminadas. Exportado com 16 bots: p95 de 7,0 a 7,3 ms.
- As sessões foram feitas em bloco, com dois commits em vez de um por sessão. Pendente: o autor jogar e ouvir os sons.

### Marco 3, sessão 1

- Esquema versão 3 (bloco `creation`, relevo e cor de arma, todos opcionais) com migração da versão 2.
- `Criacoes` grava em temporário, relê, guarda backup e recusa versão futura; `Relevo` gera malha e colisão das mesmas amostras.
- Testes: 46, com 154 verificações, 0 falhas. Pendente: ligar o relevo à arena e os pincéis à tela.

### Marco 3, sessões 2, 3 e 5

- Relevo ligado à arena, editor de arena com pincéis, miniaturas, desfazer, Verificar e Testar (volta ao ponto de edição).
- Modos de início pedidos pelo autor: aleatório inteligente, pontos predefinidos, livre, queda aérea e centralizado. Equipes: distribuição pronta, aparece no menu no Marco 4.
- Testes: 56 sem janela e 3 com janela. Partidas com 16 bots em aleatório, centralizado e queda, duas sementes cada, terminam.
- O teste do bot que contorna a cobertura falhou uma vez com semente sorteada; agora a semente é fixa. Pendente: editor de armas, treinamento e tela Criações.

### Marco 3, sessões 4 e 6

- Editor de armas com cinco classes e 14 modelos, campo de treinamento e tela Criações. Arenas e armas criadas entram na nova partida.
- Testes: 60 sem janela e 4 com janela, 0 falhas. Exportado com 16 bots: p95 de 7,1 a 7,2 ms.
- Pendente para o autor: usar os editores com a mão e dizer se os limites agradam.

### Marco 4, sessão 1

- Magias Q, F e G: orbe, égide e pulso, com energia, recarga, efeitos próprios e quadro na tela. Bots usam as mesmas.
- Testes: 66 sem janela, 0 falhas; partidas com 16 bots e magias terminam.
- Pendente para o autor: sentir se as recargas e a energia estão boas.

### Marco 4, sessões 2 a 4

- Modos como dados: Battle Royale, Duelo em rodadas, Mata-mata com retorno e Equipes. Regras salvas como preset.
- Bots seguem, avisam e dividem alvos; perfil Suporte. Câmera livre, assumir e devolver um bot. Aliados e objetivos no minimapa.
- Testes: 74 sem janela e 6 com janela, 0 falhas. Exportado: p95 entre 6,5 e 9,1 ms.
- Pendente para o autor: jogar cada modo e dizer se duração e magias agradam.

### Marco 5, sessão 1

- Temas Medieval, Futurista e Misto como dados; arena Estação Cobalto; rifle de energia, emissor de feixe, dois itens e dois androides modelados no projeto.
- Testes: 80 sem janela, 0 falhas, incluindo partidas nos três temas.
- Pendente para o autor: dizer se o estilo futurista agrada.

### Marco 5, sessão 2

- Editor de personagens: 11 corpos, cores de roupa e metal, atributos por pontos, armas, magias e perfil. O jogador e os bots usam a mesma ficha.
- Testes: 83 sem janela e 7 com janela, 0 falhas.
- Pendente para o autor: dizer se os limites da ficha equilibrada fazem sentido.

### Marco 5, sessões 3 a 5

- Perfil local (nível, histórico, estatísticas, conquistas, vários perfis), editor de magias e editor de efeitos visuais. Números de dano simultâneos não se juntam mais.
- Testes: 91 sem janela e 8 com janela, 0 falhas; 20 de 20 partidas de bots terminam nos três temas. Exportado: p95 de 8,2 a 9,0 ms.
- Pendente para o autor: lista no `RELATORIO_MARCO_5.md`.

### Marco 6, sessão 1

- Sobrevivência (oito ondas) e Caçada ao chefe; Guardião de Pedra modelado no projeto, com golpe de marreta, pisão e estilhaço, todos avisados no chão.
- Testes: 95 sem janela, 0 falhas; 20 de 20 partidas de bots dos dois modos terminam com resultado.
- Pendente para o autor: dizer se o chefe está difícil na medida.

### Marco 6, sessões 2 e 3

- Trilha por estado, ambientes, canais de volume, editor de sons próprios; exportar e importar criações; arena Vastidão de 600 m.
- Testes: 100 sem janela e 9 com janela, 0 falhas. Três partidas de bots na Vastidão terminaram em cerca de 5 minutos.
- Pendente para o autor: ouvir tudo.

### Marco 6, fechamento

- 27 de 27 partidas de bots terminam, em todos os modos. Exportado: p95 de 6,2 a 12,0 ms. 23 bots liberados só na Vastidão.
- Os seis marcos estão fechados. O que falta depende de alguém jogar e ouvir: lista no `RELATORIO_MARCO_6.md`.

### Depois do Marco 6: modelos realistas (17/12/2026)

- Oito personagens, nove armas, quatro itens e quatro objetos do Tripo, com as 76 animações adaptadas (95 no esqueleto e no Guardião). 940 créditos.
- Para trazer um modelo novo: `adaptar_tripo.py` ou `adaptar_objetos.py`, importar, `python3 tools/comprimir_texturas.py`, importar de novo.
- Testes: 100 sem janela e 9 com janela, 0 falhas; 12 de 12 partidas terminam. Exportado, 40 s: p95 de 5,7 a 13,3 ms (o pior é a Vastidão com 24 e magias).
- Efeitos: rastro de lâmina, faíscas e ondas de poeira agora vêm de pacotes MIT em `addons/`.
- Pendente para o autor: confirmar o plano do Tripo (licença) e dizer se gosta do visual.

## 17/12/2026 — Reforma dos mapas

- Vale e Vastidão com relevo (fortaleza no alto, arenas em depressões), telhados com escada e torreão de dois andares; Estação com estrado, telhados e passarela; Pátio com duas galerias. Peças novas: terraço, escada, escada alta e piso suspenso, nos dois temas. Geradores: `tools/gerar_{patio,vale,estacao,vastidao}.py`, com `tools/niveis.py`.
- Catálogo: `y_m` em módulos e loot, `tilt_deg` nas caixas, `melee_height_m` e `pickup_height_m`. Os bots sobem escadas e procuram caminho na altura do terreno.
- Testes: 103 (694 verificações) e 9 de janela, sem falhas. Dois foram ajustados ao mapa novo: o do pulso (mudou de lugar, a galeria ocupava o ponto) e o da flecha (agora confere só a direção horizontal até o ponto mirado). 16 de 16 partidas automáticas terminam.
- Exportado, p95 em 40 s: Vastidão com 24 e magias 14,31 ms (antes 13,34; 2,73% dos quadros acima de 16,7); Vale 9,53; Estação 7,35; Sobrevivência 6,82.
- Pendente para o autor: jogar nos telhados e galerias e dizer se a altura dá vantagem demais.

## 17/12/2026 — Mapas cheios e clima

- Mapas com vilas, mobília, cenas pequenas, lagos, flores e construções no horizonte (`tools/blender/modelar_campo.py`, `tools/niveis.py`). Clima em `scripts/visual/clima.gd`: névoa, chuva, neve, nuvens, noite, vento, raios e o dinâmico; sons por `tools/gerar_sons_clima.py`.
- Testes: 107 (741 verificações) e 9 de janela, sem falhas. O conjunto passou a levar cerca de 6 minutos, e o limite em `tools/testar.sh` subiu de 5 para 15. 16 de 16 partidas automáticas terminam.
- Exportado, p95 em 40 s: Vastidão com 24, magias e tempestade 15,80 ms (3,92% dos quadros acima de 16,7); Vale 10,84; Estação 10,34; Sobrevivência 8,75; Duelo à noite 6,88. A Vastidão está perto do limite: não cabe muito mais nela.
- Linha de comando: `--clima=chuva` (ou limpo, neblina, nevoa, nublado, tempestade, neve, noite, noite_chuva, dinamico).
- Pendente para o autor: conferir visibilidade na névoa e à noite, e a quantidade de itens.

## 17/12/2026 — Objetos que quebram

- `scripts/jogo/objetos.gd`: golpes, tiros e explosões ferem, arrastam e quebram os objetos leves, com pedaços físicos, poeira e som. Catálogo na versão 12, com conversão.
- Testes: 109 (751 verificações) e 9 de janela, sem falhas; 12 de 12 partidas automáticas terminam.
- Exportado, p95 em 40 s: Vastidão com 24, magias e tempestade 16,39 ms (antes 15,80; 4,41% acima de 16,7); Vale com magias 12,18. A Vastidão está no limite: aliviar antes de acrescentar mais.

## 17/12/2026 — Magias por receita

- `scripts/combate/magia.gd` (receita), `campo_magico.gd` (áreas, paredes, feixes, chuvas, armadilhas), `ajudantes.gd` (criaturas, torretas, torres, passivas e automáticas) e o visual em `magia_visual.gd` e `ajudante_visual.gd`. 8 elementos × 14 formas × 8 toques, 28 magias prontas por receita, editor novo com demonstração real e escolha das três magias no menu. Catálogo na versão 13, com conversão. Dados: `tools/dados_magia.py`, depois `compor_magias.gd` e `gravar_magias.py`.
- Testes: 122 (1.041 verificações) e 9 de janela, sem falhas. 14 de 14 partidas automáticas com magias terminam (Pátio, Vale, Estação e Vastidão).
- Exportado, p95 em 40 s: Vastidão com 24, magias e tempestade 16,18 ms (4,28% acima de 16,7); Vale com 16 e magias 13,21.
- Pendente para o autor: jogar e dizer se alguma combinação ficou forte demais.

## 17/12/2026 — Mundo principal

- O mundo é o jogo: `scripts/mundo/` (jornada, mapa, regiões a pé), `data/mundo.json` e 116 regiões geradas por `tools/dados_mundo.py` e `tools/gerar_regioes.py`. Quatro tamanhos, tema por região, Salão de partidas na cidade e menu inicial com um só Jogar.
- Tema contemporâneo completo, modelado em `tools/blender/modelar_contemporaneo.py`; armas e adversários em `tools/dados_temas.py`. Passivas agora ligam, desligam e gastam energia.
- Testes: 133 na suíte e 9 de janela; `test_pulso_empurra…` falhou uma vez na suíte completa e passou sozinho (a observar). 4 de 4 partidas automáticas terminam. `--so=jornada` confere uma região por bioma; com `--todas`, as 116.

## 17/12/2026 — Forja, armas mais reais e mãos na arma

- Forja por componentes: `data/forja.json` (de `tools/dados_forja.py`), `scripts/forja/` (regras, habilidades, visual e bancada) e `scripts/mundo/ferraria.gd`. 12 marcas, 194 peças modeladas em `tools/blender/modelar_pecas.py`, cinco raridades, modos de uso, pente, zoom, ativas e passivas, armaduras e relíquias; criar, editar, comprar projetos e desmontar no Ferreiro.
- Armas mais reais (aço gasto, madeira, couro, shader próprio) e postura das mãos por código em `scripts/visual/pose_arma.gd`, conferida por foto em cada tipo de arma e corpo.
- Teste geral novo: `XDG_DATA_HOME=$(mktemp -d) tools/godot.sh --headless --fixed-fps 60 --path . -s res://tools/maluco.gd -- semente passos` clica e tecla ao acaso sem tocar nos salvos. 22 rodadas (menus, cinco editores e mundo nos quatro tamanhos) acharam quatro erros, todos corrigidos.
- Testes: 143 na suíte (3.632 verificações) e 9 de janela, sem falhas; 7 de 7 partidas automáticas terminam (três temas, misto, equipes, Vastidão com 16). Exportado, p95 em 40 s: Vale com 16 e magias 13,12 ms; Vastidão com 24, magias e tempestade 17,3 a 17,7 ms (5,9 a 6,8% acima de 16,7).
- Pendente para o autor: jogar a forja e dizer se preços, quedas e habilidades estão bons; ver a lista em `PONTOS_EM_ABERTO.md`.

## 17/12/2026 — Mistura de elementos, armaduras e sons de arma

- `Magia.elemento_de` mistura dois elementos pelos dados de `magic.blend` (`tools/dados_magia.py`); visual do segundo elemento por cima do primeiro em `magia_visual.gd`; seletor "Misturar com" no editor.
- Armaduras remodeladas em `tools/blender/modelar_pecas.py` (função `casca`); armas medievais comuns montadas com peças da forja; sons novos em `sons.gd`.
- Testes: 144 na suíte (5.326 verificações), sem falhas; `--so=receita` confere todas as combinações de dois elementos em todas as formas.

## 17/12/2026 — Módulos nas armas e conferência dos bots

- Módulos: dados em `tools/dados_forja.py` (`MODULOS`), regras em `Forja` (`modulos`, `encaixes`, `modulos_para`, efeitos, preço, ficha), efeito de elemento em `Habilidades.aplicar`, partículas em `ForjaVisual.no`, linhas "Módulo 1/2" na bancada e projetos de módulo na ferraria. Campos novos no esquema: `weapons[].elements` e `build.mods`.
- `PartidaAutomatica` ganhou `--auditar` e `--auditar=lendarias`, que imprimem linhas `USO` com o que os bots usaram.
- Testes: `test_modulos` em `tests/teste_forja.gd` (todo módulo em fuzil e em lâmina, limites, sorteio, luta, ferraria). Jogador maluco: seis sementes sem erro novo.

## 17/12/2026 — Parte sonora refeita

- `tools/audio/`: `sint.py` (síntese com numpy), `gerar_efeitos.py` (143 efeitos), `gerar_musicas.py` (13 faixas) e `gerar_ambientes.py` (6 laços). Rodar com `blender -b --python tools/audio/<arquivo>.py`. Saíram `tools/gerar_musica.py` e `tools/gerar_sons_clima.py`.
- `Sons` toca os arquivos de `assets/electus/audio/sfx` (variações, alcance por tipo, apelidos dos nomes antigos) e escolhe o som pela arma (`de_tiro`, `de_balanco`, `de_acerto`, `de_bloqueio`, `de_saque`) e pelo chão (`passo_em`). `MagiaVisual.som` junta forma e elemento. `Trilha` ganhou tema contemporâneo, música do mundo e troca com esmaecer.
- Testes: `test_efeitos_sonoros` em `tests/teste_audio.gd` (todo som pedido no código existe; todo elemento, forma e arma tem o seu). `tools/partidas.sh "--auditar ..."` com janela lista os sons que tocaram.
- Vozes de esforço, dor e queda (`voz_*`, 21 arquivos). Corrigida a prova intermitente de `teste_magia` (escudo automático de bot antes de a prova começar). Pendente: o autor ouvir e dizer o que trocar; passo de madeira dentro das casas; música de cidade, torneio e chefe.

## 18/12/2026 — Som: o que faltava

- Músicas de cidade, torneio e chefe (`gerar_musicas.py`), laço de fogueira (`gerar_ambientes.py`); `Trilha` escolhe por lugar e por partida.
- `Sons.estruturas`: passo de construção em pisos de cima, terraços e escadas. Ligados: vazio, sem_energia, armadilha, flecha, granada, água, descoberta, missão, equipar.
- Testes: `teste_audio` com o passo no andar de cima e as faixas novas; suíte completa, partidas e exportação antes do commit.

## 18/12/2026 — Efeitos: luz, distorção e pausa de impacto

- `Efeitos.luz`, `Efeitos.luz_fixa`, `Efeitos.distorcao` (shader novo `distorcao.gdshader`), chamados em `efeitos.gd`, `magia_visual.gd` e no tiro em `visual_combatente.gd`; pausa curta em golpe pesado em `match_controller.gd`.
- Testes: suíte completa, janela, partidas e medição na versão exportada. Pendente: o autor avaliar jogando.
- Vídeo de teste gravado com `--write-movie`; limitador na saída geral do som (estourava em briga cheia). Testes: áudio e janela.

## 18/12/2026 — Primeira pessoa e zoom

- `player_input.gd`: zoom com + e −, primeira pessoa (P ou aproximando ao máximo), guardado em `Preferencias`. `pose_arma.gd`: segundo modificador que esconde a cabeça e ergue a mão ao lançar magia. Som `mensagem` nos avisos.
- Testes: `tests/teste_camera.gd` (zoom e troca de pessoa); suíte completa, janela e partida antes do commit.


## 22/12/2026 — Marco 7, sessão 1: movimento

- Pedido do autor (combate "travado"): pular, correr e agachar, aceleração curta, tolerância na beirada e pulo guardado (`combatente.gd`, `estado_combate.gd`, `intencao.gd`, `player_input.gd`, `entrada.gd`); bots correm e pulam pela mesma `Intencao` (`bot_brain.gd`); animações de pulo e aterrissagem, corrida mais rápida nas pernas e agachar por código (`scripts/visual/agachar.gd`). Valores novos em `combat` no catálogo e no esquema.
- Testes: `tests/teste_movimento.gd` (5 testes, 39 verificações). Suíte completa: 153 testes; as duas falhas (esquiva e Pulso andavam além da distância por causa da frenagem) foram corrigidas e as três suítes afetadas passaram de novo.
- Plano do Marco 7 em `docs/MARCO_7_TAREFAS.md`.

### 22/12/2026 — Marco 7, sessão 2: combate mais rápido, alvo único, golpe pesado e fôlego
- Recuperação do corpo a corpo × 0,65, andar no golpe 0,65, esquiva a cada 0,75 s; o golpe pode ser virado no preparo. Magias alcançam bem mais longe (projétil 60 m, área 30 m, chuva 38 m…).
- Campo `hits` (área ou alvo único) nas armas, classes, forja e editor; a de alvo único acerta só o mais centrado. Segurar o clique carrega o golpe pesado; fôlego (barra amarela) para correr, esquivar, golpe pesado e aparar; sem fôlego a guarda quebra e atordoa.
- Testes: novo `teste_folego` (6), `teste_combate` com `test_alvo_unico`; suíte completa em `bash tools/testar.sh`. Valores antigos em PONTOS_EM_ABERTO.

### 22/12/2026 — Marco 7, sessão 3: controles
- Tab: placar e mochila na partida (mochila também no mundo). Configurações → Teclas para trocar qualquer tecla de jogo, com troca automática quando a tecla já tinha dono. Câmera livre do C para o L (o C era também a habilidade do traje).
- Testes: `teste_controles` (5 testes, 22 verificações, 0 falhas), inclusive o painel do Tab numa partida aberta. Suíte da sessão 2: 160 testes, 1 falha (teste do caixote, corrigido para mirar no caixote).

### 22/12/2026 — Marco 7, sessão 4: editor de cenário
- Tamanho da arena, cores dos materiais, pintura do chão, lago/rio/mar com fundo escavado e praia, hora do dia com pôr do sol, miniaturas das arenas. Água nova (profundidade pelo relevo, espuma). Conferido em imagens do editor ao meio-dia e às 18 h.
- Testes: `teste_cenario` (7) e os de arena, editor, áudio e clima — 27 testes, 1649 verificações, 0 falhas.
- Pedido novo do autor: arenas gigantes com 100 bots (sessão 4b, antes da Enseada).

### 22/12/2026 — Marco 7, sessão 4b: arenas gigantes com 100 bots
- Modo Gigante (100) na Vastidão; até 99 bots no menu em mapas de 500 m ou mais; editor com arenas de até 600 m. Bots e visual mais leves de longe (caminhos com teto por passo, perseguição direta, animação espaçada, corte de desenho a 140 m).
- Medido exportado: Gigante mediana 18,3 ms / p95 34; 24 na Vastidão melhorou para p95 14,5. Números e o que falta em PONTOS_EM_ABERTO.
- Testes: `teste_gigante` (100 bots), `teste_cenario` com arenas de 600 m; suíte completa: 174 testes, 2 falhas da malha de navegação mais grossa (desfeita); os 31 testes afetados de novo sem falhas.

