class_name TextoComGlifos
extends HFlowContainer
## Frase com a tag do botão no meio (padrão das tags; auditoria de interface de 2026-12-19): cada "{acao}" do molde
## vira um GlifoBotao da ação, em linha com as palavras, e a frase quebra linha como texto comum. Nada de nome de
## tecla escrito ("Agache com C"): a tag troca sozinha entre teclado e controle. Uma palavra por peça; palavra com
## tag ("{expl_agachar}:") vira uma peça só (tag e pontuação juntas, sem quebrar entre elas).
## Uso: TextoComGlifos.criar(22, Tema.fonte("texto"), Tema.TEXTO) e depois `molde = "Aperte {expl_pular} para pular."`

## Altura da tag em relação ao tamanho da fonte (1,3 deixava a letra da tecla pequena demais na dica do objetivo;
## pedido de 2026-12-20).
const ALTURA_GLIFO := 1.6

## Frase com {acao} do Input Map. Trocar o molde refaz as peças.
var molde := "":
	set(v):
		if v == molde:
			return
		molde = v
		_refazer()
## Palavra antes do molde, noutra cor (ex.: o "✓" da lição aprendida). Trocar refaz as peças.
var prefixo := "":
	set(v):
		if v == prefixo:
			return
		prefixo = v
		_refazer()
var cor_prefixo := Color.WHITE

var _tamanho := 20
var _fonte: Font
var _cor := Color.WHITE
var _contorno := 0
var _cor_contorno := Color(0.02, 0.03, 0.06, 0.85)
var _sombra := false


## Cria o texto: tamanho e fonte das palavras, cor, contorno (px; 0 = sem) e se as linhas ficam centralizadas.
static func criar(tamanho: int, fonte: Font, cor: Color, contorno := 0, centralizado := false) -> TextoComGlifos:
	var t := TextoComGlifos.new()
	t._tamanho = tamanho
	t._fonte = fonte
	t._cor = cor
	t._contorno = contorno
	t.alignment = FlowContainer.ALIGNMENT_CENTER if centralizado else FlowContainer.ALIGNMENT_BEGIN
	return t


## Liga uma sombra suave atrás das palavras (texto solto sobre o cenário).
func com_sombra() -> TextoComGlifos:
	_sombra = true
	_refazer()
	return self


## A frase com o nome das teclas no lugar das tags (para testes e para quem lê o texto).
func texto() -> String:
	var t := NomesBotoes.formatar(molde, Entrada.dispositivo)
	return prefixo + "  " + t if prefixo != "" else t


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _refazer() -> void:
	for filho: Node in get_children():
		remove_child(filho)
		filho.queue_free()
	var espaco := _fonte.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, _tamanho).x if _fonte != null \
			else _tamanho * 0.3
	add_theme_constant_override(&"h_separation", roundi(espaco))
	add_theme_constant_override(&"v_separation", 2)
	if prefixo != "":
		add_child(_palavra(prefixo, cor_prefixo))
	for palavra: String in molde.split(" ", false):
		add_child(_peca(palavra))


## Uma palavra: Label simples, ou uma caixa com o texto em volta da(s) tag(s).
func _peca(palavra: String) -> Control:
	if palavra.find("{") < 0:
		return _palavra(palavra, _cor)
	var caixa := HBoxContainer.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_constant_override(&"separation", 3)
	var resto := palavra
	var inicio := resto.find("{")
	while inicio >= 0:
		var fim := resto.find("}", inicio)
		if fim < 0:
			break
		if inicio > 0:
			caixa.add_child(_palavra(resto.substr(0, inicio), _cor))
		var glifo := GlifoBotao.criar(StringName(resto.substr(inicio + 1, fim - inicio - 1)),
				roundf(_tamanho * ALTURA_GLIFO))
		glifo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		caixa.add_child(glifo)
		resto = resto.substr(fim + 1)
		inicio = resto.find("{")
	if resto != "":
		caixa.add_child(_palavra(resto, _cor))
	return caixa


func _palavra(texto: String, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _fonte != null:
		l.add_theme_font_override(&"font", _fonte)
	l.add_theme_font_size_override(&"font_size", _tamanho)
	l.add_theme_color_override(&"font_color", cor)
	if _contorno > 0:
		l.add_theme_constant_override(&"outline_size", _contorno)
		l.add_theme_color_override(&"font_outline_color", _cor_contorno)
	if _sombra:
		l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override(&"shadow_offset_x", 0)
		l.add_theme_constant_override(&"shadow_offset_y", 2)
		l.add_theme_constant_override(&"shadow_outline_size", _contorno + 4)
	return l
