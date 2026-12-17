# Relatório do Marco 5 — Temas

## Como abrir

`tools/godot.sh --path .`

| O quê | Onde |
|---|---|
| Tema da partida (Medieval, Futurista, Misto) | Jogar > Tema. "Do mapa" usa o próprio de cada arena |
| Estação Cobalto, arena futurista de 100 m | Jogar > Mapa |
| Criar personagem, magia e efeito visual | Criações > "+ Personagem", "+ Magia", "+ Efeito visual" |
| Jogar com o personagem criado | Jogar > Personagem (aparece com ★). "Meus personagens entre os bots" põe os outros na partida |
| Fichas equilibradas ou livres | Jogar > Fichas |
| Nível, histórico, conquistas e troca de perfil | Perfil |
| Efeito de impacto numa arma | Editor de armas > Impacto |

As teclas não mudaram.

## O que foi testado

| Verificação | Resultado |
|---|---|
| `tools/testar.sh` | 91 testes, 633 verificações, 0 falhas |
| `tools/testar_janela.sh` | 8 testes com janela, 0 falhas |
| Partidas só de bots, 4 sementes em cada uma de 5 combinações de modo e tema | 20 de 20 terminam (um mata-mata empatou no tempo) |

Critério de aprovação:

- **Mesma arma nos dois temas, sem lógica duplicada:** adaga e escudo são o mesmo registro nos dois. Rifle e feixe usam o código da besta e dos golpes corpo a corpo.
- **Partida mista termina:** 8 de 8.
- **Perfil sobrevive a fechar e reabrir:** testado relendo o arquivo do disco, sem fechar o programa. A mesma partida registrada de novo não rende XP.

Desempenho exportado, 1600 × 900, 16 bots com magias, 60 s:

| Partida | Mediana | p95 |
|---|---|---|
| Vale no tema Futurista | 5,4 ms | 9,0 ms |
| Vale no tema Misto | 5,0 ms | 9,0 ms |
| Estação Cobalto | 4,7 ms | 8,2 ms |

## Para conferir jogando

1. O estilo dos androides e da Estação agrada?
2. O emissor de feixe, de 6 m, é forte demais perto da espada?
3. Os limites da ficha equilibrada e a força das magias fazem sentido?
4. O XP sobe num ritmo bom?

Decisões em `PONTOS_EM_ABERTO.md`, seção "Marco 5".
