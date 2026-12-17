# Relatório do Marco 6 — Expansão, e visão do jogo inteiro

Ninguém jogou nem ouviu o jogo ainda. Tudo abaixo foi conferido por testes automáticos, partidas entre bots, medição e imagens da tela.

## Como abrir

- Pelo projeto: `tools/godot.sh --path .`
- Exportado: `tools/exportar.sh`, depois `build/electus.x86_64`

## O que entrou neste marco

- **Sobrevivência:** oito ondas, sozinho ou com até três aliados. Entre elas você recupera vida e os aliados caídos voltam.
- **Caçada ao chefe:** o Guardião de Pedra, com marreta, pisão e estilhaço. O chão mostra onde cada ataque vai acertar.
- **Áudio:** trilha que acompanha a partida, ambientes, volumes por categoria e sons próprios.
- **Exportar e importar** criações como arquivo.
- **Vastidão**, arena de 600 × 600 m, com até 23 bots.

## Todas as telas

| Tela | Caminho | O que tem |
|---|---|---|
| Nova partida | Jogar | Modo, mapa, tema, bots ou aliados, dificuldade, personagem, início, magias, fichas, equipes, vitória, duração, rodadas, itens e zona. "Salvar regras" guarda a combinação |
| Duelo | Duelo rápido | Um contra um no Pátio |
| Criações | Criações | Abrir, duplicar, exportar, importar e apagar |
| Editor de arena | Criações > + Arena | Peças, terreno, inícios e itens |
| Editor de armas | Criações > + Arma | Classe, modelo, cor, atributos e efeito de impacto |
| Editor de personagens | Criações > + Personagem | Corpo, cores, atributos, armas, magias e comportamento |
| Editor de magias | Criações > + Magia | Forma, números e até dois efeitos encadeados |
| Editor de efeitos visuais | Criações > + Efeito visual | Base, cor, tamanho e duração |
| Treinamento | Treinamento | T abre as opções: 1 a 3 alvos, parados, em guarda ou lutando |
| Perfil | Perfil | Nível, estatísticas, conquistas, histórico e troca de perfil |
| Configurações | Configurações | Volumes, mouse, minimapa, efeitos de cinema, tela cheia e sincronia |
| Sons próprios | Configurações > Meus sons e músicas | Importar, ouvir, volume, repetição e momento em que toca |

## Conteúdo

| Tipo | Itens |
|---|---|
| Modos | Battle Royale, Duelo, Mata-mata, Equipes, Sobrevivência, Caçada ao chefe |
| Inícios | Aleatório inteligente, pontos predefinidos, livre, queda aérea, centralizado, por equipes |
| Arenas | Pátio (50 m), Estação Cobalto (100 m), Vale das Ruínas (300 m), Vastidão (600 m) |
| Temas | Medieval, Futurista, Misto |
| Armas | Espada curta, martelo de guarda, adaga, escudo de bronze, besta, rifle de energia, emissor de feixe |
| Magias | Orbe, Égide, Pulso |

## Teclas

| Tecla | Ação |
|---|---|
| WASD, mouse | Andar e olhar |
| Botão esquerdo, botão direito | Atacar, guardar |
| Alt | Esquivar |
| 1 e 2 | Trocar de arma |
| 3 e 4 | Usar item |
| Q, F, G | Magias |
| E, X | Apanhar, largar a arma |
| M, + e − | Minimapa e zoom |
| C, B | Observando: câmera livre, assumir um bot |
| T | Opções do treinamento |
| Enter, Esc | Jogar de novo, pausar |

## O que foi testado

| Verificação | Resultado |
|---|---|
| `tools/testar.sh` | 100 testes, 686 verificações, 0 falhas |
| `tools/testar_janela.sh` | 9 testes com janela, 0 falhas |
| Partidas só de bots: 9 combinações de modo, mapa e tema, 3 sementes cada | 27 de 27 terminam com vencedor |
| Sobrevivência, 10 partidas com 3 bots | O grupo venceu 4 |
| Caçada ao chefe, 10 partidas com 4 bots | O grupo venceu 5 |

Desempenho exportado, 1600 × 900, só bots, 60 s. O limite para 60 quadros por segundo é 16,7 ms:

| Partida | Mediana | p95 |
|---|---|---|
| Vale, 16 | 4,8 ms | 8,3 ms |
| Vastidão, 16 | 6,7 ms | 11,0 ms |
| Vastidão, 24, com magias | 6,7 ms | 12,0 ms |
| Sobrevivência | 4,2 ms | 7,3 ms |
| Caçada ao chefe | 4,0 ms | 6,2 ms |

A Vastidão leva cerca de 4 segundos para abrir; as outras, menos de 2.

## Para você conferir

1. **O duelo primeiro.** Jogue três vezes com cada arma: todo o resto depende dele.
2. **O som.** A trilha e os efeitos foram feitos por código, sem ninguém ouvir.
3. **O chefe.** Os bots vencem metade das vezes; uma pessoa desvia melhor e pode achar fácil.
4. **A Vastidão.** As partidas entre bots duram de 4 a 5 minutos. Há tempo demais andando sem encontrar ninguém?
5. **O estilo dos modelos.** Os personagens são do pacote gratuito KayKit, de traço simples. Você pediu modelos mais realistas pelo Tripo: isso gasta créditos e precisa da sua autorização para cada geração.

## O que ficou de fora

- **Plugins de efeitos visuais.** Você sugeriu procurar um. No Marco 6 a proteção automática da ferramenta barrou a cópia, sem dizer o motivo exato; não há sinal de problema nos pacotes. Depois do marco, a seu pedido, tentei de novo e deu certo: ver `PONTOS_EM_ABERTO.md`.
- **Modelos do Tripo.** Nenhum crédito foi gasto.
- **Adversários futuristas nas ondas.** Nesse tema, as ondas ainda trazem esqueletos e o Guardião.

Decisões de cada marco em `PONTOS_EM_ABERTO.md`.
