class_name PartesCarta
extends RefCounted
## Peças comuns das cartas grandes (CartaVisual: monstro, equipamento, Local, Cântico, ataque) no acabamento
## das telas novas: corpo azul-escuro, moldura dourada, filete na cor do tipo, títulos em Cinzel e texto em
## Exo 2 claro. Tudo desenhado no CanvasItem da carta, nas coordenadas da base dela (CartaVisual.base).

const CORPO := Color("#0f1620")
const PAINEL := Color("#162130")
const PAINEL_TEXTO := Color("#121a26")

## Cache de ajustar_fonte: [texto, largura, máximo] -> tamanho.
static var _tamanhos_fonte: Dictionary = {}


## Moldura: corpo escuro, borda dourada, filete interno na cor do tipo e o brilho de seleção/hover.
static func moldura(c: CartaVisual, escura: Color, cor: Color, clara: Color) -> void:
	var r := Rect2(Vector2.ZERO, c.base)
	var brilho := Color(0, 0, 0, 0)
	var tamanho_brilho := 0
	if c.selecionada:
		brilho = Color(clara.lerp(cor, 0.3), 0.55 + 0.3 * sin(c.pulso()))
		tamanho_brilho = 20
	elif c.em_hover() and c.interativa and not c.desabilitada:
		brilho = Color(clara, 0.35)
		tamanho_brilho = 10
	c.draw_style_box(Tema.caixa(CORPO, Tema.OURO, 4, 16, brilho, tamanho_brilho), r)
	Tema.gradiente(c, Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, r.size.y * 0.5)), Color(cor, 0.3), Color(escura, 0.0))
	c.draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Color(cor, 0.85), 2, 12, Color(0, 0, 0, 0), 0, false), r.grow(-7))
	# Cantos dourados.
	for canto: Vector2 in [Vector2(12, 12), Vector2(r.size.x - 12, 12), Vector2(12, r.size.y - 12), Vector2(r.size.x - 12, r.size.y - 12)]:
		var q := 5.0
		c.draw_colored_polygon(PackedVector2Array([canto + Vector2(0, -q), canto + Vector2(q, 0), canto + Vector2(0, q), canto + Vector2(-q, 0)]),
			Tema.OURO_CLARO)


## Faixa do nome: painel escuro com o nome em Cinzel claro e um filete dourado embaixo.
static func faixa_nome(c: CartaVisual, nome: String, cor: Color, largura_texto: float, r := Rect2(12, 12, 256, 42)) -> void:
	c.draw_style_box(Tema.caixa(PAINEL, Color(cor, 0.7), 2, 8), r)
	c.draw_line(Vector2(r.position.x + 8, r.end.y - 3), Vector2(r.end.x - 8, r.end.y - 3), Color(Tema.OURO, 0.8), 2.0)
	var f := Tema.fonte("titulo")
	var tamanho := ajustar_fonte(nome, f, largura_texto, int(r.size.y * 0.52), 12)
	Tema.texto(c, f, Vector2(r.position.x + 10, r.position.y + r.size.y * 0.5 + tamanho * 0.36), nome, tamanho, Tema.OURO_CLARO,
		largura_texto, HORIZONTAL_ALIGNMENT_LEFT, 3)


## Selo octogonal no canto do nome (número, ou vazio para receber um ícone por cima).
static func selo(c: CanvasItem, texto: String, fundo: Color, centro := Vector2(246, 33), r := 22.0) -> void:
	Icones.chip(c, centro, r, Tema.OURO, fundo)
	if texto != "":
		Tema.texto(c, Tema.fonte("numero"), centro + Vector2(-r, r * 0.42), texto, int(r * 1.25), Tema.OURO_CLARO, r * 2,
			HORIZONTAL_ALIGNMENT_CENTER, 3)


## Janela da arte: borda na cor do tipo, degradê e linhas de velocidade saindo do centro.
static func fundo_arte(c: CanvasItem, r: Rect2, topo: Color, base_cor: Color, borda: Color) -> void:
	c.draw_style_box(Tema.caixa(borda, Color(0, 0, 0, 0.9), 2, 8), r)
	var interno := r.grow(-2)
	Tema.gradiente(c, interno, topo, base_cor)
	var centro := interno.get_center()
	var alcance := minf(interno.size.x, interno.size.y) * 0.5
	for i in 24:
		var a := i * TAU / 24.0 + 0.1
		var d := Vector2(cos(a), sin(a))
		c.draw_line(centro + d * alcance * 0.35, centro + d * alcance * 0.98, Color(1, 1, 1, 0.1), 2.0, true)


## Painel escuro de atributos/valores (faixa entre a arte e o texto).
static func faixa(c: CanvasItem, r: Rect2, cor: Color) -> void:
	c.draw_style_box(Tema.caixa(PAINEL, Color(cor, 0.55), 2, 8), r)


## Caixa de texto escura: título em dourado e corpo em Exo 2 claro (até `linhas` linhas).
static func caixa_texto(c: CanvasItem, r: Rect2, titulo: String, corpo: String, linhas := 4) -> void:
	c.draw_style_box(Tema.caixa(PAINEL_TEXTO, Color(Tema.MEDIO, 0.9), 2, 8), r)
	var y := r.position.y + 20
	if titulo != "":
		Tema.texto(c, Tema.fonte("texto_negrito"), Vector2(r.position.x + 10, y), titulo, 16, Tema.OURO_CLARO, r.size.x - 20)
		y += 19
		linhas -= 1
	c.draw_multiline_string(Tema.fonte("texto"), Vector2(r.position.x + 10, y), corpo, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 15,
		linhas, Tema.TEXTO)


## Rodapé com o tipo da carta entre dois filetes e a marca do tipo nas pontas.
static func rodape(c: CartaVisual, nome_tipo: String, marca: String, cor: Color) -> void:
	var y := c.base.y - 20.0
	var f := Tema.fonte("titulo")
	var w := f.get_string_size(nome_tipo, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var meio := c.base.x / 2.0
	Tema.texto(c, f, Vector2(meio - w / 2.0, y + 5), nome_tipo, 14, Tema.OURO, -1, HORIZONTAL_ALIGNMENT_LEFT, 2)
	c.draw_line(Vector2(30, y), Vector2(meio - w / 2.0 - 10, y), Color(Tema.OURO, 0.55), 1.5)
	c.draw_line(Vector2(meio + w / 2.0 + 10, y), Vector2(c.base.x - 30, y), Color(Tema.OURO, 0.55), 1.5)
	if marca != "":
		Icones.marca(c, marca, Vector2(22, y), 7, cor.lightened(0.3))
		Icones.marca(c, marca, Vector2(c.base.x - 22, y), 7, cor.lightened(0.3))


## Fita "Selecionada" na base da carta.
static func fita(c: CartaVisual, texto: String, cor: Color) -> void:
	var r := Rect2(10, c.base.y - 36, c.base.x - 20, 26)
	c.draw_rect(r, Color(cor.darkened(0.55), 0.94))
	c.draw_line(r.position, Vector2(r.end.x, r.position.y), Tema.OURO, 1.5)
	Tema.texto(c, Tema.fonte("titulo"), Vector2(r.position.x, r.position.y + 18), texto, 15, Tema.OURO_CLARO, r.size.x,
		HORIZONTAL_ALIGNMENT_CENTER, 2)


## Chip com ícone e número sobre a arte (Energia, dano).
static func chip_valor(c: CanvasItem, pos: Vector2, icone: String, valor: String, cor_icone: Color) -> void:
	var f := Tema.fonte("numero")
	var w := maxf(70.0, 34.0 + f.get_string_size(valor, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x)
	var r := Rect2(pos, Vector2(w, 30))
	c.draw_style_box(Tema.caixa(Color(CORPO, 0.9), Tema.OURO, 2, 8), r)
	var centro := Vector2(r.position.x + 15, r.get_center().y)
	if icone == "coracao":
		EstiloPasta.coracao(c, centro, 9, cor_icone)
	else:
		Icones.marca(c, icone, centro, 10, cor_icone)
	Tema.texto(c, f, Vector2(r.position.x + 28, r.get_center().y + 9), valor, 24, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)


## Chip de texto curto sobre a arte ("VOA", estado da carta).
static func chip_texto(c: CanvasItem, pos: Vector2, texto: String, cor: Color, fundo := Color(CORPO, 0.9), borda := Tema.OURO) -> void:
	var f := Tema.fonte("titulo")
	var w := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20
	var r := Rect2(pos, Vector2(w, 26))
	c.draw_style_box(Tema.caixa(fundo, borda, 2, 8), r)
	Tema.texto(c, f, Vector2(r.position.x, r.position.y + 19), texto, 15, cor, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 2)


## Desenha a arte final (res://arte/cartas/<id>.png) se houver; devolve false sem ela.
static func arte_arquivo(c: CartaVisual, r: Rect2) -> bool:
	if c.arte == null:
		return false
	c.draw_texture_rect(c.arte, r.grow(-2), false)
	return true


## Maior tamanho de fonte (entre mínimo e máximo) em que o texto cabe na largura (com cache).
static func ajustar_fonte(texto: String, f: Font, largura: float, maximo: int, minimo: int) -> int:
	var chave := [texto, largura, maximo]
	if _tamanhos_fonte.has(chave):
		return _tamanhos_fonte[chave]
	var tamanho := maximo
	while tamanho > minimo and f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura:
		tamanho -= 1
	_tamanhos_fonte[chave] = tamanho
	return tamanho
