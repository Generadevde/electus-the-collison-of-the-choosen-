# Diário do projeto

Três ou quatro linhas por sessão: data, o que mudou, o que ficou pendente.

## 17/12/2026

- Repositório montado com o guia v0.5, o design v0.4, o catálogo de dados e as 15 referências visuais.
- Nenhum código ainda. Próximo passo: Sessão 1 de `MARCO_1_TAREFAS.md`.

### Marco 1, sessões 1 a 7

- Feitas em sequência, num único bloco de trabalho e num único commit (o commit por sessão começa no Marco 2).
- Motor: Godot **4.7.2** (`tools/godot.sh`). Testes: `tools/testar.sh` (catálogo, 30 testes e abertura do jogo). Exportar: `tools/exportar.sh`.
- Equivale a `godot --headless --fixed-fps 60 --path . -s res://tests/rodar_testes.gd`.
- Resultado: 30 testes, 95 verificações, 0 falhas. Versão exportada, 1600 × 900, 60 s após aquecimento: mediana 2,49 ms, p95 3,46 ms.
- O autor pediu, no meio do caminho, modelos e animações de verdade: entraram os pacotes KayKit (CC0) e um martelo feito no Blender.
- Pendente para o autor: jogar três duelos com cada arma.
