class_name ControleBoneco
extends Node
## Controle do oponente "boneco que só esquiva" da Sala de Treino: não anda nem ataca; quando o alvo prepara um
## golpe por perto, ou um projétil dele se aproxima, rola para o lado (alternando o lado, sem sorteio).

## Distância (m) em que reage. A Batalha passa AjustesFluxo.raio_reacao_boneco.
var raio_reacao := 7.0

var _lado := 1.0


func _physics_process(_delta: float) -> void:
	var l := get_parent() as Lutador
	if l == null or not l.controles_ativos or l.alvo == null:
		return
	l.direcao_movimento = Vector3.ZERO
	if l.esquiva_recarga > 0.0 or not l.pode_agir():
		return
	if ameaca(l):
		var lateral: Vector3 = l.direcao_plana_para(l.alvo).cross(Vector3.UP) * _lado
		_lado = -_lado
		l.esquivar(lateral)


## true se o alvo prepara um golpe dentro do raio ou um projétil dele está a meio raio.
func ameaca(l: Lutador) -> bool:
	var a: Lutador = l.alvo
	if a.acao_atual() != "" and l.distancia_plana(a) <= raio_reacao:
		return true
	for no: Node in get_tree().get_nodes_in_group(&"projeteis"):
		var p := no as Projetil
		if p != null and p.dono == a and p.global_position.distance_to(l.centro()) <= raio_reacao * 0.5:
			return true
	return false
