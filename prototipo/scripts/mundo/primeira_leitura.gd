class_name PrimeiraLeitura
extends Node
## A primeira criatura lida do jogo (design/conteudo/historia-completa.md, seção 5, item 4): ela para, olha para o Leitor
## e se lembra de quem é. A cor volta, e dali em diante ela não o estranha mais. Acontece uma vez.

const VISTA: StringName = &"primeira_leitura"
const FALA := preload("res://dados/falas/primeira_leitura.tres")
## Quanto (s) ela fica olhando: a carta nova voa pela tela no começo.
const OLHAR := 7.0

var mundo: MundoTeralume


## null = o jogador já leu alguma criatura.
static func criar(p_mundo: MundoTeralume) -> PrimeiraLeitura:
	if Jogo.estado == null or not Jogo.estado.colecao.scans.is_empty() or Jogo.estado.cenas_vistas.has(VISTA):
		return null
	var p := PrimeiraLeitura.new()
	p.name = "PrimeiraLeitura"
	p.mundo = p_mundo
	p_mundo.scan.carta_concluida.connect(p._ao_ler, CONNECT_ONE_SHOT)
	p_mundo.add_child(p)
	return p


func _ao_ler(_s: ScanDados) -> void:
	Jogo.marcar_cena_vista(VISTA)
	var c := mundo.scan.ultima_escaneada
	if is_instance_valid(c):
		c.reconhecer(mundo.explorador, OLHAR)
	# Depois da fala de sempre sobre a carta: esta fica no lugar dela.
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.dizer_com_voz.call_deferred(FALA)
	queue_free()
