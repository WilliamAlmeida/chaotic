class_name MaquinaEstados
extends Node
## Máquina de estados por nós: cada filho é um Estado. O Lutador chama fisica() e ir().

signal mudou(anterior: StringName, novo: StringName)

@export var inicial: Estado

var atual: Estado


func iniciar(lutador: Lutador) -> void:
	for filho in get_children():
		var estado := filho as Estado
		estado.lutador = lutador
		estado.maquina = self
	atual = inicial
	atual.entrar({})


func ir(nome: StringName, dados := {}) -> void:
	var novo := get_node(NodePath(nome)) as Estado
	var anterior := atual.name
	atual.sair()
	atual = novo
	novo.entrar(dados)
	mudou.emit(anterior, nome)


func em(nome: StringName) -> bool:
	return atual != null and atual.name == nome


func fisica(delta: float) -> Vector3:
	return atual.fisica(delta)
