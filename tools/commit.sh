#!/usr/bin/env bash
# Commit com a mesma autoria do histórico, sem alterar a configuração do Git da máquina.
cd "$(dirname "$0")/.." && git add -A && git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit -q -F - && git push -q && git log --oneline -1
