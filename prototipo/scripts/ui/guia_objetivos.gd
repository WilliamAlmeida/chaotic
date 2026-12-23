class_name GuiaObjetivos
extends Control
## Guia de objetivos (playtest do Marco A, 2026-11-21: "as dicas no canto não bastam; falta um objetivo guiado
## passo a passo"). Um objetivo por vez, grande, no topo da tela, que avança conforme o jogador faz. Funciona na
## Região e no Salão: `fonte` é a raiz da cena (Regiao ou Salao) e o guia só LÊ o estado dela e do Jogo; a decisão
## fica em RegrasGuia. Mostra as teclas do dispositivo em uso (Entrada.dispositivo). A corrida
## ligada aparece como ícone no canto da postura da HUD, não aqui. Não consome entrada.

## Quantas cartas o jogador tinha na última vez que abriu a Pasta (memória da sessão, entre cenas).
static var pasta_vista_cartas := 0

## Grupo do guia em cena (a Pausa lê o objetivo por ele).
const GRUPO: StringName = &"guia_objetivos"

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
## Contorno (px) das letras do objetivo, que ficam soltas sobre o cenário.
const CONTORNO_TEXTO := 7

var _coluna: VBoxContainer
var _painel: PanelContainer
var _titulo: TextoComGlifos
var _dica: TextoComGlifos
var _encontrou := false
var _marcada_ant: Criatura
var _arremessos_na_marca := 0
var _pulso := 0.0
var _aberto_t := 0.0
## Resumo do último estado lido (Dictionary.hash) e se há algo a reaplicar (texto, cartão, visibilidade). O guia só
## reescreve os textos e redesenha quando o estado muda ou enquanto anima (pulso, abrir e recolher o cartão).
var _estado_hash := 0
var _sujo := true


## Cria o guia por código (o Salão usa: uma linha no _ready).
static func criar(p_cena: StringName, p_fonte: Node) -> GuiaObjetivos:
	var g := GuiaObjetivos.new()
	g.name = "GuiaObjetivos"
	g.cena = p_cena
	g.fonte = p_fonte
	return g


func _ready() -> void:
	add_to_group(GRUPO)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_montar()
	# O losango e a faixa seguem o retângulo do cartão: redesenha só quando ele muda de tamanho ou de lugar.
	_painel.item_rect_changed.connect(queue_redraw)
	atualizar()


func _process(delta: float) -> void:
	atualizar()
	if not _sujo and not _animando():
		return
	_sujo = false
	_aberto_t = maxf(0.0, _aberto_t - delta)
	# Layout estável: com o guia aberto, a dica guarda o lugar (2 linhas) e só aparece quando tem texto; o cartão não
	# encolhe e a linha dourada não pula.
	_dica.visible = aberto()
	_dica.modulate.a = 1.0 if _dica.molde != "" else 0.0
	var alfa: float = 1.0 if aberto() else alfa_recolhido
	_pulso = maxf(0.0, _pulso - delta * 1.6)
	var cor := Color.WHITE.lerp(Color(1.7, 1.55, 0.9), _pulso)
	_painel.modulate = Color(cor.r, cor.g, cor.b, move_toward(_painel.modulate.a, alfa, delta * 2.0))
	queue_redraw()


## O cartão está aberto (mostra a dica); recolhido, só o título.
func aberto() -> bool:
	return _aberto_t > 0.0


## Há animação em curso: pulso do objetivo novo, contagem para recolher o cartão ou o fade até a opacidade-alvo.
func _animando() -> bool:
	var alvo: float = 1.0 if aberto() else alfa_recolhido
	return _pulso > 0.0 or _aberto_t > 0.0 or not is_equal_approx(_painel.modulate.a, alvo)


## Desce o cartão para abrir espaço no topo (o período e o clima do mundo de Teralume ficam acima dele).
func definir_margem_topo(px: float) -> void:
	if _coluna != null:
		_coluna.position.y = px
		queue_redraw()


## Texto grande do objetivo atual.
func texto_objetivo() -> String:
	return _titulo.texto()


## Texto da linha de apoio.
func texto_dica() -> String:
	return _dica.texto()


## Estado lido da cena e do Jogo, no formato de RegrasGuia.objetivo.
func estado() -> Dictionary:
	var e: Dictionary = {"cena": cena}
	var est: EstadoJogo = Jogo.estado
	var cartas: int = est.colecao.scans.size() if est != null else 0
	if cartas < pasta_vista_cartas:
		pasta_vista_cartas = 0
	var npcs: Array[NpcDados] = Dados.npcs_em_ordem()
	if not npcs.is_empty() and est != null:
		# O próximo rival da escada até o último; depois, jogo livre (plano de finalização v1, F1).
		var proximo := EscadaNpcs.proximo(npcs, est.npcs_vencidos)
		e["oponente"] = proximo.nome if proximo.nome != "" else "Novato"
		e["oponente_artigo"] = proximo.artigo
		# H1: o próximo ainda não foi encontrado na região dele: o guia manda procurá-lo lá.
		if proximo.acampamento != null and not EscadaNpcs.conhecido(proximo, npcs, est.npcs_vencidos,
				est.npcs_conhecidos):
			e["oponente_onde"] = proximo.acampamento.onde()
			e["oponente_regiao"] = proximo.acampamento.regiao
		e["vencidos"] = EscadaNpcs.quantos_vencidos(npcs, est.npcs_vencidos)
		e["escada_completa"] = EscadaNpcs.completa(npcs, est.npcs_vencidos)
		if RegrasRecaida.pendente_estado(est):
			e["recaida"] = Dados.monstro(RegrasRecaida.especie(est.colecao.scans)).nome
		if e["escada_completa"]:
			e["especies"] = RegrasFinal.especies_escaneadas(est.colecao)
			e["especies_total"] = Dados.monstros.size()
	var salao: Salao = fonte as Salao
	if salao != null and salao.camada_aberta() is TelaPasta:
		pasta_vista_cartas = cartas
	var mundo := fonte as MundoTeralume
	if mundo != null:
		e["regiao_atual"] = mundo.regiao_atual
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


## Lê o estado e, se ele mudou desde a última leitura, recalcula o objetivo e reescreve os textos. Barato quando nada
## mudou: o `_process` chama todo quadro; os testes chamam direto.
func atualizar() -> void:
	if _titulo == null:
		return
	var e: Dictionary = estado()
	var hash_novo: int = e.hash()
	if hash_novo != _estado_hash or _sujo:
		_estado_hash = hash_novo
		_sujo = true
		var novo: StringName = RegrasGuia.objetivo(e)
		if novo != objetivo:
			objetivo = novo
			_pulso = 1.0
			_aberto_t = tempo_aberto
		# As teclas aparecem como a tag do botão no meio da frase (TextoComGlifos), não como nome escrito.
		_titulo.molde = RegrasGuia.molde_texto(objetivo, e)
		_dica.molde = RegrasGuia.molde_dica(objetivo, e)
	var salao: Salao = fonte as Salao
	var visivel: bool = salao == null or salao.camada_aberta() == null
	if visivel != _painel.visible:
		_painel.visible = visivel
		_sujo = true
		queue_redraw()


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
## direita.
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
	# Texto solto sobre o cenário (auditoria de interface de 2026-12-19: sumia no céu claro): contorno forte,
	# sombra e a faixa escura do _draw atrás.
	_titulo = TextoComGlifos.criar(27, Tema.fonte("texto_negrito"), Tema.TEXTO, CONTORNO_TEXTO).com_sombra()
	_titulo.custom_minimum_size = Vector2(LARGURA, 0)
	coluna.add_child(_titulo)
	_dica = TextoComGlifos.criar(21, Tema.fonte("texto"), Tema.TEXTO_SUAVE.lightened(0.15), CONTORNO_TEXTO).com_sombra()
	_dica.custom_minimum_size = Vector2(LARGURA, 54)
	coluna.add_child(_dica)


## Losango e linha que some, desenhados junto do texto (seguem a opacidade do título).
func _draw() -> void:
	if _painel == null or not _painel.visible:
		return
	var a: float = _painel.modulate.a
	var r := Rect2(_coluna.position + _painel.position, _painel.size)
	_desenhar_faixa(r, a)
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


## Faixa escura e suave atrás do objetivo, que some para a direita e para baixo: separa o texto do céu e das árvores
## sem virar uma caixa. Encostada no topo e na esquerda da tela (pedido de 2026-12-20): sem borda dura nesses lados,
## o único fim visível é o degradê da direita.
func _desenhar_faixa(r: Rect2, a: float) -> void:
	# Corpo cheio até um pouco abaixo do texto; daí some para a direita e para baixo (degradê de baixo: pedido de
	# 2026-12-20, sem borda dura em nenhum lado).
	var fim := r.end + Vector2(120.0, 6.0)
	var meio := fim.x * 0.55
	var base := fim.y + 26.0
	var cor := Color(ConstrutorTema.CARVAO, 0.5 * a)
	var nada := Color(ConstrutorTema.CARVAO, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(meio, 0), Vector2(meio, fim.y), Vector2(0, fim.y)]),
			PackedColorArray([cor, cor, cor, cor]))
	draw_polygon(PackedVector2Array([Vector2(meio, 0), Vector2(fim.x, 0), Vector2(fim.x, fim.y), Vector2(meio, fim.y)]),
			PackedColorArray([cor, nada, nada, cor]))
	draw_polygon(PackedVector2Array([Vector2(0, fim.y), Vector2(meio, fim.y), Vector2(meio, base), Vector2(0, base)]),
			PackedColorArray([cor, cor, nada, nada]))
	draw_polygon(PackedVector2Array([Vector2(meio, fim.y), Vector2(fim.x, fim.y), Vector2(fim.x, base),
			Vector2(meio, base)]), PackedColorArray([cor, nada, nada, nada]))

