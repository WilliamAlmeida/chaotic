@tool
class_name GlifoBotao
extends Control
## Glifo da tecla ou do botão de uma ação (guia de interface, regra 4): lê o nome no Input Map (NomesBotoes) para o
## dispositivo em uso e desenha um chip no estilo do jogo. No controle, A/B/X/Y são círculos nas cores do Xbox
## (verde, vermelho, azul, amarelo); LB/RB/LT/RT/L3/R3/Start/Back, pílulas chanfradas; no teclado, uma tecla.
## Troca sozinho quando o jogador muda de dispositivo.

const CORES_FACE := {"A": Color("#3fbf4f"), "B": Color("#e0414b"), "X": Color("#3a7fe0"), "Y": Color("#e8b93a")}
const CONTORNO := Color("#10121d")
const FUNDO := Color("#2c3850")
const TEXTO := Color("#f4efe6")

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


## Põe o glifo de `p_acao` dentro de `botao`, à esquerda do texto, e abre espaço para ele (o texto não fica por
## baixo). Padrão das telas para "o que o A/B faz aqui" (Resultado, Acervo, Treino). Devolve o glifo.
static func no_botao(botao: Button, p_acao: StringName, p_altura := 28.0) -> GlifoBotao:
	var glifo := GlifoBotao.criar(p_acao, p_altura)
	glifo.name = "Glifo"
	botao.add_child(glifo)
	# Espaço para o glifo à esquerda (cabe "Enter"; no controle, "A"/"B").
	for estado: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		var caixa := botao.get_theme_stylebox(estado)
		if caixa == null:
			continue
		caixa = caixa.duplicate()
		caixa.content_margin_left = maxf(caixa.content_margin_left, 0.0) + 64.0
		botao.add_theme_stylebox_override(estado, caixa)
	var posicionar := func() -> void: glifo.position = Vector2(14.0, (botao.size.y - p_altura) * 0.5)
	posicionar.call()
	botao.resized.connect(posicionar)
	return glifo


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
	var largura := altura
	if _mouse() != 0:
		largura = altura * 0.8
	elif not CORES_FACE.has(_nome):
		largura = maxf(altura, _fonte.get_string_size(_rotulo(), HORIZONTAL_ALIGNMENT_LEFT, -1, _tamanho()).x
				+ altura * 0.6)
	custom_minimum_size = Vector2(maxf(largura, largura_minima), altura)
	update_minimum_size()
	queue_redraw()


## -1 = botão esquerdo do mouse, 1 = direito, 2 = roda, 0 = não é mouse.
func _mouse() -> int:
	match _nome:
		"botão esquerdo":
			return -1
		"botão direito":
			return 1
		"roda do mouse", "botão do meio":
			return 2
	return 0


func _rotulo() -> String:
	var n := _nome
	if n.begins_with("botão "):
		n = n.substr(6)
	return n.to_upper() if n.length() <= 3 else n


func _tamanho() -> int:
	return int(altura * (0.5 if _rotulo().length() > 3 else 0.55))


func _draw() -> void:
	if _nome == "":
		return
	var r := Rect2(Vector2.ZERO, size)
	var c := r.get_center()
	if _mouse() != 0:
		_desenhar_mouse(r)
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
	var t := _rotulo()
	var tam := _tamanho()
	var w := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := Vector2(c.x - w * 0.5, c.y + tam * 0.36)
	draw_string_outline(_fonte, base, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, CONTORNO)
	draw_string(_fonte, base, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, TEXTO)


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
	var aceso := Color("#e8b75a")
	if lado == -1 or lado == 1:
		var x0 := corpo.position.x + 2.0 if lado == -1 else meio
		draw_rect(Rect2(x0, topo + 2.0, w * 0.5 - 2.0, h * 0.42), aceso)
	draw_line(Vector2(meio, topo + 2.0), Vector2(meio, topo + h * 0.44), CONTORNO, 2.0)
	draw_line(Vector2(corpo.position.x + 2.0, topo + h * 0.44), Vector2(corpo.end.x - 2.0, topo + h * 0.44), CONTORNO, 2.0)
	if lado == 2:
		draw_rect(Rect2(meio - 2.0, topo + h * 0.12, 4.0, h * 0.22), aceso)
