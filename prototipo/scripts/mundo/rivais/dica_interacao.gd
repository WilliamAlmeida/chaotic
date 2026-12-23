class_name DicaInteracao
extends PanelContainer
## Dica de interação na parte de baixo da tela (no lugar do aviso das estações): a tag do botão de interagir colada
## ao texto ("Desafiar Andarilha das Dunas", "Conversar com o Vigia do Santuário") sobre uma faixa escura suave (guia
## de interface, regras 4 e 9). Sem a tag quando não há o que fazer com o botão (só o aviso). Nunca pega foco nem
## clique. Usada pelas bases dos rivais no Salão e pelos acampamentos dos rivais nas regiões (H1).

## Faixa da dica, em px a partir da borda de baixo da tela: topo e base. Quem fica logo acima (TutorLicoes) parte do TOPO.
const TOPO := 160.0
const BASE := 100.0

var _texto: Label
var _glifo: GlifoBotao


## Cria a dica escondida, como filha de `pai` (a camada da HUD).
static func criar(pai: Node, acao: StringName = &"expl_interagir") -> DicaInteracao:
	var d := DicaInteracao.new()
	d.name = "DicaInteracao"
	d._montar(acao)
	pai.add_child(d)
	return d


## Mostra `texto`; `com_botao` = false esconde a tag (aviso de algo que ainda não se pode fazer).
func mostrar(texto: String, com_botao := true) -> void:
	_texto.text = texto
	_glifo.visible = com_botao
	visible = true


## Põe `no` depois do texto, dentro da faixa.
func acrescentar(no: Control) -> void:
	_texto.get_parent().add_child(no)


## Esconde a dica.
func esconder() -> void:
	visible = false


## Texto mostrado ("" se escondida).
func texto() -> String:
	return _texto.text if visible else ""


## true quando a tag do botão aparece.
func com_botao() -> bool:
	return visible and _glifo.visible


func _montar(acao: StringName) -> void:
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.03, 0.04, 0.08, 0.62), Color(0, 0, 0, 0), 0,
		10, 22, 6))
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_top = -TOPO
	offset_bottom = -BASE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override(&"separation", 12)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(linha)
	_glifo = GlifoBotao.criar(acao, 40.0)
	_glifo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(_glifo)
	_texto = Label.new()
	_texto.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
	_texto.add_theme_font_size_override(&"font_size", 30)
	_texto.add_theme_color_override(&"font_color", Tema.OURO_CLARO)
	_texto.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_texto.add_theme_constant_override(&"outline_size", 8)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(_texto)
	visible = false
