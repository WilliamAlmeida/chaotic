class_name BarraAtributoPasta
extends Control
## Um atributo do monstro como barra com número: ícone, nome, valor da carta e o bônus do equipamento
## (trecho mais claro da barra e "+N" ao lado do número).

## Valor que enche a barra (atributos vão de 0 a 100; o bônus pode passar um pouco).
const MAXIMO := 110.0

@export_enum("agilidade", "forca", "mente", "animo") var chave := "agilidade"

var _valor := 0
var _bonus := 0


func _ready() -> void:
	tooltip_text = str(Regras.AJUDA_ATRIBUTOS.get(chave, ""))
	# Sem foco (playtest de 2026-12-19): só recebe foco o que faz algo com o A. A ajuda fica no mouse (tooltip).
	focus_mode = Control.FOCUS_NONE
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Valor da carta escaneada e bônus do equipamento.
func definir(valor: int, bonus: int = 0) -> void:
	_valor = valor
	_bonus = bonus
	queue_redraw()


## Valor mostrado (carta + bônus).
func total() -> int:
	return _valor + _bonus


func _draw() -> void:
	if has_focus():
		draw_rect(Rect2(Vector2(-6, -4), size + Vector2(12, 8)), Tema.OURO, false, 2.0)
	var cor: Color = Icones.CORES_ATRIBUTO.get(chave, Color.WHITE)
	Icones.atributo(self, chave, Vector2(16, 17), 15)
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(40, 25), str(Regras.ATRIBUTOS.get(chave, chave)), 22, Tema.TEXTO)
	var numero := Tema.fonte("numero")
	var texto_total := str(total())
	var largura_total := numero.get_string_size(texto_total, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	Tema.texto(self, numero, Vector2(size.x - largura_total, 28), texto_total, 34, Tema.TEXTO)
	if _bonus != 0:
		var texto_bonus := "%+d" % _bonus
		var largura_bonus := numero.get_string_size(texto_bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		Tema.texto(self, numero, Vector2(size.x - largura_total - largura_bonus - 8, 27), texto_bonus, 24,
			EstiloPasta.COR_DECK)
	var trilho := Rect2(0, 36, size.x, 10)
	draw_style_box(Tema.caixa(Color("#0a0f17"), Color(Tema.MEDIO, 0.9), 1, 5), trilho)
	var cheio := clampf(float(_valor) / MAXIMO, 0.0, 1.0) * (trilho.size.x - 4.0)
	var com_bonus := clampf(float(total()) / MAXIMO, 0.0, 1.0) * (trilho.size.x - 4.0)
	if com_bonus > cheio:
		draw_style_box(Tema.caixa(cor.lightened(0.55), Color(0, 0, 0, 0), 0, 3),
			Rect2(trilho.position + Vector2(2, 2), Vector2(com_bonus, trilho.size.y - 4)))
	if cheio > 0.0:
		draw_style_box(Tema.caixa(cor, Color(0, 0, 0, 0), 0, 3),
			Rect2(trilho.position + Vector2(2, 2), Vector2(cheio, trilho.size.y - 4)))
