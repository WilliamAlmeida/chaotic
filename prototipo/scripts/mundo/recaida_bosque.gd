class_name RecaidaBosque
extends Node
## Criatura do Bosque que esqueceu de novo (RegrasRecaida): perde a cor e vaga sem notar ninguém. Lida outra vez, volta
## a ser o que era. O Lume fala ao vê-la e quando ela lembra. Só existe enquanto a recaída está pendente.

const FALA_VER := preload("res://dados/falas/recaida_ver.tres")
const FALA_LEMBRAR := preload("res://dados/falas/recaida_lembrar.tres")
## Distância (m) em que o Lume a reconhece.
const PERTO := 16.0

var mundo: MundoTeralume
var criatura: Criatura

var _viu := false


## Cria a recaída no mundo, se é hora dela e a criatura mora aqui (null = não).
static func criar(p_mundo: MundoTeralume) -> RecaidaBosque:
	if not RegrasRecaida.pendente_estado(Jogo.estado):
		return null
	var c := p_mundo.criaturas.get_node_or_null(RegrasRecaida.no(RegrasRecaida.especie(Jogo.estado.colecao.scans))) as Criatura
	if c == null:
		return null
	var r := RecaidaBosque.new()
	r.name = "RecaidaBosque"
	r.mundo = p_mundo
	r.criatura = c
	c.perder()
	p_mundo.scan.carta_concluida.connect(r._ao_ler)
	p_mundo.add_child(r)
	return r


func _process(_delta: float) -> void:
	if _viu or not is_instance_valid(criatura):
		return
	if criatura.global_position.distance_to(mundo.explorador.global_position) <= PERTO and _falar(FALA_VER):
		_viu = true


func _ao_ler(_s: ScanDados) -> void:
	if mundo.scan.ultima_escaneada != criatura:
		return
	set_process(false)
	criatura.lembrar()
	criatura.olhar_para(mundo.explorador.global_position)
	Jogo.marcar_cena_vista(RegrasRecaida.VISTA)
	if Fluxo.cena() == mundo:
		Fluxo.autosalvar(&"cena")
	_falar(FALA_LEMBRAR)
	mundo.atualizar_bussola()
	queue_free()


## false = agora não dá (cena de câmera tocando).
func _falar(fala: FalaCenaDados) -> bool:
	if mundo.ouvinte_lume == null:
		return true
	if mundo.ouvinte_lume.mudo:
		return false
	mundo.ouvinte_lume.dizer_com_voz(fala)
	return true
