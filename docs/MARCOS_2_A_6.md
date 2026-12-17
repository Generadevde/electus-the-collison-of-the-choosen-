# Marcos 2 a 6

Feitos em ordem pelo Claude Code, sem esperar o autor, depois do Marco 1. O detalhe de cada sistema está em `DESIGN_v0.4.md` (seções indicadas) e em `ADICOES_AO_DESIGN.md`. Onde este arquivo e o design divergirem, vale este; onde o design oferecer várias opções, faça a mais simples.

## Regras que valem para todos

- **Um marco por vez, inteiro.** Antes de começar um marco, divida-o em sessões pequenas no fim deste arquivo, com caixas para marcar, no mesmo formato de `MARCO_1_TAREFAS.md`.
- **Mesmo núcleo.** Todo modo, arma e magia passa pelo `CombatResolver` e pelo catálogo. Bots usam as mesmas regras do jogador, sem informação escondida.
- **Dados primeiro.** Todo campo novo entra em `data/catalogo.schema.json` antes do código, com `schema_version` aumentado e migração do catálogo antigo. `python3 tools/verificar.py` precisa passar; amplie o verificador junto.
- **Sem arte comprada nem baixada.** Formas primitivas, cores e materiais simples do próprio Godot. Sons curtos gerados por código. Nada de Tripo. O autor troca por modelos depois.
- **Partida automática como teste.** A partir do Marco 2, mantenha um modo de linha de comando que roda uma partida só de bots, acelerada, e termina com erro se não houver vencedor legítimo dentro do tempo-limite. Rode-o ao fim de cada sessão.
- **Desempenho medido.** Ao fim de cada marco, registre tempo de quadro mediano e p95 da cena mais pesada daquele marco. Não aumente número de bots ou tamanho de arena além do que foi medido a 60 FPS.
- **Fechamento de cada marco:** todos os testes passando, `docs/RELATORIO_MARCO_N.md` escrito (como abrir, o que testar jogando, decisões tomadas sozinho, o que ficou de fora), commit, `git tag marco-N` e `git push --tags`. A etiqueta permite ao autor voltar a qualquer marco.
- **Não refazer o que o autor ainda não viu.** Não mude o equilíbrio do Marco 1 (dano, tempos, alcance) para facilitar marcos seguintes. Armas novas ganham números próprios.
- **Fora de todos os marcos:** multiplayer online, mundo aberto, destruição de cenário, modelador 3D, editor de shaders, replay completo, IA generativa dentro do jogo.

## Marco 2 — Battle Royale

Design: seções 01, 04, 18, 20, 22, 24. Adição: minimapa.

- Arena média de 300 × 300 m feita de módulos simples, com áreas de interesse, cobertura e caminhos alternativos.
- Loot no chão por pontos e tabelas do mapa; `E` apanha; duas armas, dois utilitários (cura e proteção); troca rápida quando cheio; item descartado volta ao chão sem duplicar.
- Mais três armas com identidade própria: arco (à distância, projétil), escudo (guarda melhor, ataque fraco) e adaga ou lança, à escolha.
- Proteção (barra azul) além da vida.
- Zona opcional: aviso antecipado, limite visível, dano fora dela.
- Bots completos: procurar item, equipar, combater, recuar, fugir da zona; perfis agressivo, cauteloso e caçador; dificuldade fácil, normal e difícil mexendo em reação e precisão, nunca em vida ou dano.
- Menu inicial e tela de nova partida: mapa, número de bots, dificuldade, zona ligada ou não.
- HUD: sobreviventes e estado da zona no topo. Tela de resultado com estatísticas simples.
- Minimapa opcional: posição do jogador, zona e fechamento, zoom ajustável, inimigos só quando detectados, opção de desligar.
- Espectador simples depois de eliminado: seguir um participante.

**Aprovado quando:** a partida só de bots termina com vencedor com 8 e depois com 16 participantes; bots apanham e trocam itens e lutam entre si; nenhum item duplica; 60 FPS medido com o número de bots oferecido no menu.

## Marco 3 — Criação

Design: seções 05, 06, 12, 13, 21. Guia v0.5: trecho do M3 (salvamento e relevo).

- Editor de arena dentro do jogo: posicionar, mover, girar, duplicar, apagar, grade com encaixe, desfazer e refazer; catálogo de módulos; marcar inícios, pontos de loot e limites; botão Testar que volta ao ponto de edição.
- Validação antes de jogar: inícios dentro do mapa e desbloqueados, caminhos alcançáveis, navegação refeita.
- Relevo simples como o guia descreve: grade de alturas de 51 × 51 pontos a 1 m, elevar, rebaixar, suavizar, nivelar; malha atualiza na pincelada, colisão ao soltar.
- Editor de armas: classe-base, dano, três tempos, alcance, arco, cor; limites do modo equilibrado; Testar no campo de treinamento.
- Campo de treinamento: alvo parado, bot configurável, registro de dano na tela.
- Salvamento como o guia manda: `user://creations/<id>.json`, arquivo temporário, releitura e validação, backup, recusa de versão futura.
- Tela Criações: listar, abrir, duplicar e apagar arenas e armas.

**Aprovado quando:** teste automático cria uma arena e uma arma, salva, fecha, reabre, valida e roda uma partida de bots nelas; um arquivo corrompido é recusado sem perder o anterior.

## Marco 4 — Modos

Design: seções 04, 19, 21, 23. Adição: aliados e objetivos no minimapa.

- Regras de partida como dados: equipes, duração, retorno, condição de vitória, loot, zona, itens permitidos. Salvar como preset.
- Modos prontos: Duelo (melhor de rodadas), Mata-mata (retorno, limite de eliminações ou tempo), Equipes (eliminação).
- Bots em equipe: seguir aliado, dividir alvos, não atacar o próprio time; perfil suporte.
- Magias no primeiro recorte: três operações (projétil com impacto, escudo temporário, pulso que empurra), teclas Q, F e G, custo e recarga, usadas também pelos bots. Sem editor de magias ainda; elas vêm do catálogo.
- Espectador completo: câmera livre, seguir participante, assumir um bot e devolver.
- Minimapa: aliados e objetivos.

**Aprovado quando:** partida só de bots termina com resultado válido em cada modo; nenhum modo tem código de combate próprio; as três magias funcionam com jogador e bot.

## Marco 5 — Temas

Design: seções 03, 09, 11, 25, 26, 27.

- Tema como pacote de dados: lista de armas, módulos, cores, materiais e tabela de loot. O tema filtra catálogos sem alterar a geometria do mapa.
- Segundo tema, futurista: duas armas de energia (uma de tiro, uma de feixe curto), paleta e materiais próprios, uma arena.
- Modo Misto, que junta as bibliotecas.
- Editor de personagens simples: nome, cores, atributos dentro dos limites, armas iniciais, perfil do bot; ficha equilibrada ou livre.
- Perfil local: nível, XP, histórico de partidas, estatísticas; `user://profile.json`; nível não dá vantagem em partida equilibrada.
- Editor de magias (até três efeitos encadeados) e editor de efeitos visuais por modelos-base (projétil, impacto, área, aura), só com ajuste de cor, tamanho e duração.

**Aprovado quando:** a mesma arma roda nos dois temas sem lógica duplicada; uma partida mista termina; perfil sobrevive a fechar e reabrir sem duplicar recompensa.

## Marco 6 — Expansão

Design: seções 04, 14, 20.

- Sobrevivência: ondas de inimigos, solo ou em equipe.
- Caçada ao chefe: um adversário grande com dois ou três ataques telegrafados.
- Áudio: volumes por categoria, som posicional, trilha simples por estado da partida; importar arquivo próprio.
- Exportar e importar criações como arquivo.
- Arena grande de 600 × 600 m, somente se a medição do Marco 2 deixar folga.

**Aprovado quando:** cada modo novo termina com resultado válido em partida automática e o relatório final lista tudo o que existe no jogo e como chegar em cada tela.

## Sessões detalhadas

### Marco 2 — Battle Royale

**Sessão 1 — Dados e arena grande**
- [x] Esquema versão 2 (tipos de arma, itens, módulos, tabelas de loot, zona, perfis e dificuldades de bot) e migração da versão 1
- [x] Modelos de natureza e itens feitos no Blender
- [x] Vale das Ruínas, 300 × 300 m, montado por módulos com áreas de interesse

**Sessão 2 — Inventário, loot e armas novas**
- [x] Duas armas e dois utilitários, `E` apanha e troca, descarte, cura e proteção
- [x] Arma de projétil, escudo e adaga pelo mesmo `CombatResolver`
- [x] Teste: nenhum item duplica

**Sessão 3 — Zona e partida**
- [x] Zona com aviso, limite visível e dano; partida de 2 a 16 participantes
- [x] Partida automática por linha de comando

**Sessão 4 — Bots completos**
- [x] Percepção limitada (visão, ruído, memória), perfis e dificuldades
- [x] Procurar item, equipar, combater, recuar, curar, fugir da zona

**Sessão 5 — Interface**
- [x] Menu inicial, nova partida, HUD completo, minimapa, resultado e espectador

**Sessão 6 — Aprovação**
- [x] Partidas automáticas com 8 e 16, medição de desempenho, relatório e etiqueta

### Marco 3 — Criação

**Sessão 1 — Dados e salvamento**
- [x] Esquema versão 3 (bloco `creation`, relevo, cor da arma) e migração da versão 2
- [x] `Criacoes`: temporário, releitura, backup, recusa de versão futura; listar, duplicar, apagar
- [x] Testes de arquivo corrompido e de versão futura

**Sessão 2 — Relevo**
- [x] Grade 51 × 51 a 1 m: malha e colisão das mesmas amostras; módulos, inícios e loot na altura do chão
- [x] Elevar, rebaixar, suavizar e nivelar

**Sessão 3 — Editor de arena**
- [x] Posicionar, mover, girar, duplicar, apagar, grade, desfazer e refazer; inícios e loot
- [x] Validação com caminhos alcançáveis; Testar e voltar ao ponto de edição

**Sessão 4 — Editor de armas e treinamento**
- [x] Classe-base, dano, tempos, alcance, arco, cor e limites do modo equilibrado
- [x] Campo de treinamento: alvo parado, bot configurável, registro de dano

**Sessão 5 — Modos de início (pedido do autor)**
- [x] Aleatório inteligente, pontos predefinidos, livre, queda aérea e centralizado, na nova partida
- [x] Distribuição por equipes pronta para o Marco 4
- [x] Testes de cada modo e partidas automáticas

**Sessão 6 — Tela Criações e aprovação**
- [x] Listar, abrir, duplicar e apagar
- [x] Teste completo (criar, salvar, reabrir, jogar), medição, relatório e etiqueta

### Marco 4 — Modos

**Sessão 1 — Magias**
- [x] Esquema versão 5: três operações (projétil, escudo, pulso), custo, recarga e energia; migração
- [x] Q, F e G para o jogador; bots usam as mesmas; visual, HUD e testes

**Sessão 2 — Regras como dados**
- [x] Modos no catálogo: equipes, duração, retorno, vitória, loot, zona, itens permitidos
- [x] Duelo melhor de rodadas, Mata-mata e Equipes; início "Por equipes" no menu

**Sessão 3 — Bots em equipe e minimapa**
- [x] Seguir aliado, dividir alvos, perfil suporte; aliados e objetivos no minimapa

**Sessão 4 — Espectador, presets e aprovação**
- [x] Câmera livre, assumir e devolver um bot; salvar regras como preset
- [x] Partidas automáticas em cada modo, medição, relatório e etiqueta

### Marco 5 — Temas

**Sessão 1 — Tema futurista e misto**
- [x] Temas no catálogo (versão 7): armas, itens, personagens, loot, peles dos módulos e paleta
- [x] Cenário, armas de energia, itens e androides modelados no projeto; arena Estação Cobalto
- [x] Escolha do tema na nova partida; testes

**Sessão 2 — Personagens**
- [x] Ficha de personagem: nome, modelo, cores, atributos, armas, magias, perfil; equilibrada ou livre
- [x] Editor, uso pelo jogador e pelos bots

**Sessão 3 — Perfil local**
- [x] Nível, XP, histórico e estatísticas, sem recompensa duplicada

**Sessão 4 — Magias e efeitos**
- [x] Editor de magias com até três efeitos encadeados e editor de efeitos visuais

**Sessão 5 — Aprovação**
- [x] Partidas em cada tema, medição, relatório e etiqueta

### Marco 6 — Expansão

**Sessão 1 — Sobrevivência e chefe**
- [x] Ondas de inimigos como dados do modo, solo ou em equipe, com resultado válido
- [x] Chefe grande com três ataques telegrafados, modelo e animação próprios

**Sessão 2 — Áudio**
- [x] Volumes por categoria, ambiente, trilha por estado da partida, sons dos golpes novos
- [x] Editor simples: importar arquivo próprio, ouvir, categoria, volume, repetição e ligação

**Sessão 3 — Arquivos e arena grande**
- [x] Exportar e importar criações com verificação
- [x] Arena de 600 × 600 m, se a medição deixar

**Sessão 4 — Aprovação**
- [ ] Partidas em todos os modos, medição, relatório final e etiqueta
