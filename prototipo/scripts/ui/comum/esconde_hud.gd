class_name EscondeHud
extends Node
## Esconde o HUD do jogo (os CanvasLayer do GRUPO) enquanto a tela que tem este nó está aberta: Pausa, Rivais, Guia de
## controles e Portal da Rede deixam o jogo à vista do lado direito, e o HUD ficaria por baixo do título e dos textos. Se a tela
## está dentro do próprio HUD, só o resto dele some. Uma tela aberta por cima de outra não mexe em nada.

const GRUPO: StringName = &"hud_do_jogo"

var _escondidos: Array[CanvasItem] = []


func _ready() -> void:
	for hud: Node in get_tree().get_nodes_in_group(GRUPO):
		for filho: Node in hud.get_children():
			var item := filho as CanvasItem
			if item != null and item.visible and not item.is_ancestor_of(self):
				item.visible = false
				_escondidos.append(item)


func _exit_tree() -> void:
	for item in _escondidos:
		if is_instance_valid(item):
			item.visible = true
	_escondidos.clear()
