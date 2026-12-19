class_name BarraAtributoBestiario
extends Control
## Um atributo da melhor carta no Bestiário: ícone, nome, valor e barra (mesmo desenho da BarraAtributoPasta). Com o
## valor desconhecido (espécie ainda não escaneada), mostra "?" e a barra vazia no mesmo lugar: o painel não muda.

## Valor que enche a barra (atributos vão de 0 a 100).
const MAXIMO := 110.0

@export_enum("agilidade", "forca", "mente", "animo") var chave := "agilidade"

var _valor := -1


func _ready() -> void:
	tooltip_text = str(Regras.AJUDA_ATRIBUTOS.get(chave, ""))
	focus_mode = Control.FOCUS_NONE


## Valor da carta (0 a 100); negativo = desconhecido.
func definir(valor: int) -> void:
	_valor = valor
	queue_redraw()


## Valor mostrado (-1 = desconhecido).
func valor() -> int:
	return _valor


func _draw() -> void:
	var conhecido := _valor >= 0
	var cor: Color = Icones.CORES_ATRIBUTO.get(chave, Color.WHITE)
	Icones.atributo(self, chave, Vector2(16, 17), 15)
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(40, 25), str(Regras.ATRIBUTOS.get(chave, chave)), 22,
			Tema.TEXTO if conhecido else Tema.TEXTO_SUAVE)
	var numero := Tema.fonte("numero")
	var texto := str(_valor) if conhecido else "?"
	var largura := numero.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	Tema.texto(self, numero, Vector2(size.x - largura, 28), texto, 34, Tema.TEXTO if conhecido else Tema.TEXTO_SUAVE)
	var trilho := Rect2(0, 36, size.x, 10)
	draw_style_box(Tema.caixa(Color("#0a0f17"), Color(Tema.MEDIO, 0.9), 1, 5), trilho)
	var cheio := clampf(float(_valor) / MAXIMO, 0.0, 1.0) * (trilho.size.x - 4.0) if conhecido else 0.0
	if cheio > 0.0:
		draw_style_box(Tema.caixa(cor, Color(0, 0, 0, 0), 0, 3),
				Rect2(trilho.position + Vector2(2, 2), Vector2(cheio, trilho.size.y - 4)))
