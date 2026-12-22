class_name PlacasIlhas
extends Control
## Placas das ilhas na tela "Para onde?" (MapaDestinos): o nome embaixo de cada ilha, o cadeado nas travadas, a borda
## ciano na escolhida e a etiqueta dourada "Você veio daqui". Acompanha a RodaIlhas a cada quadro. Só desenha e diz
## qual placa está debaixo do mouse.

const TEXTO_ORIGEM := "Você veio daqui"

var roda: RodaIlhas
## Uma por ilha: {"nome": String, "cor": Color, "livre": bool, "origem": bool}.
var itens: Array[Dictionary] = []
var escolhida := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


## Placa debaixo do ponto `p` (-1 se nenhuma); a escolhida, desenhada por último, tem prioridade.
func placa_em(p: Vector2) -> int:
	for i in _ordem_desenho().size():
		var k: int = _ordem_desenho()[itens.size() - 1 - i]
		if _retangulo(k).has_point(p):
			return k
	return -1


func _draw() -> void:
	if roda == null or roda.quantas() != itens.size():
		return
	for i: int in _ordem_desenho():
		_desenhar(i)


## A escolhida por cima das outras.
func _ordem_desenho() -> Array[int]:
	var r: Array[int] = []
	for i in itens.size():
		if i != escolhida:
			r.append(i)
	if escolhida < itens.size():
		r.append(escolhida)
	return r


func _tamanho_letra(i: int) -> int:
	return 24 if i == escolhida else 19


func _retangulo(i: int) -> Rect2:
	var tam := _tamanho_letra(i)
	var largura := _largura(itens[i]["nome"], tam) + (0.0 if itens[i]["livre"] else 28.0)
	return Rect2(roda.ponto_placa(i) - Vector2(largura * 0.5 + 16.0, 0.0), Vector2(largura + 32.0, tam + 16.0))


func _desenhar(i: int) -> void:
	var item := itens[i]
	var dela := i == escolhida
	var livre: bool = item["livre"]
	var fonte := Tema.fonte("texto_negrito")
	var tam := _tamanho_letra(i)
	var r := _retangulo(i)
	var borda := Color(item["cor"], 0.7) if livre else Color(Tema.TEXTO_SUAVE, 0.35)
	if dela:
		borda = ConstrutorTema.CIANO
	draw_style_box(Tema.caixa(Color(0.05, 0.07, 0.13, 0.9), borda, 3 if dela else 2, 8), r)
	var x := r.position.x + 16.0
	if not livre:
		desenhar_cadeado(self, Vector2(x + 8.0, r.get_center().y), 17.0)
		x += 28.0
	var cor := Tema.TEXTO_SUAVE
	if livre:
		cor = Tema.OURO_CLARO if dela else Tema.TEXTO
	draw_string(fonte, Vector2(x, r.position.y + tam + 4.0), item["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
	if item["origem"]:
		var largura := _largura(TEXTO_ORIGEM, 17)
		var e := Rect2(Vector2(r.get_center().x - largura * 0.5 - 12.0, r.end.y + 5.0), Vector2(largura + 24.0, 27.0))
		draw_style_box(Tema.caixa(Tema.OURO, Tema.OURO_CLARO, 1, 6), e)
		draw_string(fonte, e.position + Vector2(12, 20), TEXTO_ORIGEM, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Tema.CARVAO)


func _largura(texto: String, tam: int) -> float:
	return Tema.fonte("texto_negrito").get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x


## Cadeado centrado em `c`, com `t` px de largura (também no painel do destino).
static func desenhar_cadeado(ci: CanvasItem, c: Vector2, t: float) -> void:
	ci.draw_arc(c + Vector2(0, -t * 0.15), t * 0.34, PI, TAU, 20, Tema.TEXTO_SUAVE, maxf(2.0, t * 0.12), true)
	ci.draw_rect(Rect2(c + Vector2(-t * 0.5, -t * 0.12), Vector2(t, t * 0.72)), Tema.TEXTO_SUAVE)
