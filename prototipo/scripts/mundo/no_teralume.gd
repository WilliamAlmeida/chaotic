class_name NoTeralume
extends Node3D
## Nó da Rede no mundo de Teralume (fluxo-de-cenas.md; mundo-de-teralume.md, "Nós"): o mesmo portal da Saída do
## Salão (anel com redemoinho), menor, com um feixe de luz que se vê de longe. O MundoTeralume acende o Nó quando
## o Explorador chega perto e, com Interagir, volta ao Salão gravando este Nó em Jogo.estado.ultimo_no.
## A frente do portal é +Z local: o Explorador chega na frente dele, olhando para fora.

## Grupo dos Nós do mundo (o som do portal acha os Nós por ele).
const GRUPO: StringName = &"no_portal"

## Id do Nó (central, cinzas, mares, rocha, dunas).
@export var id_no: StringName = &"central"
## Nome mostrado na placa, no aviso e na bússola.
@export var nome := "Portal da Rede"
## Distância (m) da chegada à frente do portal.
@export var distancia_chegada := 6.5

var _portal: EstacaoSalao


func _ready() -> void:
	add_to_group(GRUPO)
	_portal = get_node_or_null(^"Portal") as EstacaoSalao
	if _portal == null:
		return
	var rotulo := _portal.get_node_or_null(^"Rotulo") as Label3D
	if rotulo:
		rotulo.text = nome
	# A luz pontual do portal do Salão dobraria o custo do chão inteiro no renderer Compatibility.
	var luz := _portal.get_node_or_null(^"Luz") as Light3D
	if luz:
		luz.queue_free()


## Acende (Explorador no alcance) ou apaga o anel do portal.
func definir_ativo(valor: bool) -> void:
	if _portal:
		_portal.definir_ativa(valor)


## true com o anel aceso.
func ativo() -> bool:
	return _portal != null and _portal.ativa


## Ponto de chegada: na frente do portal, olhando para fora dele (yaw do Explorador, frente = -Z).
func transformacao_chegada() -> Transform3D:
	var frente := global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var pos := global_position + frente * distancia_chegada
	return Transform3D(Basis(Vector3.UP, atan2(-frente.x, -frente.z)), pos)
