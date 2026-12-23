@tool
class_name GlifoBotao
extends Control
## Glifo da tecla ou do botão de uma ação (guia de interface, regra 4): lê o nome no Input Map (NomesBotoes) para o
## dispositivo em uso e desenha um chip no estilo do jogo. No controle, A/B/X/Y são círculos nas cores do Xbox
## (verde, vermelho, azul, amarelo); LB/RB/LT/RT/L3/R3/Start/Back, pílulas chanfradas; no teclado, uma tecla. Mover no
## teclado são as quatro teclas no formato delas (W em cima; A, S e D embaixo) e os analógicos, a alavanca com L ou R e as
## quatro setas em volta (pedido de 2026-12-22): esses dois são mais altos que as outras tags.
## Troca sozinho quando o jogador muda de dispositivo.

const CORES_FACE := {"A": Color("#3fbf4f"), "B": Color("#e0414b"), "X": Color("#3a7fe0"), "Y": Color("#e8b93a")}
const CONTORNO := Color("#10121d")
const FUNDO := Color("#2c3850")
const TEXTO := Color("#f4efe6")
const ACESO := Color("#e8b75a")
## Nomes desenhados como figura: as teclas de mover e as alavancas (com a letra de cada uma).
const TECLAS_MOVER := "W A S D"
const ALAVANCAS := {"analógico esquerdo": "L", "analógico direito": "R"}
## Lado de cada tecla de mover, vão entre elas e diâmetro da alavanca, em relação à altura do chip.
const LADO_TECLA := 0.8
const VAO_TECLA := 0.07
const DIAMETRO_ALAVANCA := 1.45

## Ação do Input Map (ou grupo do NomesBotoes, ex.: &"mover").
@export var acao: StringName = &"expl_interagir":
	set(v):
		acao = v
		_atualizar()
## Força um dispositivo (&"" = o que o jogador está usando).
@export var dispositivo: StringName = &"":
	set(v):
		dispositivo = v
		_atualizar()
## Altura do chip (px).
@export var altura := 30.0:
	set(v):
		altura = v
		_atualizar()

## Largura mínima do chip (px; 0 = só a do texto). A barra de etapas usa para Q/E não ficarem estreitos.
@export var largura_minima := 0.0:
	set(v):
		largura_minima = v
		_atualizar()

var _nome := ""
var _fonte: Font


## Cria um glifo por código.
static func criar(p_acao: StringName, p_altura := 30.0) -> GlifoBotao:
	var g := GlifoBotao.new()
	g.acao = p_acao
	g.altura = p_altura
	return g


## Padrão das tags nos botões (playtest de 2026-12-19), o mesmo em todas as telas:
## - a tag fica dentro do botão, colada à esquerda do texto; o texto fica sempre centralizado; o ícone permanente do
##   botão (Icone.no_botao) fica numa coluna fixa à esquerda, depois da moldura, e a tag nunca passa por cima dele;
## - o botão ganha só a largura mínima para a tag caber ao lado do texto: nada de margem reservada, então uma tag
##   que some (ação sem tecla no teclado) não deixa buraco, e nada se desloca ao trocar de dispositivo ou de foco;
## - por ser filha do botão, a tag é desenhada com ele (uma janela aberta por cima não a esconde).
## Distância (px) da tag ao texto.
const GAP_TEXTO := 10.0


## Tag fixa de `p_acao` no botão: "o que este botão faz com o controle" (B no Voltar, Y no Sugerir...). Com
## `so_controle`, só aparece com o controle (ação sem tecla: no teclado e mouse o jogador clica). Devolve a tag.
static func no_botao(botao: Button, p_acao: StringName, p_altura := 28.0, so_controle := false) -> GlifoBotao:
	var glifo := GlifoBotao.criar(p_acao, p_altura)
	glifo.name = "Glifo"
	botao.add_child(glifo)
	if so_controle:
		var aplicar := func(tipo: StringName) -> void: glifo.visible = tipo == Entrada.CONTROLE
		aplicar.call(Entrada.dispositivo)
		Entrada.ligar_enquanto(botao, aplicar)
	_acompanhar_texto(botao, glifo)
	return glifo


## Tag de Confirmar (A / Enter) que aparece só quando `botao` tem o foco: o A aperta o botão com o foco. Para
## botões de ação soltos (Lutar, Entrar, botões de janela e de menu); grades de itens (cartões, fichas) não usam:
## o foco do cartão já mostra a escolha. Se o botão já tem a tag própria visível (B, Y, X),
## mostra só a dele. Devolve a tag.
static func no_foco(botao: Button, p_altura := 28.0) -> GlifoBotao:
	var glifo := GlifoBotao.criar(&"confirmar", p_altura)
	glifo.name = "GlifoFoco"
	botao.add_child(glifo)
	var mostrar := func(_x: Variant = null) -> void:
		var proprio := botao.get_node_or_null(^"Glifo") as GlifoBotao
		glifo.visible = botao.has_focus() and (proprio == null or not proprio.visible)
	botao.focus_entered.connect(mostrar)
	botao.focus_exited.connect(mostrar)
	Entrada.ligar_enquanto(botao, func(_t: StringName) -> void: mostrar.call_deferred())
	mostrar.call()
	_acompanhar_texto(botao, glifo)
	return glifo


## Mantém `glifo` colado à esquerda do texto de `botao` (texto mudou, botão mudou de tamanho, glifo trocou de
## largura ao mudar de dispositivo) e garante a largura mínima do botão para a tag caber.
static func _acompanhar_texto(botao: Button, glifo: GlifoBotao) -> void:
	var ajustar := func() -> void: GlifoBotao.posicionar_no_texto(botao, glifo)
	botao.resized.connect(ajustar)
	botao.draw.connect(ajustar)
	glifo.minimum_size_changed.connect(ajustar)
	ajustar.call_deferred()


## Põe `glifo` à esquerda do texto de `botao` e, se preciso, aumenta a largura mínima do botão para caber a tag
## sem empurrar o texto (só aumenta, nunca diminui: o layout não oscila).
static func posicionar_no_texto(botao: Button, glifo: Control) -> void:
	if not is_instance_valid(botao) or not is_instance_valid(glifo):
		return
	var fonte := botao.get_theme_font(&"font")
	var tam := botao.get_theme_font_size(&"font_size")
	var texto := fonte.get_string_size(botao.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var caixa := botao.get_theme_stylebox(&"normal")
	var ml := maxf(caixa.content_margin_left, 0.0) if caixa != null else 0.0
	var mr := maxf(caixa.content_margin_right, 0.0) if caixa != null else 0.0
	# A tag não está num contêiner: quando o nome encolhe (de "Esc" para "B" ao trocar de dispositivo), o tamanho
	# antigo ficaria, e o desenho, centrado nele, sairia do lugar. O tamanho acompanha o mínimo.
	var minimo_glifo := glifo.get_combined_minimum_size()
	if not glifo.size.is_equal_approx(minimo_glifo):
		glifo.size = minimo_glifo
	var w := minimo_glifo.x
	# A largura mínima do botão conta a tag mais larga entre os dispositivos: trocar de teclado para controle não
	# alarga o painel.
	var w_reserva := maxf(w, (glifo as GlifoBotao).largura_maxima()) if glifo is GlifoBotao else w
	# Com ícone permanente no botão (Icone.no_botao), a coluna dele fica à esquerda e a tag nunca invade: a largura
	# mínima conta a coluna do ícone dos dois lados (o texto segue centralizado) e a tag para depois dela.
	var reserva := Icone.reserva(botao)
	var minimo := ceilf(texto + 2.0 * (w_reserva + GAP_TEXTO) + ml + mr)
	if reserva > 0.0:
		minimo = maxf(minimo, ceilf(texto + 2.0 * (reserva + w_reserva + GAP_TEXTO)))
	if botao.custom_minimum_size.x < minimo:
		botao.custom_minimum_size.x = minimo
	var x_texto := ml + maxf(0.0, (botao.size.x - ml - mr - texto) * 0.5)
	var pos := Vector2(maxf(maxf(ml * 0.5, reserva), x_texto - GAP_TEXTO - w), (botao.size.y - minimo_glifo.y) * 0.5)
	if not glifo.position.is_equal_approx(pos):
		glifo.position = pos


## Nome mostrado agora (para testes).
func nome() -> String:
	return _nome


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not Engine.is_editor_hint():
		Entrada.dispositivo_mudou.connect(func(_t: StringName) -> void: _atualizar())
	_atualizar()


func _atualizar() -> void:
	if not is_inside_tree():
		return
	var d := dispositivo
	if d == &"":
		d = Entrada.dispositivo if not Engine.is_editor_hint() else Entrada.TECLADO_MOUSE
	_nome = NomesBotoes.nome(acao, d)
	_fonte = Tema.fonte("texto_negrito")
	custom_minimum_size = Vector2(_largura_do_nome(_nome), _altura_do_nome(_nome))
	update_minimum_size()
	queue_redraw()


## Largura do chip para o nome `n` (o atual ou o de outro dispositivo).
func _largura_do_nome(n: String) -> float:
	var largura := altura
	if n == TECLAS_MOVER:
		largura = altura * (LADO_TECLA * 3.0 + VAO_TECLA * 2.0)
	elif ALAVANCAS.has(n):
		largura = altura * DIAMETRO_ALAVANCA
	elif _mouse(n) != 0:
		largura = altura * 0.8
	elif not CORES_FACE.has(n):
		if _fonte == null:
			_fonte = Tema.fonte("texto_negrito")
		largura = maxf(altura, _fonte.get_string_size(_rotulo(n), HORIZONTAL_ALIGNMENT_LEFT, -1, _tamanho()).x
				+ altura * 0.6)
	return maxf(largura, largura_minima)


## Altura da tag para o nome `n`: a do chip, menos nas figuras de mover e dos analógicos.
func _altura_do_nome(n: String) -> float:
	if n == TECLAS_MOVER:
		return ceilf(altura * (LADO_TECLA * 2.0 + VAO_TECLA))
	return ceilf(altura * DIAMETRO_ALAVANCA) if ALAVANCAS.has(n) else altura


## Maior largura do chip entre teclado e controle: quem reserva espaço para a tag usa esta, para o layout não mudar
## ao trocar de dispositivo ("Enter" é mais largo que "A").
func largura_maxima() -> float:
	if dispositivo != &"":
		return _largura_do_nome(NomesBotoes.nome(acao, dispositivo))
	return maxf(_largura_do_nome(NomesBotoes.nome(acao, Entrada.TECLADO_MOUSE)),
			_largura_do_nome(NomesBotoes.nome(acao, Entrada.CONTROLE)))


## -1 = botão esquerdo do mouse, 1 = direito, 2 = roda, 0 = não é mouse.
func _mouse(n := _nome) -> int:
	match n:
		"botão esquerdo":
			return -1
		"botão direito":
			return 1
		"roda do mouse", "botão do meio":
			return 2
	return 0


func _rotulo(nome_tecla := _nome) -> String:
	var n := nome_tecla
	if n.begins_with("botão "):
		n = n.substr(6)
	return n.to_upper() if n.length() <= 3 else n


## Tamanho da fonte: a mesma proporção para toda tag ("Enter", "Esc", "E"), para tags de mesma altura terem o mesmo
## texto (pedido de 2026-12-20: o Esc saía maior que o Enter).
func _tamanho() -> int:
	return int(altura * 0.5)


func _draw() -> void:
	if _nome == "":
		return
	var r := Rect2(Vector2.ZERO, size)
	var c := r.get_center()
	if _mouse() != 0:
		_desenhar_mouse(r)
		return
	if _nome == TECLAS_MOVER:
		_desenhar_teclas_mover(c)
		return
	if ALAVANCAS.has(_nome):
		_desenhar_alavanca(c, String(ALAVANCAS[_nome]))
		return
	if CORES_FACE.has(_nome):
		var raio := altura * 0.5
		draw_circle(c, raio, CONTORNO, true, -1.0, true)
		draw_circle(c, raio - 2.0, CORES_FACE[_nome], true, -1.0, true)
		draw_circle(c + Vector2(0, -raio * 0.18), raio * 0.62, Color(1, 1, 1, 0.12), true, -1.0, true)
	else:
		var s := ConstrutorTema.caixa(FUNDO, CONTORNO, 2, int(altura * 0.25))
		s.border_width_bottom = 4
		draw_style_box(s, r)
	_escrever(_rotulo(), c, _tamanho())


## Escreve `t` centralizado em `c`, com o contorno das tags.
func _escrever(t: String, c: Vector2, tam: int) -> void:
	var w := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := Vector2(c.x - w * 0.5, c.y + tam * 0.36)
	draw_string_outline(_fonte, base, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, CONTORNO)
	draw_string(_fonte, base, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, TEXTO)


## As quatro teclas de mover como no teclado: W em cima; A, S e D embaixo.
func _desenhar_teclas_mover(c: Vector2) -> void:
	var lado := altura * LADO_TECLA
	var passo := lado + altura * VAO_TECLA
	var s := ConstrutorTema.caixa(FUNDO, CONTORNO, 2, int(lado * 0.24))
	s.border_width_bottom = 3
	for tecla: Array in [["W", 0, -0.5], ["A", -1, 0.5], ["S", 0, 0.5], ["D", 1, 0.5]]:
		var meio := c + Vector2(tecla[1], tecla[2]) * passo
		draw_style_box(s, Rect2(meio - Vector2(lado, lado) * 0.5, Vector2(lado, lado)))
		_escrever(tecla[0], meio, int(lado * 0.58))


## Alavanca do controle vista de cima: base escura com as quatro setas acesas e a ponta com a letra.
func _desenhar_alavanca(c: Vector2, letra: String) -> void:
	var raio := altura * DIAMETRO_ALAVANCA * 0.5
	draw_circle(c, raio, CONTORNO, true, -1.0, true)
	draw_circle(c, raio - 2.0, Color("#1b2334"), true, -1.0, true)
	for dir: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var ponta := c + dir * raio * 0.86
		var lado := dir.orthogonal() * raio * 0.17
		draw_colored_polygon(PackedVector2Array([ponta, ponta - dir * raio * 0.19 + lado, ponta - dir * raio * 0.19 - lado]),
				ACESO)
	draw_circle(c, raio * 0.6, CONTORNO, true, -1.0, true)
	draw_circle(c, raio * 0.6 - 2.0, FUNDO, true, -1.0, true)
	draw_circle(c + Vector2(0, -raio * 0.1), raio * 0.4, Color(1, 1, 1, 0.07), true, -1.0, true)
	_escrever(letra, c, int(altura * 0.52))


## Mouse: corpo arredondado com o botão usado aceso em ouro (ou a roda).
func _desenhar_mouse(r: Rect2) -> void:
	var w := altura * 0.62
	var h := altura * 0.92
	var corpo := Rect2(r.get_center() - Vector2(w, h) * 0.5, Vector2(w, h))
	var s := ConstrutorTema.caixa(FUNDO, CONTORNO, 2, int(w * 0.5))
	s.corner_detail = 8
	draw_style_box(s, corpo)
	var meio := corpo.position.x + w * 0.5
	var topo := corpo.position.y
	var lado := _mouse()
	if lado == -1 or lado == 1:
		var x0 := corpo.position.x + 2.0 if lado == -1 else meio
		draw_rect(Rect2(x0, topo + 2.0, w * 0.5 - 2.0, h * 0.42), ACESO)
	draw_line(Vector2(meio, topo + 2.0), Vector2(meio, topo + h * 0.44), CONTORNO, 2.0)
	draw_line(Vector2(corpo.position.x + 2.0, topo + h * 0.44), Vector2(corpo.end.x - 2.0, topo + h * 0.44), CONTORNO, 2.0)
	if lado == 2:
		draw_rect(Rect2(meio - 2.0, topo + h * 0.12, 4.0, h * 0.22), ACESO)
