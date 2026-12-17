# Passo a passo — do repositório ao primeiro duelo

## 1. Preparar o notebook (uma vez)

1. Tenha o Godot 4 instalado. Confira com `godot --version`.
2. Instale o Claude Code, se ainda não tiver: https://code.claude.com/docs/pt/quickstart
3. Para o verificador de dados (opcional): `pip install jsonschema`

## 2. Baixar o projeto e deixar trabalhando

```sh
git clone https://github.com/Generadevde/electus-the-collison-of-the-choosen- electus
cd electus
claude --permission-mode auto
```

O `electus` no fim do primeiro comando dá um nome curto à pasta. O modo `auto` evita que o Claude Code pare a cada ação pedindo aprovação: um verificador avalia cada ação e bloqueia as arriscadas.

Cole isto e pode sair:

```
Leia o CLAUDE.md e faça o Marco 1 inteiro, sozinho, do jeito que ele manda.
Eu não vou estar aqui. Não pare para me perguntar nada: decida, anote e siga.
Quando terminar, escreva o relatório e pare.
```

Deixe o notebook ligado, na tomada, sem suspender ao fechar a tampa.

## 3. Acompanhar pelo celular (opcional)

Antes de sair, digite `/remote-control` na sessão. No celular, abra o app do Claude, toque em **Code** e escolha a sessão. Dá para ver o andamento e mandar recados. A conta precisa ser a mesma nos dois.

Guia: https://code.claude.com/docs/pt/remote-control

## 4. Quando voltar

1. Leia `docs/RELATORIO_MARCO_1.md` e a parte de decisões em `docs/PONTOS_EM_ABERTO.md`.
2. Abra o jogo e jogue três duelos com cada arma.
3. Peça as correções em linguagem normal:

```
Joguei. O preparo da espada está difícil de ver e o bot fica parado
atrás da caixa. Corrija os dois e me diga como testar.
```

## 5. Se ele tiver parado no meio

Abra a pasta de novo, rode `claude --permission-mode auto --continue` e diga:

```
Continue o Marco 1 de onde parou, pelo docs/MARCO_1_TAREFAS.md.
```

## 6. Depois do Marco 1

Se, depois das correções, der vontade de jogar mais uma rodada, o núcleo passou. Só então:

- conectar o Tripo (ver `docs/TRIPO.md`) para trocar as formas simples por modelos;
- pedir o Marco 2 (Battle Royale com 8 participantes).

## Onde está cada coisa

| Arquivo | Para quê |
|---|---|
| `CLAUDE.md` | Regras que o Claude Code lê sozinho ao abrir |
| `docs/GUIA_v0.5_MARCO_1.md` | O que construir agora |
| `docs/MARCO_1_TAREFAS.md` | As sete sessões, com caixas para marcar |
| `docs/RELATORIO_MARCO_1.md` | Aparece no fim: o que foi feito e o que conferir |
| `docs/PONTOS_EM_ABERTO.md` | Dúvidas para resolver jogando |
| `docs/DESIGN_v0.4.md` | Visão completa do jogo |
| `docs/ADICOES_AO_DESIGN.md` | Ideias novas depois da v0.4 (minimapa) |
| `docs/TRIPO.md` | Regras e custos do Tripo |
| `docs/referencias/` | As 15 imagens de referência |
| `data/` | Catálogo de armas, atores, mapas e magias |
| `tools/verificar.py` | Confere o catálogo fora do jogo |
