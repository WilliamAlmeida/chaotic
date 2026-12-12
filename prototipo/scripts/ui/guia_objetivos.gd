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

## Segundos que o cartão fica aberto (título e dica) depois que o objetivo muda; depois recolhe para só o título,
## mais apagado, para não disputar a tela com o jogo.
@export var tempo_aberto := 8.0
## Opacidade do cartão recolhido.
@export var alfa_recolhido := 0.55

## Raiz da cena (Regiao ou Salao); a raiz injeta.
var fonte: Node
## Objetivo mostrado agora (constante de RegrasGuia).
var objetivo: StringName = &""

## Margem do canto (px) e largura do texto do cartão (px).
const MARGEM := 24.0
const LARGURA := 470.0

var _coluna: VBoxContainer
var _painel: PanelContainer
var _titulo: Label
var _dica: Label
var _chip: Label
var _encontrou := false
var _marcada_ant: Criatura
var _arremessos_na_marca := 0
var _pulso := 0.0
var _aberto_t := 0.0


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
	_aberto_t = maxf(0.0, _aberto_t - delta)
	_dica.visible = aberto() and _dica.text != ""
	var alfa: float = 1.0 if aberto() else alfa_recolhido
	_pulso = maxf(0.0, _pulso - delta * 1.6)
	var cor := Color.WHITE.lerp(Color(1.7, 1.55, 0.9), _pulso)
	_painel.modulate = Color(cor.r, cor.g, cor.b, move_toward(_painel.modulate.a, alfa, delta * 2.0))
	queue_redraw()


## O cartão está aberto (mostra a dica); recolhido, só o título.
func aberto() -> bool:
	return _aberto_t > 0.0


## Chip "CORRENDO" (para teste).
func chip() -> Label:
	return _chip


## Desce o cartão para abrir espaço no topo (o período e o clima do mundo de Teralume ficam acima dele).
func definir_margem_topo(px: float) -> void:
	if _coluna != null:
		_coluna.position.y = px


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
		_aberto_t = tempo_aberto
	_titulo.text = RegrasGuia.texto(objetivo, Entrada.dispositivo, e)
	_dica.text = RegrasGuia.dica(objetivo, Entrada.dispositivo, e)
	var salao: Salao = fonte as Salao
	_painel.visible = salao == null or salao.camada_aberta() == null
	var expl: Explorador = (fonte.get(&"explorador") as Explorador) if fonte != null else null
	_chip.visible = expl != null and expl.corrida_ligada and _painel.visible
	if _chip.visible:
		_chip.text = "CORRENDO · %s desliga" % RegrasGuia.tecla(&"correr", Entrada.dispositivo)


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


## Objetivo no canto superior esquerdo sem caixa (direção F + H, design/ux/hud-regiao-conceitos.md): um losango
## dourado, o título numa linha e a dica embaixo enquanto o cartão está aberto; uma linha fina que some para a
## direita. O chip "CORRENDO" fica logo abaixo, como texto verde.
func _montar() -> void:
	_coluna = VBoxContainer.new()
	_coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coluna.position = Vector2(MARGEM + 30.0, MARGEM * 0.6)
	_coluna.add_theme_constant_override(&"separation", 4)
	add_child(_coluna)
	_painel = PanelContainer.new()
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	_coluna.add_child(_painel)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override(&"separation", 0)
	_painel.add_child(coluna)
	_titulo = _rotulo("", 27, Tema.TEXTO)
	_titulo.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo.custom_minimum_size = Vector2(LARGURA, 0)
	coluna.add_child(_titulo)
	_dica = _rotulo("", 19, Tema.TEXTO_SUAVE)
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size = Vector2(LARGURA, 0)
	coluna.add_child(_dica)
	_chip = _rotulo("", 19, ConstrutorTema.VIDA)
	_chip.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
	_chip.visible = false
	_coluna.add_child(_chip)


## Losango e linha que some, desenhados junto do texto (seguem a opacidade do título).
func _draw() -> void:
	if _painel == null or not _painel.visible:
		return
	var a: float = _painel.modulate.a
	var r := Rect2(_coluna.position + _painel.position, _painel.size)
	var c := Vector2(r.position.x - 18.0, r.position.y + 19.0)
	var l := 8.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -l), c + Vector2(l, 0), c + Vector2(0, l), c + Vector2(-l, 0)]),
			Color(ConstrutorTema.CARVAO, 0.6 * a))
	draw_polyline(PackedVector2Array([c + Vector2(0, -l), c + Vector2(l, 0), c + Vector2(0, l), c + Vector2(-l, 0),
			c + Vector2(0, -l)]), Color(ConstrutorTema.OURO, a), 1.5, true)
	draw_circle(c, 2.0, Color(ConstrutorTema.OURO, a))
	var y: float = r.end.y + 6.0
	var x0: float = r.position.x - 30.0
	var comprimento: float = LARGURA * 0.8
	for i: int in 12:
		var k0: float = float(i) / 12.0
		draw_line(Vector2(x0 + comprimento * k0, y), Vector2(x0 + comprimento * (k0 + 1.0 / 12.0), y),
				Color(ConstrutorTema.OURO, 0.7 * a * (1.0 - k0)), 1.5, true)


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override(&"outline_size", 5)
	return l
