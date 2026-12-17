# Relatório do Marco 1 — duelo no Pátio

## Como abrir

```sh
tools/godot.sh --path .        # abre o jogo direto do projeto
tools/exportar.sh              # gera build/electus.x86_64
```

## Teclas

| Tecla | Ação |
|---|---|
| WASD, mouse | andar, girar a câmera |
| Botão esquerdo | atacar |
| Botão direito | guardar |
| Alt | esquivar |
| 1, 2 | espada, martelo |
| Enter | nova rodada |
| Esc | soltar o mouse (clique para prender de novo) |

## O que foi testado

`tools/testar.sh`: 30 testes, 95 verificações, nenhuma falha.

| Caso do guia | Resultado |
|---|---|
| 4 golpes de espada, 3 de martelo | passa |
| 13 e 23 de dano na guarda frontal, dano cheio pelas costas | passa |
| Erro por distância e por arco; parede bloqueando (cena real) | passa |
| Troca, guarda e esquiva recusadas durante o golpe, sem travar | passa |
| Esquiva de 2,5 m, 1 s entre inícios, sem atravessar o limite | passa |
| Empate no mesmo passo | passa |
| Cinco reinícios sem duplicar bots nem eventos | passa |
| Bot contorna a cobertura e acerta | passa |
| Bot defende o martelo | 12 de 12 |
| Bot defende a espada | 1 de 12 |

Desempenho na versão exportada (Radeon 680M, 1600 × 900, 60 s após aquecimento, dois bots lutando, vsync desligado): mediana **2,49 ms**, p95 **3,46 ms**, 0,04% dos quadros acima de 16,7 ms.

O que foi conferido por imagem: preparo, janela ativa, recuperação e guarda das duas armas. **Ninguém jogou com teclado e mouse ainda**, e os sons não foram ouvidos.

## Decisões tomadas sozinho

Em `PONTOS_EM_ABERTO.md`, seção "Marco 1". A principal: o bot quase nunca defende a espada com os números atuais. Não mexi neles.

## Para conferir jogando

1. Dá vontade de jogar outra rodada e alternar as armas?
2. O preparo da espada (0,30 s) dá para reconhecer?
3. Alt + clique funciona em janela no Linux Mint?
4. Segurar a guarda o tempo todo vira a melhor estratégia?
5. Os sons sintetizados agradam?

## Ficou de fora

Golpe pesado, salto e corrida, como o guia manda.
