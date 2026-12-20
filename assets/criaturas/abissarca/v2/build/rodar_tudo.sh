#!/bin/bash
# Abissarca v2: construir + vistas (SO_VISTAS=1 pula as poses).
B=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas/abissarca/v2/build
bash $B/construir.sh && bash $B/05_revisao.sh
