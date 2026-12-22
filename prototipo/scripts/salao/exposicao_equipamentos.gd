class_name ExposicaoEquipamentos
extends Node3D
## Placas da exposição de armas do Anexo de Treino (gerar_salao.py; production/planos/salao-polimento.md): uma por
## arma, com o nó chamado "Placa_<id>". As que são cartas de Equipamento da coleção do jogador ficam douradas. As
## armas em si são peças paradas do cenário (ferramentas/gerar_armas.py).

const PREFIXO := "Placa_"
const COR_DO_JOGADOR := Color(1.0, 0.82, 0.36)
const COR_COMUM := Color(0.86, 0.86, 0.94)


func _ready() -> void:
	mostrar(Jogo.estado.colecao.equipamentos if Jogo.estado != null else [] as Array[StringName])


## Doura as placas das cartas `do_jogador`.
func mostrar(do_jogador: Array[StringName]) -> void:
	for id: StringName in ids():
		placa(id).modulate = COR_DO_JOGADOR if do_jogador.has(id) else COR_COMUM


## Ids das armas expostas, na ordem da cena.
func ids() -> Array[StringName]:
	var r: Array[StringName] = []
	for no in get_children():
		r.append(StringName(String(no.name).trim_prefix(PREFIXO)))
	return r


## Placa de uma arma (null se ela não está exposta).
func placa(id: StringName) -> Label3D:
	return get_node_or_null(PREFIXO + String(id)) as Label3D
