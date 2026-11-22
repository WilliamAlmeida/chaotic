class_name TelegrafoLinha
extends Node3D
## Aviso em faixa no chão (cena telegrafo_linha.tscn): mostra por onde a investida ou o projétil vai passar.
## A faixa clara enche do começo ao fim até o golpe sair.

@onready var _fundo: MeshInstance3D = $Fundo
@onready var _frente: MeshInstance3D = $Frente


func iniciar(direcao: Vector3, comprimento: float, largura: float, cor: Color, duracao: float) -> void:
	direcao.y = 0.0
	if direcao.length() > 0.01:
		rotation.y = atan2(-direcao.x, -direcao.z)
	_fundo.material_override = Efeitos.material(cor, 1.0, 0.5, true)
	_fundo.scale = Vector3(largura, 1.0, comprimento)
	_fundo.position = Vector3(0.0, 0.0, -comprimento / 2.0)
	_frente.material_override = Efeitos.material(cor.lightened(0.15), 2.0, 0.85, true)
	_encher(0.02, largura, comprimento)
	var tw: Tween = create_tween()
	tw.tween_method(_encher.bind(largura, comprimento), 0.02, 1.0, maxf(duracao, 0.05))
	tw.tween_callback(queue_free)


func _encher(fracao: float, largura: float, comprimento: float) -> void:
	_frente.scale = Vector3(largura * 0.8, 1.0, comprimento * fracao)
	_frente.position = Vector3(0.0, 0.01, -comprimento * fracao / 2.0)
