class_name PainelRival
extends PanelContainer
## Painel do rival em foco na escada da Rede (plano de finalização v1, G1): a figura 3D viva dele (VistaDuelista) sobre
## um palco na cor da facção, o nome e o degrau, a situação, a criatura (retrato, nome e elementos), o Cenário, o estilo
## (como luta e o que ajuda) e a fala, na moldura dourada do kit (PainelOuro) com títulos de seção com ícone.
## Desconhecido (ainda não encontrado na região, H1): figura em silhueta, criatura
## e Cenário escondidos e, no lugar da fala, a pista de onde procurá-lo. Bloqueado (conhecido, falta um degrau): a
## figura aparece e a fala diz o que falta para destravar.
## Layout estável: tudo tem tamanho reservado, trocar de rival só troca textos e imagens.

const LARGURA := 760.0
const ALTURA_PALCO := 560.0
const LARGURA_PALCO := 300.0
const TEXTO_SITUACAO := {
	EscadaNpcs.Situacao.VENCIDO: "Vencido",
	EscadaNpcs.Situacao.DISPONIVEL: "Disponível",
	EscadaNpcs.Situacao.BLOQUEADO: "Bloqueado",
	EscadaNpcs.Situacao.DESCONHECIDO: "Desconhecido",
}

var npc: NpcDados
var situacao := EscadaNpcs.Situacao.BLOQUEADO

var vista: VistaDuelista
var _palco: Control
var _nome: Label
var _degrau: Label
var _situacao: Label
var _criatura: TextureRect
var _moldura_criatura: Control
var _nome_criatura: Label
var _elementos: ElementosPasta
var _local: Label
var _estilo: Label
var _dica: Label
var _fala: Label
var _cor := Tema.MEDIO
var _cor_criatura := Tema.MEDIO


func _init() -> void:
	custom_minimum_size = Vector2(LARGURA, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"PainelOuro"
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)

	var topo := HBoxContainer.new()
	topo.add_theme_constant_override(&"separation", 20)
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(topo)
	_palco = Control.new()
	_palco.custom_minimum_size = Vector2(LARGURA_PALCO, ALTURA_PALCO)
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.clip_contents = true
	_palco.draw.connect(_desenhar_palco)
	topo.add_child(_palco)
	vista = VistaDuelista.new()
	vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	_palco.add_child(vista)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override(&"separation", 4)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(info)
	_nome = _rotulo("", "titulo", 30, Tema.OURO_CLARO)
	info.add_child(_nome)
	_degrau = _rotulo("", "texto", 19, Tema.TEXTO_SUAVE)
	info.add_child(_degrau)
	_situacao = _rotulo("", "texto_negrito", 21, Tema.OURO)
	info.add_child(_situacao)
	info.add_child(_espaco(10))
	info.add_child(EscadaRede.secao("CRIATURA", &"especie", 20, 24))
	var bicho := HBoxContainer.new()
	bicho.add_theme_constant_override(&"separation", 12)
	bicho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(bicho)
	_moldura_criatura = Control.new()
	_moldura_criatura.custom_minimum_size = Vector2(76, 76)
	_moldura_criatura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moldura_criatura.draw.connect(_desenhar_moldura_criatura)
	bicho.add_child(_moldura_criatura)
	_criatura = TextureRect.new()
	_criatura.set_anchors_preset(Control.PRESET_FULL_RECT)
	_criatura.offset_left = 3
	_criatura.offset_top = 3
	_criatura.offset_right = -3
	_criatura.offset_bottom = -3
	_criatura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_criatura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_criatura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moldura_criatura.add_child(_criatura)
	var textos_bicho := VBoxContainer.new()
	textos_bicho.alignment = BoxContainer.ALIGNMENT_CENTER
	textos_bicho.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos_bicho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bicho.add_child(textos_bicho)
	_nome_criatura = _rotulo("", "texto_negrito", 24, Tema.TEXTO)
	textos_bicho.add_child(_nome_criatura)
	# Elementos só como ícones (como no resto do jogo; o nome por extenso sobrava).
	_elementos = ElementosPasta.new()
	_elementos.com_nome = false
	_elementos.raio_icone = 15.0
	_elementos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos_bicho.add_child(_elementos)
	info.add_child(_espaco(6))
	info.add_child(EscadaRede.secao("CENÁRIO", &"regiao", 20, 24))
	_local = _rotulo("", "texto", 21, Tema.TEXTO)
	info.add_child(_local)
	info.add_child(_espaco(6))
	info.add_child(EscadaRede.secao("COMO LUTA", &"punho", 20, 24))
	_estilo = _rotulo("", "texto_negrito", 21, Tema.TEXTO)
	info.add_child(_estilo)
	_dica = _rotulo("", "texto", 19, Tema.TEXTO_SUAVE)
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.max_lines_visible = 3
	_dica.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dica.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_dica.custom_minimum_size = Vector2(0, 78)
	info.add_child(_dica)

	var balao := PanelContainer.new()
	balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balao.add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.12, 0.1, 0.09, 0.95), Color(Tema.OURO_ESCURO,
		0.9), 2, 12, 18, 10))
	col.add_child(balao)
	_fala = _rotulo("", "texto", 20, Tema.PERGAMINHO)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.max_lines_visible = 3
	_fala.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fala.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fala.custom_minimum_size = Vector2(0, 84)
	balao.add_child(_fala)


## Mostra o rival na situação dada; `requisito` é o que falta para destravar ("" se destravado).
func mostrar(novo: NpcDados, sit: EscadaNpcs.Situacao, requisito := "") -> void:
	npc = novo
	situacao = sit
	var bloqueado := sit == EscadaNpcs.Situacao.BLOQUEADO
	var desconhecido := sit == EscadaNpcs.Situacao.DESCONHECIDO
	var v := VisualDuelista.do_npc(novo)
	_cor = VisualDuelista.cor_do_npc(novo, v)
	vista.mostrar(novo, desconhecido)
	_nome.text = novo.nome
	_degrau.text = "Degrau %d  ·  %s" % [novo.posicao_escada, String(EscadaRede.NIVEIS.get(novo.nivel, novo.nivel))]
	_situacao.text = String(TEXTO_SITUACAO[sit])
	_situacao.add_theme_color_override(&"font_color", Tema.OURO if sit == EscadaNpcs.Situacao.DISPONIVEL else (
		Tema.VERDE_ATIVO.lightened(0.25) if sit == EscadaNpcs.Situacao.VENCIDO else Tema.TEXTO_SUAVE))
	var especie := Dados.monstro(novo.monstro.especie_id) if novo.monstro != null else null
	_nome_criatura.text = especie.nome if especie != null else "?"
	_elementos.definir(especie.elementos if especie != null else [])
	_criatura.texture = RetratoDuelista.criatura(especie)
	_cor_criatura = especie.faccao.cor if especie != null and especie.faccao != null else Tema.MEDIO
	_local.text = novo.local.nome if novo.local != null else "Santuário"
	var partes := novo.estilo.split(":", true, 1)
	_estilo.text = partes[0].strip_edges()
	var dica := partes[1].strip_edges() if partes.size() > 1 else ""
	_dica.text = dica.left(1).to_upper() + dica.substr(1)
	if desconhecido:
		_esconder_detalhes()
		_fala.text = "Você ainda não encontrou %s. %s e converse com %s antes de desafiar." % [
			EscadaNpcs.nome_com_artigo(novo), requisito, "ela" if novo.artigo == "a" else "ele"]
	elif bloqueado:
		_fala.text = "%s ainda não aceita o seu desafio. %s." % [novo.nome, requisito]
	elif novo.fala_apresentacao != "":
		_fala.text = "“%s”" % novo.fala_apresentacao
	else:
		_fala.text = ""
	_palco.queue_redraw()
	_moldura_criatura.queue_redraw()


## Rival ainda não encontrado: a criatura, o Cenário e o estilo só aparecem depois da conversa na região.
func _esconder_detalhes() -> void:
	_nome_criatura.text = "Desconhecida"
	_elementos.definir([])
	_criatura.texture = null
	_cor_criatura = Tema.MEDIO
	_local.text = "Desconhecido"
	_estilo.text = "Ainda não encontrado"
	_dica.text = ""


## Texto da fala mostrada (testes).
func texto_fala() -> String:
	return _fala.text


func _desenhar_palco() -> void:
	var r := Rect2(Vector2.ZERO, _palco.size)
	var bloqueado := situacao == EscadaNpcs.Situacao.DESCONHECIDO
	var cor := _cor if not bloqueado else Tema.MEDIO
	_palco.draw_style_box(Tema.caixa(Tema.CARVAO, Color(0, 0, 0, 0), 0, 10), r)
	Tema.gradiente(_palco, r.grow(-2), Color(cor.darkened(0.35), 0.9), Color(cor.darkened(0.85), 0.95))
	# Luz do chão sob os pés e o disco do pedestal.
	var pe := Vector2(r.size.x * 0.5, r.size.y * 0.9)
	Tema.brilho_radial(_palco, pe, r.size.x * 0.55, Color(cor.lightened(0.2), 0.5 if not bloqueado else 0.15))
	_palco.draw_set_transform(pe, 0.0, Vector2(1.0, 0.22))
	_palco.draw_circle(Vector2.ZERO, r.size.x * 0.36, Color(0.03, 0.04, 0.07, 0.75), true, -1.0, true)
	_palco.draw_arc(Vector2.ZERO, r.size.x * 0.36, 0, TAU, 48, Color(cor.lightened(0.3), 0.8), 3.0, true)
	_palco.draw_set_transform(Vector2.ZERO)
	var moldura := Tema.caixa(Color(0, 0, 0, 0), Color(cor, 0.9) if not bloqueado else Tema.MEDIO, 2, 10)
	moldura.draw_center = false
	_palco.draw_style_box(moldura, r)


func _desenhar_moldura_criatura() -> void:
	var ci := _moldura_criatura
	var r := Rect2(Vector2.ZERO, ci.size)
	ci.draw_style_box(Tema.caixa(Tema.CARVAO, Tema.OURO_ESCURO, 2, 8), r)
	Tema.gradiente(ci, r.grow(-3), Color(_cor_criatura.darkened(0.2), 0.9), Color(_cor_criatura.darkened(0.75), 0.95))


static func _espaco(altura: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, altura)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _rotulo(texto: String, fonte: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
