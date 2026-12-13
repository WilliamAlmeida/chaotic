class_name EscadaRede
extends Control
## Escolha do adversário na estação Desafiar (cena escada_rede.tscn; ia-de-duelista.md, regra 12): a escada da
## Rede em ordem, cada NPC com nível, monstro e Local. Vencidos e disponíveis podem ser escolhidos; os bloqueados
## aparecem com cadeado e o requisito. Camada do Fluxo (ADR-0004), operável só com o controle (foco; B fecha).
## Interface provisória no padrão das outras camadas (será revista com a UI).

## O jogador escolheu um adversário destravado.
signal escolhido(npc: NpcDados)
## O jogador fechou sem escolher.
signal fechar_pedido

const NIVEIS := {"novato": "Novato", "duelista": "Duelista", "mestre": "Mestre"}
const TEXTO_SITUACAO := {
	EscadaNpcs.Situacao.VENCIDO: "Vencido",
	EscadaNpcs.Situacao.DISPONIVEL: "Disponível",
	EscadaNpcs.Situacao.BLOQUEADO: "Bloqueado",
}

var _ordem: Array[NpcDados] = []
var _vencidos: Array[StringName] = []
var _botoes: Array[Button] = []
var _lista: VBoxContainer
var _fala: Label


## Linha que recebe o foco ao abrir (o adversário de agora).
var _indice_foco := 0


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var veu := ColorRect.new()
	veu.color = Color(0.03, 0.05, 0.08, 0.78)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veu)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var caixa := PanelContainer.new()
	caixa.custom_minimum_size = Vector2(900, 0)
	caixa.add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.08, 0.11, 0.16, 0.96), Color(Tema.OURO, 0.8), 2, 14, 28, 22))
	centro.add_child(caixa)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 14)
	caixa.add_child(col)
	col.add_child(_rotulo("ESCADA DA REDE", "titulo", 40, Tema.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_rotulo("Escolha o adversário. Vencer um duelista destrava o próximo.", "texto", 20,
		Tema.TEXTO_SUAVE, HORIZONTAL_ALIGNMENT_CENTER))
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override(&"separation", 10)
	col.add_child(_lista)
	_fala = _rotulo("", "texto", 20, Tema.PERGAMINHO, HORIZONTAL_ALIGNMENT_CENTER)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Layout estável: 3 linhas reservadas e no máximo 3 (com "…"); o painel centrado não muda de altura ao andar
	# entre os NPCs.
	_fala.custom_minimum_size = Vector2(840, 84)
	_fala.max_lines_visible = 3
	_fala.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fala.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(_fala)
	col.add_child(BarraGlifos.criar([[&"confirmar", "Desafiar"], [&"voltar", "Voltar"]]))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar_pedido.emit()


## Monta a escada: `ordem` = Dados.npcs_em_ordem(); `vencidos` = EstadoJogo.npcs_vencidos; o foco começa em
## `atual` (o adversário de agora).
func mostrar(ordem: Array[NpcDados], vencidos: Array[StringName], atual: NpcDados = null) -> void:
	_ordem = ordem.duplicate()
	_vencidos = vencidos.duplicate()
	for b in _botoes:
		b.queue_free()
	_botoes.clear()
	for npc in _ordem:
		var b := _criar_linha(npc)
		_lista.add_child(b)
		_botoes.append(b)
	_indice_foco = maxi(0, _ordem.find(atual))
	var foco := _botoes[_indice_foco] if not _botoes.is_empty() else null
	if foco != null:
		foco.grab_focus.call_deferred()
		_mostrar_fala(_ordem[_botoes.find(foco)])


## Situação de cada NPC mostrado (testes e capturas).
func situacao(npc: NpcDados) -> EscadaNpcs.Situacao:
	return EscadaNpcs.situacao(npc, _ordem, _vencidos)


## Botão da linha do NPC (testes).
func botao(npc: NpcDados) -> Button:
	var i := _ordem.find(npc)
	return _botoes[i] if i >= 0 else null


## Texto da linha do NPC (testes): nome, nível, situação e requisito.
func texto_linha(npc: NpcDados) -> String:
	var b := botao(npc)
	return b.get_meta(&"texto", "") if b != null else ""


## Escolhe o NPC (o mesmo que apertar A na linha dele). Bloqueado não faz nada.
func escolher(npc: NpcDados) -> void:
	if EscadaNpcs.destravado(npc, _ordem, _vencidos):
		escolhido.emit(npc)


func _criar_linha(npc: NpcDados) -> Button:
	var sit := situacao(npc)
	var b := Button.new()
	b.custom_minimum_size = Vector2(840, 92)
	b.focus_mode = Control.FOCUS_ALL
	b.text = ""
	var cor_borda := Tema.OURO if sit == EscadaNpcs.Situacao.DISPONIVEL else (
		Tema.VERDE_ATIVO if sit == EscadaNpcs.Situacao.VENCIDO else Tema.MEDIO)
	var fundo := Color(0.12, 0.16, 0.22, 0.95) if sit != EscadaNpcs.Situacao.BLOQUEADO else Color(0.08, 0.09, 0.11, 0.95)
	b.add_theme_stylebox_override(&"normal", Tema.caixa(fundo, cor_borda, 2, 10))
	b.add_theme_stylebox_override(&"hover", Tema.caixa(fundo.lightened(0.08), cor_borda, 2, 10))
	b.add_theme_stylebox_override(&"focus", Tema.caixa(Color(0, 0, 0, 0), Tema.OURO_CLARO, 4, 10))
	b.add_theme_stylebox_override(&"pressed", Tema.caixa(fundo.lightened(0.12), cor_borda, 2, 10))
	b.add_theme_stylebox_override(&"disabled", Tema.caixa(fundo, cor_borda, 2, 10))

	var linha := HBoxContainer.new()
	linha.set_anchors_preset(Control.PRESET_FULL_RECT)
	linha.offset_left = 18
	linha.offset_right = -18
	linha.add_theme_constant_override(&"separation", 18)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(linha)

	var degrau := _rotulo(str(npc.posicao_escada), "titulo", 40, cor_borda, HORIZONTAL_ALIGNMENT_CENTER)
	degrau.custom_minimum_size = Vector2(44, 0)
	linha.add_child(degrau)

	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)
	var nivel := String(NIVEIS.get(npc.nivel, npc.nivel))
	var cor_nome := Tema.TEXTO if sit != EscadaNpcs.Situacao.BLOQUEADO else Tema.TEXTO_SUAVE
	textos.add_child(_rotulo("%s  ·  %s" % [npc.nome, nivel], "texto_negrito", 26, cor_nome))
	var especie := Dados.monstro(npc.monstro.especie_id) if npc.monstro != null else null
	var detalhe := "%s  ·  %s" % [especie.nome if especie != null else "?",
		npc.local.nome if npc.local != null else "Santuário"]
	textos.add_child(_rotulo(detalhe, "texto", 19, Tema.TEXTO_SUAVE))

	var estado := VBoxContainer.new()
	estado.alignment = BoxContainer.ALIGNMENT_CENTER
	estado.custom_minimum_size = Vector2(250, 0)
	estado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(estado)
	var topo := HBoxContainer.new()
	topo.alignment = BoxContainer.ALIGNMENT_END
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estado.add_child(topo)
	if sit == EscadaNpcs.Situacao.BLOQUEADO:
		var cadeado := IconeCadeado.new()
		cadeado.custom_minimum_size = Vector2(26, 30)
		topo.add_child(cadeado)
	topo.add_child(_rotulo(TEXTO_SITUACAO[sit], "texto_negrito", 22, cor_borda, HORIZONTAL_ALIGNMENT_RIGHT))
	var requisito := EscadaNpcs.requisito(npc, _ordem, _vencidos)
	if requisito != "":
		estado.add_child(_rotulo(requisito, "texto", 17, Tema.TEXTO_SUAVE, HORIZONTAL_ALIGNMENT_RIGHT))

	b.set_meta(&"texto", "%s %s %s %s" % [npc.nome, nivel, TEXTO_SITUACAO[sit], requisito])
	b.pressed.connect(escolher.bind(npc))
	b.focus_entered.connect(_mostrar_fala.bind(npc))
	return b


func _mostrar_fala(npc: NpcDados) -> void:
	if not EscadaNpcs.destravado(npc, _ordem, _vencidos):
		_fala.text = "%s ainda não aceita o seu desafio. %s." % [npc.nome, EscadaNpcs.requisito(npc, _ordem, _vencidos)]
	elif npc.fala_apresentacao != "":
		_fala.text = "%s: “%s”" % [npc.nome, npc.fala_apresentacao]
	else:
		_fala.text = npc.estilo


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
