class_name EncontroSalao
extends Node
## Conversa de um rival no Salão antes do primeiro desafio (RegrasCena.antes_da_luta): o Novato se apresenta e a Campeã
## conta o que viu. As falas vêm da cena. Uma vez por save; quem já o venceu não vê.

## A conversa acabou e a câmera voltou; `completa` = false quando o jogador saiu antes (não quer lutar agora).
signal acabou(npc: NpcDados, completa: bool)

## Resposta do Leitor na última fala.
const TEXTO_FIM := "Vamos lá!"
const TEXTO_FIM_ULTIMA := "Eu vim"

var salao: Salao
var diretor: DiretorCena

var _completa := false


static func criar(p_salao: Salao) -> EncontroSalao:
	var e := EncontroSalao.new()
	e.name = "EncontroSalao"
	e.salao = p_salao
	p_salao.add_child(e)
	return e


## Começa o encontro com `npc`, se há um para ver. true = começou (ou está acontecendo): o desafio espera o `acabou`.
func tentar(npc: NpcDados) -> bool:
	if is_instance_valid(diretor):
		return true
	if Jogo.estado == null:
		return false
	var cena := CenaDados.do_id(RegrasCena.antes_da_luta(npc, Jogo.estado.npcs_vencidos, Jogo.estado.cenas_vistas))
	if not RegrasCena.deve_tocar(cena, Jogo.estado.cenas_vistas, OuvinteCenas.sem_tela_em(salao)):
		return false
	cena = cena.para(Jogo.estado.cenas_vistas)
	var base := salao.bases_rivais.base(npc)
	var falas := PackedStringArray()
	for p in cena.planos:
		falas.append(p.fala.texto)
	var conversa := salao.abrir_conversa(npc, falas, TEXTO_FIM_ULTIMA if cena.id == RegrasCena.ULTIMA_LUTA else TEXTO_FIM) if base != null else null
	if conversa == null:
		return false
	var e := salao.explorador
	e.rotation.y = OuvinteCenas.rumo(e.global_position, base.global_position)
	_completa = false
	conversa.terminada.connect(func(_n: NpcDados, completa: bool) -> void: _completa = completa)
	var lume := salao.cenas.lume
	if lume != null:
		lume.ir_ao_palco(e.global_transform * OuvinteCenas.PALCO_ENCONTRO, base.global_position)
	var palco := PalcoSalao.do_salao(salao, lume)
	diretor = DiretorCena.acompanhar(palco, cena, _alvos(base), conversa)
	diretor.terminada.connect(_ao_terminar.bind(npc, cena), CONNECT_ONE_SHOT)
	return true


func _ao_terminar(_c: bool, npc: NpcDados, cena: CenaDados) -> void:
	diretor = null
	if Jogo.marcar_cena_vista(cena.id) and Fluxo.cena() == salao:
		Fluxo.autosalvar(&"cena")
	acabou.emit(npc, _completa)


func _alvos(base: BaseRival) -> Dictionary:
	var e := salao.explorador
	var rival := func() -> Array: return [base.figura.global_position,
		OuvinteCenas.rumo(base.global_position, e.global_position)]
	var nucleo := salao.nucleo()
	return {
		&"marco": func() -> Array: return [Vector3(nucleo.global_position.x, 0.0, nucleo.global_position.z), PI],
		&"jogador": func() -> Array: return [e.global_position, e.global_rotation.y],
		&"rival": rival,
		&"dupla": func() -> Array: return [(base.global_position + e.global_position) * 0.5,
			OuvinteCenas.rumo(base.global_position, e.global_position)],
	}
