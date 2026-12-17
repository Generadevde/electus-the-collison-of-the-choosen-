# Registro de assets externos

Todo modelo, textura, som ou animação que não foi feito dentro do projeto entra aqui.

| Arquivo | Categoria | Tema | Origem | Créditos | Licença |
|---|---|---|---|---:|---|
| `assets/kaykit/personagens/` (5 personagens, 76 animações cada) | Personagens | Medieval | KayKit Adventurers 1.0, Kay Lousberg, github.com/KayKit-Game-Assets | 0 | CC0 |
| `assets/kaykit/esqueletos/` (4 personagens) | Personagens | Medieval | KayKit Skeletons 1.0, Kay Lousberg | 0 | CC0 |
| `assets/kaykit/armas/`, `armas_esqueleto/` | Armas | Medieval | Mesmos dois pacotes | 0 | CC0 |
| `assets/kaykit/masmorra/` (203 peças) | Cenário | Medieval | KayKit Dungeon Remastered 1.0, Kay Lousberg | 0 | CC0 |
| `assets/kaykit/espaco/` (57 peças) | Cenário | Futurista | KayKit Space Base Bits 1.0, Kay Lousberg | 0 | CC0 |

O texto da licença está em cada pasta (`LICENSE.txt`).

## Feito dentro do projeto

| Arquivo | Como foi feito |
|---|---|
| `assets/electus/martelo.glb` | Blender, por `tools/blender/modelar_martelo.py` |
| `assets/electus/natureza/` (árvores, pedras, capim, poção, cristal) | Blender, por `tools/blender/modelar_natureza.py` |
| `assets/electus/futurista/` (16 peças de cenário, 3 armas, 2 itens, 2 androides) | Blender, por `tools/blender/modelar_futurista.py`; os androides usam o esqueleto e as animações do Knight do KayKit (CC0) |
| `assets/electus/guardiao/` (chefe e marreta) | Blender, por `tools/blender/modelar_guardiao.py`; usa o esqueleto e as animações do Knight do KayKit (CC0) |
| `assets/electus/audio/` (trilha, ambientes, vitória e derrota) | Composto e sintetizado por `tools/gerar_musica.py`, sem gravação externa |
| `assets/electus/icones/` | Imagens dos próprios modelos, por `tools/gerar_icones.gd` |
| Sons do combate | Sintetizados por código em `scripts/visual/sons.gd` |
| Céu, marcas de alcance, guarda, rastros e partículas | Shaders e código em `scripts/visual/` |
