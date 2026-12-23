class_name FalasHistoria
extends Node
## Falas do Lume nas histórias das criaturas (design/conteudo/historia-completa.md, seção 6): cada uma toca uma vez por save, com voz, sem
## parar o jogo e sem atropelar a anterior.

const PASTA := "res://dados/falas/historia/"
## O prefixo é do tempo em que só o Bosque tinha história: mudar faria as falas tocarem de novo em saves antigos.
const PREFIXO := "fala_bosque_"
## Segundos entre o começo de uma fala e a próxima.
const RESPIRO := 6.0

var mundo: MundoTeralume

var _fila: Array[StringName] = []
var _t := 0.0


static func criar(p_mundo: MundoTeralume) -> FalasHistoria:
	var f := FalasHistoria.new()
	f.name = "FalasHistoria"
	f.mundo = p_mundo
	p_mundo.add_child(f)
	return f


static func dita(id: StringName) -> bool:
	return Jogo.estado != null and Jogo.estado.cenas_vistas.has(StringName(PREFIXO + id))


## Pede a fala `id`. `urgente` = responde a algo que acabou de acontecer: espera a vez. As outras se perdem se o Lume
## está ocupado, e podem ser pedidas de novo.
func dizer(id: StringName, urgente := false) -> void:
	if dita(id) or _fila.has(id) or (not urgente and (_t > 0.0 or not _fila.is_empty() or not _livre())):
		return
	_fila.append(id)


## Dá a fala por dita sem falar.
static func calar(id: StringName) -> void:
	Jogo.marcar_cena_vista(StringName(PREFIXO + id))


func _process(delta: float) -> void:
	_t = maxf(0.0, _t - delta)
	if _fila.is_empty() or _t > 0.0 or not _livre():
		return
	var id: StringName = _fila.pop_front()
	calar(id)
	_t = RESPIRO
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.dizer_com_voz(load("%s%s.tres" % [PASTA, id]) as FalaCenaDados)


func _livre() -> bool:
	return mundo.ouvinte_lume == null or not mundo.ouvinte_lume.mudo
