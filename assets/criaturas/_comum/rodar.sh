#!/bin/bash
# Roda um script bpy no Python com o módulo bpy (venv do WSL). Uso: rodar.sh <caminho/do/script.py> [args...]
S="$1"; shift
~/.venvs/bpy/bin/python "$S" -- "$@" 2>&1 | grep -v "EGL Error\|failed to translate\|Vulkan"
