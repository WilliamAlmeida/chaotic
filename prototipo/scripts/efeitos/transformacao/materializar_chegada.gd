class_name MaterializarChegada
extends Node
## O Explorador se materializa ao chegar numa região pelo Portal (pedido de 2026-12-20): o mesmo efeito da entrada
## da luta (TransformacaoLutador, versão rápida: anéis e coluna de luz, o corpo se monta de pixels e a faixa desce
## revelando), no azul digital do Portal (AjustesTransformacao.cor_chegada). Só apresentação: o controle continua
## livre e o efeito segue o Explorador se ele andar.
##
## Chegando pelo Fluxo, segura o primeiro instante (Explorador ainda invisível, anéis acesos) até o fade de entrada
## acabar e só então corre; fora do Fluxo, corre na hora. Headless, simulação ou duração zerada: não roda.

var _efeito: TransformacaoLutador
var _ajustes: AjustesTransformacao
var _decorrido := 0.0
var _correndo := false


## Começa o efeito no `explorador` (filho `Malha` é o boneco) como filho de `pai`; null quando não roda. Com `quando`,
## segura o primeiro instante até esse sinal (a cena de câmera da chegada decide a hora).
static func iniciar(pai: Node, explorador: Node3D, quando := Signal()) -> MaterializarChegada:
	var aj := AjustesTransformacao.padrao()
	if aj.duracao_chegada <= 0.0 or DisplayServer.get_name() == "headless" or Fluxo.em_simulacao():
		return null
	var modelo := explorador.get_node_or_null(^"Malha") as Node3D
	if modelo == null:
		return null
	var m := MaterializarChegada.new()
	m.name = "MaterializarChegada"
	m._ajustes = aj
	pai.add_child(m)
	m._efeito = TransformacaoLutador.criar(explorador, modelo, null, aj.cor_chegada, aj)
	m.add_child(m._efeito)
	m._efeito.aplicar(RegrasTransformacao.estado(0.0, RegrasTransformacao.Modo.RAPIDA, aj))
	if not quando.is_null():
		m._efeito.visible = false
		quando.connect(m._comecar, CONNECT_ONE_SHOT)
	elif Fluxo.etapa != Fluxo.Etapa.OCIOSO:
		Fluxo.cena_trocada.connect(m._comecar.unbind(1), CONNECT_ONE_SHOT)
	else:
		m._comecar()
	return m


## true enquanto o efeito está na tela (capturas e testes).
func ativo() -> bool:
	return _efeito != null and is_instance_valid(_efeito) and _efeito.visible


func _comecar() -> void:
	_correndo = true
	if is_instance_valid(_efeito):
		_efeito.visible = true


func _process(delta: float) -> void:
	if _efeito == null or not is_instance_valid(_efeito):
		return
	if _correndo:
		_decorrido += delta
	var u := RegrasTransformacao.fracao(_decorrido, _ajustes.duracao_chegada, false)
	_efeito.aplicar(RegrasTransformacao.estado(u, RegrasTransformacao.Modo.RAPIDA, _ajustes))
	if u >= 1.0:
		_efeito.finalizar()
		queue_free()
