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
