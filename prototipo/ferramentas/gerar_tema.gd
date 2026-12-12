extends Node
## Gera res://ui/tema.tres pelo ConstrutorTema (guia de interface, design/ux/guia-de-interface.md):
##   godot --headless --path prototipo res://ferramentas/gerar_tema.tscn


func _ready() -> void:
	var base := load(ConstrutorTema.CAMINHO) as Theme
	var t := ConstrutorTema.construir(base)
	var erro := ResourceSaver.save(t, ConstrutorTema.CAMINHO)
	print("tema salvo: ", error_string(erro))
	get_tree().quit(0 if erro == OK else 1)
