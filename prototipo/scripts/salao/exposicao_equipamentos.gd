class_name ExposicaoEquipamentos
extends Node3D
## Exposição de armas do Anexo de Treino (gerar_salao.py): `Armas` e `Placas` têm, cada um, um nó por arma com o id
## dela. A arma cuja carta de Equipamento o jogador ainda não tem aparece como holograma (o modelo inteiro, com o
## shader da criatura do projetor da Arena); quando ele ganha a carta, aparece com as cores de verdade e a placa dourada.

const SHADER_HOLOGRAMA: Shader = preload("res://shaders/salao_holograma.gdshader")
const COR_DO_JOGADOR := Color(1.0, 0.82, 0.36)
const COR_COMUM := Color(0.86, 0.86, 0.94)

## Cor do holograma das armas que o jogador não tem.
@export var cor_holograma: Color = Color(0.32, 0.82, 1.0, 1.0)

var _material: ShaderMaterial
## Material de cada peça na cena da arma, para devolver quando ela sai do holograma.
var _originais: Dictionary[GeometryInstance3D, Material] = {}

@onready var _armas: Node3D = $Armas
@onready var _placas: Node3D = $Placas


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER_HOLOGRAMA
	_material.set_shader_parameter(&"cor", cor_holograma)
	for id: StringName in ids():
		for peca in _pecas(id):
			_originais[peca] = peca.material_override
	mostrar(Jogo.estado.colecao.equipamentos if Jogo.estado != null else [] as Array[StringName])


## Mostra de verdade as armas das cartas `do_jogador` e deixa as outras em holograma.
func mostrar(do_jogador: Array[StringName]) -> void:
	for id: StringName in ids():
		var tem := do_jogador.has(id)
		placa(id).modulate = COR_DO_JOGADOR if tem else COR_COMUM
		for peca in _pecas(id):
			peca.material_override = _originais[peca] if tem else _material
			peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tem \
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ids das armas expostas, na ordem da cena.
func ids() -> Array[StringName]:
	var r: Array[StringName] = []
	for no in _placas.get_children():
		r.append(StringName(no.name))
	return r


## Placa de uma arma (null se ela não está exposta).
func placa(id: StringName) -> Label3D:
	return _placas.get_node_or_null(String(id)) as Label3D


## A arma aparece como holograma (false também se ela não está exposta).
func em_holograma(id: StringName) -> bool:
	var pecas := _pecas(id)
	return not pecas.is_empty() and pecas.all(func(p: GeometryInstance3D) -> bool: return p.material_override == _material)


## Peças do modelo de uma arma (malhas soltas e lotes).
func _pecas(id: StringName) -> Array[GeometryInstance3D]:
	var r: Array[GeometryInstance3D] = []
	var arma := _armas.get_node_or_null(String(id))
	if arma != null:
		r.assign(arma.find_children("*", "GeometryInstance3D", true, false))
	return r
