extends Node
## Ponto de entrada (main.tscn): só registra a moldura no Fluxo e dá a partida (ADR-0004).

@onready var _cena_atual: Node = %CenaAtual
@onready var _interface: CanvasLayer = %CamadaInterface
@onready var _pausa: CanvasLayer = %CamadaPausa
@onready var _transicao: CanvasLayer = %CamadaTransicao


func _ready() -> void:
	Fluxo.registrar_moldura(_cena_atual, _interface, _pausa, _transicao)
	Fluxo.iniciar()
