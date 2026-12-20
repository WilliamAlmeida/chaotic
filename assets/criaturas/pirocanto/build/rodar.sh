#!/bin/bash
# Roda um script bpy do build no Python com o módulo bpy (venv do WSL). Uso: rodar.sh <script.py> [args...]
A=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas/pirocanto
S="$1"; shift
~/.venvs/bpy/bin/python "$A/build/$S" -- "$@" 2>&1 | grep -v "EGL Error\|failed to translate\|Vulkan"
