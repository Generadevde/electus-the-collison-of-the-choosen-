#!/usr/bin/env python3
"""Liga a compressão de vídeo nas texturas dos modelos do Tripo (menos memória e arquivo menor).
Rode depois de importar modelos novos e importe outra vez: tools/godot.sh --headless --path . --import"""
import pathlib, re

raiz = pathlib.Path(__file__).resolve().parent.parent / "assets/electus"
n = 0
for pasta in ("personagens", "armas", "itens", "objetos"):
    for f in (raiz / pasta).glob("*.jpg.import"):
        s = antes = f.read_text()
        s = re.sub(r"compress/mode=\d", "compress/mode=2", s)
        s = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", s)
        if "_basecolor.jpg" not in f.name:
            # Cor fica inteira; relevo, brilho e luz pela metade.
            s = re.sub(r"process/size_limit=\d+", f"process/size_limit={1024 if pasta == 'personagens' else 512}", s)
        if "_normal.jpg" in f.name:
            s = re.sub(r"compress/normal_map=\d", "compress/normal_map=1", s)
        if s != antes:
            f.write_text(s)
            n += 1
print(n, "texturas ajustadas")
