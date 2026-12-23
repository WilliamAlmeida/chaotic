class_name CartaoArte
extends Button
## Cartão grande com arte (design/ux/acervo-treino-conceitos.md, Acervo B e Treino D): título dourado, um número
## de etapa opcional, a arte (foto do Cenário, imagem da criatura, ícone do equipamento ou um leque de cartas de
## habilidade), o nome e até três linhas de resumo. Serve de cartão do hub (abre a etapa) e de opção numa grade
## de escolha (`selecionado` acende a moldura e o visto). Desenhado em código sobre a arte pintada; o foco do
## controle e o mouse acendem a borda.

enum Modo { COBRIR, CONTER, LEQUE }

## Raio das estrelas do estado (linha `estrelas`).
const RAIO_ESTRELA := 11.0
## Borda do cartão escolhido (verde do visto).
const VERDE_ESCOLHIDO := Color("#3fc46a")

## Título no topo ("CRIATURA", "CENÁRIO"...); vazio = sem cabeçalho (cartão de opção).
var titulo := ""
## Texto à direita do título ("5 de 8").
var canto := ""
## Número da etapa no selo do canto (0 = sem selo).
var numero := 0
## Arte principal; com Modo.LEQUE, `leque` tem as habilidades (a ilustração de cada uma, ou o ícone do tipo na
## cor do elemento quando ainda não tem ilustração).
var arte: Texture2D
var modo: Modo = Modo.COBRIR
var leque: Array[PoderDados] = []
## Nome em destaque embaixo da arte.
var nome := ""
var linhas: PackedStringArray = []
## Cor de destaque (moldura e brilho atrás da arte).
var cor := Tema.OURO
## Opção escolhida (grade de escolha).
var selecionado := false:
	set(v):
		selecionado = v
		queue_redraw()
## Aviso em vermelho no rodapé ("Falta escolher").
var alerta := ""
## Linhas de texto (além do nome) que o cartão reserva, cheias ou não, e se reserva a linha do alerta: numa fileira
## de cartões, o nome fica na mesma altura em todos e não sobe quando aparece um alerta (layout estável, guia de
## interface). 0 e false = só o que tem.
var linhas_reservadas := 0
var reservar_alerta := false
## Linha de ícones logo embaixo do nome, antes das `linhas` (bônus do equipamento, elementos da criatura): [{tipo:
## &"atributo", &"elemento" ou &"icone" (id da biblioteca DesenhosIcone), chave, texto}]. Vazio = sem a linha.
var icones: Array[Dictionary] = []
## Estado da carta de criatura em estrelas, numa linha própria depois dos ícones (&"" = sem a linha); passar o mouse
## nas estrelas mostra o nome do estado.
var estrelas: StringName = &"":
	set(v):
		estrelas = v
		queue_redraw()
## Fração da área que a arte ocupa no modo CONTER (1 = toda; o cartão da Criatura usa menos, sem "zoom" demais).
var escala_arte := 1.0
## Cartão só de texto (sem arte): o nome e as linhas começam logo abaixo do título, em vez de embaixo, depois da
## área vazia da arte (cartão Regras do resumo do treino).
var texto_no_topo := false
## Cartão baixo e largo, com a arte à esquerda e título, nome e alerta à direita (barra da Formação na Preparação).
var compacto := false:
	set(v):
		compacto = v
		queue_redraw()

## Largura da arte do cartão compacto em relação à altura (1 = quadrada, para caber mais texto).
var arte_compacta := 1.45

## Cartão sem moldura (Acervo em tela cheia): fundo escuro que nasce na borda da tela e some para o meio dela; o foco
## acende os filetes dourados. 0 = cartão normal; -1 = encostado à esquerda da tela; 1 = à direita.
var lado_leve := 0:
	set(v):
		lado_leve = v
		queue_redraw()

var _mouse := false
var _area_estrelas := Rect2()

static var _usadas: Dictionary = {}


## Parte com pixels visíveis da textura (corta a margem transparente das imagens geradas); em cache.
static func regiao_usada(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2()
	if not _usadas.has(tex):
		var img := tex.get_image()
		var r := Rect2(Vector2.ZERO, tex.get_size())
		if img != null and img.detect_alpha() != Image.ALPHA_NONE:
			var usada := img.get_used_rect()
			if usada.size.x > 0 and usada.size.y > 0:
				r = Rect2(usada)
		_usadas[tex] = r
	return _usadas[tex]


## Desenha `tex` (só a parte visível) contida em `area`, centrada; `chao` = encostada embaixo.
static func conter(ci: CanvasItem, area: Rect2, tex: Texture2D, chao := false) -> void:
	var fonte := regiao_usada(tex)
	var k := minf(area.size.x / fonte.size.x, area.size.y / fonte.size.y)
	var tam := fonte.size * k
	var pos := Vector2(area.get_center().x - tam.x * 0.5,
		area.end.y - tam.y if chao else area.get_center().y - tam.y * 0.5)
	ci.draw_texture_rect_region(tex, Rect2(pos, tam), fonte)


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	flat = true
	text = ""
	mouse_entered.connect(func() -> void:
		_mouse = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_mouse = false
		queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	# Sem as caixas do tema: o cartão desenha a própria moldura.
	for estado: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		add_theme_stylebox_override(estado, StyleBoxEmpty.new())


## Tooltip: o nome do estado sobre as estrelas; no resto do cartão, a tooltip normal.
func _get_tooltip(at_position: Vector2) -> String:
	if estrelas != &"" and _area_estrelas.has_point(at_position):
		return RegrasEstadoCarta.nome(estrelas)
	return tooltip_text


## Preenche o cartão de uma vez e redesenha.
func definir(p_nome: String, p_linhas: PackedStringArray, p_arte: Texture2D, p_modo := Modo.COBRIR) -> void:
	nome = p_nome
	linhas = p_linhas
	arte = p_arte
	modo = p_modo
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var ativo := has_focus() or _mouse
	# Escolhido: borda verde (a mesma cor do visto); o foco clareia e engrossa a borda.
	var base: Color = VERDE_ESCOLHIDO if selecionado else cor
	var borda: Color = base.lightened(0.35) if has_focus() else (base if ativo or selecionado else Color(base, 0.45))
	# Sem brilho de sombra: dentro de uma rolagem ele sai cortado de um lado só.
	if lado_leve != 0:
		_desenhar_fundo_leve(ativo)
	else:
		draw_style_box(Tema.caixa(Color("#0f1724", 0.94), borda, 4 if has_focus() else 2, 16), r)
	if compacto:
		_desenhar_compacto(ativo)
		return
	var f_titulo := Tema.fonte("titulo")
	var f_texto := Tema.fonte("texto")
	var f_negrito := Tema.fonte("texto_negrito")
	var topo := 14.0
	if titulo != "":
		var x := 22.0
		if numero > 0:
			# Selo redondo com borda suave (antialiasing) e o número centrado pela largura do círculo.
			var c := Vector2(36.0, 36.0)
			draw_circle(c, 17.0, Color(cor, 0.95), true, -1.0, true)
			draw_circle(c, 17.0, Color(cor.lightened(0.35), 0.9), false, 1.5, true)
			Tema.texto(self, Tema.fonte("numero"), Vector2(c.x - 17.0, c.y + 8.0), str(numero), 24, Tema.CARVAO,
				34.0, HORIZONTAL_ALIGNMENT_CENTER)
			x = 64.0
		Tema.texto(self, f_titulo, Vector2(x, 46.0), titulo, 28, Tema.OURO_CLARO if ativo else Tema.OURO)
		if canto != "":
			Tema.texto(self, f_negrito, Vector2(0.0, 46.0), canto, 22, Tema.TEXTO_SUAVE, size.x - 22.0,
				HORIZONTAL_ALIGNMENT_RIGHT)
		topo = 64.0
	# Área da arte: o que sobra acima do texto (nome + linhas).
	var n_linhas := maxi(linhas.size() + (1 if not icones.is_empty() else 0) + (1 if estrelas != &"" else 0),
		linhas_reservadas)
	var altura_texto := 46.0 + 28.0 * n_linhas + (28.0 if alerta != "" or reservar_alerta else 0.0)
	var area := Rect2(16.0, topo, size.x - 32.0, maxf(40.0, size.y - topo - altura_texto - 16.0))
	if texto_no_topo:
		area.size.y = 0.0
	else:
		_desenhar_arte(area)
	var y := area.end.y + 38.0
	if nome != "":
		Tema.texto(self, f_negrito, Vector2(22.0, y), nome, 26, Tema.TEXTO, size.x - 44.0, HORIZONTAL_ALIGNMENT_LEFT,
			0)
	if not icones.is_empty():
		y += 30.0
		_desenhar_icones(Vector2(22.0, y))
	_area_estrelas = Rect2()
	if estrelas != &"":
		y += 28.0
		var esquerda := Vector2(22.0, y - 7.0)
		DesenhoEstrelas.desenhar(self, esquerda, estrelas, RAIO_ESTRELA)
		_area_estrelas = Rect2(esquerda - Vector2(4.0, RAIO_ESTRELA + 4.0),
			Vector2(DesenhoEstrelas.largura(RAIO_ESTRELA) + 8.0, RAIO_ESTRELA * 2.0 + 8.0))
	for l in linhas:
		y += 28.0
		Tema.texto(self, f_texto, Vector2(22.0, y), l, 20, Tema.TEXTO_SUAVE, size.x - 44.0)
	if alerta != "":
		y += 28.0
		Tema.texto(self, f_negrito, Vector2(22.0, y), alerta, 20, Tema.VERMELHO.lightened(0.3), size.x - 44.0)
	if selecionado:
		Tema.visto(self, Vector2(size.x - 26.0, 26.0 if titulo == "" else 84.0), 14.0, VERDE_ESCOLHIDO.darkened(0.15))


func _desenhar_fundo_leve(ativo: bool) -> void:
	var x := get_global_transform_with_canvas().origin.x
	var borda_tela := -x if lado_leve < 0 else get_viewport_rect().size.x - x
	var fim := size.x + 40.0 if lado_leve < 0 else -40.0
	_degrade(borda_tela, fim, 0.0, size.y, Color("#1b3159", 0.92) if ativo else Color("#0b1220", 0.82))
	var filete := Color(Tema.OURO_CLARO, 1.0) if has_focus() else Color(Tema.OURO, 0.9 if ativo else 0.4)
	var grossura := 4.0 if has_focus() else 2.0
	for y: float in [0.0, size.y - grossura]:
		_degrade(borda_tela, fim, y, grossura, filete)


## Faixa cheia da borda da tela (`de`) até perto do fim do cartão e que some até `ate`.
func _degrade(de: float, ate: float, y: float, altura: float, c: Color) -> void:
	var meio := ate - signf(ate - de) * size.x * 0.45
	var some := Color(c, 0.0)
	draw_rect(Rect2(minf(de, meio), y, absf(meio - de), altura), c)
	draw_polygon(PackedVector2Array([Vector2(meio, y), Vector2(ate, y), Vector2(ate, y + altura), Vector2(meio, y + altura)]),
			PackedColorArray([c, some, some, c]))


## Conteúdo do cartão compacto. O alerta toma o lugar do nome: é o que o jogador precisa ver primeiro.
func _desenhar_compacto(ativo: bool) -> void:
	# Sem arte (Regras do treino), o texto começa na borda.
	var area := Rect2(10.0, 10.0, 0.0 if texto_no_topo else (size.y - 20.0) * arte_compacta, size.y - 20.0)
	if not texto_no_topo:
		_desenhar_arte(area)
	var x := area.end.x + 18.0
	var largura := size.x - x - 14.0
	var meio := size.y * 0.5
	Tema.texto(self, Tema.fonte("titulo"), Vector2(x, meio - 8.0), titulo, 22, Tema.OURO_CLARO if ativo else Tema.OURO,
		largura)
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(x, meio + 24.0), alerta if alerta != "" else nome, 24,
		Tema.VERMELHO.lightened(0.3) if alerta != "" else Tema.TEXTO, largura)


## A linha de ícones com a base do texto em `base`: ícone (chip redondo) e, se houver, o valor ao lado.
func _desenhar_icones(base: Vector2) -> void:
	var raio := 13.0
	var x := base.x
	var f := Tema.fonte("texto_negrito")
	for item: Dictionary in icones:
		var c := Vector2(x + raio, base.y - 7.0)
		if item.get("tipo") == &"elemento":
			Icones.elemento(self, String(item["chave"]), c, raio)
		elif item.get("tipo") == &"icone":
			# Ícone da biblioteca (DesenhosIcone), sem chip: ex. o punho dos atributos somados.
			Icone.desenhar(self, StringName(item["chave"]), c, raio * 2.0)
		else:
			Icones.atributo(self, String(item["chave"]), c, raio)
		x += raio * 2.0 + 6.0
		var texto: String = item.get("texto", "")
		if texto != "":
			Tema.texto(self, f, Vector2(x, base.y), texto, 20, Tema.TEXTO_SUAVE)
			x += f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		x += 16.0


func _desenhar_arte(area: Rect2) -> void:
	match modo:
		Modo.COBRIR:
			draw_style_box(Tema.caixa(Tema.CARVAO, Color(0, 0, 0, 0), 0, 10), area)
			if arte != null:
				ArteLocal.cobrir(self, area, arte)
			draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Color(cor, 0.5), 2, 10, Color(0, 0, 0, 0), 0, false), area)
		Modo.CONTER:
			if arte == null:
				return
			Tema.brilho_radial(self, area.get_center() + Vector2(0.0, area.size.y * 0.1), minf(area.size.x,
				area.size.y) * 0.55, Color(cor, 0.35), 12)
			if arte != null:
				var a := area.grow(-10.0)
				if escala_arte < 1.0:
					var tam := a.size * escala_arte
					a = Rect2(a.get_center() - tam * 0.5, tam)
				conter(self, a, arte)
		Modo.LEQUE:
			_desenhar_leque(area)


## Leque de cartas pequenas (as habilidades do deck), sobrepostas e levemente giradas, dentro da área.
func _desenhar_leque(area: Rect2) -> void:
	var n := leque.size()
	if n == 0:
		Tema.texto(self, Tema.fonte("texto"), Vector2(area.position.x, area.get_center().y + 8.0), "Deck vazio", 22,
			Tema.TEXTO_SUAVE, area.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var passo := 0.5
	var largura := area.size.x * 0.86
	var h := minf(area.size.y * 0.84, largura / (1.0 + passo * (n - 1)) * 1.45)
	var carta := Vector2(h / 1.45, h)
	for i in n:
		var k := float(i) - (n - 1) * 0.5
		var centro := Vector2(area.get_center().x + k * carta.x * passo, area.get_center().y + absf(k) * 4.0)
		draw_set_transform(centro, k * 0.07, Vector2.ONE)
		var rc := Rect2(-carta * 0.5, carta)
		var p: PoderDados = leque[i]
		var el := p.elemento_principal() if p != null else ""
		var cores: Dictionary = Regras.ELEMENTOS.get(el, {"cor": Tema.MEDIO, "escura": Tema.PAINEL,
			"clara": Tema.TEXTO})
		draw_style_box(Tema.caixa(Color(cores["escura"]), Tema.OURO, 2, 8, Color(0, 0, 0, 0.5), 6), rc)
		var tex: Texture2D = ArteHud.poder(p) if p != null else null
		if tex != null:
			ArteLocal.cobrir(self, rc.grow(-5.0), tex)
		elif p != null:
			Tema.brilho_radial(self, Vector2.ZERO, carta.x * 0.5, Color(cores["cor"], 0.5), 8)
			Icones.chip(self, Vector2.ZERO, carta.x * 0.26, cores["cor"])
			Icones.arquetipo(self, p.arquetipo, Vector2.ZERO, carta.x * 0.14, cores["clara"])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
