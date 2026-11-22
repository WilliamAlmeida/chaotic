class_name EstiloPasta
extends RefCounted
## Cores e caixas compartilhadas pelos componentes da Tela da pasta (cenas/ui/pasta): a tela inteira usa as
## mesmas bordas, o mesmo verde de "no deck" e o mesmo vermelho de aviso.

## Poder que está no deck.
const COR_DECK := Color("#4fd27a")
## Aviso de montagem inválida.
const COR_ERRO := Color("#ff8a78")
## Montagem pronta para lutar.
const COR_PRONTA := Color("#7fe09d")
## Texto secundário (legendas, números de apoio).
const COR_SECUNDARIA := Color("#c3cddb")
## Fundo dos painéis da tela.
const FUNDO_PAINEL := Color(0.059, 0.086, 0.125, 0.82)
## Fundo das fichas e slots.
const FUNDO_FICHA := Color("#151c27")

## Abreviação dos atributos nas linhas curtas.
const ABREVIACOES := {"agilidade": "Agi", "forca": "For", "mente": "Men", "animo": "Âni"}

static var _paineis: Dictionary = {}


## Caixa com margens internas para um PanelContainer. Fica em cache e é compartilhada: não a altere.
static func painel(fundo: Color, borda: Color, largura: int, raio: int, margem_h: int, margem_v: int,
		brilho := Color(0, 0, 0, 0), tamanho_brilho := 0) -> StyleBoxFlat:
	var chave := [fundo, borda, largura, raio, margem_h, margem_v, brilho, tamanho_brilho]
	if _paineis.has(chave):
		return _paineis[chave]
	if _paineis.size() >= 256:
		_paineis.clear()
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = borda
	caixa.set_border_width_all(largura)
	caixa.set_corner_radius_all(raio)
	caixa.anti_aliasing = true
	caixa.content_margin_left = margem_h
	caixa.content_margin_right = margem_h
	caixa.content_margin_top = margem_v
	caixa.content_margin_bottom = margem_v
	if tamanho_brilho > 0:
		caixa.shadow_color = brilho
		caixa.shadow_size = tamanho_brilho
	_paineis[chave] = caixa
	return caixa


## Nome de um elemento em BBCode, na cor clara dele.
static func bb_elemento(el: String) -> String:
	if not Regras.ELEMENTOS.has(el):
		return el
	var cor: Color = Regras.ELEMENTOS[el]["clara"]
	return "[color=#%s]%s[/color]" % [cor.to_html(false), str(Regras.ELEMENTOS[el]["nome"])]


## Número com vírgula decimal ("2,8").
static func decimal(valor: float) -> String:
	return ("%.1f" % valor).replace(".", ",")


## Coração da Energia, com centro em `c` e meia largura `r`.
static func coracao(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	ci.draw_circle(c + Vector2(-0.42, -0.3) * r, 0.58 * r, cor)
	ci.draw_circle(c + Vector2(0.42, -0.3) * r, 0.58 * r, cor)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-1.0, -0.1) * r, c + Vector2(1.0, -0.1) * r,
		c + Vector2(0, 0.95) * r]), cor)


## Retângulo tracejado (slot vazio).
static func tracejado(ci: CanvasItem, r: Rect2, cor: Color, largura := 2.0, traco := 10.0) -> void:
	var cantos := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = cantos[i]
		var b: Vector2 = cantos[(i + 1) % 4]
		ci.draw_dashed_line(a, b, cor, largura, traco, true, true)
