# Relatório do Marco 2 — Battle Royale no Vale das Ruínas

## Como abrir

```sh
tools/godot.sh --path .        # abre no menu; Jogar > Iniciar partida
tools/exportar.sh              # gera build/electus.x86_64
```

## Teclas novas

| Tecla | Ação |
|---|---|
| E, X | apanhar ou trocar, largar a arma |
| 1 2, 3 4 | armas, utilitários |
| Botão direito com a besta | aproximar a mira |
| M, + e − | minimapa, zoom |
| Esc | pausa |
| Clique depois de cair | trocar quem se observa |

## O que foi testado

| Verificação | Comando | Resultado |
|---|---|---|
| Testes automáticos | `tools/testar.sh` | 40 testes, 125 verificações, 0 falhas |
| Teclado e mouse simulados, com janela | `tools/testar_janela.sh` | 17 verificações, 0 falhas |
| 8 bots com zona, 4 sementes | `tools/partidas.sh "--br=8" 1 2 3 4` | todas terminam, 103 a 170 s |
| 16 bots com zona, 4 sementes | `tools/partidas.sh "--br=16" 1 2 3 4` | todas terminam, 105 a 204 s |
| 8 bots sem zona, 2 sementes | `tools/partidas.sh "--br=8 --zona=0" 1 2` | terminam em 469 e 159 s |
| Itens duplicados | teste de disputa e auditoria em cada partida | nenhum |

Desempenho exportado, 1600 × 900, 16 bots, 60 s, efeitos ligados, vsync desligado, duas medições: mediana **4,3 e 4,1 ms**, p95 **7,3 e 7,0 ms**, no máximo 0,03% dos quadros acima de 16,7 ms. O menu oferece até 15 bots mais o jogador, que é o que foi medido.

Uma pessoa ainda não jogou, e os sons não foram ouvidos.

## Para conferir jogando

1. Uma partida de 2 a 3 minutos é curta demais? Os bots se encontram rápido.
2. A besta está forte? Ela não gasta munição.
3. A câmera lenta do golpe final e a vinheta agradam? "Efeitos de cinema" em Configurações desliga a vinheta e os raios de sol.
4. Dá para ler o preparo do golpe com vários inimigos perto?

As decisões tomadas sem o autor estão em `PONTOS_EM_ABERTO.md`, seção "Marco 2".
