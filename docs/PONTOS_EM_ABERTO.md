# Pontos em aberto

Observações sobre o guia v0.5 que só se resolvem jogando ou com uma decisão do autor. O Claude Code não deve decidir sozinho: implementa como o guia manda e registra aqui o que observou.

## Para decidir jogando

1. **O bot nunca defende a espada.** O bot tenta guardar 0,3 s depois de ver o preparo. A espada tem 0,20 s de preparo e 0,10 s de janela ativa, então o golpe termina no mesmo instante em que a guarda subiria. Só o martelo (0,55 s) dá tempo. Pode ser intencional (espada rápida fura a defesa); se o bot parecer indefeso demais contra a espada, o ajuste é o tempo de reação dele.
2. **Leitura do golpe com formas simples.** O Marco 1 usa primitivas no lugar de personagem animado. Se o preparo da espada (0,20 s) for difícil de enxergar, a solução pode ser exagerar o movimento da arma antes de mexer nos números.
3. **Guarda sem custo.** Não há stamina nem quebra de guarda neste marco. Se segurar o botão direito o tempo todo virar a melhor estratégia, anotar aqui.
4. **Esquiva de 10 m/s.** São 2,5 m em 0,25 s, o dobro da velocidade de corrida, sem invulnerabilidade. Verificar se ela serve para sair do alcance do martelo (2,5 m).

## Ajustes pequenos sugeridos no esquema

- `spawns` e `center_xz` têm mínimo de −25 mas não têm máximo. `tools/verificar.py` confere os inícios, mas não as coberturas. Vale acrescentar `"maximum": 25` nos dois.
- O esquema só aceita `effect: "push"` e mapas de 50 m. O guia já avisa que isso deve ser ampliado antes de outros tamanhos e efeitos.

## Anotações de jogo

(O autor e o Claude Code acrescentam aqui, com data.)
