class_name DestaqueMonstro
extends PanelContainer
## O monstro em destaque da Tela da pasta (cena destaque_monstro.tscn): modelo 3D grande, nome, estado da carta,
## elementos, os quatro atributos em barras com número, Vida, as habilidades inatas e a passiva.
## As setas e a tira de miniaturas trocam a carta entre os scans da coleção; com o foco, A/Enter passa
## para a próxima. Sem carta de monstro, mostra só o aviso (bloquear).

## Pediu a carta anterior (-1) ou a próxima (+1).
signal mudou(passo: int)
## Clicou numa miniatura: índice em EstadoTelaPasta.opcoes_monstro().
signal escolhido(indice: int)
## Ganhou o foco ou o mouse: a Tela mostra o monstro no painel de detalhe.
signal focado

## Teclas das assinaturas por dispositivo (as mesmas da HUD da luta).
const TECLAS_ASSINATURA := {&"teclado_mouse": ["E", "F"], &"controle": ["LT", "L3"]}
const ESTADOS := {
	&"auge": ["NO AUGE", Color("#ffe3a0")],
	&"normal": ["NORMAL", Color("#c3cddb")],
	&"ferida": ["FERIDA", Color("#ff8a78")],
}
const COR_ENERGIA := Color("#ff6b6b")

## Espécie mostrada (null com o painel bloqueado).
var monstro: MonstroDados

var _scan: ScanDados
var _nova := false
var _hover := false
var _assinaturas: Array[PoderDados] = []
var _elementos: Array = []

@onready var _barras: Dictionary = {
	"agilidade": %Agilidade, "forca": %Forca, "mente": %Mente, "animo": %Animo,
}
@onready var _linhas_assinatura: Array[Control] = [%Assinatura1, %Assinatura2]


func _ready() -> void:
	# Só mostra (playtest de 2026-12-19): sem foco, sem clique e sem realce ao passar o mouse. Quem troca a carta
	# são os cartões de "Suas cartas" e as setas (com mais de uma carta).
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	%Imagem.texture = %Retrato3D.get_texture()
	%Palco.draw.connect(_desenhar_palco)
	%Emblema.draw.connect(_desenhar_emblema)
	%Energia.draw.connect(_desenhar_energia)
	%Energia.tooltip_text = str(Regras.AJUDA_ATRIBUTOS["energia"])
	# A Vida não recebe foco (o painel é só de leitura); a ajuda dela continua no tooltip do mouse.
	%Energia.focus_mode = Control.FOCUS_NONE
	%Energia.focus_entered.connect(%Energia.queue_redraw)
	%Energia.focus_exited.connect(%Energia.queue_redraw)
	for i in _linhas_assinatura.size():
		_linhas_assinatura[i].draw.connect(_desenhar_assinatura.bind(i))
	%SetaEsquerda.pressed.connect(_pedir.bind(-1))
	%SetaDireita.pressed.connect(_pedir.bind(1))
	%Tira.escolhido.connect(func(indice: int) -> void:
		# Clique numa miniatura leva o foco ao painel; escolhendo pelo controle, o foco fica na tira.
		if not %Tira.has_focus():
			grab_focus()
		escolhido.emit(indice))
	mouse_entered.connect(func() -> void:
		_hover = true
		_estilo()
		focado.emit())
	mouse_exited.connect(func() -> void:
		_hover = false
		_estilo())
	focus_entered.connect(func() -> void:
		_estilo()
		focado.emit())
	focus_exited.connect(_estilo)
	Entrada.dispositivo_mudou.connect(func(_tipo: StringName) -> void:
		for linha in _linhas_assinatura:
			linha.queue_redraw())
	_estilo()


## Mostra a carta `scan` da espécie `m`. `opcoes` são as cartas da coleção (para a tira) e `indice` a escolhida;
## `equipamento` soma o bônus às barras; `elementos` são os do time (acendem o bônus das assinaturas).
func mostrar(m: MonstroDados, scan: ScanDados, opcoes: Array[ScanDados], indice: int, nova: bool,
		equipamento: EquipamentoDados, elementos: Array, monstros: Dictionary) -> void:
	monstro = m
	_scan = scan
	_nova = nova
	_elementos = elementos
	%Conteudo.visible = true
	%Bloqueio.visible = false
	%Retrato3D.definir(m)
	%Nome.text = m.nome
	%Elementos.definir(m.elementos)
	var estado: Array = ESTADOS.get(scan.estado, ESTADOS[&"normal"])
	%Estado.text = str(estado[0])
	%Estado.add_theme_color_override(&"font_color", estado[1])
	# Layout estável: o selo guarda o lugar (alfa), para o Estado ao lado não andar.
	%SeloNova.visible = true
	%SeloNova.modulate.a = 1.0 if nova else 0.0
	for chave: String in _barras:
		var bonus := 0
		if equipamento != null:
			bonus = int(equipamento.bonus_atributos.get(chave, 0))
		(_barras[chave] as BarraAtributoPasta).definir(int(scan.get(chave)), bonus)
	var varias := opcoes.size() > 1
	%SetaEsquerda.visible = varias
	%SetaDireita.visible = varias
	# A tira de miniaturas saiu (playtest 2026-12-13): as setas e a grade de cartas ao lado já fazem a troca.
	%Tira.visible = false
	%Tira.definir(opcoes, indice, monstros)
	_assinaturas.assign(m.poderes_assinatura.slice(0, 2))
	# Layout estável: as duas linhas de habilidade inata ficam sempre (a vazia mostra "—"), e a Passiva tem altura
	# fixa de 3 linhas, cheia ou não: trocar de criatura não sobe nem desce o resto do painel.
	for i in _linhas_assinatura.size():
		_linhas_assinatura[i].visible = true
		_linhas_assinatura[i].queue_redraw()
	%SemAssinatura.visible = false
	var passiva := m.passiva_nome if m.passiva_nome != "" else "Passiva"
	%Passiva.text = "[color=#ffe3a0][b]%s:[/b][/color] %s" % [passiva, m.passiva_descricao] \
			if m.passiva_descricao != "" else ""
	%Passiva.visible = true
	%Palco.queue_redraw()
	%Emblema.queue_redraw()
	%Energia.queue_redraw()
	_estilo()


## Painel sem carta (nenhum scan na coleção, ou a carta da montagem foi descartada): só o aviso.
func bloquear(texto: String) -> void:
	monstro = null
	_scan = null
	_nova = false
	%Conteudo.visible = false
	%Bloqueio.visible = true
	%Bloqueio.text = texto
	_estilo()


## Tira de miniaturas (focável pelo controle; visível só com mais de uma carta).
func tira() -> TiraScans:
	return %Tira


## O painel mostra uma carta (false quando bloqueado).
func tem_carta() -> bool:
	return monstro != null


## Selo NOVA à vista.
func nova_visivel() -> bool:
	return monstro != null and _nova


## Energia da carta (a da espécie quando a carta não a tem).
func energia() -> int:
	if _scan != null and _scan.energia > 0:
		return _scan.energia
	return monstro.energia if monstro != null else 0


## Seta clicada: pede a troca de carta.
func _pedir(passo: int) -> void:
	mudou.emit(passo)


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		if monstro == null:
			# Bloqueado (a carta da montagem sumiu): o clique escolhe outra carta da coleção.
			mudou.emit(1)
		accept_event()
	elif has_focus() and event.is_action_pressed(&"ui_accept"):
		mudou.emit(1)
		accept_event()


func _estilo() -> void:
	var borda := Color(Tema.OURO, 0.5)
	if monstro != null and monstro.faccao != null:
		borda = Color(monstro.faccao.cor.lightened(0.1), 0.85)
	var largura := 2
	var fundo := EstiloPasta.FUNDO_PAINEL
	if has_focus():
		borda = Tema.OURO_CLARO
		largura = 4
	elif _hover:
		borda = borda.lightened(0.3)
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(fundo, borda, largura, 14, 20, 16))


func _desenhar_palco() -> void:
	var ci: Control = %Palco
	var r := Rect2(Vector2.ZERO, ci.size)
	var cor := Tema.MEDIO
	var escura := Tema.CARVAO
	var clara := Tema.TEXTO_SUAVE
	if monstro != null and monstro.faccao != null:
		cor = monstro.faccao.cor
		escura = monstro.faccao.cor_escura
		clara = monstro.faccao.cor_clara
	ci.draw_style_box(Tema.caixa(escura, Color(cor, 0.9), 2, 12), r)
	var interno := r.grow(-3)
	Tema.gradiente(ci, interno, Color(cor.darkened(0.25), 0.9), Color(escura.darkened(0.35), 0.95))
	var c := interno.get_center() + Vector2(0, -6)
	Tema.brilho_radial(ci, c, interno.size.y * 0.5, Color(clara, 0.55))
	for i in 24:
		var a := i * TAU / 24.0 + 0.1
		var d := Vector2(cos(a), sin(a))
		ci.draw_line(c + d * interno.size.y * 0.2, c + d * interno.size.y * 0.47, Color(1, 1, 1, 0.08), 2.0, true)
	# Sombra no chão, sob o modelo.
	var pts := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		pts.append(Vector2(interno.get_center().x + cos(a) * interno.size.x * 0.3, interno.end.y - 34 + sin(a) * 14))
	ci.draw_colored_polygon(pts, Color(0, 0, 0, 0.35))


func _desenhar_emblema() -> void:
	var ci: Control = %Emblema
	if monstro != null and monstro.faccao != null:
		Icones.emblema(ci, monstro.faccao, ci.size / 2.0, minf(ci.size.x, ci.size.y) / 2.0 - 3.0)


func _desenhar_energia() -> void:
	var ci: Control = %Energia
	var meio := ci.size.y / 2.0
	ci.draw_style_box(Tema.caixa(Color("#0a0f17"), Tema.OURO if ci.has_focus() else Color(COR_ENERGIA, 0.55), 2, 8),
			Rect2(Vector2.ZERO, ci.size))
	EstiloPasta.coracao(ci, Vector2(24, meio + 1), 11, COR_ENERGIA)
	Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(46, meio + 8), "Vida", 22, Tema.TEXTO)
	Tema.texto(ci, Tema.fonte("numero"), Vector2(ci.size.x - 132, meio + 12), str(energia()), 36, Tema.TEXTO, 120,
		HORIZONTAL_ALIGNMENT_RIGHT)


func _desenhar_assinatura(indice: int) -> void:
	if indice >= _assinaturas.size():
		var vazia := _linhas_assinatura[indice]
		var texto := "Esta espécie ainda não tem habilidade inata." if _assinaturas.is_empty() and indice == 0 else "—"
		Tema.texto(vazia, Tema.fonte("texto"), Vector2(0, vazia.size.y / 2.0 + 7), texto, 21, EstiloPasta.COR_SECUNDARIA,
			vazia.size.x)
		return
	var ci := _linhas_assinatura[indice]
	var p := _assinaturas[indice]
	var meio := ci.size.y / 2.0
	var teclas: Array = TECLAS_ASSINATURA.get(Entrada.dispositivo, TECLAS_ASSINATURA[&"teclado_mouse"])
	var tecla := Rect2(0, meio - 17, 44, 34)
	ci.draw_style_box(Tema.caixa(Color("#0a0f17"), Tema.OURO, 2, 7), tecla)
	Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(tecla.position.x, meio + 8), str(teclas[indice]), 22,
		Tema.OURO_CLARO, tecla.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var el := p.elemento_principal()
	var cor: Color = Regras.ELEMENTOS[el]["cor"] if el != "" else Tema.MOLDURA_NEUTRA[1]
	var clara: Color = Regras.ELEMENTOS[el]["clara"] if el != "" else Tema.MOLDURA_NEUTRA[2]
	Icones.chip(ci, Vector2(70, meio), 17, cor)
	Icones.arquetipo(ci, p.arquetipo, Vector2(70, meio), 9, clara)
	var numeros := "%s · Dano %d" % [str(PoderDados.ARQUETIPOS.get(p.arquetipo, "")), int(p.dano_base) + _bonus(p)]
	var f := Tema.fonte("texto")
	var largura_numeros := f.get_string_size(numeros, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	Tema.texto(ci, f, Vector2(ci.size.x - largura_numeros, meio + 7), numeros, 21, EstiloPasta.COR_SECUNDARIA)
	Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(96, meio + 8), p.nome, 22, Tema.TEXTO,
		maxf(40.0, ci.size.x - 96 - largura_numeros - 12))


## Bônus de elemento aceso da assinatura (o time tem o elemento).
func _bonus(p: PoderDados) -> int:
	var total := 0
	for el: String in p.bonus_elemento:
		if _elementos.has(el):
			total += p.bonus_elemento[el]
	return total
