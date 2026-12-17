# Pontos em aberto

Observações sobre o guia v0.5 que só se resolvem jogando ou com uma decisão do autor. O Claude Code implementa como o guia manda, sem mudar os números do catálogo, e registra aqui o que observou e as decisões que tomou sozinho.

## Para decidir jogando

1. **O bot defende a espada só às vezes.** Em 17/12/2026 o autor aumentou o preparo da espada de 0,20 s para 0,30 s (golpe de 0,40 s até o fim da janela ativa). O bot tenta guardar 0,3 s depois de ver o preparo, ou seja, bem no começo da janela ativa: defende quando reage no tempo e perde quando a decisão dele (a cada 0,2 s) atrasa. O martelo (0,55 s) ele defende com folga. Conferir jogando se a chance ficou boa.
2. **Leitura do golpe com formas simples.** O Marco 1 usa primitivas no lugar de personagem animado. Se o preparo da espada (0,30 s) for difícil de enxergar, a solução pode ser exagerar o movimento da arma antes de mexer nos números.
3. **Guarda sem custo.** Não há stamina nem quebra de guarda neste marco. Se segurar o botão direito o tempo todo virar a melhor estratégia, anotar aqui.
4. **Esquiva de 10 m/s.** São 2,5 m em 0,25 s, o dobro da velocidade de corrida, sem invulnerabilidade. Verificar se ela serve para sair do alcance do martelo (2,5 m).

## Ajustes pequenos sugeridos no esquema

- `spawns` e `center_xz` têm mínimo de −25 mas não têm máximo. `tools/verificar.py` confere os inícios, mas não as coberturas. Vale acrescentar `"maximum": 25` nos dois.
- O esquema só aceita `effect: "push"` e mapas de 50 m. O guia já avisa que isso deve ser ampliado antes de outros tamanhos e efeitos.

## Decisões tomadas pelo Claude Code sem o autor

(Uma linha por decisão, com data e motivo.)

## Anotações de jogo

(O autor e o Claude Code acrescentam aqui, com data.)
