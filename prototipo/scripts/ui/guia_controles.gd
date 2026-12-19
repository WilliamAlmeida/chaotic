class_name GuiaControles
extends Control
## Guia de controles (playtest de 2026-12-12: "as dicas no canto não ficam legais o tempo todo"). Um painel no meio
## da tela com a lista de comandos da cena, mostrado sozinho na primeira vez que o jogador entra no Salão e na
## Região (Preferencias.guia_visto) e de novo pelo botão "Guia de controles" da Pausa. Troca as teclas quando o
## dispositivo muda (Entrada.dispositivo_mudou). Fecha com "Entendi" ou com o botão de voltar (ui_cancel).

## Emitido ao fechar.
signal fechado

## Linhas [teclas, ação, ícone] por cena, na ordem de importância para quem chega. As teclas são marcadores {acao} do
## Input Map (NomesBotoes): trocar um botão no project.godot troca o guia sozinho.
const LINHAS := {
	&"salao": [
		["{mover}", "Mover", &"mover"], ["{camera}", "Girar a câmera", &"olho"], ["{expl_correr}", "Liga e desliga a corrida", &"correr"],
		["{expl_pular}", "Pular", &"pular"], ["{expl_agachar}", "Agachar e levantar", &"agachar"],
		["{expl_interagir}", "Interagir", &"interagir"],
		["{pausa}", "Pausa (o guia de controles fica lá)", &"pausa"],
	],
	&"regiao": [
		["{mover}", "Mover", &"mover"], ["{camera}", "Girar a câmera", &"olho"], ["{expl_correr}", "Liga e desliga a corrida", &"correr"],
		["{expl_pular}", "Pular", &"pular"], ["{expl_agachar}", "Agachar (no capim alto, você fica escondido)", &"agachar"],
		["{expl_mirar}", "Mirar o scanner", &"mira"], ["+ {expl_escanear}", "Escanear a criatura até MARCADA", &"escanear"],
		["{expl_provocar} (segure e solte)", "Jogar a pedra para provocar; {expl_interagir} cancela", &"pedra"],
		["{expl_eco}", "Usar o eco (segure: escolher entre todos)", &"eco"],
		["{expl_eco_trocar}", "Trocar de eco (segure: escolher entre todos)", &"trocar"],
		["{expl_interagir}", "Interagir", &"interagir"], ["{pausa}", "Pausa (o guia de controles fica lá)", &"pausa"],
	],
	&"luta": [
		["{mover}", "Mover", &"mover"], ["{rede_basico}", "Ataque básico", &"ataque"],
		["{rede_carta_1} {rede_carta_2} {rede_carta_3}", "Cartas da mão", &"cartas"],
		["{rede_assinatura_1}  /  {rede_assinatura_2}", "Habilidades do monstro", &"raio"], ["{rede_cantico}", "Cântico", &"cantico"],
		["{rede_usar_equipamento}", "Usar o equipamento", &"escudo"], ["{rede_esquivar}", "Esquivar", &"esquivar"],
		["{rede_pular}", "Pular", &"pular"], ["{travar_camera}", "Travar a câmera no oponente", &"travar"],
		["{pausa}", "Pausa", &"pausa"],
	],
}

const TITULOS := {&"salao": "Controles do Salão", &"regiao": "Controles da Região", &"luta": "Controles da luta"}

## Qual cena: &"salao", &"regiao" ou &"luta".
var cena: StringName = &"salao"

## Aberto pela Pausa: sem o rodapé "fica na Pausa" e o botão vira "Voltar".
var na_pausa := false

var _titulo: Label
var _grade: GridContainer
var _entendi: Button
var _icone_entendi: Icone
var _rodape: Label
var _teclas := PackedStringArray()


## Cria o guia por código.
static func criar(p_cena: StringName) -> GuiaControles:
	var g := GuiaControles.new()
	g.name = "GuiaControles"
	g.cena = p_cena
	return g


## Linhas [tecla, ação] da cena no dispositivo, com os nomes lidos do Input Map (o dispositivo desconhecido cai
## no teclado). Linhas sem tecla no dispositivo ficam de fora.
static func linhas(p_cena: StringName, dispositivo: StringName) -> Array:
	var r: Array = []
	for linha: Array in LINHAS.get(p_cena, LINHAS[&"salao"]):
		var tecla := NomesBotoes.formatar(String(linha[0]), dispositivo).strip_edges()
		if tecla.replace("+", "").replace("/", "").strip_edges() == "":
			continue
		r.append([tecla.left(1).to_upper() + tecla.substr(1), NomesBotoes.formatar(String(linha[1]), dispositivo)])
	return r


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_montar()
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)
	mostrar(cena)


## Troca a cena mostrada e dá foco ao "Entendi".
func mostrar(p_cena: StringName) -> void:
	cena = p_cena
	if _grade == null:
		return
	_titulo.text = TITULOS.get(cena, "Controles")
	_entendi.text = "Voltar" if na_pausa else "Entendi"
	_icone_entendi.id = &"voltar" if na_pausa else &"ok"
	_preencher()
	_entendi.grab_focus()


func fechar() -> void:
	fechado.emit()


## Textos das teclas mostradas (para teste).
func teclas_mostradas() -> PackedStringArray:
	return _teclas


## Textos das ações mostradas (para teste).
func acoes_mostradas() -> PackedStringArray:
	var r := PackedStringArray()
	for i in range(2, _grade.get_child_count(), 3):
		r.append((_grade.get_child(i) as Label).text)
	return r


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pausa"):
		get_viewport().set_input_as_handled()
		fechar()


func _ao_mudar_dispositivo(_tipo: StringName) -> void:
	_preencher()


func _preencher() -> void:
	for filho in _grade.get_children():
		_grade.remove_child(filho)
		filho.queue_free()
	_teclas.clear()
	var disp := Entrada.dispositivo
	var specs: Array = LINHAS.get(cena, LINHAS[&"salao"])
	for linha: Array in linhas(cena, disp):
		_teclas.append(String(linha[0]))
	for spec: Array in specs:
		var celula := _celula_teclas(String(spec[0]), disp)
		if celula == null:
			continue
		_grade.add_child(celula)
		var ic := Icone.criar(StringName(spec[2]), 30)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_grade.add_child(ic)
		var acao := Label.new()
		acao.text = NomesBotoes.formatar(String(spec[1]), disp)
		acao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acao.custom_minimum_size = Vector2(0, 38)
		_grade.add_child(acao)
	# Aberto pela Pausa, o aviso de onde o guia fica não faz sentido; o rótulo vazio segura o botão à direita.
	_rodape.text = "" if na_pausa else NomesBotoes.formatar("Este guia fica na Pausa: {pausa} → Guia de controles.", disp)


## Célula das teclas de uma linha: cada {acao} vira um GlifoBotao; o resto ("+", "/", "(segure)") vira texto suave.
## null quando nenhuma ação da linha tem tecla no dispositivo (a linha fica de fora, como em linhas()).
func _celula_teclas(spec: String, disp: StringName) -> Control:
	var caixa := HBoxContainer.new()
	caixa.alignment = BoxContainer.ALIGNMENT_END
	caixa.add_theme_constant_override(&"separation", 6)
	caixa.size_flags_horizontal = Control.SIZE_FILL
	# Layout estável: a coluna das teclas tem largura mínima; a das ações não anda entre teclado e controle.
	caixa.custom_minimum_size.x = 200.0
	var tem_glifo := false
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	var pos := 0
	for m in re.search_all(spec):
		_texto_solto(caixa, spec.substr(pos, m.get_start() - pos))
		var nome_acao := StringName(m.get_string(1))
		if NomesBotoes.nome(nome_acao, disp) != "":
			var g := GlifoBotao.criar(nome_acao, 32.0)
			g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			caixa.add_child(g)
			tem_glifo = true
		pos = m.get_end()
	_texto_solto(caixa, spec.substr(pos))
	if not tem_glifo:
		caixa.free()
		return null
	return caixa


func _texto_solto(caixa: HBoxContainer, texto: String) -> void:
	texto = texto.strip_edges()
	if texto == "":
		return
	var l := Label.new()
	l.text = texto
	l.theme_type_variation = &"TextoSuave"
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caixa.add_child(l)


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(Tema.CARVAO, 0.7)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var painel := PanelContainer.new()
	painel.theme_type_variation = &"PainelOuro"
	centro.add_child(painel)
	var margem := MarginContainer.new()
	for lado: String in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 28)
	margem.add_theme_constant_override(&"margin_top", 18)
	margem.add_theme_constant_override(&"margin_bottom", 22)
	painel.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override(&"separation", 12)
	coluna.custom_minimum_size = Vector2(760, 0)
	margem.add_child(coluna)
	var cabecalho := HBoxContainer.new()
	cabecalho.add_theme_constant_override(&"separation", 14)
	coluna.add_child(cabecalho)
	var icone_titulo := Icone.criar(&"guia", 40)
	icone_titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecalho.add_child(icone_titulo)
	_titulo = Label.new()
	_titulo.theme_type_variation = &"TituloPainel"
	_titulo.add_theme_font_size_override(&"font_size", 32)
	cabecalho.add_child(_titulo)
	var linha := ColorRect.new()
	linha.custom_minimum_size = Vector2(0, 2)
	linha.color = Tema.OURO_ESCURO
	coluna.add_child(linha)
	_grade = GridContainer.new()
	_grade.columns = 3 # teclas, ícone da ação, ação
	_grade.add_theme_constant_override(&"h_separation", 16)
	_grade.add_theme_constant_override(&"v_separation", 6)
	coluna.add_child(_grade)
	var linha2 := ColorRect.new()
	linha2.custom_minimum_size = Vector2(0, 2)
	linha2.color = Tema.OURO_ESCURO
	coluna.add_child(linha2)
	var base := HBoxContainer.new()
	base.add_theme_constant_override(&"separation", 16)
	coluna.add_child(base)
	_rodape = Label.new()
	_rodape.theme_type_variation = &"TextoSuave"
	_rodape.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rodape.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	base.add_child(_rodape)
	_entendi = Button.new()
	_entendi.theme_type_variation = &"BotaoLutar"
	_entendi.text = "Entendi"
	_entendi.custom_minimum_size = Vector2(260, 50)
	_entendi.add_theme_font_size_override(&"font_size", 22)
	_entendi.size_flags_horizontal = Control.SIZE_SHRINK_END
	_entendi.pressed.connect(fechar)
	# O B também fecha: a dica dele fica ao lado do botão.
	var dica_b := BarraGlifos.criar([[&"voltar", "Fechar"]])
	dica_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	base.add_child(dica_b)
	base.add_child(_entendi)
	# Glifo de Confirmar dentro do botão, à esquerda (padrão do jogo).
	GlifoBotao.no_botao(_entendi, &"confirmar", 26.0)
	_icone_entendi = Icone.no_botao(_entendi, &"ok")


## Foco no Entendi/Voltar (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	_entendi.grab_focus()
