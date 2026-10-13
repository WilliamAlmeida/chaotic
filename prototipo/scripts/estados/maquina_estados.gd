class_name MaquinaEstados
extends Node
## Máquina de estados por nós: cada filho é um Estado. O Lutador chama fisica() e ir().

@export var inicial: Estado

var atual: Estado


func iniciar(lutador: Lutador) -> void:
	for filho in get_children():
		var estado := filho as Estado
		estado.lutador = lutador
		estado.maquina = self
	atual = inicial
	atual.entrar()


func ir(nome: StringName) -> void:
	atual.sair()
	atual = get_node(NodePath(nome)) as Estado
	atual.entrar()


func fisica(delta: float) -> Vector3:
	return atual.fisica(delta)
