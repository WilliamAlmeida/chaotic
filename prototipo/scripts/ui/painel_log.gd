class_name PainelLog
extends PanelContainer
## Painel lateral do log da Sala de Treino (liga e desliga com L): estreito e semitransparente, para a arena
## continuar visível. Cada linha tem a hora pequena, quem agiu colorido (Você em azul, Oponente em vermelho,
## avisos do treino em dourado) e os números em destaque; um acerto mostra o dano total grande e, embaixo, só
## as parcelas que contaram. O conteúdo é a cena conteudo_log.tscn; o painel se monta sozinho em PainelLog.new().
## Guarda só as últimas `max_linhas` entradas (o arquivo do log guarda todas, por extenso).

const CENA_CONTEUDO := preload("res://cenas/ui/treino/conteudo_log.tscn")
const LARGURA := 440.0
const COR_VOCE := "#6cc0ff"
const COR_OPONENTE := "#ff8a6e"
const COR_TREINO := "#ffe3a0"
const COR_OUTRO := "#f4efe6"
const COR_HORA := "#9aa6b8"
const COR_APAGADO := "#a9b4c4"
const COR_NUMERO := "#ffe3a0"
const COR_DANO := "#ffd23f"
const COR_CRITICO := "#ff5a2a"
## Recuo das linhas de baixo de um acerto (alinha com o texto depois da hora).
const RECUO := "        "
## Até quantas letras a conta do dano fica na mesma linha do total.
const CONTA_CURTA := 26

## Entradas mantidas no painel.
var max_linhas := 400

var _texto: RichTextLabel
var _caminho: Label
var _legenda: Control
## Parágrafos de cada entrada mostrada (um acerto ocupa dois ou três).
var _paragrafos: Array[int] = []

static var _zeros: RegEx
static var _alvo: RegEx
static var _numeros: RegEx
static var _inteiros: RegEx


func _init() -> void:
	name = "PainelLog"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 1.0
	offset_left = -(LARGURA + 16.0)
	offset_right = -16.0
	offset_top = 250.0
	# Termina acima das habilidades inatas (E/F) do canto (pedido de 2026-12-20: o log cobria o F).
	offset_bottom = -370.0
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.03, 0.05, 0.08, 0.6)
	caixa.border_color = Color(Tema.OURO, 0.4)
	caixa.set_border_width_all(1)
	caixa.set_corner_radius_all(10)
	caixa.content_margin_left = 14
	caixa.content_margin_right = 8
	caixa.content_margin_top = 10
	caixa.content_margin_bottom = 8
	add_theme_stylebox_override(&"panel", caixa)
	var conteudo: Control = CENA_CONTEUDO.instantiate()
	add_child(conteudo)
	_texto = conteudo.get_node("%Texto")
	_caminho = conteudo.get_node("%Caminho")
	_legenda = conteudo.get_node("%Legenda")


func _process(delta: float) -> void:
	# No controle, o analógico direito rola o log (melhorias P4).
	if _texto != null:
		RolagemAnalogico.rolar(_texto, delta)


## Mostra onde o arquivo do log está sendo gravado (só as duas últimas partes do caminho, para caber).
func definir_caminho(caminho_real: String) -> void:
	if caminho_real == "":
		_caminho.text = "O arquivo do log não está sendo gravado."
		return
	var limpo := caminho_real.replace("\\", "/")
	_caminho.text = "Salvo em …/%s/%s" % [limpo.get_base_dir().get_file(), limpo.get_file()]
	_caminho.tooltip_text = limpo


## Acrescenta uma linha do LogCombate ("[  12.3 s] quem — o quê"), já formatada para o painel.
func adicionar(linha: String) -> void:
	if linha.contains("] Você") or linha.contains("] Oponente"):
		_legenda.visible = true
	var antes := _texto.get_paragraph_count()
	_texto.append_text(formatar(linha) + "\n")
	_paragrafos.append(maxi(1, _texto.get_paragraph_count() - antes))
	while _paragrafos.size() > max_linhas:
		for i in _paragrafos.pop_front():
			_texto.remove_paragraph(0)


## Liga/desliga o painel; devolve o novo estado.
func alternar() -> bool:
	visible = not visible
	return visible


## Texto mostrado, sem as marcações (testes).
func texto() -> String:
	return _texto.get_parsed_text()


## Cor (hex) de quem agiu: Você, Oponente, o próprio Treino ou outro (criaturas do bestiário).
static func cor_de(quem: String) -> String:
	if quem.begins_with("Você"):
		return COR_VOCE
	if quem.begins_with("Oponente"):
		return COR_OPONENTE
	if quem.begins_with("Treino"):
		return COR_TREINO
	return COR_OUTRO


## Transforma uma linha do LogCombate em BBCode: hora pequena, quem colorido, números em destaque e, nos
## acertos, o dano total grande com as parcelas diferentes de zero na linha de baixo.
static func formatar(linha: String) -> String:
	_preparar_regex()
	var hora := ""
	var quem := ""
	var oque := linha
	var fim := linha.find("] ")
	if linha.begins_with("[") and fim > 0:
		hora = linha.substr(1, fim - 1).strip_edges().trim_suffix("s").strip_edges().replace(".", ",")
		oque = linha.substr(fim + 2)
		var corte := oque.find(" — ")
		if corte >= 0:
			quem = oque.left(corte)
			oque = oque.substr(corte + 3)
	var cor := cor_de(quem)
	# "Você (Fumarel)" vira "Você": o nome do monstro já está na barra de cima.
	var curto := quem.get_slice(" (", 0) if cor != COR_OUTRO else quem
	var cabeca := ""
	if hora != "":
		cabeca += "[font_size=18][color=%s]%s[/color][/font_size]  " % [COR_HORA, hora]
	if curto != "":
		cabeca += "[b][color=%s]%s[/color][/b] " % [cor, _escapar(curto)]
	var parcelas := oque.find(": base ")
	if oque.begins_with("acertou ") and parcelas > 0 and oque.contains(" = "):
		return cabeca + _formatar_acerto(oque.left(parcelas), oque.substr(parcelas + 2))
	# Avisos de rotina ficam apagados e mais curtos (o arquivo guarda a frase inteira).
	if oque.begins_with("recarga pronta: "):
		var pronto := oque.trim_prefix("recarga pronta: ")
		pronto = pronto.trim_suffix(" entrou na mão") + " na mão" if pronto.ends_with(" entrou na mão") else pronto + " pronta"
		return cabeca + "[color=%s]%s[/color]" % [COR_APAGADO, _escapar(pronto)]
	if oque == "esquivou (rolamento)":
		return cabeca + "[color=%s]%s[/color]" % [COR_APAGADO, _escapar(oque)]
	oque = oque.replace("usou a carta ", "usou ")
	return cabeca + _numeros.sub(_escapar(oque), "[b][color=%s]$0[/color][/b]" % COR_NUMERO, true)


static func _formatar_acerto(golpe: String, conta: String) -> String:
	var critico := golpe.ends_with(" CRÍTICO")
	golpe = _alvo.sub(golpe.trim_suffix(" CRÍTICO"), "")
	var total := _inteiros.sub(conta.get_slice(" = ", 1), "$1", true)
	var soma := _inteiros.sub(_zeros.sub(conta.get_slice(" = ", 0), "", true), "$1", true)
	# Linha de baixo: o dano total grande (e CRÍTICO). A conta só aparece quando há mais de uma parcela: na
	# mesma linha se for curta, numa terceira linha se não couber.
	var texto := "%s\n%s[b][font_size=30][color=%s]−%s[/color][/font_size][/b]" % [_escapar(golpe), RECUO, COR_DANO,
		_escapar(total)]
	if critico:
		texto += " [b][color=%s]CRÍTICO[/color][/b]" % COR_CRITICO
	if soma.contains(" + ") or soma.contains(" − "):
		var junto := not critico and soma.length() <= CONTA_CURTA
		texto += ("  " if junto else "\n" + RECUO) + "[font_size=20][color=%s]%s[/color][/font_size]" % [COR_APAGADO,
			_escapar(soma)]
	return texto


static func _escapar(s: String) -> String:
	return s.replace("[", "[lb]")


static func _preparar_regex() -> void:
	if _zeros != null:
		return
	_zeros = RegEx.create_from_string(" [+−] [^+−=0-9]+ 0,0(?![0-9])")
	_alvo = RegEx.create_from_string(" em (Você|Oponente) \\([^)]*\\)")
	_numeros = RegEx.create_from_string("\\d+(,\\d+)?( m/s| s\\b)?")
	_inteiros = RegEx.create_from_string("(\\d+),0(?![0-9])")
