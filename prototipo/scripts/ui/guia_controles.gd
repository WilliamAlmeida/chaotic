class_name GuiaControles
extends Control
## Guia de controles (playtest de 2026-12-12: "as dicas no canto não ficam legais o tempo todo"): a lista de comandos da
## cena, mostrada sozinha na primeira vez que o jogador entra no Salão, na Região e na luta (Preferencias.guia_visto) e de
## novo pelo item "Guia de controles" da Pausa. Troca as teclas quando o dispositivo muda (Entrada.dispositivo_mudou).
## Fecha com "Entendi" ou com o botão de voltar (ui_cancel).
## Tela cheia sobre o jogo (docs/gui-conceito/telas-novas/guia-controles.webp, 2026-12-22): os comandos em duas colunas,
## em grupos com título dourado, no lado escuro; o personagem fica à direita (DeslocaLente).

## Emitido ao fechar.
signal fechado

const CENA := "res://cenas/ui/guia_controles.tscn"
const MOVIMENTO := "MOVIMENTO"
const SCANNER := "SCANNER"
const ACOES := "AÇÕES"
const COMBATE := "COMBATE"
const JOGO := "JOGO"
## Coluna da tela de cada grupo.
const COLUNAS := {MOVIMENTO: 0, SCANNER: 0, JOGO: 0, ACOES: 1, COMBATE: 1}

## Linhas [teclas, ação, grupo] por cena, na ordem de importância para quem chega. As teclas são marcadores {acao} do
## Input Map (NomesBotoes): trocar um botão no project.godot troca o guia sozinho.
const LINHAS := {
	&"salao": [
		["{mover}", "Mover", MOVIMENTO], ["{camera}", "Girar a câmera", MOVIMENTO],
		["{expl_correr}", "Liga e desliga a corrida", MOVIMENTO], ["{expl_pular}", "Pular", MOVIMENTO],
		["{expl_agachar}", "Agachar e levantar", MOVIMENTO],
		["{expl_interagir}", "Interagir", ACOES], ["{pausa}", "Pausa", ACOES],
	],
	&"regiao": [
		["{mover}", "Mover", MOVIMENTO], ["{camera}", "Girar a câmera", MOVIMENTO],
		["{expl_correr}", "Liga e desliga a corrida", MOVIMENTO], ["{expl_pular}", "Pular", MOVIMENTO],
		["{expl_agachar}", "Agachar (no capim alto, você se esconde)", MOVIMENTO],
		["{expl_mirar}", "Mirar o scanner", SCANNER], ["+ {expl_escanear}", "Escanear a criatura até MARCADA", SCANNER],
		["{expl_provocar}", "Segure e solte: jogar a pedra ({expl_interagir} cancela)", ACOES],
		["{expl_eco}", "Usar a chave (Queimar, Quebrar, Soprar, Molhar)", ACOES],
		["{expl_eco_trocar}", "Trocar de chave", ACOES],
		["{expl_interagir}", "Interagir", ACOES], ["{pausa}", "Pausa", ACOES],
	],
	&"luta": [
		["{mover}", "Mover", MOVIMENTO], ["{rede_esquivar}", "Esquivar", MOVIMENTO], ["{rede_pular}", "Pular", MOVIMENTO],
		["{travar_camera}", "Travar a câmera no oponente", MOVIMENTO],
		["{rede_basico}", "Ataque básico", COMBATE],
		["{rede_carta_1} {rede_carta_2} {rede_carta_3}", "Cartas da mão", COMBATE],
		["{rede_assinatura_1} {rede_assinatura_2}", "Habilidades da criatura", COMBATE], ["{rede_cantico}", "Cântico", COMBATE],
		["{rede_usar_equipamento}", "Usar o equipamento", COMBATE],
		["{pausa}", "Pausa", JOGO],
	],
}

const NOMES_CENA := {&"salao": "Salão da Rede", &"regiao": "Região", &"luta": "Luta"}
## Largura da coluna das teclas (px): fixa, para o texto não andar entre teclado e controle.
const LARGURA_TECLAS := 150.0
const FONTE := 26
## Entrada: cada linha desliza da esquerda um pouco depois da de cima.
const DESLIZE := 60.0
const DURACAO_ENTRADA := 0.3
const ATRASO_LINHA := 0.025

## Qual cena: &"salao", &"regiao" ou &"luta".
var cena: StringName = &"salao"

## Aberto pela Pausa: sem o rodapé "fica na Pausa" e o botão vira "Voltar".
var na_pausa := false

var _teclas := PackedStringArray()
var _acoes := PackedStringArray()

@onready var _entendi: Button = %Entendi


## Cria o guia por código.
static func criar(p_cena: StringName) -> GuiaControles:
	var g := (load(CENA) as PackedScene).instantiate() as GuiaControles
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
	_entendi.pressed.connect(fechar)
	# Só a tag de Confirmar, dentro do botão (padrão do GlifoBotao). O B/Esc também fecha, mas não aparece: o Enter
	# já fecha a tela e o botão não precisa de ícone (pedido de 2026-12-20).
	GlifoBotao.no_botao(_entendi, &"confirmar")
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)
	mostrar(cena)
	_entrar()


## Troca a cena mostrada e dá foco ao "Entendi".
func mostrar(p_cena: StringName) -> void:
	cena = p_cena
	if not is_node_ready():
		return
	%Local.text = NOMES_CENA.get(cena, "")
	_entendi.text = "Voltar" if na_pausa else "Entendi"
	# Voltar é azul-marinho como nas outras telas; o Entendi, que segue para o jogo, é o dourado.
	_entendi.theme_type_variation = &"" if na_pausa else &"BotaoOuro"
	if na_pausa:
		_entendi.remove_theme_stylebox_override(&"focus")
	else:
		_entendi.add_theme_stylebox_override(&"focus", ConstrutorTema.foco_moldura("botao_ouro", TelaResultado.FOCO_OURO))
	_preencher()
	_entendi.grab_focus()


func fechar() -> void:
	fechado.emit()


## Textos das teclas mostradas (para teste).
func teclas_mostradas() -> PackedStringArray:
	return _teclas


## Textos das ações mostradas (para teste).
func acoes_mostradas() -> PackedStringArray:
	return _acoes


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pausa"):
		get_viewport().set_input_as_handled()
		fechar()


func _ao_mudar_dispositivo(_tipo: StringName) -> void:
	_preencher()


func _preencher() -> void:
	var colunas: Array[VBoxContainer] = [%Coluna1, %Coluna2]
	for coluna in colunas:
		for filho in coluna.get_children():
			coluna.remove_child(filho)
			filho.queue_free()
	_teclas.clear()
	_acoes.clear()
	var disp := Entrada.dispositivo
	for linha: Array in linhas(cena, disp):
		_teclas.append(String(linha[0]))
		_acoes.append(String(linha[1]))
	var grupo := ""
	for spec: Array in LINHAS.get(cena, LINHAS[&"salao"]):
		var celula := _celula_teclas(String(spec[0]), disp)
		if celula == null:
			continue
		var coluna := colunas[int(COLUNAS[spec[2]])]
		if String(spec[2]) != grupo:
			grupo = spec[2]
			coluna.add_child(_titulo_grupo(grupo, coluna.get_child_count() > 0))
			celula.custom_minimum_size.y = 64.0
		coluna.add_child(_linha(celula, NomesBotoes.formatar(String(spec[1]), disp)))
	# Aberto pela Pausa, o aviso de onde o guia fica não faz sentido.
	%Rodape.text = "" if na_pausa else NomesBotoes.formatar("Este guia fica na Pausa ({pausa})", disp)


## Título dourado do grupo com um filete que some para a direita; `espaco` = afasta do grupo de cima.
func _titulo_grupo(texto: String, espaco: bool) -> Control:
	var l := Label.new()
	l.text = texto
	l.custom_minimum_size.y = 66.0 if espaco else 44.0
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
	l.add_theme_font_size_override(&"font_size", 22)
	l.add_theme_color_override(&"font_color", Tema.OURO)
	l.draw.connect(func() -> void:
		var y := l.size.y + 2.0
		var some := Color(Tema.OURO, 0.0)
		l.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(l.size.x, y), Vector2(l.size.x, y + 2.0), Vector2(0, y + 2.0)]),
				PackedColorArray([Tema.OURO, some, some, Tema.OURO])))
	return l


func _linha(celula: Control, texto: String) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.custom_minimum_size.y = 50.0
	linha.add_theme_constant_override(&"separation", 18)
	linha.add_child(celula)
	var acao := Label.new()
	acao.text = texto
	acao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acao.size_flags_vertical = Control.SIZE_FILL
	acao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	acao.add_theme_font_override(&"font", Tema.fonte("texto"))
	acao.add_theme_font_size_override(&"font_size", FONTE)
	acao.add_theme_constant_override(&"line_spacing", -4)
	linha.add_child(acao)
	return linha


## As linhas deslizam da esquerda, em sequência (depois do layout, que define a posição de cada uma).
func _entrar() -> void:
	%Colunas.modulate.a = 0.0
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(%Colunas, ^"modulate:a", 1.0, DURACAO_ENTRADA)
	for coluna: Control in [%Coluna1, %Coluna2]:
		for linha: Control in coluna.get_children():
			linha.position.x = -DESLIZE
			tw.tween_property(linha, ^"position:x", 0.0, DURACAO_ENTRADA).set_delay(linha.get_index() * ATRASO_LINHA)


## Célula das teclas de uma linha: cada {acao} vira um GlifoBotao; o resto ("+", "/", "(segure)") vira texto suave.
## null quando nenhuma ação da linha tem tecla no dispositivo (a linha fica de fora, como em linhas()).
func _celula_teclas(spec: String, disp: StringName) -> Control:
	var caixa := HBoxContainer.new()
	caixa.add_theme_constant_override(&"separation", 6)
	caixa.size_flags_horizontal = Control.SIZE_FILL
	caixa.custom_minimum_size.x = LARGURA_TECLAS
	var tem_glifo := false
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	var pos := 0
	for m in re.search_all(spec):
		_texto_solto(caixa, spec.substr(pos, m.get_start() - pos))
		var nome_acao := StringName(m.get_string(1))
		if NomesBotoes.nome(nome_acao, disp) != "":
			var g := GlifoBotao.criar(nome_acao, 34.0)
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


## Foco no Entendi/Voltar (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	_entendi.grab_focus()
