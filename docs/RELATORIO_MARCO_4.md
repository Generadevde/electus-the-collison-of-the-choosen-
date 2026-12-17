# Relatório do Marco 4 — Modos

## Como abrir

`tools/godot.sh --path .` > **Jogar**. O painel escolhe o modo e deixa mudar cada regra: equipes, vitória, limite, quem cai, duração, rodadas, itens, zona, magias e início. "Salvar regras" guarda a combinação com um nome; ela volta na lista de modos com ★ e também em Criações.

| Modo | Regra |
|---|---|
| Battle Royale | 16 participantes, saque e zona; último de pé |
| Duelo | Um contra um; vence quem ganhar duas rodadas |
| Mata-mata | 8 participantes; quem cai volta em 4 s; 15 eliminações ou 5 minutos |
| Equipes | Duas equipes de 6, saque e zona; última com alguém de pé |

## Teclas novas

| Tecla | Ação |
|---|---|
| Q, F, G | Orbe (esfera que explode), Égide (domo que protege você e aliados perto), Pulso (empurra e interrompe) |
| C | Observando: câmera livre. WASD move, Espaço sobe, Ctrl desce, Shift acelera |
| B | Observando: assumir o participante. De novo, devolver à IA |

"Por equipes" entrou na lista de inícios e aparece quando há equipes. Com ele, os seis modos de início pedidos estão prontos.

## O que foi testado

| Verificação | Resultado |
|---|---|
| `tools/testar.sh` | 74 testes, 440 verificações, 0 falhas |
| `tools/testar_janela.sh` | 6 testes, 36 verificações, 0 falhas |
| Partidas só de bots, sementes 1 a 5 em cada modo | 20 de 20 terminam com vencedor |
| Equipes, outras sementes | 90 de 90 terminam. Somando tudo, Azul venceu 45 e Vermelha 50: sem vício de lado |

Nenhum modo tem código de combate próprio: todos passam pelo mesmo `CombatResolver`, e o modo é um registro em `match_modes` no catálogo.

Desempenho exportado, 1600 × 900, só bots, 60 s:

| Modo | Mediana | p95 |
|---|---|---|
| Battle Royale, 16 | 4,8 ms | 8,5 ms |
| Equipes, 12 | 5,0 ms | 9,1 ms |
| Mata-mata, 8 | 3,9 ms | 6,5 ms |

Todos abaixo dos 16,7 ms de 60 quadros por segundo.

## Para conferir jogando

1. As magias fazem diferença sem dominar a luta?
2. Dá para reconhecer aliados de longe (anel azul nos pés e seta acima da cabeça)?
3. O mata-mata de 15 eliminações, com 8 participantes, levou de 3 min 30 s a 4 min 45 s entre bots. É o tamanho certo?
4. Os aliados seguem você perto demais ou longe demais?

Decisões em `PONTOS_EM_ABERTO.md`, seção "Marco 4".
