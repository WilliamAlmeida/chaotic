class_name NomesBotoes
extends RefCounted
## Nome mostrado da tecla ou do botão de cada ação, lido do Input Map (project.godot) e não escrito à mão
## (playtest de 2026-12-12: "se mudar o gameplay, tem que reescrever tudo"). Trocar um botão no Input Map troca o
## texto do guia, do objetivo e das lições sozinho.
##
## Textos com marcadores: `formatar("Agache ({expl_agachar})", dispositivo)` troca {acao} pelo nome no dispositivo.
## Além das ações do Input Map, aceita os grupos de GRUPOS (ex.: {mover}, {camera}).

## Grupos que não são uma ação só (mover usa quatro ações; a câmera no teclado é o mouse).
const GRUPOS := {
	&"mover": {&"teclado_mouse": "W A S D", &"controle": "analógico esquerdo"},
	&"camera": {&"teclado_mouse": "mouse", &"controle": "analógico direito"},
	&"dica_luta": {&"teclado_mouse": "F1", &"controle": "Back"},
	# ui_cancel é ação embutida do Godot (Esc e o B do controle), sem os eventos do controle no Input Map do projeto.
	&"voltar": {&"teclado_mouse": "Esc", &"controle": "B"},
	&"confirmar": {&"teclado_mouse": "Enter", &"controle": "A"},
}

## Botões do controle (layout Xbox, índices JoyButton do Godot).
const BOTOES := {
	0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 5: "Guide", 6: "Start", 7: "L3", 8: "R3", 9: "LB", 10: "RB",
	11: "D-pad cima", 12: "D-pad baixo", 13: "D-pad esquerda", 14: "D-pad direita",
}

## Eixos do controle (JoyAxis).
const EIXOS := {0: "analógico esquerdo", 1: "analógico esquerdo", 2: "analógico direito", 3: "analógico direito",
	4: "LT", 5: "RT"}

## Botões do mouse.
const MOUSE := {1: "botão esquerdo", 2: "botão direito", 3: "botão do meio", 4: "roda do mouse",
	5: "roda do mouse"}

## Teclas com nome em português (o resto usa OS.get_keycode_string).
const TECLAS := {KEY_SPACE: "Espaço", KEY_ESCAPE: "Esc", KEY_ENTER: "Enter", KEY_UP: "Seta para cima",
	KEY_DOWN: "Seta para baixo", KEY_LEFT: "Seta para a esquerda", KEY_RIGHT: "Seta para a direita"}


## Nome da tecla/botão da ação (ou grupo) no dispositivo; o dispositivo desconhecido cai no teclado. "" se a ação
## não tem evento nesse dispositivo.
static func nome(acao: StringName, dispositivo: StringName) -> String:
	var no_controle := dispositivo == Entrada.CONTROLE
	if GRUPOS.has(acao):
		return String(GRUPOS[acao][Entrada.CONTROLE if no_controle else Entrada.TECLADO_MOUSE])
	if not InputMap.has_action(acao):
		return ""
	var eventos := InputMap.action_get_events(acao)
	# No teclado, a tecla vem antes do mouse; no controle, o botão vem antes do eixo.
	for tipo: int in [0, 1]:
		for e: InputEvent in eventos:
			var n := _nome_evento(e, no_controle, tipo)
			if n != "":
				return n
	return ""


## Troca cada {acao} do texto pelo nome no dispositivo. `molde` embrulha cada nome (ex.: "[b]%s[/b]" para BBCode).
static func formatar(texto: String, dispositivo: StringName, molde := "%s") -> String:
	var r := texto
	var inicio := r.find("{")
	while inicio >= 0:
		var fim := r.find("}", inicio)
		if fim < 0:
			break
		var acao := StringName(r.substr(inicio + 1, fim - inicio - 1))
		var n := molde % nome(acao, dispositivo)
		r = r.substr(0, inicio) + n + r.substr(fim + 1)
		inicio = r.find("{", inicio + n.length())
	return r


## Nomes das ações citadas no texto ({acao}), na ordem.
static func acoes_citadas(texto: String) -> Array[StringName]:
	var r: Array[StringName] = []
	var inicio := texto.find("{")
	while inicio >= 0:
		var fim := texto.find("}", inicio)
		if fim < 0:
			break
		r.append(StringName(texto.substr(inicio + 1, fim - inicio - 1)))
		inicio = texto.find("{", fim)
	return r


static func _nome_evento(e: InputEvent, no_controle: bool, tipo: int) -> String:
	if no_controle:
		if tipo == 0 and e is InputEventJoypadButton:
			return String(BOTOES.get((e as InputEventJoypadButton).button_index, ""))
		if tipo == 1 and e is InputEventJoypadMotion:
			return String(EIXOS.get((e as InputEventJoypadMotion).axis, ""))
		return ""
	if tipo == 0 and e is InputEventKey:
		return _nome_tecla(e as InputEventKey)
	if tipo == 1 and e is InputEventMouseButton:
		return String(MOUSE.get((e as InputEventMouseButton).button_index, ""))
	return ""


static func _nome_tecla(k: InputEventKey) -> String:
	var codigo: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
	if codigo == KEY_NONE:
		return ""
	if TECLAS.has(codigo):
		return String(TECLAS[codigo])
	return OS.get_keycode_string(codigo)
