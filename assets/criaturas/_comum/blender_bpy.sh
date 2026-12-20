#!/bin/bash
# Imita a linha de comando "blender -b <arquivo.blend> --python-exit-code 1 -P <script.py> -- <args>" usando o módulo
# bpy da venv do WSL (não há o executável do Blender aqui). Usado como --blender do export_guides.py da skill
# uv-guided-texturing, que chama o read_mesh.py dela por essa linha de comando.
BLEND="$2"; SCRIPT="$6"; shift 6
exec ~/.venvs/bpy/bin/python -c 'import bpy, sys, runpy
bpy.ops.wm.open_mainfile(filepath=sys.argv[1])
script = sys.argv[2]
sys.argv = [script] + sys.argv[3:]
runpy.run_path(script, run_name="__main__")' "$BLEND" "$SCRIPT" "$@"
