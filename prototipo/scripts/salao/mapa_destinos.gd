class_name MapaDestinos
extends Control
## Mapa "Para onde?" (fluxo-de-cenas.md, regra 5a; plano de regiões, E3, 2026-12-13): ao sair do Salão com 2+
## destinos liberados, o jogador escolhe a região e chega no Portal dela. Direção escolhida pelo William
## (docs/gui-conceito/mapa-para-onde-conceitos.jpg): a fila de cartões de destino (conceito 2), com o mapinha das
## regiões para mostrar onde cada uma fica e o cartão escolhido levantado com a borda dourada.
## - Cartão liberado: foto da região (a arena dela), nome, período e clima de agora, "x de y espécies" e a pista de
##   horário. Fechado: foto apagada, cadeado e "Escaneie uma criatura aqui para viajar direto".
## - Controle: D-pad/analógico ou LB/RB andam entre os cartões, A viaja, B volta ao Salão. Mouse: passar e clicar.
## Layout fixo (guia de interface, "Layout estável"): os cartões não mudam de tamanho nem de lugar.

## Escolheu uma região liberada.
signal escolhido(regiao: StringName)
## Voltou ao Salão sem viajar.
signal fechar_pedido()

## Ordem dos cartões, de Oeste a Leste (o Bosque no meio): Rocha, Cinzas, Bosque, Marés, Dunas.
const ORDEM: Array[StringName] = [&"rocha", &"cinzas", &"bosque", &"mares", &"dunas"]
const CARTAO := Vector2(300, 500)
const ESPACO := 26.0
const ALTURA_FOTO := 210.0
const SOBE_DESTAQUE := 18.0
## Posição do mapinha no mapa (direção de cada região a partir do Bosque, em unidades do raio).
const MAPINHA := {&"bosque": Vector2.ZERO, &"cinzas": Vector2(0, -1), &"mares": Vector2(0, 1), &"rocha": Vector2(-1, 0),
	&"dunas": Vector2(1, 0)}

## Regiões liberadas (Jogo.estado.destinos_liberados) e a de origem (de onde se entrou no Salão).
var liberados: Array[StringName] = []
var origem: StringName = RegrasViagem.INICIAL
## Índice do cartão em destaque (em ORDEM). Trocar atualiza o botão Viajar e redesenha.
var destaque := 0:
	set(v):
		destaque = v
		_atualizar()
## Período e clima de cada região (do relógio do mundo; os testes passam à mão).
var periodo: StringName = RegrasTempo.DIA
var climas := {}
## Cartas da coleção (para "x de y espécies").
var scans: Array[ScanDados] = []
## false = não lê o mouse (testes).
var usar_entrada := true

var _fontes := {}
## Área onde os cartões e o mapinha são desenhados (dentro do painel dourado).
@onready var _area: Control = %Cartoes
@onready var _viajar: Button = %Viajar
@onready var _voltar: Button = %Voltar
## Onde os desenhos vão (a área dos cartões).
var _ci: CanvasItem


## Mostra o mapa: liberados, origem e o relógio (null = dia limpo).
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


## true se a região pode ser escolhida agora.
func liberada(id: StringName) -> bool:
	return RegrasViagem.destinos(liberados, origem).has(id)


## Região do cartão em destaque.
func regiao_destacada() -> StringName:
	return ORDEM[clampi(destaque, 0, ORDEM.size() - 1)]


## Anda `passo` cartões (as pontas dão a volta). Os fechados também recebem destaque, para ler como liberar.
func mover(passo: int) -> void:
	destaque = posmod(destaque + passo, ORDEM.size())
	Som.tocar(&"ui_foco")


## Viaja para a região em destaque (se liberada; senão, som de erro).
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
	for nome: String in ["titulo", "texto", "texto_negrito", "numero"]:
		_fontes[nome] = Tema.fonte(nome)
	_ci = _area
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_area.draw.connect(_desenhar_area)
	_area.gui_input.connect(_entrada_area)
	# Botões do kit com a tag dentro (padrão das tags): A/Enter no Viajar, B/Esc no Ficar no Salão. Sem foco: o
	# controle anda entre os cartões e o A/B valem para a tela toda.
	GlifoBotao.no_botao(_viajar, &"confirmar")
	GlifoBotao.no_botao(_voltar, &"voltar")
	_viajar.pressed.connect(confirmar)
	_voltar.pressed.connect(cancelar)
	_atualizar()


## Botão Viajar (testes).
func botao_viajar() -> Button:
	return _viajar


## Botão Ficar no Salão (testes).
func botao_voltar() -> Button:
	return _voltar


func _atualizar() -> void:
	if _viajar != null:
		_viajar.disabled = not liberada(regiao_destacada())
	queue_redraw()
	if _area != null:
		_area.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"interface_montagem_ant"):
		get_viewport().set_input_as_handled()
		mover(-1)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"interface_montagem_prox"):
		get_viewport().set_input_as_handled()
		mover(1)
	elif event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		confirmar()
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		cancelar()


func _entrada_area(event: InputEvent) -> void:
	if not usar_entrada:
		return
	if event is InputEventMouseMotion:
		var i := _cartao_em((event as InputEventMouseMotion).position)
		if i >= 0 and i != destaque:
			destaque = i
			Som.tocar(&"ui_foco")
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var i := _cartao_em((event as InputEventMouseButton).position)
		if i >= 0:
			destaque = i
			confirmar()


## Retângulo do cartão `i` na área dos cartões (sem a subida do destaque).
func retangulo(i: int) -> Rect2:
	var largura := _area.size.x if _area != null else size.x
	var total := ORDEM.size() * CARTAO.x + (ORDEM.size() - 1) * ESPACO
	return Rect2(Vector2(largura * 0.5 - total * 0.5 + i * (CARTAO.x + ESPACO), _y_cartoes()), CARTAO)


## Cartões encostados embaixo da área (o mapinha fica em cima, à direita).
func _y_cartoes() -> float:
	var altura := _area.size.y if _area != null else size.y
	return maxf(SOBE_DESTAQUE + 4.0, altura - CARTAO.y - 6.0)


func _cartao_em(p: Vector2) -> int:
	for i: int in ORDEM.size():
		if retangulo(i).has_point(p):
			return i
	return -1


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Tema.CARVAO, 0.96))


func _desenhar_area() -> void:
	var r0 := retangulo(ORDEM.size() - 1)
	_desenhar_mapinha(Vector2(r0.end.x - 96.0, maxf(92.0, (_y_cartoes() - SOBE_DESTAQUE) * 0.5)), 38.0)
	for i: int in ORDEM.size():
		if i != destaque:
			_desenhar_cartao(i, false)
	_desenhar_cartao(destaque, true)


func _desenhar_cartao(i: int, escolhido_agora: bool) -> void:
	var id := ORDEM[i]
	var r := retangulo(i)
	if escolhido_agora:
		r.position.y -= SOBE_DESTAQUE
	var aberta := liberada(id)
	var b := Dados.regiao(id)
	var cor_regiao := b.cor_destaque if b != null else Tema.OURO
	var escura := cor_regiao.darkened(0.78) if aberta else Tema.CARVAO
	_ci.draw_style_box(Tema.caixa(escura.lerp(cor_regiao, 0.12) if escolhido_agora and aberta else escura, Color(0, 0, 0, 0),
			0, 8), r)
	# Foto da região (a arena dela); fechada, apagada.
	var foto := Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, ALTURA_FOTO))
	var loc := Dados.local(RegrasViagem.LOCAIS.get(id, &""))
	var tex := ArteLocal.textura(loc) if loc != null else null
	if tex != null:
		ArteLocal.cobrir(_ci, foto, tex)
	elif b != null:
		Tema.gradiente(_ci, foto, b.ceu_topo, b.cor_chao)
	if not aberta:
		_ci.draw_rect(foto, Color(0.05, 0.06, 0.08, 0.72))
		_cadeado(foto.get_center(), 30.0)
	_ci.draw_rect(Rect2(foto.position + Vector2(0, foto.size.y - 4), Vector2(foto.size.x, 4)), Color(cor_regiao, 0.9))
	# Nome em até 2 linhas e "você veio daqui": linhas de altura fixa (layout estável).
	var x := r.position.x + 20.0
	var y := foto.end.y + 38.0
	var nome := b.nome if b != null else String(id)
	Icone.desenhar(_ci, StringName("regiao_%s" % id), Vector2(x + 14.0, y - 8.0), 30.0,
			&"normal" if aberta else &"desativado")
	_linhas(Vector2(x + 38.0, y), nome, 24, Tema.OURO_CLARO if aberta else Tema.TEXTO_SUAVE, r.size.x - 78.0, 2,
			_fontes["titulo"])
	if id == origem:
		Tema.texto(_ci, _fontes["texto_negrito"], Vector2(x, y + 60), "Você veio daqui", 17, Color(Tema.OURO, 0.9))
	y += 100.0
	if aberta:
		var clima: StringName = climas.get(id, RegrasTempo.LIMPO)
		IconesTempo.periodo(_ci, Vector2(x + 14, y - 7), 12.0, periodo)
		IconesTempo.clima(_ci, Vector2(x + 46, y - 7), 12.0, clima)
		Tema.texto(_ci, _fontes["texto"], Vector2(x + 66, y), "%s · %s" % [RegrasTempo.NOMES_PERIODO.get(periodo, ""),
				RegrasTempo.NOMES_CLIMA.get(clima, "")], 19, Tema.TEXTO, r.size.x - 106.0)
		var total: int = (RegrasViagem.ESPECIES.get(id, []) as Array).size()
		var vistas := RegrasViagem.especies_escaneadas(id, scans)
		Tema.texto(_ci, _fontes["numero"], Vector2(x, y + 40), "%d de %d espécies" % [vistas, total], 24,
				Tema.TEXTO, r.size.x - 40.0)
		var pista := RegrasViagem.pista_horario(id, periodo, clima)
		_linhas(Vector2(x, y + 76), pista, 17, Tema.TEXTO_SUAVE, r.size.x - 40.0, 3)
	else:
		_linhas(Vector2(x, y), "Escaneie uma criatura aqui para viajar direto", 19, Tema.TEXTO_SUAVE, r.size.x - 40.0, 3)
	# Borda na cor da região; o cartão em destaque ganha o foco ciano com brilho (regra 3 do guia, como no Bestiário).
	var borda := Color(cor_regiao, 0.6 if aberta else 0.3)
	var largura := 2
	if escolhido_agora:
		borda = ConstrutorTema.CIANO
		largura = 4
	_ci.draw_style_box(Tema.caixa(Color(0, 0, 0, 0), borda, largura, 8,
			Color(ConstrutorTema.CIANO, 0.45) if escolhido_agora else Color(0, 0, 0, 0), 6 if escolhido_agora else 0,
			false), r)


## Mapinha: o Bosque no centro e as quatro regiões em volta; liberadas na cor delas, fechadas apagadas; a escolhida
## com contorno dourado e a de origem com um ponto.
func _desenhar_mapinha(c: Vector2, raio: float) -> void:
	_ci.draw_circle(c, raio * 2.1, Color(Tema.PAINEL, 0.9))
	_ci.draw_arc(c, raio * 2.1, 0.0, TAU, 64, Color(Tema.OURO, 0.4), 2.0, true)
	for id: StringName in MAPINHA:
		var p: Vector2 = c + (MAPINHA[id] as Vector2) * raio * 1.25
		var b := Dados.regiao(id)
		var cor := (b.cor_destaque if b != null else Tema.TEXTO) if liberada(id) else Color(Tema.TEXTO_SUAVE, 0.3)
		var r := raio * (0.55 if id == &"bosque" else 0.48)
		_ci.draw_circle(p, r, Color(cor, 0.85))
		if id == regiao_destacada():
			_ci.draw_arc(p, r + 4.0, 0.0, TAU, 40, Tema.OURO, 3.0, true)
		if id == origem:
			_ci.draw_circle(p, 5.0, Tema.TEXTO)
		if not liberada(id):
			_cadeado(p, r * 0.5)
	_texto_centro(_fontes["texto_negrito"], c + Vector2(0, -raio * 2.1 - 14.0), "N", 16, Tema.TEXTO_SUAVE)


func _cadeado(c: Vector2, t: float) -> void:
	_ci.draw_arc(c + Vector2(0, -t * 0.15), t * 0.38, PI, TAU, 16, Tema.TEXTO_SUAVE, maxf(2.0, t * 0.12), true)
	_ci.draw_rect(Rect2(c + Vector2(-t * 0.5, -t * 0.12), Vector2(t, t * 0.75)), Tema.TEXTO_SUAVE)


func _texto_centro(f: Font, c: Vector2, t: String, tamanho: int, cor: Color) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	_ci.draw_string(f, Vector2(c.x - w * 0.5, c.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


## Texto quebrado em até `max_linhas` linhas de largura `largura` (a última com reticências se sobrar).
func _linhas(p: Vector2, t: String, tamanho: int, cor: Color, largura: float, max_linhas: int, fonte: Font = null) -> void:
	if t == "":
		return
	var f: Font = fonte if fonte != null else _fontes["texto"]
	var linhas: PackedStringArray = []
	var atual := ""
	for palavra: String in t.split(" "):
		var tentativa := palavra if atual == "" else atual + " " + palavra
		if f.get_string_size(tentativa, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura and atual != "":
			linhas.append(atual)
			atual = palavra
		else:
			atual = tentativa
	linhas.append(atual)
	if linhas.size() > max_linhas:
		var resto := " ".join(linhas.slice(max_linhas - 1))
		linhas = linhas.slice(0, max_linhas - 1)
		linhas.append(Tema.reticencias(f, resto, tamanho, largura))
	for k: int in linhas.size():
		Tema.texto(_ci, f, p + Vector2(0, k * (tamanho + 6)), linhas[k], tamanho, cor, largura)
