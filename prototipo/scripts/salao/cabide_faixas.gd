class_name CabideFaixas
extends Node3D
## Cabide de faixas da Nara, no Anexo de Treino (gerar_salao.py): nove ganchos e só quatro faixas, uma por povo que restou.
## Depois do final, ela pendura uma sem cor em cada um dos outros cinco.

## Quem muda com a história escuta por este grupo (a CenasSalao chama `atualizar` no fim de uma cena).
const GRUPO: StringName = &"muda_com_a_historia"
const GANCHOS := 9
const POVOS := 4

@onready var _novas: Node3D = $Novas


func _ready() -> void:
	add_to_group(GRUPO)
	atualizar()


func atualizar() -> void:
	_novas.visible = Jogo.estado != null and RegrasCena.acabou(Jogo.estado.cenas_vistas)
