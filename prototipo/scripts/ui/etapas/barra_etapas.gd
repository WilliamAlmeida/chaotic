class_name BarraEtapas
extends HBoxContainer
## Barra de etapas no topo de uma tela em etapas (Acervo, Treino): o botão do hub ("◆ Formação") e as etapas
## numeradas como abas. LB/RB (interface_montagem_ant/prox) trocam de etapa; os glifos ficam nas pontas. Os itens
## das grades (cartões, fichas) não têm tag cada um, e não há dica "Selecionar" (o foco já mostra a escolha).
## Só apresentação: quem troca a página é a tela, ouvindo `escolhida`.

## Pediu a etapa `id` (&"" = o hub).
signal escolhida(id: StringName)

var _botoes: Dictionary[StringName, Button] = {}
var _ordem: Array[StringName] = []
var _ativa: StringName = &""


func _ready() -> void:
	add_theme_constant_override(&"separation", 10)
	# Abas no centro da tela (pedido de 2026-12-20).
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Monta os botões: `hub` é o texto do botão de volta ao hub; `etapas` é [[id, título], ...].
func definir(hub: String, etapas: Array) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_botoes.clear()
	_ordem.clear()
	add_child(_glifo(&"interface_montagem_ant"))
	_adicionar(&"", "◆  " + hub)
	var n := 0
	for e: Array in etapas:
		n += 1
		_adicionar(StringName(e[0]), "%d   %s" % [n, e[1]])
	add_child(_glifo(&"interface_montagem_prox"))
	# Sem a dica "Selecionar" do A ao lado (pedido de 2026-12-20): o foco do cartão já mostra o que o A faz.
	marcar(_ativa)


## Glifo de LB/RB (Q/E no teclado) nas pontas, na mesma tag dos botões (mesmo desenho das tags Esc e Enter, sem largura extra; altura 34 para a letra sozinha ler bem;
## pedido de 2026-12-20), centrado na altura das abas.
func _glifo(acao: StringName) -> GlifoBotao:
	var g := GlifoBotao.criar(acao, 34.0)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g


## Acende a etapa `id` (&"" = hub).
func marcar(id: StringName) -> void:
	_ativa = id
	for chave: StringName in _botoes:
		_botoes[chave].button_pressed = chave == id


## Etapa vizinha da atual (passo -1/+1), dando a volta pelo hub.
func vizinha(passo: int) -> StringName:
	var todas: Array[StringName] = [&""]
	todas.append_array(_ordem)
	var i := todas.find(_ativa)
	return todas[wrapi(i + passo, 0, todas.size())]


## Botão de uma etapa (para teste e foco).
func botao(id: StringName) -> Button:
	return _botoes.get(id)


func _adicionar(id: StringName, texto: String) -> void:
	var b := Button.new()
	b.text = texto
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.theme_type_variation = &"Aba"
	b.custom_minimum_size = Vector2(0.0, 46.0)
	b.add_theme_font_size_override(&"font_size", 20)
	b.pressed.connect(func() -> void:
		b.button_pressed = id == _ativa
		escolhida.emit(id))
	add_child(b)
	_botoes[id] = b
	if id != &"":
		_ordem.append(id)
