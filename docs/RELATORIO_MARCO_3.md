# Relatório do Marco 3 — Criação

## Como abrir

`tools/godot.sh --path .` abre no menu. Tudo fica em **Criações** (nova arena, nova arma, abrir, duplicar, apagar) e em **Treinamento**.

| Tela | Como usar |
|---|---|
| Editor de arena | Escolha uma peça e clique no chão. Sem peça escolhida, clique seleciona e arrasta. Botão direito gira a câmera, botão do meio ou WASD move, roda aproxima |
| | Q e R giram, Delete apaga, Ctrl+D duplica, Ctrl+Z e Ctrl+Y desfazem e refazem, Ctrl+S salva, Esc larga a peça |
| | Terreno: elevar, rebaixar, suavizar e nivelar, com raio e força |
| Editor de armas | Classe, modelo, cor e atributos. "Modo livre" tira os limites |
| Testar | Abre a partida ou o treinamento; Esc > Voltar ao editor retorna ao mesmo ponto |
| Treinamento | T abre as opções: 1 a 3 alvos, parados, em guarda ou lutando |
| Nova partida | Arenas criadas aparecem com ★; "Minhas armas no loot" põe as armas criadas no chão; "Início" escolhe como todos começam |

## Modos de início

Aleatório inteligente, pontos predefinidos, livre (escolha no mapa), queda aérea e centralizado. "Por equipes" já tem a distribuição pronta e testada, e aparece no menu no Marco 4, com as equipes.

## O que foi testado

| Verificação | Resultado |
|---|---|
| `tools/testar.sh` | 60 testes, 390 verificações, 0 falhas |
| `tools/testar_janela.sh` (cliques e teclas simulados) | 4 testes, 26 verificações, 0 falhas |
| Aprovação: cria arena e arma, salva, reabre, valida e joga com bots | passa (`teste_arma.gd`) |
| Arquivo corrompido recusado, com a versão anterior preservada | passa (`teste_criacao.gd`) |
| Arquivo de versão futura não abre nem é sobrescrito | passa |
| Partidas automáticas com 8 e 16 bots, incluindo queda aérea | todas terminam |

Desempenho exportado, 1600 × 900, 16 bots, 60 s: p95 de **7,2 ms** no início normal e **7,1 ms** na queda aérea. Uma arena criada e cheia de peças não foi medida.

## Para conferir jogando

1. Dá para montar uma arena pequena em poucos minutos sem ler instruções?
2. Os limites do modo equilibrado estão apertados demais?
3. A queda aérea dura o bastante para escolher onde pousar (cerca de 8 s)?
4. O modo centralizado acaba rápido demais?

## Ficou de fora

Agrupar peças, pintar materiais, hora do dia, miniatura das arenas na lista e outros tamanhos de arena no editor (só 50 × 50 m). Estão no design, mas não na lista do Marco 3.

Decisões em `PONTOS_EM_ABERTO.md`, seção "Marco 3".
