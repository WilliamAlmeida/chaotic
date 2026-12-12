class_name GuiaControles
extends Control
## Guia de controles (playtest de 2026-12-12: "as dicas no canto não ficam legais o tempo todo"). Um painel no meio
## da tela com a lista de comandos da cena, mostrado sozinho na primeira vez que o jogador entra no Salão e na
## Região (Preferencias.guia_visto) e de novo pelo botão "Guia de controles" da Pausa. Troca as teclas quando o
## dispositivo muda (Entrada.dispositivo_mudou). Fecha com "Entendi" ou com o botão de voltar (ui_cancel).

## Emitido ao fechar.
signal fechado

## Linhas [teclas, ação] por cena, na ordem de importância para quem chega. As teclas são marcadores {acao} do
## Input Map (NomesBotoes): trocar um botão no project.godot troca o guia sozinho.
const LINHAS := {
	&"salao": [
		["{mover}", "Mover"], ["{camera}", "Girar a câmera"], ["{expl_correr}", "Liga e desliga a corrida"],
		["{expl_pular}", "Pular"], ["{expl_agachar}", "Agachar e levantar"],
		["{expl_interagir}", "Interagir"],
		["{pausa}", "Pausa (o guia de controles fica lá)"],
	],
	&"regiao": [
		["{mover}", "Mover"], ["{camera}", "Girar a câmera"], ["{expl_correr}", "Liga e desliga a corrida"],
		["{expl_pular}", "Pular"], ["{expl_agachar}", "Agachar (no capim alto, você fica escondido)"],
		["{expl_mirar}", "Mirar o scanner"], ["+ {expl_escanear}", "Escanear a criatura até MARCADA"],
		["{expl_provocar} (segure e solte)", "Jogar a pedra para provocar; {expl_interagir} cancela"],
		["{expl_eco}", "Usar o eco (segure: escolher entre todos)"],
		["{expl_eco_trocar}", "Trocar de eco (segure: escolher entre todos)"],
		["{expl_interagir}", "Interagir"], ["{pausa}", "Pausa (o guia de controles fica lá)"],
	],
	&"luta": [
		["{mover}", "Mover"], ["{rede_basico}", "Ataque básico"],
		["{rede_carta_1} {rede_carta_2} {rede_carta_3}", "Cartas da mão"],
		["{rede_assinatura_1}  /  {rede_assinatura_2}", "Habilidades do monstro"], ["{rede_cantico}", "Cântico"],
		["{rede_usar_equipamento}", "Usar o equipamento"], ["{rede_esquivar}", "Esquivar"],
		["{rede_pular}", "Pular"], ["{travar_camera}", "Travar a câmera no oponente"],
		["{dica_luta} (segure)", "Mostrar os comandos na tela"], ["{pausa}", "Pausa"],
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
var _rodape: Label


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
	_rodape.visible = not na_pausa
	_entendi.text = "Voltar" if na_pausa else "Entendi"
	_preencher()
	_entendi.grab_focus()


func fechar() -> void:
	fechado.emit()


## Textos das teclas mostradas (para teste).
func teclas_mostradas() -> PackedStringArray:
	var r := PackedStringArray()
	for i in range(0, _grade.get_child_count(), 2):
		r.append((_grade.get_child(i).get_child(0) as Label).text)
	return r


## Textos das ações mostradas (para teste).
func acoes_mostradas() -> PackedStringArray:
	var r := PackedStringArray()
	for i in range(1, _grade.get_child_count(), 2):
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
	for linha: Array in linhas(cena, Entrada.dispositivo):
		_grade.add_child(_chip(String(linha[0])))
		var acao := Label.new()
		acao.text = String(linha[1])
		acao.add_theme_font_size_override(&"font_size", 20)
		acao.add_theme_color_override(&"font_color", Tema.TEXTO)
		acao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grade.add_child(acao)


func _chip(texto: String) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override(&"panel", Tema.caixa(Tema.MEDIO, Tema.OURO_ESCURO, 1, 6))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override(&"font_size", 18)
	l.add_theme_color_override(&"font_color", Tema.OURO_CLARO)
	l.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(l)
	return chip


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var painel := PanelContainer.new()
	var estilo := Tema.caixa(Color(Tema.CARVAO, 0.96), Tema.OURO, 2, 10)
	estilo.set_content_margin_all(22)
	painel.add_theme_stylebox_override(&"panel", estilo)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override(&"separation", 14)
	coluna.custom_minimum_size = Vector2(720, 0)
	painel.add_child(coluna)
	_titulo = Label.new()
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.add_theme_font_size_override(&"font_size", 34)
	_titulo.add_theme_color_override(&"font_color", Tema.OURO)
	_titulo.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
	coluna.add_child(_titulo)
	_grade = GridContainer.new()
	_grade.columns = 2
	_grade.add_theme_constant_override(&"h_separation", 18)
	_grade.add_theme_constant_override(&"v_separation", 8)
	coluna.add_child(_grade)
	var rodape := Label.new()
	_rodape = rodape
	rodape.text = "Este guia fica na Pausa: Esc ou Start → Guia de controles."
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rodape.add_theme_font_size_override(&"font_size", 16)
	rodape.add_theme_color_override(&"font_color", Tema.TEXTO_SUAVE)
	coluna.add_child(rodape)
	_entendi = Button.new()
	_entendi.text = "Entendi"
	_entendi.custom_minimum_size = Vector2(220, 48)
	_entendi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_entendi.pressed.connect(fechar)
	coluna.add_child(_entendi)
