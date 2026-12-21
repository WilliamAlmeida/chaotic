class_name EscadaRede
extends Control
## Escolha do adversário na estação Desafiar (cena escada_rede.tscn; ia-de-duelista.md, regra 12): a escada da
## Rede em ordem, cada linha com o retrato do rival (MiniaturaRival), nome, nível, criatura, Cenário e situação; ao
## lado, o painel do rival em foco (PainelRival: a figura 3D viva, a criatura, o estilo e a fala). Vencidos e
## disponíveis podem ser escolhidos; o rival ainda não encontrado na região aparece em silhueta, com a pista de onde
## procurá-lo (H1); o conhecido que espera um degrau anterior aparece com cadeado e o requisito (plano de
## finalização v1, G1). Camada do Fluxo (ADR-0004), operável só com o controle (foco nas linhas; A desafia, B fecha);
## no kit dourado: Desafiar e Voltar emoldurados com a tag dentro, sem foco (as linhas ficam com o foco). Layout estável: as
## linhas e o painel têm tamanho fixo; trocar o foco só troca o conteúdo do painel.

## O jogador escolheu um adversário destravado.
signal escolhido(npc: NpcDados)
## O jogador fechou sem escolher.
signal fechar_pedido

const NIVEIS := {"novato": "Novato", "duelista": "Duelista", "mestre": "Mestre", "campeao": "Desafio final"}
## Altura (px) de cada linha: as 6 da escada e o painel do rival cabem em 1920×1080 com o título e a barra de botões.
const ALTURA_LINHA := 116.0
const LARGURA_LINHA := 880.0
## Lado (px) do retrato do rival em cada linha.
const LADO_MINIATURA := 92.0
const TEXTO_SITUACAO := {
	EscadaNpcs.Situacao.VENCIDO: "Vencido",
	EscadaNpcs.Situacao.DISPONIVEL: "Disponível",
	EscadaNpcs.Situacao.BLOQUEADO: "Bloqueado",
	EscadaNpcs.Situacao.DESCONHECIDO: "Desconhecido",
}
## Largura (px) da coluna da situação e do requisito (cabe "Procure nas Encostas de Cinza" a 18 px).
const LARGURA_ESTADO := 300.0

var _ordem: Array[NpcDados] = []
var _vencidos: Array[StringName] = []
var _conhecidos: Array[StringName] = []
var _botoes: Array[Button] = []
var _lista: VBoxContainer
var _subtitulo: Label
var _desafiar: Button
var _voltar: Button
## Painel do rival em foco.
var painel: PainelRival


## Linha que recebe o foco ao abrir (o adversário de agora).
var _indice_foco := 0


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var veu := ColorRect.new()
	veu.color = Color(0.03, 0.05, 0.08, 0.86)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veu)
	# Kit dourado, no padrão do Bestiário: cabeçalho (ícone, título, contador e Voltar com a tag B) e dois painéis
	# dourados (a escada e o rival em foco), cada um com o título de seção dourado com ícone.
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 48)
	for lado: String in ["top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 28)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margem)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 14)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(col)
	var cabecalho := HBoxContainer.new()
	cabecalho.custom_minimum_size = Vector2(0, 68)
	cabecalho.add_theme_constant_override(&"separation", 26)
	cabecalho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(cabecalho)
	var icone := Icone.criar(&"salao", 52)
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecalho.add_child(icone)
	var titulo := Label.new()
	titulo.text = "ESCADA DA REDE"
	titulo.theme_type_variation = &"TituloTela"
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cabecalho.add_child(titulo)
	_subtitulo = _rotulo("Encontre cada rival na região dele e vença o anterior.", "texto", 22, Tema.TEXTO_SUAVE)
	_subtitulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(_subtitulo)
	_voltar = Button.new()
	_voltar.name = "Voltar"
	_voltar.text = "Voltar"
	_voltar.theme_type_variation = &"BotaoSecundario"
	_voltar.custom_minimum_size = Vector2(240, 56)
	_voltar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_voltar.focus_mode = Control.FOCUS_NONE
	_voltar.pressed.connect(func() -> void: fechar_pedido.emit())
	cabecalho.add_child(_voltar)
	GlifoBotao.no_botao(_voltar, &"voltar")

	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override(&"separation", 24)
	corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(corpo)
	var painel_lista := PanelContainer.new()
	painel_lista.theme_type_variation = &"PainelOuro"
	painel_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corpo.add_child(painel_lista)
	var col_lista := VBoxContainer.new()
	col_lista.add_theme_constant_override(&"separation", 12)
	col_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_lista.add_child(col_lista)
	col_lista.add_child(secao("RIVAIS DA REDE", &"punho"))
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override(&"separation", 8)
	_lista.custom_minimum_size = Vector2(LARGURA_LINHA, 0)
	_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_lista.add_child(_lista)

	var col_rival := VBoxContainer.new()
	col_rival.add_theme_constant_override(&"separation", 14)
	col_rival.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corpo.add_child(col_rival)
	painel = PainelRival.new()
	painel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_rival.add_child(painel)
	_desafiar = Button.new()
	_desafiar.name = "Desafiar"
	_desafiar.text = "DESAFIAR"
	_desafiar.theme_type_variation = &"BotaoOuro"
	_desafiar.add_theme_font_size_override(&"font_size", 24)
	_desafiar.custom_minimum_size = Vector2(0, 64)
	_desafiar.focus_mode = Control.FOCUS_NONE
	_desafiar.pressed.connect(func() -> void:
		if painel.npc != null:
			escolher(painel.npc))
	col_rival.add_child(_desafiar)
	GlifoBotao.no_botao(_desafiar, &"confirmar")


## Título de seção do kit (ícone + texto dourado), o mesmo do Bestiário. Usado também pelo painel do rival.
static func secao(texto: String, id_icone: StringName, tamanho := 26, lado := 32) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override(&"separation", 12)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := Icone.criar(id_icone, lado)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(ic)
	var l := Label.new()
	l.text = texto
	l.theme_type_variation = &"TituloPainel"
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(l)
	return linha


## Botões do kit (testes): Desafiar e Voltar.
func botao_desafiar() -> Button:
	return _desafiar


func botao_voltar() -> Button:
	return _voltar


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar_pedido.emit()


## Monta a escada: `ordem` = Dados.npcs_em_ordem(); `vencidos` = EstadoJogo.npcs_vencidos; o foco começa em
## `atual` (o adversário de agora). `conhecidos` = EstadoJogo.npcs_conhecidos (null = os do jogo atual).
func mostrar(ordem: Array[NpcDados], vencidos: Array[StringName], atual: NpcDados = null,
		conhecidos: Variant = null) -> void:
	_ordem = ordem.duplicate()
	_vencidos = vencidos.duplicate()
	_conhecidos = EscadaNpcs._lista(conhecidos).duplicate()
	for b in _botoes:
		b.queue_free()
	_botoes.clear()
	for npc in _ordem:
		var b := _criar_linha(npc)
		_lista.add_child(b)
		_botoes.append(b)
	_subtitulo.text = "Vencidos: %d de %d  ·  Encontre cada rival na região dele e vença o anterior." % [
		EscadaNpcs.quantos_vencidos(_ordem, _vencidos), _ordem.size()]
	_indice_foco = maxi(0, _ordem.find(atual))
	var foco := _botoes[_indice_foco] if not _botoes.is_empty() else null
	if foco != null:
		foco.grab_focus.call_deferred()
		_mostrar_rival(_ordem[_botoes.find(foco)], false)


## Situação de cada NPC mostrado (testes e capturas).
func situacao(npc: NpcDados) -> EscadaNpcs.Situacao:
	return EscadaNpcs.situacao(npc, _ordem, _vencidos, _conhecidos)


## Botão da linha do NPC (testes).
func botao(npc: NpcDados) -> Button:
	var i := _ordem.find(npc)
	return _botoes[i] if i >= 0 else null


## Retrato da linha do NPC (testes).
func miniatura(npc: NpcDados) -> MiniaturaRival:
	var b := botao(npc)
	return b.get_meta(&"miniatura") as MiniaturaRival if b != null else null


## Texto da linha do NPC (testes): nome, nível, situação e requisito.
func texto_linha(npc: NpcDados) -> String:
	var b := botao(npc)
	return b.get_meta(&"texto", "") if b != null else ""


## Escolhe o NPC (o mesmo que apertar A na linha dele). Bloqueado não faz nada.
func escolher(npc: NpcDados) -> void:
	if EscadaNpcs.destravado(npc, _ordem, _vencidos, _conhecidos):
		escolhido.emit(npc)


func _criar_linha(npc: NpcDados) -> Button:
	var sit := situacao(npc)
	var desconhecido := sit == EscadaNpcs.Situacao.DESCONHECIDO
	var bloqueado := sit == EscadaNpcs.Situacao.BLOQUEADO or desconhecido
	var b := Button.new()
	b.custom_minimum_size = Vector2(LARGURA_LINHA, ALTURA_LINHA)
	b.focus_mode = Control.FOCUS_ALL
	b.text = ""
	var cor_borda := Tema.OURO if sit == EscadaNpcs.Situacao.DISPONIVEL else (
		Tema.VERDE_ATIVO if sit == EscadaNpcs.Situacao.VENCIDO else Tema.MEDIO)
	var fundo := Color(0.12, 0.16, 0.22, 0.95) if not bloqueado else Color(0.08, 0.09, 0.11, 0.95)
	b.add_theme_stylebox_override(&"normal", Tema.caixa(fundo, cor_borda, 2, 10))
	b.add_theme_stylebox_override(&"hover", Tema.caixa(fundo.lightened(0.08), cor_borda, 2, 10))
	b.add_theme_stylebox_override(&"focus", ConstrutorTema.foco(10))
	b.add_theme_stylebox_override(&"pressed", Tema.caixa(fundo.lightened(0.12), cor_borda, 2, 10))
	b.add_theme_stylebox_override(&"disabled", Tema.caixa(fundo, cor_borda, 2, 10))

	var linha := HBoxContainer.new()
	linha.set_anchors_preset(Control.PRESET_FULL_RECT)
	linha.offset_left = 8
	linha.offset_right = -18
	linha.add_theme_constant_override(&"separation", 14)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(linha)

	var mini := MiniaturaRival.new()
	mini.custom_minimum_size = Vector2(LADO_MINIATURA, LADO_MINIATURA)
	mini.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.definir(npc, _estado_miniatura(sit))
	linha.add_child(mini)

	var degrau := _rotulo(str(npc.posicao_escada), "titulo", 36, cor_borda, HORIZONTAL_ALIGNMENT_CENTER)
	degrau.custom_minimum_size = Vector2(34, 0)
	linha.add_child(degrau)

	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)
	var nivel := String(NIVEIS.get(npc.nivel, npc.nivel))
	var cor_nome := Tema.TEXTO if not bloqueado else Tema.TEXTO_SUAVE
	var nome := _rotulo("%s  ·  %s" % [npc.nome, nivel], "texto_negrito", 25, cor_nome)
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.clip_text = true
	textos.add_child(nome)
	var especie := Dados.monstro(npc.monstro.especie_id) if npc.monstro != null else null
	var detalhe := "%s  ·  %s" % [especie.nome if especie != null else "?",
		npc.local.nome if npc.local != null else "Santuário"]
	if desconhecido:
		detalhe = "Ainda não encontrado"
	textos.add_child(_rotulo(detalhe, "texto", 19, Tema.TEXTO_SUAVE))

	var estado := VBoxContainer.new()
	estado.alignment = BoxContainer.ALIGNMENT_CENTER
	estado.custom_minimum_size = Vector2(LARGURA_ESTADO, 0)
	estado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(estado)
	var topo := HBoxContainer.new()
	topo.alignment = BoxContainer.ALIGNMENT_END
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estado.add_child(topo)
	if bloqueado:
		var cadeado := IconeCadeado.new()
		cadeado.custom_minimum_size = Vector2(24, 28)
		topo.add_child(cadeado)
	topo.add_child(_rotulo(TEXTO_SITUACAO[sit], "texto_negrito", 22, cor_borda.lightened(0.15) if not bloqueado else
		Tema.TEXTO_SUAVE, HORIZONTAL_ALIGNMENT_RIGHT))
	var requisito := EscadaNpcs.requisito(npc, _ordem, _vencidos, _conhecidos)
	if requisito != "":
		var req := _rotulo(requisito, "texto", 18, Tema.OURO_CLARO if desconhecido else Tema.TEXTO_SUAVE,
			HORIZONTAL_ALIGNMENT_RIGHT)
		req.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		req.clip_text = true
		estado.add_child(req)

	b.set_meta(&"texto", "%s %s %s %s" % [npc.nome, nivel, TEXTO_SITUACAO[sit], requisito])
	b.set_meta(&"miniatura", mini)
	b.pressed.connect(escolher.bind(npc))
	b.focus_entered.connect(_mostrar_rival.bind(npc, true))
	return b


## Painel do rival em foco; `com_gesto` = o rival reage (gesto de escolhido) ao receber o foco.
func _mostrar_rival(npc: NpcDados, com_gesto: bool) -> void:
	var sit := situacao(npc)
	painel.mostrar(npc, sit, EscadaNpcs.requisito(npc, _ordem, _vencidos, _conhecidos))
	_desafiar.disabled = not EscadaNpcs.destravado(npc, _ordem, _vencidos, _conhecidos)
	if com_gesto and (sit == EscadaNpcs.Situacao.DISPONIVEL or sit == EscadaNpcs.Situacao.VENCIDO):
		painel.vista.gesto()


## Estado da miniatura: o desconhecido vira silhueta com cadeado; o conhecido que espera um degrau mostra o rosto
## (moldura neutra, sem selo); disponível e vencido como na escada.
static func _estado_miniatura(sit: EscadaNpcs.Situacao) -> int:
	match sit:
		EscadaNpcs.Situacao.DESCONHECIDO:
			return MiniaturaRival.Estado.BLOQUEADO
		EscadaNpcs.Situacao.BLOQUEADO:
			return MiniaturaRival.Estado.NEUTRO
	return MiniaturaRival.estado_da_situacao(sit)


static func _rotulo(texto: String, fonte: String, tamanho: int, cor: Color,
		alinhamento := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = alinhamento
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Cadeado desenhado (sem depender de glifo na fonte).
class IconeCadeado:
	extends Control

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cor := Tema.TEXTO_SUAVE
		draw_arc(Vector2(w * 0.5, h * 0.42), w * 0.28, PI, TAU, 16, cor, 3.0, true)
		draw_line(Vector2(w * 0.22, h * 0.42), Vector2(w * 0.22, h * 0.5), cor, 3.0)
		draw_line(Vector2(w * 0.78, h * 0.42), Vector2(w * 0.78, h * 0.5), cor, 3.0)
		draw_rect(Rect2(w * 0.08, h * 0.5, w * 0.84, h * 0.48), cor)
		draw_circle(Vector2(w * 0.5, h * 0.72), w * 0.08, Tema.CARVAO)


## Foco na linha do adversário de agora (Fluxo.GRUPO_FOCO: o controle sem foco volta para cá).
func foco_inicial() -> void:
	if not _botoes.is_empty():
		_botoes[clampi(_indice_foco, 0, _botoes.size() - 1)].grab_focus()
