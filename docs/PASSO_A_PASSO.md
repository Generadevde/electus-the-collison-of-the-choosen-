# Passo a passo — do repositório ao primeiro duelo

## 1. Preparar o notebook (uma vez)

1. Tenha o Godot 4 instalado. Confira com `godot --version`.
2. Instale o Claude Code, se ainda não tiver: https://code.claude.com/docs/pt/quickstart
3. Para o verificador de dados (opcional): `pip install jsonschema`

## 2. Baixar o projeto

```sh
git clone https://github.com/Generadevde/electus-the-collison-of-the-choosen- electus
cd electus
claude
```

O `electus` no fim do primeiro comando dá um nome curto à pasta.

## 3. Primeira sessão

Cole isto no Claude Code:

```
Leia o CLAUDE.md, o docs/GUIA_v0.5_MARCO_1.md e o docs/MARCO_1_TAREFAS.md.
Faça somente a Sessão 1. Ao terminar, me diga como abrir o jogo,
quais testes você rodou e o que eu preciso avaliar olhando.
```

## 4. Sessões seguintes

Uma por vez, sempre depois de abrir o jogo e conferir a anterior:

```
Continue pelo docs/MARCO_1_TAREFAS.md: faça somente a Sessão 2.
```

Troque o número até a Sessão 7. Se algo ficou estranho ao jogar, diga antes de pedir a próxima:

```
Antes de seguir: na Sessão 3, o preparo da espada está difícil de ver.
Corrija isso e me mostre de novo.
```

## 5. Acompanhar pelo celular

No notebook, dentro da sessão aberta, digite `/remote-control`. No celular, abra o app do Claude, toque em **Code** e escolha a sessão (ou escaneie o QR code do terminal).

O notebook precisa ficar ligado com o Claude Code aberto, e a conta precisa ser a mesma nos dois.

Guia: https://code.claude.com/docs/pt/remote-control

## 6. Depois do Marco 1

Jogue três duelos com cada arma e anote em `docs/PONTOS_EM_ABERTO.md`. Se der vontade de jogar mais uma rodada, o núcleo passou. Só então:

- conectar o Tripo (ver `docs/TRIPO.md`) para trocar as formas simples por modelos;
- pedir o Marco 2 (Battle Royale com 8 participantes).

## Onde está cada coisa

| Arquivo | Para quê |
|---|---|
| `CLAUDE.md` | Regras que o Claude Code lê sozinho ao abrir |
| `docs/GUIA_v0.5_MARCO_1.md` | O que construir agora |
| `docs/MARCO_1_TAREFAS.md` | As sete sessões, com caixas para marcar |
| `docs/PONTOS_EM_ABERTO.md` | Dúvidas para resolver jogando |
| `docs/DESIGN_v0.4.md` | Visão completa do jogo |
| `docs/ADICOES_AO_DESIGN.md` | Ideias novas depois da v0.4 (minimapa) |
| `docs/TRIPO.md` | Regras e custos do Tripo |
| `docs/referencias/` | As 15 imagens de referência |
| `data/` | Catálogo de armas, atores, mapas e magias |
| `tools/verificar.py` | Confere o catálogo fora do jogo |
