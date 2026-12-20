class_name TransformacaoEntrada
extends Node
## Transformação na entrada da luta (plano de finalização v1, H6): a pessoa de cada lado (o Explorador do jogador,
## a figura do rival) vira dados e a criatura é revelada pela faixa de luz. Só apresentação: não mexe em nada da
## luta, não usa o Sorteio e cabe na espera que já existe (o nome do Local), então o controle é liberado no mesmo
## instante de sempre. A/Enter pula (e encurta essa espera). Treino: versão rápida, sem pessoa e sem câmera.
## Simulação e headless: não roda (os testes de luta não mudam).
##
## Ligação na Batalha: `TransformacaoEntrada.criar(self)` depois de criar os lutadores e
## `await TransformacaoEntrada.esperar_abertura(self, segundos)` no lugar da espera do nome do Local.

signal concluida

const NOME := "Transformacao"

## Multiplica o relógio do efeito (capturas usam < 1 para acertar o quadro).
var velocidade := 1.0
## Duração da sequência (s) e versão (RegrasTransformacao.Modo).
var duracao := 0.0
var modo := RegrasTransformacao.Modo.DESLIGADA
var ajustes: AjustesTransformacao
## true depois que o jogador apertou A/Enter.
var pulada := false

var _t := 0.0
var _lados: Array[TransformacaoLutador] = []
var _camera: CameraTransformacao
var _terminou := false


## Cria e liga a transformação na Batalha (nó filho "Transformacao"). null quando ela não roda nesta luta.
## `aj` = ajustes próprios (testes e capturas); `janela` = espera da abertura (s; padrão: intro_local).
## `reentrada` = versão rápida do começo dos rounds 2 e 3 (troca a transformação anterior, se ainda existir).
static func criar(batalha: Batalha, aj: AjustesTransformacao = null, janela := -1.0,
		reentrada := false) -> TransformacaoEntrada:
	if aj == null:
		aj = AjustesTransformacao.padrao()
	var m := RegrasTransformacao.modo(batalha.config.simulacao, DisplayServer.get_name() == "headless",
			batalha.config.modo_treino, aj, reentrada)
	if janela < 0.0:
		janela = batalha.ajustes.intro_local
	var dur := RegrasTransformacao.duracao(m, aj, janela)
	if m == RegrasTransformacao.Modo.DESLIGADA or dur <= 0.0:
		return null
	var t := TransformacaoEntrada.new()
	t.name = NOME
	t.ajustes = aj
	t.modo = m
	t.duracao = dur
	var rapida := m == RegrasTransformacao.Modo.RAPIDA
	for par: Array in [[batalha.jogador, true], [batalha.inimigo, false]]:
		var l := par[0] as Lutador
		var pessoa: Node3D = null if rapida else PessoaTransformacao.do_lado(par[1], batalha.config.npc)
		var cor := RegrasTransformacao.cor_digital(l.dados.cor if l.dados.cor.s >= 0.15 else l.dados.cor_detalhe, aj)
		t._lados.append(TransformacaoLutador.criar(l, l.get_node_or_null(^"Modelo") as Node3D, pessoa, cor, aj))
	var anterior := batalha.get_node_or_null(NOME)
	if anterior != null:
		anterior.name = NOME + "_antiga"
		anterior.queue_free()
	if not rapida and batalha.camera != null:
		t._camera = CameraTransformacao.new()
		t._camera.name = "CameraTransformacao"
		t._camera.alvo = batalha.jogador
		t._camera.camera_jogo = batalha.camera.camera
		t._camera.ajustes = aj
	batalha.add_child(t)
	return t


## Reentrada rápida no começo dos rounds 2 e 3 (cabe na espera da iniciativa; não atrasa o controle).
static func reentrar(batalha: Batalha) -> TransformacaoEntrada:
	return criar(batalha, null, batalha.ajustes.intro_iniciativa, true)


## Espera `segundos` no relógio da física (como Batalha._esperar), mas termina antes se a transformação foi pulada.
## Sem transformação é exatamente a espera de sempre.
static func esperar_abertura(batalha: Node, segundos: float) -> void:
	var timer := batalha.get_tree().create_timer(segundos, false, true)
	var t := batalha.get_node_or_null(NOME) as TransformacaoEntrada
	if t == null:
		await timer.timeout
		return
	var arvore := batalha.get_tree()
	while not RegrasTransformacao.espera_acabou(timer.time_left, is_instance_valid(t) and t.pulada):
		await arvore.physics_frame
		# A luta saiu da árvore no meio da abertura (saiu pela Pausa): ninguém mais espera.
		if not is_instance_valid(batalha) or not batalha.is_inside_tree():
			return


func _ready() -> void:
	for lado in _lados:
		add_child(lado)
	if _camera != null:
		add_child(_camera)
		_camera.make_current()
	var batalha := get_parent() as Batalha
	if batalha != null:
		batalha.round_iniciado.connect(func(_n: int, _r: bool) -> void: terminar(), CONNECT_ONE_SHOT)
	Som.tocar(&"luta_transformacao_rapida" if modo == RegrasTransformacao.Modo.RAPIDA else &"luta_transformacao")
	_aplicar()


func _process(delta: float) -> void:
	if _terminou:
		return
	_t += delta * velocidade
	_aplicar()


func _input(event: InputEvent) -> void:
	if _terminou or not event.is_action_pressed(&"ui_accept"):
		return
	if RegrasTransformacao.pode_pular(_t, ajustes, _terminou):
		pulada = true
		terminar()


## Fração atual da sequência (0 a 1).
func fracao() -> float:
	return RegrasTransformacao.fracao(_t, duracao, pulada)


## Põe a sequência num instante (s) e mostra (capturas e testes).
func ir_para(segundos: float) -> void:
	_t = segundos
	_aplicar()


## Os lados (jogador, rival) — testes e capturas.
func lados() -> Array[TransformacaoLutador]:
	return _lados


## Leva ao fim: criaturas como sempre, pessoas apagadas, câmera da luta de volta. Pode ser chamado mais de uma vez.
func terminar() -> void:
	if _terminou:
		return
	_terminou = true
	for lado in _lados:
		if is_instance_valid(lado):
			lado.finalizar()
	if _camera != null and is_instance_valid(_camera):
		_camera.devolver()
		_camera.queue_free()
	set_process(false)
	set_process_input(false)
	concluida.emit()


func _exit_tree() -> void:
	terminar()


func _aplicar() -> void:
	var u := fracao()
	var e := RegrasTransformacao.estado(u, modo, ajustes)
	for lado in _lados:
		lado.aplicar(e)
	if _camera != null:
		_camera.aplicar(float(e["camera"]))
	if bool(e["concluida"]):
		terminar()
