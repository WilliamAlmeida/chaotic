class_name MapaDestinos
extends Control
## Tela "Para onde?" (fluxo-de-cenas.md, regra 5a; production/planos/tela-para-onde.md): ao sair do Salão com 2+
## destinos liberados, o jogador escolhe a região e chega no Portal dela. É a mesa do Observatório vista de perto: o
## portal no meio e uma ilha 3D por região em volta (RodaIlhas), com as placas (PlacasIlhas) e o painel da escolhida
## (PainelDestino). Pedido do William de 2026-12-22, no lugar da fila de cartões: região nova = mais uma ilha.
## - Controle e teclado: o direcional vai para a ilha naquela direção, LB/RB passam uma a uma, A viaja, B volta.
## - Mouse: passar por uma ilha (ou pela placa) escolhe, clicar viaja. Com a roda girando, o primeiro clique traz a ilha
##   e o segundo viaja (escolher ao passar faria a roda correr debaixo do mouse); a rolagem passa uma a uma.
## As travadas também podem ser escolhidas, para ler como liberar.

## Escolheu uma região liberada.
signal escolhido(regiao: StringName)
## Voltou ao Salão sem viajar.
signal fechar_pedido()

## Ordem das ilhas na roda: a primeira no fundo (norte), no sentido horário.
const ORDEM: Array[StringName] = [&"cinzas", &"dunas", &"mares", &"bosque", &"rocha"]
## Quanto o analógico precisa sair do centro para andar, e voltar para poder andar de novo.
const ANALOGICO_ANDA := 0.6
const ANALOGICO_SOLTA := 0.35

## Regiões liberadas (Jogo.estado.destinos_liberados) e a de origem (de onde se entrou no Salão).
var liberados: Array[StringName] = []
var origem: StringName = RegrasViagem.INICIAL
## Índice da ilha escolhida (em ORDEM).
var destaque := 0:
	set(v):
		destaque = clampi(v, 0, ORDEM.size() - 1)
		_atualizar()
## Período e clima de cada região (do relógio do mundo; os testes passam à mão).
var periodo: StringName = RegrasTempo.DIA
var climas := {}
## Cartas da coleção (para "x de y espécies").
var scans: Array[ScanDados] = []
## false = não lê o mouse (testes e capturas).
var usar_entrada := true

var _analogico_preso := false

@onready var _roda: RodaIlhas = %Roda
@onready var _placas: PlacasIlhas = %Placas
@onready var _painel: PainelDestino = %Destino
@onready var _viajar: Button = %Viajar
@onready var _voltar: Button = %Voltar


## Mostra a tela: liberados, origem e o relógio (null = dia limpo).
func mostrar(p_liberados: Array[StringName], p_origem: StringName, relogio: RelogioMundo = null,
		p_scans: Array[ScanDados] = []) -> void:
	liberados = p_liberados.duplicate()
	origem = p_origem if RegrasViagem.e_regiao(p_origem) else RegrasViagem.INICIAL
	scans = p_scans
	periodo = relogio.periodo() if relogio != null else RegrasTempo.DIA
	climas.clear()
	for id: StringName in ORDEM:
		climas[id] = relogio.clima(id) if relogio != null else RegrasTempo.LIMPO
	destaque = ORDEM.find(origem)
	_montar_ilhas()


## true se a região pode ser escolhida agora.
func liberada(id: StringName) -> bool:
	return RegrasViagem.destinos(liberados, origem).has(id)


## Região da ilha escolhida.
func regiao_destacada() -> StringName:
	return ORDEM[destaque]


## Passa `passo` ilhas na ordem da roda (dá a volta).
func mover(passo: int) -> void:
	_escolher(posmod(destaque + passo, ORDEM.size()))


## Vai para a ilha que está na direção `dir` da tela (não faz nada se não há).
func mover_para(dir: Vector2) -> void:
	var i := _roda.vizinha(destaque, dir)
	if i >= 0:
		_escolher(i)


## Viaja para a região escolhida (se liberada; senão, som de erro).
func confirmar() -> void:
	var id := regiao_destacada()
	if not liberada(id):
		Som.tocar(&"ui_erro")
		return
	escolhido.emit(id)


func cancelar() -> void:
	fechar_pedido.emit()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_placas.roda = _roda
	# Botões do kit com a tag dentro (padrão das tags): A/Enter no Viajar, B/Esc no Ficar no Salão. Sem foco: o
	# controle anda entre as ilhas e o A/B valem para a tela toda.
	GlifoBotao.no_botao(_viajar, &"confirmar")
	GlifoBotao.no_botao(_voltar, &"voltar")
	_viajar.pressed.connect(confirmar)
	_voltar.pressed.connect(cancelar)
	(%Visao as SubViewport).msaa_3d = get_viewport().msaa_3d
	_montar_ilhas()


## A tela cobre tudo: enquanto ela está aberta, o Salão atrás não é desenhado.
func _enter_tree() -> void:
	get_viewport().disable_3d = true


func _exit_tree() -> void:
	get_viewport().disable_3d = false


## Botão Viajar (testes).
func botao_viajar() -> Button:
	return _viajar


## Botão Ficar no Salão (testes).
func botao_voltar() -> Button:
	return _voltar


## Painel da região escolhida (testes).
func painel() -> PainelDestino:
	return _painel


func _escolher(i: int) -> void:
	if i == destaque:
		return
	destaque = i
	Som.tocar(&"ui_foco")


func _montar_ilhas() -> void:
	if not is_node_ready():
		return
	var cenas: Array[PackedScene] = []
	var cores: Array[Color] = []
	var livres: Array[bool] = []
	_placas.itens.clear()
	for id: StringName in ORDEM:
		var regiao := Dados.regiao(id)
		cenas.append(regiao.ilha)
		cores.append(regiao.cor_destaque)
		livres.append(liberada(id))
		_placas.itens.append({"nome": Jogo.nome_da_regiao(id), "cor": regiao.cor_destaque, "livre": liberada(id), "origem": id == origem})
	_roda.montar(cenas, cores, livres)
	_atualizar()


func _atualizar() -> void:
	if not is_node_ready():
		return
	var id := regiao_destacada()
	_roda.escolher(destaque)
	_placas.escolhida = destaque
	_painel.mostrar(id, liberada(id), periodo, climas.get(id, RegrasTempo.LIMPO), scans)
	_viajar.disabled = not liberada(id)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		_entrada_analogico(event)
	elif event.is_action_pressed(&"interface_montagem_ant"):
		_tratar(mover.bind(-1))
	elif event.is_action_pressed(&"interface_montagem_prox"):
		_tratar(mover.bind(1))
	elif event.is_action_pressed(&"ui_accept"):
		_tratar(confirmar)
	elif event.is_action_pressed(&"ui_cancel"):
		_tratar(cancelar)
	else:
		for par: Array in [[&"ui_left", Vector2.LEFT], [&"ui_right", Vector2.RIGHT], [&"ui_up", Vector2.UP],
				[&"ui_down", Vector2.DOWN]]:
			if event.is_action_pressed(par[0]):
				_tratar(mover_para.bind(par[1]))
				return


func _tratar(acao: Callable) -> void:
	get_viewport().set_input_as_handled()
	acao.call()


## O analógico manda um evento a cada tremida: anda uma ilha por empurrão e só de novo depois de voltar ao centro.
func _entrada_analogico(event: InputEvent) -> void:
	var v := Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	if v.length() < ANALOGICO_SOLTA:
		_analogico_preso = false
	elif v.length() >= ANALOGICO_ANDA and not _analogico_preso and event.is_action_type():
		_analogico_preso = true
		var dir := Vector2(signf(v.x), 0.0) if absf(v.x) >= absf(v.y) else Vector2(0.0, signf(v.y))
		_tratar(mover_para.bind(dir))


func _gui_input(event: InputEvent) -> void:
	if not usar_entrada:
		return
	if event is InputEventMouseMotion:
		apontar((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				clicar((event as InputEventMouseButton).position)
			MOUSE_BUTTON_WHEEL_UP:
				mover(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				mover(1)


## Mouse em `p`: a mãozinha aparece sobre as ilhas e, com a roda parada, passar já escolhe.
func apontar(p: Vector2) -> void:
	var i := _ilha_no_ponto(p)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if i >= 0 else Control.CURSOR_ARROW
	if i >= 0 and not _roda.girando():
		_escolher(i)


## Clique em `p`: na ilha já escolhida, viaja; em outra, escolhe (e viaja, se a roda está parada).
func clicar(p: Vector2) -> void:
	var i := _ilha_no_ponto(p)
	if i < 0:
		return
	var ja_escolhida := i == destaque
	_escolher(i)
	if ja_escolhida or not _roda.girando():
		confirmar()


func _ilha_no_ponto(p: Vector2) -> int:
	var i := _placas.placa_em(p)
	return i if i >= 0 else _roda.ilha_em(p)
