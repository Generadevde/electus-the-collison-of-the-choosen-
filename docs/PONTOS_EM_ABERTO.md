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

### Marco 1 (17/12/2026)

- **Bot contra espada: medido 1 guarda em 12 tentativas; contra martelo, 12 em 12.** Com preparo de 0,30 s e reação de 0,3 s, só dá tempo quando a decisão do bot cai no mesmo passo em que o golpe começa. É menos do que o "às vezes" esperado no item 1. Números mantidos. Se quiser mais defesa, baixe `combat.bot_guard_delay_s` de 0,3 para 0,2 no catálogo.
- **Bloco `combat` no catálogo.** Guarda, esquiva, 40% de movimento e tempos do bot estavam só no guia; entraram no catálogo e no esquema para não ficarem escritos no código. Ainda `schema_version` 1, porque não havia catálogo salvo para migrar.
- **Modelos, animações e efeitos de verdade**, a pedido do autor durante a execução (ver `ADICOES_AO_DESIGN.md`).
- **Godot 4.7.2** em `~/Genera`, achado por `tools/godot.sh`. Os modelos de exportação instalados são 4.7.1 e foram usados com ele; a versão exportada abre e roda normalmente.
- **`jsonschema` não está instalado:** `tools/verificar.py` ganhou validação própria e usa a biblioteca se ela existir.
- **`export_presets.cfg` agora é versionado** (saiu do `.gitignore`), porque guarda o filtro `*.json`. Não contém senha.
- **Esquiva sem direção** vai para trás. **Guarda** não reduz a velocidade, porque o guia não pede.
- **Corpo gira até 720° por segundo**, igual para jogador e bot.
- **Depois de ver um preparo, o bot não começa outro ataque** enquanto espera a hora de guardar.
- **Alt no Linux Mint:** o Cinnamon usa Alt + arrastar para mover janelas. Conferir se Alt + clique atrapalha em janela; se sim, mudar a tecla da esquiva ou a opção do Cinnamon.

### Marco 2 (17/12/2026)

- **Besta no lugar do arco:** o pacote de personagens tem animação de besta, mas não de arco. Sem munição, e arma de projétil não guarda.
- **Terceira arma nova: adaga**, rápida e curta. Números novos (adaga, escudo, besta, punhos, zona, itens) são primeira tentativa; espada e martelo não mudaram.
- **Visão dos bots limitada** (distância de engajamento de 14 a 38 m conforme o perfil), para a partida não acabar em um minuto.
- **Primeira fase da zona em 90 s**, pelo mesmo motivo.
- **Efeitos visuais: próprios e de pacote.** A primeira tentativa de instalar pacotes foi barrada pela proteção automática do Claude Code, por motivo que ela não detalhou. Em 17/12/2026, a pedido do autor, a segunda passou. Do "Free Godot 4 VFX" (gennai, MIT) entraram Edgeflux (rastro da lâmina e faíscas), Blastlux (onda de poeira) e Terralux (poeira de aterrissagem). Arcflux, Cinelux, Glyphlux e Vulnalux não acrescentavam ao que já havia. O "Compositor Lens Effects" foi descartado sem teste: parte do código usa dados do Forward+, e o jogo usa o Mobile.
- **Modelos mais realistas pelo Tripo:** o autor escreveu "pelo clique"; entendido como Tripo. Nada foi gerado: cada operação paga precisa de autorização com o custo informado.

### Marco 3 (17/12/2026)

- **Cada criação é um catálogo completo** com um bloco `creation` (id, nome, tipo e alvo), em `user://creations/<id>.json`.
- **Arquivo corrompido não vira backup:** ao salvar por cima dele, o `.bak` bom é mantido.
- **Relevo limitado** de −6 a 10 m, com a borda da grade presa em zero para emendar com o terreno de fora.
- **Modos de início:** a nova partida abre em "Aleatório inteligente". Na queda aérea todos partem de 60 m, descem a 7 m/s e planam a 13 m/s (valores em `combat` no catálogo); ninguém ataca até pousar.
- **Centralizado pode acabar muito rápido:** com 16 bots, uma partida durou 27 s. Conferir jogando se é isso que se quer.
- **Bot contorna a cobertura, caso raro:** uma execução com semente sorteada passou de 15 s. Em 40 sementes fixas o máximo foi 10,2 s, igual ao Marco 2. Não achei a semente que falhou.
- **Catálogo versão 4:** classes de arma com limites do modo equilibrado (`weapon_classes`), incluindo um teto de dano por segundo. Os limites são primeira tentativa. A migração da versão 3 é automática.
- **Arma à distância não mostra o arco**, que não tem efeito nela.
- **Armas criadas entram no loot "Arsenal"** com o mesmo peso da espada.
- **Arena criada tem 50 × 50 m**, o tamanho da grade de relevo que o guia pede para começar.

### Marco 4

- **Catálogo versão 5:** magias com operação (projétil, escudo, pulso), custo, recarga, tempo de conjuração e cor. Migração automática da versão 4.
- **Pulso:** o número de empurrão passou de 2 m para 4 m. O de 2 m vinha do catálogo inicial, mas a magia só entra neste marco e nunca tinha sido usada. Também ganhou 8 de dano.
- **Guarda contra magia:** guarda o orbe e o pulso como qualquer golpe; no pulso, reduz o empurrão à metade e evita a interrupção.
- **Égide cobre aliados** a até 5 m. O domo não soma: vale o maior.
- **Catálogo versão 6:** grupo `match_modes`. Um modo que nunca terminaria (pontos sem limite nem tempo, ou retorno com "último de pé" sem tempo) é recusado.
- **Retorno:** quem cai volta longe dos adversários, com vida cheia e as armas iniciais. O que tinha saqueado fica no chão. Não há invulnerabilidade ao voltar.
- **Empate:** tempo esgotado com pontos iguais, ou queda simultânea. No duelo, rodada empatada não conta para ninguém.
- **Equipe avisa:** aliados a até 30 m contam o que estão vendo, tanto para os bots quanto para o minimapa do jogador.
- **Bots seguem o primeiro vivo da equipe**, que é o jogador enquanto ele estiver de pé. Se o jogador ficar parado, os aliados ficam por perto.
- **Objetivos no minimapa:** centro da zona segura quando você está fora dela e o centro de equipamentos no início centralizado.
- **Regras salvas sobre uma arena criada** guardam o Vale como mapa, porque a arena vive em outro arquivo. Basta escolher a arena de novo ao jogar.

### Marco 5

- **Catálogo versão 7:** grupo `themes`. Um tema lista armas, itens e personagens, troca tabelas de loot e escolhe a pele dos módulos e a paleta. A colisão é a mesma em todos (há teste).
- **Emissor de feixe é corpo a corpo** para as regras: alcance de 6 m, arco de 14°, com guarda e linha de visão como qualquer golpe. Não existe código de combate próprio para ele.
- **Arma inicial do modo fora do tema** é trocada pela primeira do mesmo tipo: espada vira feixe, besta vira rifle.
- **Adaga e escudo valem nos dois temas**, com o mesmo registro.
- **Misto** sorteia a pele por quarteirão de 24 m, sempre igual para o mesmo mapa.
- **Androides** usam o esqueleto e as animações do cavaleiro do KayKit (CC0); as peças foram modeladas no projeto.
- **IA dos bots:** desarmado, o bot agora pega uma arma próxima mesmo com inimigo por perto. Antes lutava de mãos vazias ao lado de armas. Vale para todos os modos; os números de equilíbrio não mudaram.
- **Catálogo versão 8:** `character_rules` e campos opcionais em `actors` (modelo, cores, perfil, ficha). Ficha equilibrada: 100 de vida, 5 m/s e 0 de proteção; ganhar num atributo custa em outro (10 de vida = 0,25 m/s = 10 de proteção).
- **Regime de fichas na nova partida:** em "Equilibradas", um personagem de ficha livre joga com os atributos do modo e mantém só a aparência.
- **Armas do personagem** valem nos modos que dão arma inicial. No Battle Royale todos começam sem arma, como antes.
- **Catálogo versão 9:** `vfx`, `spell_rules`, `progression` e, nas magias, `effects`.
- **Magia = forma mais até dois efeitos**, aplicados em ordem. O "Só se: alvo lento" olha o estado naquele instante, então a ordem importa. Os efeitos em "Atingidos" de um projétil só valem se ele acertar.
- **Dano de efeito extra ignora a guarda**; o dano da forma respeita. Rever se ficar injusto.
- **Magia equilibrada:** a força (soma ponderada do que ela faz) não pode passar do que o custo e a recarga pagam. Os pesos são um primeiro palpite, em `spell_rules`.
- **O anel da magia de área mostra o raio real.** O tamanho do efeito visual muda só clarão e faíscas, para não enganar quem desvia.
- **Perfil:** nível e título não dão vantagem. Conta partida terminada, ou em que o jogador já caiu. Sair em pé, treinamento e partida só de bots não contam.
- **Conquista retroativa:** criações salvas antes do perfil existir não dão "Primeira criação"; a próxima que for salva dá.

### Marco 6

- **Catálogo versão 10:** `waves` nos modos; `reserved`, `steady`, `scale`, `radius_m` e `guard` para adversários.
- **Um só sistema de ondas:** a caçada ao chefe é um modo com uma onda. O Guardião golpeia com a marreta e usa duas magias, pelo mesmo `CombatResolver`.
- **"Firme" vale só para o chefe:** ele não é empurrado nem interrompido. Sem isso, o Pulso o travaria para sempre.
- **Adversários de onda sabem onde está o alvo mais próximo** quando não percebem ninguém, para a onda não ficar parada num canto. Os outros bots seguem só com a percepção.
- **Com aliados**, os grupos crescem em número e quem vem sozinho cresce em vida.
- **Números novos** foram ajustados para bots na dificuldade Normal: o grupo venceu 4 de 10 partidas na Sobrevivência e 5 de 10 no chefe. Uma pessoa desvia melhor que os bots, então pode ficar fácil.
- **No tema Futurista** os adversários das ondas continuam sendo esqueletos e o Guardião.
- **Trilha sintetizada por código**, em três camadas por tema que tocam juntas; o estado da partida só muda o volume de cada uma. Conferi volume, estouro e afinação por medição, mas **ninguém ouviu**. Se não agradar, dá para trocar em Configurações > Meus sons e músicas.
- **O tema Misto usa a trilha medieval.**
- **Sons próprios:** um arquivo por momento. O campo de origem ou licença é só um lembrete.
- **Faixa de variação e tema por arquivo importado** (Design 14) ficaram de fora do editor simples.
- **Duplicar uma criação agora dá um ID próprio à cópia.** Antes a cópia tinha o ID da original e não entrava na partida. Cópias feitas antes desta correção continuam com o problema: basta duplicar de novo.
- **Importar** nunca substitui uma criação existente: se o ID já estiver em uso, entra como cópia.
- **Vastidão, 600 × 600 m:** entrou porque a medição deixou folga. Tem zona própria (`zone.vasta`), usada quando o modo pede a zona padrão.

## Modelos realistas

- **Elenco.** Medieval: cavaleiro, aventureiro, exploradora e feiticeira. Futurista: androide, lutador, aventureiro e exploradora. Misto: todos. No duelo, cavaleiro contra aventureiro, ou androide contra lutador.
- **Corpos antigos** continuam no fim das listas, marcados "(estilo antigo)", porque criações salvas podem usá-los.
- **Inimigos das ondas** usam um só corpo de esqueleto; a arma e a cor da armadura dizem quem é quem. Os números não mudaram.
- **Cenário.** Muros, pisos e árvores continuam nos pacotes anteriores: precisam de medida exata. O contraste de estilo com os personagens fica para o autor julgar.

- **Reforma dos mapas: relevo, escadas e andares (17/12/2026, a pedido do autor).** Decisões: (1) no Pátio, as galerias elevadas ficam nas bordas e o meio continua plano e aberto, porque é a arena do duelo; conferir se alguém abusa da galeria com arma de projétil. (2) Golpe corpo a corpo não acerta quem está mais de 2,2 m acima ou abaixo (`combat.melee_height_m`) e não se apanha item a mais de 1,8 m de altura (`combat.pickup_height_m`); são valores novos, só para os andares. (3) A magia de pulso continua medindo só a distância no chão, desde que haja visão. (4) A Estação ganhou andares e passarela, mas o piso continua plano: chão de metal não combina com colina. (5) O minimapa mostra as encostas, mas não os telhados. (6) Cair de um telhado não machuca. (7) O editor usa as peças novas, mas ainda não tem campo para escolher a altura de uma peça.

- **Mapas cheios (17/12/2026, a pedido do autor).** 19 peças novas no catálogo, casas com telhado e mobília, e cenas pequenas entre os lugares grandes (feira, torre de vigia, lago, fazenda, caravana, cemitério, lenhadores, ruína, círculo de pedras). Com elas há mais itens no chão: Vale de 75 para 109 pontos, Vastidão de 171 para 261; conferir se ficou fácil demais se armar. Os lagos são rasos e não freiam ninguém. Árvores somem além de 260 m e objetos além de 130 m, para manter os quadros.
- **Clima (17/12/2026, a pedido do autor).** Dez climas em `weathers`, ajustáveis no menu, no editor de arenas e na pausa. Padrões: Pátio limpo, Vale neblina leve, Estação chuva, Vastidão dinâmico. Névoa, chuva e noite encurtam a visão de todos os bots e a do minimapa do jogador (`combat.sight_loss_*`; valores escolhidos por mim, a conferir jogando). Chuva não apaga fogo nem deixa ninguém escorregar. A neve cobre o chão e o capim, mas não as árvores nem os telhados. Raios piscam a tela: quem tem sensibilidade pode zerar "Raios".
- **Formato 11 do catálogo.** Criações antigas ganham peças, climas e limites novos ao abrir; o arquivo original não muda.

- **Objetos que quebram (17/12/2026, a pedido do autor).** Só os leves têm `hp` no catálogo: caixotes, barris, baú, feno, cerca, banca, mesa, cama, tonel, carga, carroça e tenda. Árvores, casas, muros, pedras e poços ficam firmes. Um golpe que não quebra arrasta o objeto, se houver lugar. Voltam inteiros a cada rodada. Os pedaços são enfeite: não barram ninguém. Vidas (30 a 110) e `combat.object_push_damage` (8 por metro de empurrão) escolhidos por mim, a conferir jogando. Quebrar o baú não solta item, e os bots não quebram de propósito. O caminho dos bots não é refeito: continuam dando a volta onde havia um objeto.
- **Magias por receita (17/12/2026, a pedido do autor).** Elemento (8) + forma (14) + toque (8) + força. Todos os números (bloco `magic` do catálogo) foram escolhidos por mim: conferir jogando. Decisões: (1) tudo liberado por enquanto; o que se conquista depende do sistema de pontos. (2) Mistura de dois elementos fica para depois. (3) Paralisar e congelar dividem a mesma imunidade de 5 s, para ninguém ficar preso sem fim. (4) Criaturas, torretas e torres não são participantes: não contam para a vitória, têm vida, uma de cada tipo por pessoa, e somem se o dono cair. (5) A passiva ocupa um espaço e reserva energia. (6) A automática sai sem preparo, então o adversário não vê o aviso; em troca recarrega 50% mais devagar. (7) Bônus do mesmo elemento não somam, vale o mais forte. (8) Os bots recebem três magias sorteadas pela semente; o jogador escolhe as suas em "Nova partida". (9) Criaturas andam em linha reta e contornam paredes simples, mas não sobem telhados: se ficam para trás, voltam para perto do dono.
- **Magias do modo antigo** continuam funcionando e podem ser refeitas no modo novo por um botão.
- **Próximos sistemas, à espera do autor:** aba de armas e armaduras, mundo principal e sistema de pontos. O mundo tem proposta em `ADICOES_AO_DESIGN.md` e só começa depois de o autor aprovar o esboço.

## Mundo: temas, tamanhos e menus (17/12/2026)

- **Temas:** neve, campo e santuário são medievais; planalto, deserto e pântano, contemporâneos; tempestade e vulcão, futuristas. Quem entra numa região sem arma do tema recebe emprestada a mais simples dele, para nunca ficar preso.
- **Armas e adversários novos** copiam os números dos equivalentes medievais (taco = espada, marreta = martelo, capanga = esqueleto). São novos de verdade: pistola (16 de dano, rápida, 32 m) e espingarda (34, lenta, 16 m, tiro largo). Conferir jogando.
- **Personagens:** não há modelo contemporâneo próprio; a cidade usa lutador, exploradora e aventureiro. Um novo pelo Tripo depende de autorização.
- **Tamanhos:** 19, 32, 64 e 116 regiões. O menor é o miolo do maior; o mapa tem zoom (roda) e arrasto.
- **Salão de partidas:** o equipamento é o do modo e nada da mochila entra em risco. Prêmio: 60 moedas por vitória, 25 e 10 para segundo e terceiro, 8 por eliminação.
- **Passivas:** antes reservavam energia. A pedido do autor, agora ligam e desligam pela tecla e gastam de 2,5 a 7 de energia por segundo; a energia não volta enquanto houver uma ligada. O bônus subiu (força de 0,6 a 1,4, era 0,4 a 1) para compensar o gasto.

### Forja: peças por componentes (17/12/2026)

Decidido sem perguntar, para o autor rever jogando:

- **Equilíbrio**: todo componente troca uma coisa por outra. O dano por segundo de qualquer arma sorteada fica entre 0,66 e 1,3 do valor da família; raridade não aumenta dano, só dá habilidade. Alcance maior custa dano. Armaduras somadas têm teto (`Forja.TETOS`).
- **Pente e recarga** existem só nas armas forjadas. As armas de fogo comuns seguem como estavam, sem pente.
- **Teclas**: Z troca o modo, R recarrega, V usa a ativa da arma e C a da armadura. O zoom é o botão de mirar, com a força da mira montada.
- **Aprender**: em cada tema o jogador começa sabendo um componente de cada encaixe, todos de uma marca. O resto vem de projetos à venda e de desmontar peças achadas. Habilidades de épica e lendária também precisam ser aprendidas para forjar.
- **Fama** para forjar: rara pede Conhecido, épica Respeitado, lendária Temido. Achar ou comprar pronta não pede fama.
- **Tema**: arma e armadura forjadas só valem nas regiões do tema delas, como as outras armas.
- **Salão de partidas**: as peças do jogador não entram, porque lá o equipamento é o do modo. No chão das partidas com saque aparecem armas forjadas sorteadas e as salvas no menu Criações › Forja.
- **Rivais** de nível 2 para cima usam arma forjada; do nível 3 em diante, também elmo e peitoral. Conferir se ficaram difíceis demais.
- **Visual**: cabelo volumoso pode atravessar alguns elmos. Forro, fecho e sola contam nos números, mas não aparecem no corpo.
- Números a avaliar: preços (`economy` em `data/forja.json`), chance de queda (chefe e torneio sempre; bandidos 55%; duelo 40%) e recargas das ativas.

### Mãos na arma e teste geral (17/12/2026)

- **Postura por código** (`scripts/visual/pose_arma.gd`): as animações do pacote não seguram arma de fogo. Depois da animação, um ajuste leva a coronha ao ombro, a mão esquerda ao cano, acompanha a mira para cima e para baixo, dá coice e faz a recarga. Arma de uma mão fica erguida, cajado em pé, cabo longo nas duas mãos, e na guarda a arma cruza na frente do peito. É só visual: mira e acerto não mudaram.
- **Rifle e feixe comuns** eram modelos fora de escala (1,5 m). Passaram a ser montados com as peças futuristas da forja. A cor escolhida no editor muda a luz (futuristas) ou a pintura (as outras).
- **Erros achados pelo jogador maluco** (`tools/maluco.gd`) e corrigidos: saída para região que não existe nos mundos Pequeno, Médio e Grande (o resto das saídas não era montado); fechar janela da cidade sem corpo pronto; dois cliques seguidos em lutar; "Montar a partida" no Salão aberto de dentro da região abria com a lista de mapas vazia.
- **Fica em aberto**: de vez em quando o Godot avisa "most reachable polygons" quando um bot pede caminho de fora da malha de navegação, nas lutas do mundo (a luta segue). No pior caso medido (Vastidão, 24, magias, tempestade) o p95 ficou em 17,3 a 17,7 ms, um pouco acima dos 16,7; com e sem armas forjadas dá o mesmo, então não vem da forja. Nos outros casos sobra folga.

### Mistura de elementos, armaduras refeitas e sons de arma (17/12/2026)

- **Mistura** (aprovada pelo autor): a receita aceita um segundo elemento (`element2`). Cada um entra com 60% da força e a magia custa 25% mais energia. Dez pares viram outra coisa, com nome, cor e regra (magma, incêndio, vapor, nevasca, geada, curto-circuito, trovão, espinheiro, crepúsculo, vazio); tudo em `magic.blend` no catálogo. No mundo basta conhecer os dois elementos; não criei a compra da "arte de misturar". Quatro magias prontas novas. Números a avaliar jogando.
- **Armaduras** refeitas como chapas curvas (casco, viseira, couraça, ombreira, greva) e com tinta mais sóbria. O cabelo volumoso ainda atravessa alguns elmos.
- **Armas comuns medievais** agora são montadas com as peças da forja, como as outras.
- **Sons**: tiro próprio para pistola, fuzil, espingarda e besta, pente saindo e entrando, célula das futuristas, troca de modo e saque. Ao trocar de arma, ela sobe da cintura.
- Texto de "Caçada ao chefe" não cita mais o Guardião de Pedra.

### Módulos nas armas e conferência dos bots (17/12/2026)

- **Módulos** (pedido do autor): peças extras instaladas numa arma pronta, na bancada da forja. Comum e incomum têm um encaixe; rara, épica e lendária têm dois. Armaduras não levam módulo. São 19, em `data/forja.json` (`modules`): oito de elemento (flamejante, gélido, elétrico, sombrio, radiante, vendaval, sísmico, raízes), sete para armas de fogo (mira holográfica, luneta, pente estendido, silenciador, cano longo, gatilho leve, compensador) e quatro para armas brancas (contrapeso, gume longo, guarda reforçada, fio serrilhado).
- Decisões minhas, para o autor rever: todo módulo troca uma coisa por outra (nenhum é só ganho); só cabe **um** módulo de elemento por arma; o efeito do elemento vale 70% do de uma passiva épica igual; o módulo custa 70 moedas (× o peso dele) e o projeto 120; armas achadas às vezes já vêm com módulo (10% por encaixe na comum, subindo com a raridade), e desmontar ensina o módulo. Mira holográfica e luneta trocam a mira que aparece na arma; os de elemento soltam partículas na lâmina ou na boca do cano. Os outros ainda não mudam o desenho da arma.
- O módulo de vendaval empurra o alvo a cada acerto: numa arma branca rápida pode afastar o alvo do próprio golpe. A ver jogando.
- **Bots e sistemas**: `tools/partidas.sh` aceita `--auditar` (conta o que os bots usaram) e `--auditar=lendarias` (todos começam com arma e traje lendários). Em seis partidas de 12 a 16 bots eles usaram todas as formas de magia, as quatro misturas prontas, as passivas (ligam perto do inimigo e desligam longe), 15 habilidades ativas diferentes, a troca de modo e os módulos de elemento. Ativas saem pouco numa partida comum só porque lendária é rara.

### Parte sonora refeita (17/12/2026)

- Pedido do autor: músicas e efeitos bem feitos para magias, armas e movimentos. **Nada foi baixado**: tudo é sintetizado por três programas em `tools/audio/` (rodam no Python do Blender, que traz o numpy; o sistema não tem numpy e não instalei nada).
- **Eu não ouço.** Conferi cada som por espectrograma e por medidas (duração, volume, energia por faixa de frequência, cauda limpa, laço sem emenda), e o jogo por contagem do que toca numa partida. O julgamento de ouvido é do autor: se um som estiver feio, a receita dele está em `tools/audio/gerar_efeitos.py` com o mesmo nome do arquivo, e dá para regerar só ele (`blender -b --python tools/audio/gerar_efeitos.py -- assets/electus/audio/sfx nome`).
- **Efeitos**: 143 sons em 402 arquivos (2 a 4 variações de cada, nunca a mesma duas vezes seguidas). Passos por chão (grama, pedra, madeira, metal, terra, areia, neve, água) mais o tilintar de quem veste armadura; balanço e acerto por tipo de arma (leve, lâmina, pesada; corte, pancada, placa); bloqueio de aço ou de madeira; tiros por arma e tema (pistola, fuzil, rajada, espingarda, pesado, silenciado, besta, quatro lasers), recarga, ferrolho, célula; cada elemento com três momentos (lançar, impacto, área) e cada forma de magia com o seu som, que tocam juntos; na mistura o segundo elemento soa mais baixo; estados (congelar, paralisar, prender, queimar, domo); objetos por material; interface, forja, loja e mapa.
- **Músicas**: recompostas em estéreo a 44,1 kHz. Três temas de partida com três camadas sincronizadas (calma, combate, final): medieval (ré menor: alaúde, flauta, harpa, tambores, trompas e coro), contemporâneo (mi menor: piano elétrico, violão, bateria, baixo, guitarra) — que não existia e usava o medieval — e futurista (lá menor: sintetizadores, arpejo, bumbo marcado). Mais menu, mapa do mundo (novo), vitória, derrota e três ambientes (o contemporâneo é novo).
- Decisões minhas: o chão do passo sai do mapa (`floor`, grama rala vira areia ou terra, neve pelo clima, água dentro dos lagos); som longe demais da câmera nem é criado; teto de 56 sons ao mesmo tempo; a música troca com um esmaecer de 0,7 s; os sons próprios do jogador (tela de áudio) continuam valendo para os mesmos momentos de antes.
- **Vozes**: esforço ao golpear, dor ao apanhar, fôlego na esquiva e o grito da queda, também sintetizados (pulso de garganta passando por formantes de vogal). Cada lutador tem o seu tom, e os guardiões um tom bem grave. É o som que mais corre risco de soar artificial: se incomodar, basta apagar os arquivos `voz_*` de `assets/electus/audio/sfx/` que o jogo segue sem eles.
- Não fiz: som de passo diferente dentro das casas (piso de madeira) e música própria para cidade, torneio e chefe. A pasta de áudio foi de 2 MB para 20 MB.
- Sons prontos que ainda não tocam em lugar nenhum, à espera do que os usa: `pulo`, `roupa`, `vazio` (gatilho sem bala), `fm_voa`, `fm_armadilha_dispara`, `sem_energia`, `guarda_quebra`, `bau`, `porta`, `equipar`, `missao`, `descoberta`, `contagem`, `apanhar_municao`, `granada_quica`, `flecha_crava`, `fogueira`, `agua_mergulho`, `tiro_arco`, `sopro_haste`.
- Conferido depois do som novo: suíte (146 testes, 7.289 verificações, 0 falhas), testes com janela (9, sem falha), partidas automáticas de 12 e 16, jogador maluco, exportação e medição na versão exportada (24 lutadores, tempestade: mediana 9,9 ms, p95 17,6 ms).
- **Teste que falhava de vez em quando** (`teste_magia`, uma vez em cada sete ou oito): não era do som. Nos três passos antes de a prova tirar o controle dos bots, um deles às vezes soltava um escudo automático que durava a prova e comia o dano. A preparação da prova agora zera escudo e vida. A suíte passou a aceitar `--so=a,b` para rodar dois arquivos juntos, e o limite de tempo dela subiu de 15 para 25 minutos (com os testes novos ela passava do limite).

### Som: o que faltava (18/12/2026)

- Pedido do autor: "finaliza o que falta". Entraram: música própria para **cidade** (fá maior, alaúde e pandeiro), **torneio** (fanfarra em ré maior) e **chefe** (dó menor, tambores, coro e trompas; toca enquanto o guardião está vivo); passo de construção em pisos de cima, terraços, blocos e escadas (madeira no medieval, pedra no contemporâneo, metal no futurista); fogueiras que crepitam no lugar; gatilho vazio antes de recarregar; aviso de falta de energia (só para quem joga); armadilha disparando; flecha cravando na parede; granada quicando; entrar na água; região descoberta, missão cumprida e equipar no mapa do mundo.
- Decisões minhas: o térreo das casas não tem peça de piso no mapa, então lá o passo continua sendo o do chão do mapa; a partida de torneio leva `torneio: true` na configuração da sessão (não é dado de catálogo) só para a Trilha saber.
- Ficaram sem uso porque o jogo não tem a mecânica: `pulo`, `guarda_quebra`, `tiro_arco`, `sopro_haste`, `fm_voa`, `bau`, `porta`, `roupa`, `contagem`, `apanhar_municao`.
- Sobre "não seria melhor um plugin" para os efeitos das magias: o jogo já usa três (`blastlux_fx`, `edgeflux_fx`, `terralux_fx`). Plugin dá partículas prontas; luz nos efeitos, distorção de ar, marcas no chão e pausa de impacto dependem do combate do jogo e são feitos por cima.

### Efeitos das magias: luz, distorção e peso do golpe (18/12/2026)

- O autor perguntou se não seria melhor um plugin e pediu os efeitos depois do som. Mantive os três plugins que já estavam e fiz por cima o que plugin não traz:
  - **Luz**: impacto, explosão, pulso, cone e golpe de arma acendem uma luz curta na cor do efeito (`Efeitos.luz`, no máximo dez ao mesmo tempo); projétil mágico, área e ponta do feixe carregam uma luz enquanto duram; tiro de arma de fogo e de laser dá um clarão na boca do cano.
  - **Distorção de ar** (`distorcao.gdshader`): anel que entorta o que está atrás em explosões, pulsos, impactos grandes e pancadas pesadas.
  - **Peso do golpe**: quando quem joga dá ou leva 30 ou mais de dano, o jogo segura por 5 a 10 centésimos de segundo (`PAUSA_DANO` em `match_controller.gd`). Não muda regra nem resultado; não acontece em partida só de bots nem sem tela.
- As marcas no chão (queimado, geada, rachadura) já existiam (`_mancha`).
- Para o autor ver jogando: se a pausa do golpe incomodar, é uma linha; se as luzes pesarem numa máquina mais fraca, o teto de dez está em `Efeitos.luz`.
- Ainda dá para melhorar: fumaça e fogo com textura animada, fagulhas que quicam no chão, energia se juntando na mão conforme a forma da magia.

### Vídeo de teste e teto no volume (18/12/2026)

- O autor pediu um vídeo. Gravei com o modo de filme do próprio Godot (`--write-movie arquivo.avi --fixed-fps 30`, que grava imagem e som) e juntei com ffmpeg: magias de dia e de noite, uma partida medieval e uma futurista de noite, só bots.
- A gravação mostrou que, com muita coisa tocando junto, o som chegava a 0 dB (estourava). Pus um limitador na saída geral (teto de −1 dB, em `trilha.gd`).
- Visto na gravação, só no modo de conferência `--auditar=lendarias`: largar uma arma forçada por esse modo dá erro em `item_chao.gd` porque ela não está registrada como item. Não acontece em partida normal; não mexi.

### Primeira pessoa, zoom da câmera e som de mensagem (18/12/2026)

- Pedido do autor: câmera em primeira pessoa mostrando a arma ou os braços ao lançar magia, animação de lançar, som quando chega mensagem, zoom com + e −, sem perder a terceira pessoa.
- **Zoom**: + aproxima e − afasta a câmera (de 1,8 m a 7,5 m, passos de 0,6 m). Aproximar além do mínimo entra na primeira pessoa; − sai dela. A tecla **P** troca direto. A escolha fica guardada nas opções.
- **Primeira pessoa**: a câmera vai para os olhos e segue a cabeça da animação; o corpo é o mesmo da terceira pessoa (braços e arma de verdade, não um modelo à parte), com a cabeça, o elmo e o cabelo encolhidos até sumir. É só câmera: mira, alcance e acerto são os mesmos.
- **Lançar magia**: na terceira pessoa as animações já existiam. Na primeira, a mão esquerda sobe aberta à frente do rosto com a magia se juntando na palma, na cor do elemento, enquanto prepara e enquanto o feixe dura.
- **Mensagem**: cada aviso do canto da tela toca duas notas baixas (`mensagem`), no máximo uma vez a cada 0,35 s.
- Decisão minha: + e − eram o zoom do minimapa; ele passou para PgUp e PgDn.
- Para o autor ver jogando: na primeira pessoa a esquiva rola a câmera junto com a cabeça (amaciei, mas pode enjoar); golpes de arma branca aparecem pouco quando a arma está baixa; e a sombra do personagem fica sem cabeça.

### Marco 7 — movimento (22/12/2026)

- Pedido do autor: o combate parecia "travado", sem correr nem pular. Entraram **pular (Espaço)**, **correr (Shift)** e **agachar (Ctrl)**, como no design; a esquiva continua no Alt.
- Números novos no catálogo (`combat`), escolhidos por mim para o autor ajustar jogando: pulo a 7 m/s (sobe uns 1,2 m, 0,7 s no ar); corrida 1,55× (5 → 7,75 m/s); agachado anda a 0,45× e fica com 62% da altura (o tronco, onde os tiros miram, desce junto); aceleração 45 m/s², frenagem 55 m/s², no ar 12 m/s²; tolerância de 0,12 s depois de sair da beirada; pulo apertado até 0,15 s antes de tocar o chão ainda vale. Bots: correm com o destino a mais de 9 m e pulam um tiro com chance 0,35 × a chance de guarda da dificuldade.
- Decisões minhas: só corre andando para a frente, fora do golpe e da guarda; só pula livre ou na guarda (no meio do golpe, não); agachado não levanta embaixo de um teto baixo; o modelo não tem animação de agachar, então ela é feita por código (quadril desce, pés ficam no chão, joelhos à frente). Ao acabar uma esquiva, um empurrão ou um avanço, a velocidade volta na hora à do andar, para a distância deles continuar exata (2,5 m da esquiva, 4 m do Pulso).
- Para o autor ver jogando: altura do pulo, se a corrida deixa os mapas pequenos, e se a aceleração ficou macia ou pesada.

## Anotações de jogo

(O autor e o Claude Code acrescentam aqui, com data.)

## Marco 7 — combate mais rápido, alvo único e fôlego (sessão 2)

Pedido do autor: "combate mais fluido, mais rápido", "magias usar mais longe", "tem arma que dá dano em área e tem arma que dá dano singular só". Números antigos guardados aqui para voltar atrás se ficar ruim.

- **Mais rápido.** `recovery_factor` 0,65 encurta a recuperação do corpo a corpo (espada 0,35 → 0,23 s; ciclo 45 → 38 passos). O **preparo não mudou**: é o aviso para quem defende, e a leitura do golpe é o que o Marco 1 testa. Armas de tiro mantêm o ritmo (a recuperação delas é a cadência). `attack_move_factor` 0,4 → 0,65, `use_move_factor` 0,4 → 0,55, `dodge_cooldown_s` 1,0 → 0,75.
- **Mirar no preparo.** No corpo a corpo a direção não trava mais no início: durante o preparo o corpo vira (com o limite de giro de sempre) e o golpe sai para onde virou. Na janela ativa e na recuperação trava.
- **Alcance das magias** (formas da receita; as 32 magias feitas por receita se recalculam): projétil 40 → 60, cone 5–8 → 7–11, área 18 → 30, parede 12 → 20, avanço 4–8,5 → 5,5–11, feixe 12–18 → 18–26, chuva 24 → 38, armadilha 8 → 14, invocação 16 → 22, torreta 13–17 → 18–24, colocar torreta/torre 6 → 10. Orbe (números próprios) 40 → 60. O editor de magia já ia até 60 m.
- **Área ou alvo único** (`hits` nas armas e classes). Área: martelo, marretas e machados (os dos chefes também). Alvo único: espada, adaga, punhos, escudo, taco etc. A de alvo único acerta só um por golpe, o mais centrado (empate: o mais perto), e para no primeiro objeto destrutível. A forja copia da arma de base da família. Marca no chão: leque inteiro na de área, faixa estreita (16°) na de alvo único. Sem o campo, conta como área quem tem arco ≥ 120°.
- **Golpe pesado.** Segurar o clique no corpo a corpo: depois do preparo o braço para no alto e a arma vai ficando branca; com `heavy_charge_s` 0,45 s a mais sai o pesado (dano × 1,7, gasta 18 de fôlego, pesa × 1,5 na guarda). Soltar antes sai normal na hora. Bots carregam às vezes contra quem está na guarda (chance = guard_chance × 0,8).
- **Fôlego** (100, volta 30/s depois de 0,7 s sem gastar). Correr gasta 14/s (precisa de 15 para começar), esquivar 22, golpe pesado 18, aparar golpe ou tiro na guarda gasta o dano. Sem fôlego para aparar, a guarda quebra: o golpe entra inteiro e quem defendia fica 1,1 s atordoado (anda devagar, não ataca, não esquiva, não pula). Barra amarela fina no HUD, abaixo da proteção; fica vermelha no atordoamento. Magias não gastam fôlego na guarda (já têm a quebra de guarda própria de alguns elementos).
- Testes do Marco 1 ajustados por causa disso, sem afrouxar: `test_tempos_do_golpe` agora deriva os passos do fator e confere que preparo e janela ativa são os do Marco 1; `test_recarga_da_esquiva` lê a recarga do catálogo; `test_um_acerto_por_alvo_por_execucao` usa o martelo (área) e o novo `test_alvo_unico` cobre a espada.
- **Para o autor conferir jogando:** se 0,65 de recuperação deixou a espada rápida demais contra o martelo; se o fôlego acaba rápido correndo; se a quebra de guarda pune demais.

## Marco 7 — controles (sessão 3)
- **Tecla C**: ficou só com a habilidade do traje. A câmera livre (observando) passou para **L**.
- **Tab** segurado na partida mostra o placar (posição, eliminações, dano, quedas/tempo) e a mochila de quem você controla ou observa (armas com pente, utilitários, magias, traje, vida/proteção/fôlego). No mundo, Tab abre e fecha a mochila (o I continua valendo).
- **Troca de teclas** em Configurações → Teclas: clicar na ação e apertar a tecla. Se outra ação usava a tecla, as duas trocam — nunca ficam duas na mesma. Esc e Enter não são trocáveis. Guardado em `user://config.cfg` (`teclas`). A ajuda de teclas no jogo mostra as teclas escolhidas. Algumas teclas internas ainda são fixas: Espaço/Ctrl para subir e descer na câmera livre, I da mochila, teclas dos editores.

## Marco 7 — editor de cenário (sessão 4)
- **Arena e materiais** (nova categoria do editor): tamanho de 30 a 150 m (o relevo cresce ou encolhe pelo centro; módulos que ficam fora saem, inícios e loot vêm para dentro; Ctrl+Z desfaz), borda muro ou montanhas e as cores dos materiais (grama, grama clara, terra, areia, pedra, água, folhagem). O "editor de materiais" ficou nisso — cores por mapa no campo `ground`, que já existia; não há editor de texturas.
- **Pintar o chão**: terra, areia, pedra (lajes) e neve, guardado por amostra do relevo (`terrain.paint`). Capim e flores não nascem no que foi pintado; o passo soa conforme a pintura.
- **Água**: lago (clique), rio (arraste; até 60 pontos) e mar (um lado da arena, faixa da largura escolhida até o horizonte). O fundo é escavado sozinho, raso na margem; o mar desce em rampa como praia e pinta areia na beira. Do lado do mar não há muro, e as serras afundam para abrir o horizonte. Ainda não se nada: anda-se pelo fundo (o nado entra na sessão do mapa Enseada).
- **Hora do dia** (`weather.hour`, deslizador "Hora" no clima): o sol anda de leste a oeste; luz dourada no nascer e no pôr do sol; depois das 19 h é noite, e a noite da hora encurta a visão de todos, como a noite do clima.
- **Água desenhada de novo**: profundidade lida das alturas do terreno — clara e transparente no raso, escura no fundo, espuma na margem. O chão de fora do muro, a −0,3 m, brigava na tela com lagos no mesmo nível; com relevo ele agora fica abaixo de tudo.
- **Miniaturas** vistas de cima (o desenho do minimapa) na escolha do mapa e na lista de Criações.

## Marco 7 — arenas gigantes com 100 bots (sessão 4b)
- **Onde**: modo novo **Gigante (100)** — Vastidão (600 m), todos contra todos, zona e saque. No Battle Royale, escolhendo a Vastidão (ou uma criação de 500 m ou mais), o menu oferece 23, 31, 49, 74 ou 99 bots; mapas de 300 m aceitam 23; os outros continuam até 15. O esquema aceita até 100 participantes. No editor, a arena vai até **600 m** (o relevo passa a ter amostras a cada 2 m acima de 150 m e a cada 4 m acima de 300 m; o que estava desenhado é reamostrado).
- **O que foi aliviado** (sem mudar regra de combate):
  - bot com o alvo à vista, a menos de 12 m e no mesmo nível vai reto, sem pedir caminho (`combat.bot_direct_m`);
  - no máximo 8 pedidos de caminho por passo de física e 1,5 ms; quem passar usa o caminho que já tinha (`combat.bot_paths_per_step`); a busca para em 600 polígonos (`combat.bot_path_polygons`) e o resto é pedido depois;
  - caminho refeito a cada 0,2 / 0,7 / 1,4 s conforme o destino está a menos de 10, 40 ou mais metros;
  - bot explorando sem ninguém conhecido decide a cada 2× o tempo da dificuldade (volta ao normal assim que vê ou ouve alguém) — é a única mudança no comportamento, e só no "passeio";
  - (tentado e desfeito: malha de navegação com células de 0,5 m nos mapas grandes — ganho pequeno e deixava pontos de loot da Vale e de arenas de 600 m inalcançáveis.)
  - visual: personagem além de 140 m não é desenhado; ajustes de pose desligam junto com a animação (além de 90 m ou fora da tela); entre 30 e 50 m a animação avança a cada 2 quadros e além de 50 m a cada 3; item no chão só gira perto da câmera.
- **Medido na versão exportada** (1600 × 900, 40 s, só bots, câmera seguindo um bot):
  - Gigante (100, início espalhado): mediana 18,3 ms (~55 qps), p95 34 ms; com magias e tempestade, mediana 19,2 e p95 42.
  - 100 na Vastidão com início predefinido (`--br=100 --mapa=vastidao`): mediana 9,7 ms, p95 16,5 (~60 qps) — a câmera fica longe da multidão.
  - Vastidão com 24, magias e tempestade: mediana 8,4 ms, p95 14,5 (antes 16,2–17,7).
  - Sem tela (só a lógica), 100 bots: o passo do combate custa 8–9 ms; ~4 ms vão para pensar (decisão, percepção, caminho) e ~2,7 para mover (`move_and_slide`). O resto do passo de física é do motor.
- **Não chega a 60 qps cravados com 100 lutando perto da câmera** neste notebook: o p95 fica em 30–40 ms (quedas para ~30 qps nas brigas grandes). O que ainda daria para tentar, se o autor achar que vale: pensar dos bots longe da câmera a cada 2 passos; menos sombra para personagens distantes; trocar o corpo dos bots muito longe por uma forma simples. Fica para o autor decidir jogando.
- `teste_gigante`: 100 bots, 40 s de jogo (~28 s reais sem tela) — a maioria anda, há dano e quedas, ninguém sai do mapa.

