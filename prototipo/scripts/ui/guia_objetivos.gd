class_name GuiaObjetivos
extends Control
## Guia de objetivos (playtest do Marco A, 2026-11-21: "as dicas no canto não bastam; falta um objetivo guiado
## passo a passo"). Um objetivo por vez, grande, no topo da tela, que avança conforme o jogador faz. Funciona na
## Região e no Salão: `fonte` é a raiz da cena (Regiao ou Salao) e o guia só LÊ o estado dela e do Jogo; a decisão
## fica em RegrasGuia. Mostra as teclas do dispositivo em uso (Entrada.dispositivo) e o estado "CORRENDO" (a
## corrida agora alterna). Não consome entrada.

## Quantas cartas o jogador tinha na última vez que abriu a Pasta (memória da sessão, entre cenas).
static var pasta_vista_cartas := 0

## Qual cena: RegrasGuia.REGIAO ou RegrasGuia.SALAO.
@export var cena: StringName = RegrasGuia.REGIAO

## Raiz da cena (Regiao ou Salao); a raiz injeta.
var fonte: Node
## Objetivo mostrado agora (constante de RegrasGuia).
var objetivo: StringName = &""

var _painel: PanelContainer
var _titulo: Label
var _dica: Label
var _chip: Label
var _encontrou := false
var _marcada_ant: Criatura
var _arremessos_na_marca := 0
var _pulso := 0.0


## Cria o guia por código (o Salão usa: uma linha no _ready).
static func criar(p_cena: StringName, p_fonte: Node) -> GuiaObjetivos:
	var g := GuiaObjetivos.new()
	g.name = "GuiaObjetivos"
	g.cena = p_cena
	g.fonte = p_fonte
	return g


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_montar()
	atualizar()


func _process(delta: float) -> void:
	atualizar()
	if _pulso > 0.0:
		_pulso = maxf(0.0, _pulso - delta * 1.6)
		_painel.modulate = Color.WHITE.lerp(Color(1.7, 1.55, 0.9), _pulso)


## Desce o painel para abrir espaço no topo (a bússola do mundo de Teralume fica acima dele).
func definir_margem_topo(px: float) -> void:
	if _painel != null:
		_painel.offset_top = px


## Texto grande do objetivo atual.
func texto_objetivo() -> String:
	return _titulo.text


## Texto da linha de apoio.
func texto_dica() -> String:
	return _dica.text


## Estado lido da cena e do Jogo, no formato de RegrasGuia.objetivo.
func estado() -> Dictionary:
	var e: Dictionary = {"cena": cena}
	var est: EstadoJogo = Jogo.estado
	var cartas: int = est.colecao.scans.size() if est != null else 0
	if cartas < pasta_vista_cartas:
		pasta_vista_cartas = 0
	var npcs: Array[NpcDados] = Dados.npcs_em_ordem()
	if not npcs.is_empty() and est != null:
		e["oponente"] = npcs[0].nome if npcs[0].nome != "" else "Novato"
		e["oponente_vencido"] = est.npcs_vencidos.has(StringName(npcs[0].id))
	var salao: Salao = fonte as Salao
	if salao != null and salao.camada_aberta() is TelaPasta:
		pasta_vista_cartas = cartas
	var regiao: Regiao = fonte as Regiao
	if regiao != null and regiao.scan != null and regiao.scan.ajustes != null:
		var scan: Scan = regiao.scan
		var marcada: Criatura = scan.marcada if is_instance_valid(scan.marcada) else null
		if marcada != _marcada_ant:
			_marcada_ant = marcada
			_arremessos_na_marca = regiao.provocacao.arremessos
		e["marcada"] = marcada != null
		e["marcando"] = scan.progresso > 0.0
		e["registrados"] = scan.n_registrados()
		e["total"] = marcada.especie.poderes_assinatura.size() if marcada != null else 2
		e["provocou"] = regiao.provocacao.arremessos > _arremessos_na_marca
		e["criatura_perto"] = _criatura_perto(regiao)
	e["cartas"] = cartas
	e["pasta_vista_cartas"] = pasta_vista_cartas
	return e


## Recalcula o objetivo e reescreve os textos (chamado todo quadro; barato).
func atualizar() -> void:
	if _titulo == null:
		return
	var e: Dictionary = estado()
	var novo: StringName = RegrasGuia.objetivo(e)
	if novo != objetivo:
		objetivo = novo
		_pulso = 1.0
	_titulo.text = RegrasGuia.texto(objetivo, Entrada.dispositivo, e)
	_dica.text = RegrasGuia.dica(objetivo, Entrada.dispositivo, e)
	var salao: Salao = fonte as Salao
	_painel.visible = salao == null or salao.camada_aberta() == null
	var expl: Explorador = (fonte.get(&"explorador") as Explorador) if fonte != null else null
	_chip.visible = expl != null and expl.corrida_ligada and _painel.visible
	if _chip.visible:
		_chip.text = "CORRENDO  (%s desliga)" % RegrasGuia.tecla(&"correr", Entrada.dispositivo)


## Uma criatura conta como encontrada quando está perto e na tela; deixa de contar quando todas ficam longe.
func _criatura_perto(regiao: Regiao) -> bool:
	var raio: float = regiao.explorador.ajustes.raio_encontrar
	var p: Vector3 = regiao.explorador.global_position
	var olho: Camera3D = regiao.camera.camera
	var alguma_por_perto := false
	for c: Criatura in regiao.lista_criaturas():
		if not is_instance_valid(c) or not c.is_inside_tree():
			continue
		var d: float = p.distance_to(c.global_position)
		if d <= raio * 1.5:
			alguma_por_perto = true
		if d <= raio and olho.is_position_in_frustum(c.global_position + Vector3.UP):
			_encontrou = true
	if not alguma_por_perto:
		_encontrou = false
	return _encontrou


func _montar() -> void:
	_painel = PanelContainer.new()
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.anchor_left = 0.5
	_painel.anchor_right = 0.5
	_painel.offset_left = -490.0
	_painel.offset_right = 490.0
	_painel.offset_top = 12.0
	_painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(Tema.CARVAO, 0.88)
	fundo.border_color = Tema.OURO
	fundo.set_border_width_all(2)
	fundo.set_corner_radius_all(8)
	fundo.set_content_margin_all(10)
	_painel.add_theme_stylebox_override(&"panel", fundo)
	add_child(_painel)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override(&"separation", 0)
	_painel.add_child(coluna)
	var rotulo: Label = _rotulo("OBJETIVO", 16, Tema.OURO)
	coluna.add_child(rotulo)
	_titulo = _rotulo("", 36, Tema.TEXTO)
	_titulo.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
	_titulo.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	_titulo.add_theme_constant_override(&"outline_size", 6)
	coluna.add_child(_titulo)
	_dica = _rotulo("", 19, Tema.TEXTO_SUAVE)
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size = Vector2(940, 0)
	coluna.add_child(_dica)
	_chip = Label.new()
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.position = Vector2(20, 20)
	_chip.add_theme_font_size_override(&"font_size", 22)
	_chip.add_theme_color_override(&"font_color", Tema.TEXTO)
	var verde := StyleBoxFlat.new()
	verde.bg_color = Color(Tema.VERDE_ATIVO, 0.92)
	verde.set_corner_radius_all(6)
	verde.set_content_margin_all(8)
	_chip.add_theme_stylebox_override(&"normal", verde)
	_chip.visible = false
	add_child(_chip)


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	return l
