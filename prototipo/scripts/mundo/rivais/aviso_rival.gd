class_name AvisoRival
extends PanelContainer
## Aviso de rival novo na escada, depois da 1ª conversa no acampamento (plano de finalização v1, H1): uma faixa escura
## suave no terço de cima da tela, no mesmo estilo da dica de interação (guia de interface, regra 9), com o retrato do
## rival, "NA SUA ESCADA: <rival>" e o que falta para desafiá-lo. Aparece, fica o tempo de ler e some sozinho. Nunca
## pega foco nem clique.

## Segundos inteiro na tela (fora o aparecer e o sumir).
const DURACAO := 4.5
const ENTRADA := 0.25
const SAIDA := 0.45

var _retrato: MiniaturaRival
var _titulo: Label
var _sub: Label
var _tween: Tween


## Cria o aviso escondido, como filho de `pai` (a camada da HUD).
static func criar(pai: Node) -> AvisoRival:
	var a := AvisoRival.new()
	a.name = "AvisoRival"
	a._montar()
	pai.add_child(a)
	return a


## Mostra o aviso do rival com a linha de baixo `falta` ("Vença o Novato da Rede para desafiar.").
func mostrar(npc: NpcDados, falta: String) -> void:
	_retrato.definir(npc, MiniaturaRival.Estado.NEUTRO)
	_titulo.text = "NA SUA ESCADA: %s" % npc.nome
	_sub.text = falta
	visible = true
	modulate.a = 0.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 1.0, ENTRADA)
	_tween.tween_interval(DURACAO)
	_tween.tween_property(self, ^"modulate:a", 0.0, SAIDA)
	_tween.tween_callback(hide)


## Texto mostrado (título e linha de baixo; "" se escondido).
func texto() -> String:
	return "%s  %s" % [_titulo.text, _sub.text] if visible else ""


func _montar() -> void:
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.03, 0.04, 0.08, 0.7), Color(Tema.OURO_ESCURO, 0.7),
		2, 12, 22, 12))
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 190
	offset_bottom = 190
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override(&"separation", 18)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(linha)
	_retrato = MiniaturaRival.new()
	_retrato.com_selo = false
	_retrato.custom_minimum_size = Vector2(76, 76)
	_retrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(_retrato)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(col)
	_titulo = _rotulo("titulo", 32, Tema.OURO_CLARO, 8)
	col.add_child(_titulo)
	_sub = _rotulo("texto_negrito", 24, Tema.TEXTO, 6)
	col.add_child(_sub)
	visible = false


static func _rotulo(fonte: String, tamanho: int, cor: Color, contorno: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", contorno)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
