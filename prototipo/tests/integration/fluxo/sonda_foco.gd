extends VBoxContainer
## Tela de teste com foco_inicial() no grupo das telas com foco (Fluxo.GRUPO_FOCO): dois botões; o foco inicial vai
## para o segundo, para o teste distinguir de um foco qualquer.

var primeiro: Button
var segundo: Button
var chamadas := 0


func _init() -> void:
	primeiro = Button.new()
	primeiro.text = "Primeiro"
	segundo = Button.new()
	segundo.text = "Segundo"
	add_child(primeiro)
	add_child(segundo)
	add_to_group(&"telas_com_foco")


func foco_inicial(_veio_de: StringName = &"") -> void:
	chamadas += 1
	segundo.grab_focus()
