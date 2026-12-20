class_name SaqueInicial
extends Node
## Saque da mão na abertura da luta (plano v1, H7): quando a mão do jogador é preenchida pela primeira vez
## (Lutador.iniciar_round, durante o banner da iniciativa), as 3 cartas saem do deck no canto inferior esquerdo,
## uma depois da outra, num arco com giro leve, e pousam no lugar delas com um "assentar" (amassa e volta).
## Só apresentação: move os próprios Controls das cartas e devolve os offsets no fim; não muda a mão nem atrasa o
## controle (a iniciativa e o "Equipamentos revelados!" duram bem mais que o saque). Rounds seguintes, trocas de
## carta na luta, simulação e headless: não roda.
##
## Ligação no Hud: `SaqueInicial.criar(self, cartas, deck, centro_do_deck, mao)` em `configurar`; o Hud pergunta
## `segura_pulso()` (a carta pulsa ao pousar, não ao chegar à mão) e `cartas_no_deck()` (o selo do deck).

signal concluido

## Intervalo entre a saída de uma carta e a da seguinte (s).
@export var intervalo := 0.13
## Voo do deck até o lugar da carta (s).
@export var duracao_voo := 0.34
## Pouso: a carta amassa um pouco e volta (s).
@export var duracao_assentar := 0.16
## Quanto o arco sobe acima da linha reta entre o deck e o lugar (px na base 1920x1080).
@export var altura_arco := 170.0
## Giro com que a carta sai do deck (rad); no fim do voo passa um pouco do zero e volta no pouso.
@export var giro_inicial := -0.55
## Escala da carta ao sair do deck (a carta do deck tem 78 px de largura; a da mão, 150).
@export var escala_deck := 0.52
## Multiplica o relógio (capturas usam < 1 para acertar o quadro).
var velocidade := 1.0

var cartas: Array[CartaMao] = []
var mao: MaoCartas
## Deck (o Control que desenha a pilha) e o centro da carta do topo nas coordenadas dele.
var deck: Control
var centro_no_deck := Vector2.ZERO

## -1 = esperando a mão ser preenchida.
var _t := -1.0
var _terminou := false
var _origem := Vector2.ZERO
var _destinos: Array[Vector2] = []
var _offsets: Array[Vector4] = []
var _pivos: Array[Vector2] = []
var _saiu: Array[bool] = []
var _pousou: Array[bool] = []


## Liga o saque no Hud (filho dele). null quando não roda: oponente controlado pela IA (simulação) ou headless.
static func criar(pai: Node, p_cartas: Array[CartaMao], p_deck: Control, p_centro: Vector2, p_mao: MaoCartas,
		e_jogador: bool) -> SaqueInicial:
	if not ligado(e_jogador, DisplayServer.get_name() == "headless"):
		return null
	var anterior := pai.get_node_or_null(^"SaqueInicial")
	if anterior != null:
		anterior.name = "SaqueInicial_antigo"
		anterior.queue_free()
	var s := SaqueInicial.new()
	s.name = "SaqueInicial"
	s.cartas = p_cartas
	s.deck = p_deck
	s.centro_no_deck = p_centro
	s.mao = p_mao
	pai.add_child(s)
	return s


## O saque roda só para o lutador do jogador e com janela (simulação e headless ficam como sempre).
static func ligado(e_jogador: bool, headless: bool) -> bool:
	return e_jogador and not headless


## Ponto do arco: curva quadrática de `a` a `b`, com o meio levantado `altura` px acima da reta.
static func ponto_no_arco(a: Vector2, b: Vector2, altura: float, u: float) -> Vector2:
	var c := (a + b) * 0.5 - Vector2(0.0, altura)
	var k := clampf(u, 0.0, 1.0)
	return a.lerp(c, k).lerp(c.lerp(b, k), k)


## Pose de uma carta `tau` segundos depois da saída dela: {centro, escala, giro, alfa, fase}. fase: 0 no deck
## (escondida), 1 voando, 2 assentando, 3 no lugar.
func pose(tau: float, origem: Vector2, destino: Vector2) -> Dictionary:
	if tau < 0.0:
		return {"centro": origem, "escala": Vector2.ONE * escala_deck, "giro": giro_inicial, "alfa": 0.0, "fase": 0}
	var passa := -giro_inicial * 0.12
	if tau < duracao_voo:
		var u := tau / duracao_voo
		# Sai rápido e chega freando (peso).
		var e := 1.0 - pow(1.0 - u, 2.6)
		return {"centro": ponto_no_arco(origem, destino, altura_arco, e),
			"escala": Vector2.ONE * lerpf(escala_deck, 1.04, e), "giro": lerpf(giro_inicial, passa, e),
			"alfa": clampf(u * 5.0, 0.0, 1.0), "fase": 1}
	var v := (tau - duracao_voo) / duracao_assentar
	if v < 1.0:
		var s := sin(PI * v)
		var base := lerpf(1.04, 1.0, v)
		return {"centro": destino + Vector2(0.0, 7.0 * s), "escala": Vector2(base + 0.05 * s, base - 0.07 * s),
			"giro": lerpf(passa, 0.0, smoothstep(0.0, 1.0, v)), "alfa": 1.0, "fase": 2}
	return {"centro": destino, "escala": Vector2.ONE, "giro": 0.0, "alfa": 1.0, "fase": 3}


## Duração do saque inteiro (s), da saída da primeira carta ao pouso da última.
func duracao_total() -> float:
	return intervalo * maxf(0.0, cartas.size() - 1) + duracao_voo + duracao_assentar


## Enquanto existir (esperando ou voando), quem pulsa a carta é o pouso, não a chegada à mão.
func segura_pulso() -> bool:
	return not _terminou


## Cartas que ainda não saíram do deck (o selo do deck soma estas enquanto o saque roda).
func cartas_no_deck() -> int:
	if _terminou:
		return 0
	if _t < 0.0:
		return cartas.size()
	return _saiu.count(false)


## true depois que a mão foi preenchida e as cartas começaram a sair.
func comecou() -> bool:
	return _t >= 0.0


## Leva o saque para `segundos` depois do começo (capturas).
func ir_para(segundos: float) -> void:
	if _t < 0.0:
		return
	_t = segundos
	_aplicar()


func _process(delta: float) -> void:
	if _terminou:
		return
	if _t < 0.0:
		# Antes da mão ser preenchida os espaços ficam como sempre (moldura vazia).
		if mao == null or not LeituraCarta.mao_iniciada(mao):
			return
		_comecar()
	_t += delta * velocidade
	_aplicar()


func _comecar() -> void:
	_t = 0.0
	_origem = deck.position + Vector2(0.0, deck.size.y) + centro_no_deck if deck != null else Vector2.ZERO
	for c in cartas:
		_offsets.append(Vector4(c.offset_left, c.offset_top, c.offset_right, c.offset_bottom))
		_pivos.append(c.pivot_offset)
		_destinos.append(c.position + c.size * 0.5)
		_saiu.append(false)
		_pousou.append(false)
		c.pivot_offset = c.size * 0.5
		# O Hud apaga a mão fora da luta (self_modulate); a carta voando sai do deck acesa.
		c.self_modulate.a = 1.0


func _aplicar() -> void:
	for i in cartas.size():
		var c := cartas[i]
		var p := pose(_t - intervalo * i, _origem, _destinos[i])
		var fase: int = p["fase"]
		if fase >= 1 and not _saiu[i]:
			_saiu[i] = true
			if Som.tem(&"ui_deck_sai"):
				Som.tocar(&"ui_deck_sai", null, float(i))
		if fase >= 2 and not _pousou[i]:
			_pousou[i] = true
			if c.estado == LeituraCarta.Estado.PRONTA:
				c.pulsar()
		c.z_index = 1 if fase == 1 else 0
		c.position = (p["centro"] as Vector2) - c.size * 0.5
		c.scale = p["escala"]
		c.rotation = p["giro"]
		c.modulate.a = p["alfa"]
	if _t >= duracao_total():
		terminar()


## Põe todas as cartas no lugar delas (offsets originais, sem giro nem escala) e encerra.
func terminar() -> void:
	if _terminou:
		return
	_terminou = true
	_restaurar()
	concluido.emit()
	queue_free()


func _restaurar() -> void:
	for i in mini(cartas.size(), _offsets.size()):
		var c := cartas[i]
		if not is_instance_valid(c):
			continue
		var o := _offsets[i]
		c.offset_left = o.x
		c.offset_top = o.y
		c.offset_right = o.z
		c.offset_bottom = o.w
		c.pivot_offset = _pivos[i]
		c.scale = Vector2.ONE
		c.rotation = 0.0
		c.modulate.a = 1.0
		c.z_index = 0


func _exit_tree() -> void:
	if not _terminou:
		_terminou = true
		_restaurar()
