# Marco 1 — duelo no Pátio

Sete sessões, feitas em sequência pelo Claude Code sem esperar o autor. Cada uma termina com o jogo abrindo, testes rodados e commit. Os detalhes e os números estão em `GUIA_v0.5_MARCO_1.md` e em `data/catalogo.json`.

## Sessão 1 — Projeto, dados e arena

- [ ] Criar o projeto Godot na raiz do repositório (renderizador Mobile, 1600 × 900) e registrar a versão em `DIARIO.md`
- [ ] Carregar `res://data/catalogo.json` com FileAccess e JSON, validando versão, campos obrigatórios, limites, IDs únicos e referências; em erro, mostrar campo e ID
- [ ] Incluir `*.json` no filtro de exportação
- [ ] `Main.tscn` com Arena, Combatants, MatchController e HUD (CanvasLayer)
- [ ] Arena de 50 × 50 m lida do mapa: piso com colisão, limites sólidos, duas coberturas, uma luz direcional
- [ ] Navegação estática gerada contornando as coberturas

**Pronto quando:** o jogo abre, mostra a arena, e um catálogo com erro proposital exibe a mensagem certa.

## Sessão 2 — Personagem e câmera

- [ ] CharacterBody3D com cápsula de raio 0,4 m e velocidade lida do ator
- [ ] Câmera sobre o ombro com SpringArm3D, mouse gira, não atravessa as coberturas
- [ ] WASD move em relação à câmera
- [ ] Dois duelistas nos pontos de início, virados um para o outro (o segundo ainda parado)

**Pronto quando:** dá para andar pela arena inteira e a câmera se comporta perto das paredes.

## Sessão 3 — Ataque e resolvedor

- [ ] Estados do combatente: livre, preparo, janela ativa, recuperação
- [ ] Botão esquerdo ataca; direção travada no início; movimento a 40% durante o golpe
- [ ] `CombatResolver`: distância horizontal, metade do arco para cada lado, linha de visão entre torsos, um acerto por alvo por execução
- [ ] Somar os impactos do passo antes de resolver mortes (empate possível)
- [ ] Arma como forma primitiva animada por código, com preparo visível
- [ ] Testes automáticos: 4 golpes de espada, 3 de martelo, erro por distância, parede bloqueando

**Pronto quando:** dá para derrubar o duelista parado com as duas armas e os testes passam.

## Sessão 4 — Guarda, esquiva e troca

- [ ] Botão direito: guarda frontal de 120°, dano pela metade arredondado para cima
- [ ] Alt: esquiva de 2,5 m em 0,25 s, com colisão, sem invulnerabilidade, 1 s entre inícios
- [ ] Teclas 1 e 2 trocam a arma
- [ ] Ataque, esquiva e troca só no estado livre; soltar a guarda volta ao livre
- [ ] Testes automáticos: 13 e 23 de dano na guarda, golpe por trás da guarda, troca recusada durante o preparo

**Pronto quando:** os testes passam e os comandos recusados não deixam o personagem travado.

## Sessão 5 — Bot

- [ ] `BotBrain` emite as mesmas intenções do `PlayerInput`
- [ ] Decide a cada 0,2 s, move a cada passo
- [ ] Com visão: aproxima até 90% do alcance e ataca
- [ ] Sem visão: procura a última posição por até 2 s, depois patrulha o centro
- [ ] Diante de preparo visível: tenta guardar após 0,3 s, se estiver livre
- [ ] Arma inicial alternada a cada rodada (martelo nas rodadas pares)

**Pronto quando:** o bot contorna as coberturas, ataca, às vezes defende, e não fica tremendo entre estados.

## Sessão 6 — Partida, HUD e retorno

- [ ] MatchController: último de pé vence; empate se caírem no mesmo passo
- [ ] Comandos desativados após o resultado; Enter reinicia sem recarregar o aplicativo
- [ ] HUD: vida no canto inferior esquerdo, mira central, arma ativa à direita, resultado no fim
- [ ] Som de contato e sinal visual no alvo atingido
- [ ] Teste: cinco reinícios seguidos sem duplicar bots nem eventos

**Pronto quando:** dá para jogar várias rodadas seguidas só com teclado e mouse.

## Sessão 7 — Aprovação

- [ ] Rodar todos os testes automáticos e registrar o resultado
- [ ] Exportar e medir 60 s após aquecimento: tempo de quadro mediano e p95 (alvo 16,7 ms)
- [ ] Se houver quedas, comparar em 1280 × 720 e com sombras reduzidas
- [ ] Escrever `docs/RELATORIO_MARCO_1.md`
- [ ] `git tag marco-1`, `git push --tags` e seguir para o Marco 2 em `MARCOS_2_A_6.md`

**Fica para o autor:** jogar três duelos com cada arma e anotar em `PONTOS_EM_ABERTO.md` onde foi difícil reconhecer o preparo ou entender um acerto.

**A pergunta do Marco 1:** dá vontade de jogar outra rodada e alternar as armas?
