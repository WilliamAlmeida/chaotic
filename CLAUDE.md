# Ecos de Aetheris

Jogo de ação 3D em Godot em que as cartas são o loadout (inspirado em *Chaotic*, sem usar marca, nomes ou arte).
O projeto Godot fica em `prototipo/`; design e pesquisa ficam em `docs/`.

- Engine: **Godot 4.7** (GDScript, renderer GL Compatibility). Executável local:
  `C:\Users\willi\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`.
- Código, nomes de nós, arquivos e comentários em **português**.
- Versionar os arquivos `*.uid` e `*.import` que o editor gera.

## GodotPrompter

Antes de implementar ou refatorar qualquer sistema Godot, carregue a skill `godot-prompter:*`
correspondente (ex.: `scene-organization`, `resource-pattern`, `state-machine`, `animation-system`,
`godot-code-review`). O projeto deve seguir os padrões de construção do Godot: cenas `.tscn`
compostas por nós, Resources tipados para dados e sinais para comunicação. Vale também para subagentes.
