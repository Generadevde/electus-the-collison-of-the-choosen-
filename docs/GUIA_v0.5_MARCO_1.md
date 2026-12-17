# ELECTUS  •  Guia técnico v0.5
Proposta para o protótipo no Godot | 17 de dezembro de 2026

## Pedido para o Claude Code
> Atualização de 17/12/2026: o autor liberou os seis marcos em sequência. Este guia continua valendo para o Marco 1; ao concluí-lo, siga para `MARCOS_2_A_6.md` em vez de parar.

Inspecione primeiro o projeto e preserve o trabalho existente. Implemente somente o Marco 1 descrito abaixo. Use catalogo.json como fonte de valores. Mostre como abrir o duelo, relate testes executados e separe os pontos que precisam de avaliação jogando. Pare antes de iniciar o Battle Royale.

## O que abrir e jogar
Uma partida local em terceira pessoa no Pátio. O jogador e um bot usam cópias independentes do Duelista. Cada um começa com 100 de vida, espada no primeiro espaço e martelo no segundo. O último de pé vence. Se ambos caírem no mesmo passo de física, há empate. Enter reinicia sem recarregar o aplicativo. A pergunta do teste é se dá vontade de jogar outra rodada e alternar as armas.

| Arma | Dano | Preparo | Janela ativa | Recuperação | Alcance | Arco total | Acertos para vencer |
|---|---:|---:|---:|---:|---:|---:|---:|
| Espada curta | 25 | 0,30 s | 0,10 s | 0,35 s | 2,1 m | 100° | 4 |
| Martelo de guarda | 45 | 0,55 s | 0,15 s | 0,65 s | 2,5 m | 75° | 3 |

Valores de teste para ataques sem bloqueio. A espada permite corrigir erros mais cedo. O martelo alcança além da ponta da espada e deixa uma abertura quando erra.

## Construção da primeira cena
1. Para um projeto novo, use Godot 4.5.1 estável, GDScript e Mobile com Vulkan. Em projeto existente, registre a versão instalada e teste antes de migrar. Na Radeon 680M com Linux Mint, comece em 1600 × 900, uma luz direcional com sombras, ambiente simples e sem luzes dinâmicas nos golpes. Compare Compatibility se houver problemas com Vulkan. Essa escolha exige medição local.
2. Monte Main.tscn com Arena, Combatants, MatchController e HUD em CanvasLayer. Um metro por unidade. O plano XZ de 50 × 50 m tem origem no centro, Y para cima, piso com colisão, limites sólidos e duas coberturas. Posicione cada caixa em Y igual à metade da altura. Gere a navegação estática para o bot contornar as caixas. Use os pontos de início do mapa e vire um duelista para o outro.
3. Use CharacterBody3D com cápsula de raio 0,4 m, velocidade de 5 m/s, câmera sobre o ombro com SpringArm3D e mouse livre para girar. WASD move em relação à câmera. Botão esquerdo ataca, direito mantém guarda frontal de 120° e reduz dano pela metade, arredondando para cima. Alt esquiva 2,5 m em 0,25 s com colisão, sem invulnerabilidade e com 1 s entre inícios. 1 e 2 trocam a arma. Adie golpe pesado, salto e demais comandos até validar o duelo.
4. PlayerInput e BotBrain emitem as mesmas intenções. CombatResolver processa ambos a cada passo de física. Só aceite ataque, esquiva ou troca no estado livre. Soltar a guarda retorna ao estado livre. Trave a direção do golpe no início. Durante o preparo, a janela ativa e a recuperação, bloqueie trocas, guarda e esquiva. Reduza o movimento para 40%.
5. Na janela ativa, compare distância horizontal entre centros, metade do arco para cada lado e linha de visão entre os torsos. Registre os alvos atingidos por execução. Um ataque só acerta cada alvo uma vez. Some os impactos válidos do passo antes de resolver mortes. Use uma animação curta de preparo, som de contato e sinal visual no alvo. Desative os comandos após o resultado.
6. Bot decide a cada 0,2 s e se move a cada passo. Ao perder a visão, procure por até 2 s a última posição vista e depois patrulhe o centro. Com visão, aproxime-se até 90% do alcance e ataque. Diante de uma preparação visível, tente guardar após 0,3 s se estiver livre. Alterne a arma inicial do bot a cada rodada para testar as duas. Na rodada par, equipe o martelo antes de liberar o controle.

## Contrato dos dados
Copie catalogo.json para res://data/catalogo.json e inclua *.json no filtro de exportação. Leia com FileAccess e JSON.parse. O catálogo usa UTF-8, schema_version 1, segundos, metros e graus. O esquema catalogo.schema.json descreve os campos obrigatórios, tipos e limites do protótipo. Cada ID usa categoria e chave permanente. Renomear a apresentação mantém o ID. Armas e magias são referenciadas pelo ID. Nunca grave vida atual, recarga ou alvo no registro original.

| Coleção | Uso |
|---|---|
| weapons | O resolvedor lê dano, três tempos, alcance e arco. |
| actors | Cada participante recebe um estado de combate próprio com base no mesmo registro. |
| maps | size_m vale 50 nesta versão. spawns contém pares XZ. Cada cobertura tem centro XZ e dimensões XYZ. |
| spells | Pulso exemplifica uma operação de empurrão para uso futuro. A lista de magias equipadas está vazia. Nenhum sistema de magia precisa ser implementado no duelo. |

No carregamento, valide versão, campos obrigatórios, limites, IDs únicos e referências. Em erro, exiba campo e ID. O script verificar.py faz a checagem externa com Python e jsonschema, sem exigir Python no jogo. O esquema cobre apenas os exemplos atuais. Amplie-o antes de suportar outros tamanhos, tipos de ataque ou efeitos.

No Marco 3, salve cada criação como catálogo completo em user://creations/<id>.json com um ID próprio para a criação e suas dependências incluídas. Carregue um catálogo por sessão. Salve primeiro em arquivo temporário, releia e valide, mantenha backup e depois substitua o anterior. Recuse versões futuras sem sobrescrever. Reserve user://profile.json para XP, histórico e favoritos. O resultado de uma rodada jamais altera o catálogo.

## Direção visual
Use o símbolo e a tipografia de 01_Menu_Principal como referência de marca. Use 04_Gameplay_Magico como referência de HUD para todos os temas. Vida verde acima da proteção azul no canto inferior esquerdo, mira pequena central e arma ou habilidades à direita. Oculte proteção, mana, zona e sobreviventes quando não se aplicarem. Remova HUD de combate nos editores. Os valores dos desenhos são ilustrativos.

Comece com uma silhueta humanoide compartilhada, duas armas bem distintas e pisos e muros reaproveitáveis. Use os kits 09 a 12 para proporções e materiais. Teste primeiro a leitura do golpe à distância de jogo. Reserve créditos de modelagem até validar o duelo.

## Aprovação e próximos marcos
- M1 • Verifique quatro golpes de espada, três de martelo e 13 ou 23 de dano na guarda frontal. Teste golpe atrás da guarda, erro por distância, parede bloqueando, troca durante preparo, empate e cinco reinícios sem duplicar bots ou eventos.
- M1 • Jogue três duelos de cada arma. Anote quando ficou difícil reconhecer a preparação ou entender um acerto. Meça 60 s após aquecimento em versão exportada, com tempo de quadro mediano e p95. Alvo de 60 FPS, cerca de 16,7 ms por quadro. Se houver quedas, compare a mesma cena em 1280 × 720 e com sombras reduzidas. Registre os resultados antes de ampliar a arena.
- M2 • Battle Royale, loot, zona opcional e resultado. Teste oito participantes antes de dezesseis. Valide se os bots recolhem equipamentos, se enfrentam entre si e terminam a partida.
- M3 • Editores básicos de arena e arma. Primeiro posicione módulos, salve, reabra e jogue. Para relevo, estenda o esquema com grade de alturas em metros, origem, espaçamento e dimensões. Gere ArrayMesh e HeightMapShape3D a partir das mesmas amostras. Comece com 51 × 51 pontos espaçados em 1 m. Atualize a malha durante a pincelada e a colisão ao soltá-la. Refaça a navegação antes de testar. Verifique emendas, inclinações e pontos de início. Use módulos separados para pontes e cavernas.
- M4 • Duelo configurável, equipes e mata-mata compartilham o resolvedor. O modo só controla equipes, objetivos, retorno e vitória.
- M5 • Experimente um segundo tema. Editores de materiais, efeitos e áudio ficam disponíveis para planejamento somente após M4. O feedback básico do combate já entra em M1.
- M6 • Avalie chefes, hordas, espectador avançado e replay conforme o interesse em jogar.

## Histórico
V0.1 definiu os pilares. V0.2 reuniu produção e perfil. V0.3 detalhou combate e criação. V0.4 consolidou inventário, magia, bots, progressão, personagens e efeitos. Esta proposta V0.5 reúne a implementação imediata em um único roteiro. A V0.4 permanece como referência de longo prazo.

## Documentação do motor
- https://godotengine.org/download/archive/4.5.1-stable/
- https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html
- https://docs.godotengine.org/en/4.5/classes/class_heightmapshape3d.html
