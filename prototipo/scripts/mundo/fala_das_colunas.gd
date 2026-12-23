class_name FalaDasColunas
extends Node
## O Lume conta as colunas da Clareira quando o Leitor passa perto delas (design/conteudo/historia-completa.md, seção 5,
## item 3). Uma vez por save, longe de outra fala ou cena.

const VISTA: StringName = &"fala_nove_colunas"
const FALA := preload("res://dados/falas/nove_colunas.tres")
## Distância (m) de uma coluna e tempo (s) no mundo antes da fala.
const PERTO := 7.5
const ESPERA := 8.0

var mundo: MundoTeralume

var _t := 0.0


## null = já foi dita, ou não há Lume aqui.
static func criar(p_mundo: MundoTeralume) -> FalaDasColunas:
	if Jogo.estado == null or p_mundo.ouvinte_lume == null or Jogo.estado.cenas_vistas.has(VISTA) \
			or p_mundo.get_node_or_null(^"Cenario/Enfeites/Marcos/ColunaClareira1") == null:
		return null
	var f := FalaDasColunas.new()
	f.name = "FalaDasColunas"
	f.mundo = p_mundo
	p_mundo.add_child(f)
	return f


func _process(delta: float) -> void:
	if mundo.ouvinte_lume.mudo or mundo.cenas.com_chegada():
		return
	_t += delta
	if _t < ESPERA or not mundo.cenas.momento_calmo() or not _perto_de_uma():
		return
	Jogo.marcar_cena_vista(VISTA)
	mundo.ouvinte_lume.dizer_com_voz(FALA)
	queue_free()


func _perto_de_uma() -> bool:
	var p := mundo.explorador.global_position
	for i in MarcosTeralume.COLUNAS:
		var c := MarcosTeralume.coluna(i)
		if Vector2(p.x, p.z).distance_to(c) <= PERTO:
			return true
	return false
