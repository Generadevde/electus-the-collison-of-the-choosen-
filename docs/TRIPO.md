# Tripo — quando e como usar

**No Marco 1 não se usa Tripo.** O guia reserva os créditos até o duelo estar validado. Este arquivo vale a partir do momento em que o autor decidir trocar as formas simples por modelos.

## Conexão

O Tripo Studio MCP é o servidor oficial. Ele usa o mesmo saldo de créditos do site.

```sh
claude mcp add --transport http tripo https://msapi.tripo3d.ai/mcp
```

Depois, dentro do Claude Code, `/mcp` abre o login do Tripo no navegador.

Guia oficial: https://www.tripo3d.ai/pt/product-doc/studio/mcp/mcp-guide

## Regra de gasto

- Nenhuma operação paga sem o autor autorizar aquela operação. Antes de pedir, informar o que será gerado e o custo.
- Uma etapa por vez. Cada etapa é cobrada à parte, mesmo quando a anterior saiu ruim.
- Orçamento do autor: cerca de 2.000 créditos, divididos como na seção 15 do `DESIGN_v0.4.md`.

Custos consultados em 17/12/2026 (conferir no painel antes de gerar):

| Operação | Créditos |
|---|---:|
| Geração HD (texto ou imagem) | 15 (30 na prévia H3.5) |
| Smart Mesh | 35 (P1.0) ou 100 (P2.0) |
| Rigging | 20 por modelo |
| Animação por texto | 20 por modelo |
| Retopologia normal | 5 (triângulos) ou 10 (quadriláteros) |
| Segmentação em partes | 40 por modelo |
| Texturização | varia |

Medido na prática em 17/12/2026: 30 por modelo HD v3.1 com textura, 20 por esqueleto, exportação grátis.

Fonte: https://www.tripo3d.ai/pt/product-doc/studio/getting-started/pricing-credits

## O que gerar e o que não gerar

- **Gerar:** criaturas, artefatos, estátuas, máquinas e armas de silhueta marcante.
- **Não gerar:** paredes, pisos, escadas e caixas. Precisam de medida exata para encaixar na grade; fazer no Blender ou usar kits CC0.
- **Personagens:** o Tripo entrega o personagem inteiro numa peça, com a roupa fundida ao corpo. Tratar cada um como uma "skin" inteira sobre um esqueleto compartilhado. Personalização por cor, material e arma, não por peças de roupa.
- **Animações:** a 20 créditos cada, a lista completa por classe de arma estoura o orçamento. Usar primeiro um pacote gratuito no esqueleto compartilhado e deixar a animação por texto do Tripo para casos especiais.

## Imagens de entrada

As folhas `09`, `10`, `11` e `12` em `docs/referencias/` têm vários objetos cada. Para o Tripo, recortar **um objeto por imagem**, com fundo limpo.

## Depois de baixar

1. Conferir silhueta, escala (1 unidade = 1 m), orientação e malha.
2. Reduzir geometria; colisão simples.
3. Exportar em GLB, importar no Godot, testar na arena.
4. Registrar em `docs/ASSETS.md`: arquivo, categoria, tema, origem, créditos gastos e licença.

## Licença

No plano gratuito do Tripo, o uso exige atribuição e a propriedade do resultado fica com a Tripo. Nos planos pagos, com o modelo marcado como privado, o resultado é do usuário. Registrar em `ASSETS.md` em qual plano cada modelo foi gerado.
