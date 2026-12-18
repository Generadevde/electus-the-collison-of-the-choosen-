# Registro de assets externos

Todo modelo, textura, som ou animação que não foi feito dentro do projeto entra aqui.

| Arquivo | Categoria | Tema | Origem | Créditos | Licença |
|---|---|---|---|---:|---|
| `assets/kaykit/personagens/` (5 personagens, 76 animações cada) | Personagens | Medieval | KayKit Adventurers 1.0, Kay Lousberg, github.com/KayKit-Game-Assets | 0 | CC0 |
| `assets/kaykit/esqueletos/` (4 personagens) | Personagens | Medieval | KayKit Skeletons 1.0, Kay Lousberg | 0 | CC0 |
| `assets/kaykit/armas/`, `armas_esqueleto/` | Armas | Medieval | Mesmos dois pacotes | 0 | CC0 |
| `assets/kaykit/masmorra/` (203 peças) | Cenário | Medieval | KayKit Dungeon Remastered 1.0, Kay Lousberg | 0 | CC0 |
| `assets/kaykit/espaco/` (57 peças) | Cenário | Futurista | KayKit Space Base Bits 1.0, Kay Lousberg | 0 | CC0 |
| `assets/electus/personagens/` (cavaleiro, aventureiro, exploradora, androide, lutador) | Personagens | Os três | Tripo HD v3.1, de recortes em `docs/referencias/tripo/`; esqueleto do Tripo; animações do KayKit (CC0) passadas por `tools/blender/adaptar_tripo.py` | 250 | Tripo, ver abaixo |
| `assets/electus/personagens/` (feiticeira, esqueleto, guardiao) | Personagens e inimigos | Medieval | Tripo HD v3.1, por descrição em texto; resto igual | 150 | Tripo, ver abaixo |
| `assets/electus/armas/` (espada, martelo, escudo, cajado, adaga, rifle, feixe) | Armas | Os três | Tripo HD v3.1, dos recortes; medidas por `tools/blender/adaptar_objetos.py` | 210 | Tripo, ver abaixo |
| `assets/electus/armas/` (besta, machado) | Armas | Medieval | Tripo HD v3.1, por texto. A primeira besta veio malformada e foi refeita | 90 | Tripo, ver abaixo |
| `assets/electus/itens/` e `objetos/` (poção, cristal, célula, kit, caixote, barril, barreira, pedra) | Itens e cenário | Os três | Tripo HD v3.1, dos recortes | 240 | Tripo, ver abaixo |
| `addons/edgeflux_fx`, `blastlux_fx`, `terralux_fx` | Efeitos visuais | Os três | "Free Godot 4 VFX", gennai, github.com/kai777123/godot-4-free-vfx | 0 | MIT (texto em cada pasta) |
| `assets/electus/futurista/{terraco,escada,escada_alta,piso}.glb` | Andares do tema futurista | Estação e tema futurista | Próprio: `tools/blender/modelar_niveis.py` | 0 | Do projeto |
| `assets/electus/campo/` (19 peças) | Cenário de campo e vila | Medieval | Próprio: `tools/blender/modelar_campo.py` | 0 | Do projeto |
| `assets/electus/audio/{chuva,vento,trovao}.ogg` | Sons do clima | Os três | Próprio, por síntese: `tools/audio/gerar_ambientes.py` | 0 | Do projeto |

**Tripo, em 17/12/2026:** 940 créditos no total (saldo de 2280 para 1340, conferido no site); o autor autorizou até 1.000. Variações feitas sem custo a partir das mesmas peças: espada larga, escudo-torre, machado de duas mãos, besta leve, três tamanhos de pedra, poção vermelha e as cores dos inimigos.

**Licença a confirmar pelo autor:** o plano da conta não foi identificado. No gratuito, o uso exige citar a Tripo e o modelo é dela; no pago, com o modelo privado, é do autor. Até confirmar, trate como gratuito e cite: "Modelos 3D gerados com Tripo AI".

O texto da licença do KayKit está em cada pasta (`LICENSE.txt`).

## Feito dentro do projeto

| Arquivo | Como foi feito |
|---|---|
| `assets/electus/martelo.glb` | Blender, por `tools/blender/modelar_martelo.py` |
| `assets/electus/natureza/` (árvores, pedras, capim, poção, cristal) | Blender, por `tools/blender/modelar_natureza.py` |
| `assets/electus/futurista/` (16 peças de cenário, 3 armas, 2 itens, 2 androides) | Blender, por `tools/blender/modelar_futurista.py`; os androides usam o esqueleto e as animações do Knight do KayKit (CC0) |
| `assets/electus/contemporaneo/` (32 peças de rua, 7 armas de hoje e 3 de energia) | Blender, por `tools/blender/modelar_contemporaneo.py` |
| `assets/electus/forja/` (194 componentes de armas, armaduras e relíquias; texturas de aço, madeira, couro e manchas; shader) | Blender, por `tools/blender/modelar_pecas.py` e `tools/blender/texturas_forja.py`; nada baixado |
| `assets/electus/guardiao/` (chefe e marreta) | Blender, por `tools/blender/modelar_guardiao.py`; usa o esqueleto e as animações do Knight do KayKit (CC0) |
| `assets/electus/audio/` (trilha dos três temas, menu, mundo, cidade, torneio, chefe, ambientes, fogueira, vitória e derrota) | Composto e sintetizado por `tools/audio/gerar_musicas.py` e `tools/audio/gerar_ambientes.py`, sem gravação externa |
| `assets/electus/icones/` | Imagens dos próprios modelos, por `tools/gerar_icones.gd` |
| `assets/electus/audio/sfx/` (143 efeitos, 402 arquivos) | Sintetizados por `tools/audio/gerar_efeitos.py`, sem gravação externa; `scripts/visual/sons.gd` guarda receitas de reserva |
| Céu, marcas de alcance, guarda, rastros e partículas | Shaders e código em `scripts/visual/` |
