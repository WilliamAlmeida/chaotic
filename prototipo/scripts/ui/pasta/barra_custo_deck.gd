class_name BarraCustoDeck
extends Control
## Barra do custo do deck: "CUSTO", a barra dividida em pontos e "12/20". Dourada dentro do orçamento,
## vermelha quando o custo passa dele.

const LARGURA_ROTULO := 84.0
const LARGURA_NUMERO := 92.0

var _custo := 0
var _orcamento := 20


## Custo somado do deck e o orçamento dos ajustes.
func definir(custo: int, orcamento: int) -> void:
	_custo = custo
	_orcamento = maxi(1, orcamento)
	queue_redraw()


## O custo passou do orçamento.
func estourou() -> bool:
	return _custo > _orcamento


func _draw() -> void:
	var meio := size.y / 2.0
	var cor := EstiloPasta.COR_ERRO if estourou() else Tema.OURO
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(0, meio + 7), "CUSTO", 20, EstiloPasta.COR_SECUNDARIA)
	var trilho := Rect2(LARGURA_ROTULO, meio - 9, maxf(40.0, size.x - LARGURA_ROTULO - LARGURA_NUMERO), 18)
	draw_style_box(Tema.caixa(Color("#0a0f17"), Color(cor, 0.9), 2, 9), trilho)
	var interno := trilho.grow(-4)
	var fracao := clampf(float(_custo) / float(_orcamento), 0.0, 1.0)
	if fracao > 0.0:
		draw_style_box(Tema.caixa(cor, Color(0, 0, 0, 0), 0, 5), Rect2(interno.position, Vector2(interno.size.x * fracao, interno.size.y)))
	# Divisões a cada 5 pontos.
	var passo := 5
	var marca := passo
	while marca < _orcamento:
		var x := interno.position.x + interno.size.x * float(marca) / float(_orcamento)
		draw_line(Vector2(x, interno.position.y), Vector2(x, interno.end.y), Color(0, 0, 0, 0.55), 2.0)
		marca += passo
	var texto := "%d/%d" % [_custo, _orcamento]
	Tema.texto(self, Tema.fonte("numero"), Vector2(size.x - LARGURA_NUMERO, meio + 11), texto, 32,
		EstiloPasta.COR_ERRO if estourou() else Tema.OURO_CLARO, LARGURA_NUMERO, HORIZONTAL_ALIGNMENT_RIGHT)
