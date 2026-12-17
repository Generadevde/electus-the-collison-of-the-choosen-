# Electus — regras para o Claude Code

Jogo 3D de combate em arenas, feito por hobby, em Godot 4 com GDScript. Roda offline, contra bots, num notebook com Linux Mint (Ryzen 7 7735HS, Radeon 680M, 24 GB).

Responda sempre em português. Nomes de menus e textos do jogo também em português.

## O que ler antes de mexer

1. `docs/GUIA_v0.5_MARCO_1.md` — fonte de verdade do Marco 1.
2. `docs/MARCO_1_TAREFAS.md` — as sessões do Marco 1. Marque as caixas ao concluir.
   `docs/MARCOS_2_A_6.md` — o que entra em cada marco seguinte, as regras comuns e o critério de aprovação de cada um.
3. `docs/PONTOS_EM_ABERTO.md` — dúvidas que só se resolvem jogando. Não mude os números do catálogo por conta própria; registre o que observou e o que decidiu.
4. `docs/DESIGN_v0.4.md` — o detalhe de cada sistema. Leia as seções indicadas em `MARCOS_2_A_6.md` ao começar cada marco; nada entra antes do seu marco.
5. `docs/ADICOES_AO_DESIGN.md` — decisões do autor posteriores à v0.4 (ex.: minimapa opcional), cada uma com o marco em que entra.

## Escopo

- Faça os **seis marcos em ordem**, do Marco 1 ao Marco 6. Um marco só começa depois que o anterior cumprir o seu critério de aprovação e tiver relatório e etiqueta (`git tag marco-N`).
- Dentro de cada marco, entra só o que está listado para ele. O que pertence a um marco posterior espera.
- Se algo parecer errado ou impossível, não invente um sistema novo: faça a versão mais simples que cumpre o documento e registre em `docs/PONTOS_EM_ABERTO.md`.
- Ao terminar o Marco 6, pare.

## Como trabalhar

O autor não fica acompanhando. Trabalhe sozinho, marco após marco, e deixe tudo pronto para ele revisar e corrigir quando voltar.

- Faça as sessões de `MARCO_1_TAREFAS.md` em ordem, uma após a outra, **sem esperar aprovação entre elas**. Marque as caixas conforme conclui. Nos marcos seguintes, escreva primeiro a divisão em sessões no fim de `MARCOS_2_A_6.md` e siga do mesmo jeito.
- **Não pare para perguntar.** Diante de uma dúvida, escolha a leitura mais simples e fiel ao guia, siga em frente e anote em `docs/PONTOS_EM_ABERTO.md` o que decidiu e por quê, para o autor rever.
- Antes de passar para a sessão seguinte: rode os testes automáticos, confirme que o projeto abre sem erros (`godot --headless`, alguns segundos) e faça commit com mensagem em português. Faça `git push` ao fim de cada sessão, para o trabalho ficar salvo e visível de fora.
- Se algo travar depois de três tentativas sérias, desfaça o que quebrou, registre o problema em `PONTOS_EM_ABERTO.md` e continue pelo que não depende dele.
- Se o Godot não estiver disponível na linha de comando, escreva o código assim mesmo e registre que os testes não foram executados. Não instale nem atualize programas do sistema.
- Ao fim de cada sessão, acrescente três ou quatro linhas em `docs/DIARIO.md`: data, o que mudou, testes executados, o que ficou pendente.
- Na Sessão 7 do Marco 1, faça tudo o que não depende de uma pessoa jogando. O que depende (os duelos de avaliação e a medição na versão exportada, se não der para automatizar) fica listado para o autor.
- Ao terminar cada marco, escreva `docs/RELATORIO_MARCO_N.md`: como abrir e jogar, comandos e teclas, o que foi testado e o resultado, as decisões que você tomou sozinho, e o que o autor precisa conferir jogando. Depois crie a etiqueta `marco-N`, faça `git push --tags` e siga para o próximo marco.
- O autor ainda não jogou nada. Não altere os números de equilíbrio de um marco já fechado; se achar que algo está ruim, registre em `PONTOS_EM_ABERTO.md`.
- Preserve o trabalho existente: inspecione o projeto antes de criar ou mover arquivos.
- Fique dentro da pasta do projeto. Não apague arquivos fora dela e não gaste nada (ver Tripo abaixo).

## Motor

- Use a versão do Godot 4 já instalada na máquina (`godot --version`) e registre-a em `docs/DIARIO.md`. O guia sugere 4.5.1 para projeto novo; não rebaixe nem atualize a instalação por causa disso.
- Renderizador Mobile (Vulkan), 1600 × 900, uma luz direcional com sombras. Só troque para Compatibility se houver problema, e registre o motivo.
- 1 unidade = 1 metro. Y para cima. Origem no centro da arena.

## Dados

- `data/catalogo.json` é a única fonte de valores de armas, atores, mapas e magias. Nunca escreva dano, tempos, alcance ou vida direto no código.
- `data/catalogo.schema.json` descreve o formato. Se precisar de um campo novo, altere o esquema junto e rode `python3 tools/verificar.py`.
- O catálogo é só leitura durante a partida. Vida atual, recarga e alvo vivem no estado de combate de cada participante.
- IDs são permanentes (`weapon.espada`). Renomear a apresentação não muda o ID.

## Arquitetura do combate

- `PlayerInput` e `BotBrain` emitem as mesmas intenções. Nenhuma regra exclusiva para o bot.
- `CombatResolver` processa todos a cada passo de física. Mantenha a lógica de acerto (distância, arco, linha de visão, guarda, um acerto por alvo por execução) em funções que não dependem de cena, para poderem ser testadas sem abrir o jogo.
- Escreva testes automáticos para os casos de aprovação do guia e deixe-os executáveis por linha de comando, com `godot --headless`. Documente o comando em `docs/DIARIO.md`.

## Arte e modelos

- Em nenhum marco use Tripo nem baixe modelos, texturas ou sons. Personagens, armas e cenários são formas primitivas com cores e materiais simples, e a arma é animada por código. O autor troca por modelos depois.
- A leitura do golpe é o que está sendo testado: preparo, janela ativa e recuperação precisam ser distinguíveis à distância de jogo, mesmo com formas simples.
- HUD segue `docs/referencias/04_Gameplay_Magico.jpg`: vida verde acima da proteção azul no canto inferior esquerdo, mira pequena no centro, arma à direita. Oculte o que não se aplica ao duelo.

## Tripo e outros gastos

- **Nunca execute uma operação paga do Tripo sem o autor autorizar aquela operação específica.** Antes de pedir, diga o que vai gerar e quanto custa em créditos.
- Uma etapa por vez (gerar, depois texturizar, depois rig), conferindo o resultado antes da próxima.
- Demais regras em `docs/TRIPO.md`. Todo asset externo entra em `docs/ASSETS.md` com origem e licença.
