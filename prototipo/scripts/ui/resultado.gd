class_name TelaResultado
extends Control
## Camada de Resultado (fluxo-de-cenas R6, R9; ADR-0004): vitória ou derrota, placar de rounds (uma estrela por
## rodada vencida), a duração, a fala do NPC num balão com o retrato do rival e o selo da criatura dele (fora do
## treino), a carta de Local ganha na 1ª vitória sobre o NPC, o próximo adversário destravado na escada
## (ia-de-duelista.md, regra 12), Revanche e Voltar ao Salão. Funciona só com o controle: A = Revanche e B = Voltar ao Salão direto (o A também é
## o pulo da luta e era consumido antes de chegar ao botão; playtest 2026-12-13), com os glifos nos botões.
## Com recompensa, a tela tem duas etapas (playtest 2026-12-19): primeiro o resultado, com "Ver recompensas"; depois
## as recompensas em destaque (carta grande e o adversário destravado), com Revanche e Voltar ao Salão.

signal revanche_pedida
signal voltar_pedido

const COR_DERROTA := Color("#ff6b5a")
## Entrada: o painel desce e aparece; o título encolhe até o tamanho final e depois pulsa devagar.
const DURACAO_ENTRADA := 0.35
const DESCIDA_ENTRADA := 70.0
const DURACAO_TITULO := 0.5
const ESCALA_TITULO_INICIAL := 1.35
## Velocidade da respiração do brilho atrás do título.
const VELOCIDADE_PULSO := 2.4
## Raio dos cantos da moldura do retrato do rival.
const RAIO_RETRATO := 12
## Textura de brilho radial suave (gerada uma vez), esticada em elipses atrás do título.
static var _textura_brilho: GradientTexture2D
## Largura (px) do esmaecer nas bordas do painel e a textura dele (gerada uma vez).
const ESMAECER := 64.0
static var _textura_fade: ImageTexture
## Segundos depois de abrir em que A e B do controle são ignorados: o A apertado no fim da luta não dispara a
## Revanche sem querer.
const CARENCIA_ENTRADA := 0.4
## Segundos depois de passar às recompensas em que o A é ignorado (o mesmo toque não vira Revanche).
const CARENCIA_ETAPA := 0.3
## Entrada da etapa de recompensas: o conteúdo aparece e a carta cresce até o tamanho final.
const DURACAO_REVELAR := 0.45
const ESCALA_CARTA_INICIAL := 0.6

var _vitoria := true
var _cor_borda := Tema.OURO
var _rounds_jogador := 0
var _rounds_oponente := 0
var _monstro_npc: MonstroDados
## Rival que fala no balão (cor da moldura do retrato).
var _npc_fala: NpcDados
var _t := 0.0
## Dica para a revanche (derrota), no lugar da carta ganha (melhorias P5).
var _dica: Label
var _titulo_recompensas := ""
## A vitória trouxe carta ou adversário novo: a tela tem a etapa de recompensas.
var _tem_recompensa := false
var _na_etapa_recompensas := false
var _t_etapa := 0.0

@onready var _titulo: Label = %Titulo
@onready var _detalhe: Label = %Detalhe
@onready var _recompensa: Label = %Recompensa
@onready var _revanche: Button = %Revanche
@onready var _voltar: Button = %Voltar
@onready var _continuar: Button = %Continuar
@onready var _centro: Control = %Centro
@onready var _cabecalho: Control = %Cabecalho


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	_revanche.pressed.connect(revanche_pedida.emit)
	_voltar.pressed.connect(voltar_pedido.emit)
	_continuar.pressed.connect(ver_recompensas)
	%CartaGanha.draw.connect(_desenhar_brilho_carta)
	var relogio := Icone.criar(&"relogio", 24)
	relogio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	%Duracao.add_child(relogio)
	%Duracao.move_child(relogio, 0)
	_cabecalho.draw.connect(_desenhar_cabecalho)
	%EstrelasJogador.draw.connect(_desenhar_estrelas.bind(%EstrelasJogador, true))
	%EstrelasOponente.draw.connect(_desenhar_estrelas.bind(%EstrelasOponente, false))
	%MolduraRetrato.draw.connect(_desenhar_moldura_retrato)
	%Balao.draw.connect(_desenhar_rabicho)
	%Balao.add_theme_stylebox_override(&"panel", _caixa_com_margem(Tema.PERGAMINHO, Tema.OURO_ESCURO, 2, 14, 22, 12))
	_titulo.resized.connect(func() -> void: _titulo.pivot_offset = _titulo.size / 2.0)
	# O retrato é desenhado pela moldura, recortado nos cantos; o nó só guarda a textura.
	%Imagem.visible = false
	_aplicar_cores()
	_montar_dica()
	_reservar(%Recompensas, false)
	_reservar(%Fala, false)
	%Placar.visible = false
	_entrar()
	foco_inicial.call_deferred()
	# B fixo no Voltar (o B sempre volta); o A aperta o botão com o foco, e a dica dele vai junto.
	GlifoBotao.no_botao(_voltar, &"voltar")
	# Ícone de botão (padrão do guia de interface): mesma função, mesmo ícone em toda tela.
	Icone.no_botao(_revanche, &"reiniciar")
	Icone.no_botao(_voltar, &"salao")
	Icone.no_botao(_continuar, &"cartas")
	for b: Button in [_continuar, _revanche, _voltar]:
		GlifoBotao.no_foco(b)


## A do controle aperta o botão com o foco (ele começa na Revanche, ou em "Ver recompensas") e B volta ao Salão,
## antes de qualquer outro nó ler o botão (o A também é o pulo da luta). Nos primeiros CARENCIA_ENTRADA s, os dois
## são ignorados; logo depois de passar às recompensas, o A também.
func _input(event: InputEvent) -> void:
	var botao := event as InputEventJoypadButton
	if botao == null or not botao.pressed or not is_visible_in_tree():
		return
	if botao.button_index != JOY_BUTTON_A and botao.button_index != JOY_BUTTON_B:
		return
	get_viewport().set_input_as_handled()
	if _t < CARENCIA_ENTRADA:
		return
	var foco := get_viewport().gui_get_focus_owner()
	if botao.button_index == JOY_BUTTON_B or foco == _voltar:
		voltar_pedido.emit()
	elif _tem_recompensa and not _na_etapa_recompensas:
		ver_recompensas()
	elif not _na_etapa_recompensas or _t_etapa >= CARENCIA_ETAPA:
		revanche_pedida.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		voltar_pedido.emit()


## O título entra encolhendo e para em escala 1 exata: escalar o texto o tempo todo fazia as letras tremerem
## (playtest 2026-12-19). Depois disso, só o brilho atrás dele respira (alfa, que não treme).
func _process(delta: float) -> void:
	_t += delta
	_t_etapa += delta
	var k := clampf(_t / DURACAO_TITULO, 0.0, 1.0)
	_titulo.scale = Vector2.ONE * (lerpf(ESCALA_TITULO_INICIAL, 1.0, _suavizar_volta(k)) if k < 1.0 else 1.0)
	_cabecalho.queue_redraw()
	if _na_etapa_recompensas:
		%CartaGanha.queue_redraw()


## Preenche a tela com o resultado da luta.
func mostrar(resultado: ResultadoLuta) -> void:
	_vitoria = resultado.vitoria_jogador
	_titulo.text = "VITÓRIA!" if _vitoria else "DERROTA"
	_aplicar_cores()
	_mostrar_placar(resultado.rounds)
	_detalhe.text = _formatar_tempo(resultado.tempo)
	_detalhe.tooltip_text = "Duração da luta"

	var npc: NpcDados = resultado.config.npc if resultado.config != null else null
	var treino := resultado.config != null and resultado.config.modo_treino
	_mostrar_fala(npc if not treino else null)
	%RotuloOponente.text = npc.nome.to_upper() if npc != null and npc.nome != "" else "OPONENTE"

	var tem_local := resultado.local_ganho != null
	if tem_local:
		_recompensa.text = resultado.local_ganho.nome
		(%CartaLocal as CartaVisual).definir("local", resultado.local_ganho)
	_reservar(%CartaGanha, tem_local)
	var seguinte: NpcDados = null
	if resultado.primeira_vitoria and npc != null:
		seguinte = EscadaNpcs.npc_seguinte(npc, Dados.npcs_em_ordem())
	_montar_novo_adversario(seguinte)
	_tem_recompensa = _vitoria and (tem_local or seguinte != null)
	_na_etapa_recompensas = false
	# Com recompensa, ela fica para a 2ª etapa; a 1ª mostra só o resultado.
	_reservar(%Recompensas, false)
	_continuar.visible = _tem_recompensa
	_revanche.visible = not _tem_recompensa
	if not _vitoria:
		_mostrar_dica(DicaRevanche.texto(resultado.motivo, npc if not treino else null))
	foco_inicial()


## 2ª etapa (só com recompensa): troca o placar e a fala pela carta ganha em destaque e o adversário destravado,
## e os botões passam a Revanche e Voltar ao Salão.
func ver_recompensas() -> void:
	if not _tem_recompensa or _na_etapa_recompensas:
		return
	_na_etapa_recompensas = true
	_t_etapa = 0.0
	%Placar.visible = false
	%Fala.visible = false
	_reservar(%Recompensas, true)
	_continuar.visible = false
	_revanche.visible = true
	_revanche.grab_focus()
	var conteudo := %Recompensas as Control
	conteudo.modulate.a = 0.0
	var carta := %CartaLocal as Control
	carta.pivot_offset = carta.custom_minimum_size / 2.0
	carta.scale = Vector2.ONE * ESCALA_CARTA_INICIAL
	var novo := %NovoAdversario as Control
	novo.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(conteudo, ^"modulate:a", 1.0, DURACAO_REVELAR * 0.5)
	tw.tween_property(carta, ^"scale", Vector2.ONE, DURACAO_REVELAR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(novo, ^"modulate:a", 1.0, DURACAO_REVELAR * 0.6).set_delay(DURACAO_REVELAR * 0.6)


## true na etapa das recompensas.
func na_etapa_recompensas() -> bool:
	return _na_etapa_recompensas


## Texto da dica de revanche à vista ("" na vitória).
func dica_revanche() -> String:
	return _dica.text if _dica != null and _dica.visible and %Recompensas.visible else ""


## Label da dica, criado aqui (fora da cena) logo depois da carta ganha. Ela ocupa o lugar da carta na derrota.
func _montar_dica() -> void:
	_titulo_recompensas = (%Recompensas.get_node(^"TituloRecompensas") as Label).text
	_dica = Label.new()
	_dica.name = "DicaRevanche"
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dica.max_lines_visible = 4
	_dica.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dica.add_theme_font_override(&"font", Tema.fonte("texto"))
	_dica.add_theme_font_size_override(&"font_size", 22)
	_dica.add_theme_color_override(&"font_color", Tema.TEXTO)
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dica.visible = false
	%Recompensas.add_child(_dica)
	%Recompensas.move_child(_dica, %CartaGanha.get_index() + 1)


func _mostrar_dica(texto: String) -> void:
	if texto == "":
		return
	_dica.text = texto
	%CartaGanha.visible = false
	_dica.visible = true
	(%Recompensas.get_node(^"TituloRecompensas") as Label).text = DicaRevanche.TITULO
	_reservar(%Recompensas, true)


## true se a carta de Cenário ganha aparece.
func recompensa_aparece() -> bool:
	return %Recompensas.visible and %CartaGanha.visible


## Cada parte só ocupa espaço quando tem o que mostrar: o painel encolhe sem recompensa em vez de deixar um vão
## vazio (playtest 2026-12-19); o painel fica centrado na tela.
func _reservar(no: CanvasItem, mostrar: bool) -> void:
	no.visible = mostrar


## Painel desce de cima e aparece; o véu escurece.
func _entrar() -> void:
	_t = 0.0
	_centro.position.y = -DESCIDA_ENTRADA
	_centro.modulate.a = 0.0
	%Fundo.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_centro, ^"position:y", 0.0, DURACAO_ENTRADA).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_centro, ^"modulate:a", 1.0, DURACAO_ENTRADA)
	tw.tween_property(%Fundo, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.7)


func _aplicar_cores() -> void:
	_cor_borda = Tema.OURO if _vitoria else Tema.VERMELHO
	_titulo.add_theme_color_override("font_color", Tema.OURO_CLARO if _vitoria else COR_DERROTA)
	# Sem moldura nem brilho na borda: o fundo escurece e some aos poucos nas bordas (playtest 2026-12-19).
	var fundo := Color(0.05, 0.07, 0.11, 0.96) if _vitoria else Color(0.11, 0.05, 0.06, 0.96)
	%Painel.add_theme_stylebox_override(&"panel", _fundo_esmaecido(fundo))
	# Botões na cor do resultado: dourados na vitória, vermelhos na derrota (os da tela inicial).
	var variacao := &"BotaoOuro" if _vitoria else &"BotaoPerigo"
	for b: Button in [_continuar, _revanche, _voltar]:
		b.theme_type_variation = variacao
		var icone := b.get_node_or_null(^"Icone") as Icone
		if icone != null:
			icone.paleta = &"ouro" if _vitoria else &"perigo"
	_cabecalho.queue_redraw()


func _mostrar_placar(rounds: String) -> void:
	var partes := rounds.split("-")
	var valido := partes.size() == 2 and partes[0].strip_edges().is_valid_int() and partes[1].strip_edges().is_valid_int()
	%Placar.visible = valido
	if not valido:
		return
	_rounds_jogador = partes[0].strip_edges().to_int()
	_rounds_oponente = partes[1].strip_edges().to_int()
	%PlacarTexto.text = "%d – %d" % [_rounds_jogador, _rounds_oponente]
	%EstrelasJogador.queue_redraw()
	%EstrelasOponente.queue_redraw()


## Balão com a fala do NPC (derrota dele quando o jogador vence): quem fala é o rival (retrato dele, RetratoDuelista;
## plano de finalização v1, G1), com a criatura dele num selo no canto do retrato.
func _mostrar_fala(npc: NpcDados) -> void:
	var fala := ""
	if npc != null:
		fala = npc.fala_derrota if _vitoria else npc.fala_vitoria
	_reservar(%Fala, fala != "")
	if fala == "":
		return
	%NomeNpc.text = npc.nome
	%TextoFala.text = "“%s”" % fala
	_npc_fala = npc
	_monstro_npc = Dados.monstro(npc.monstro.especie_id) if npc.monstro != null else null
	var rosto := RetratoDuelista.textura(npc, "rosto")
	%Imagem.texture = rosto
	%Criatura.texture = RetratoDuelista.criatura(_monstro_npc)
	_reservar(%MolduraRetrato, rosto != null or _monstro_npc != null)
	if rosto == null:
		# Sem o retrato do rival (não gerado), a criatura ocupa a moldura inteira, como antes.
		%Imagem.texture = %Criatura.texture
		%Criatura.texture = null
	%MolduraRetrato.queue_redraw()


## Linha do adversário destravado, no estilo das linhas da escada da Rede (EscadaRede._criar_linha).
func _montar_novo_adversario(npc: NpcDados) -> void:
	var caixa: PanelContainer = %NovoAdversario
	for filho in caixa.get_children():
		caixa.remove_child(filho)
		filho.queue_free()
	_reservar(caixa, npc != null)
	if npc == null:
		return
	# H1: rival ainda não encontrado na região dele: silhueta e a pista de onde procurá-lo, no lugar de "destravado".
	var conhecido := Jogo.estado == null or EscadaNpcs.conhecido(npc, Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos)
	caixa.add_theme_stylebox_override(&"panel", _caixa_com_margem(Color(0.12, 0.16, 0.22, 0.95), Tema.OURO, 2, 10, 18, 8))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override(&"separation", 18)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(linha)

	var mini := MiniaturaRival.new()
	mini.custom_minimum_size = Vector2(64, 64)
	mini.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.definir(npc, MiniaturaRival.Estado.DISPONIVEL if conhecido else MiniaturaRival.Estado.BLOQUEADO)
	linha.add_child(mini)

	var degrau := _rotulo(str(npc.posicao_escada), "titulo", 40, Tema.OURO, HORIZONTAL_ALIGNMENT_CENTER)
	degrau.custom_minimum_size = Vector2(36, 0)
	linha.add_child(degrau)

	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)
	var nivel := String(EscadaRede.NIVEIS.get(npc.nivel, npc.nivel))
	textos.add_child(_rotulo("%s  ·  %s" % [npc.nome, nivel], "texto_negrito", 26, Tema.TEXTO))
	var especie := Dados.monstro(npc.monstro.especie_id) if npc.monstro != null else null
	var detalhe := "%s  ·  %s" % [especie.nome if especie != null else "?",
		npc.local.nome if npc.local != null else "Santuário"]
	if not conhecido:
		detalhe = "Ainda não encontrado"
	textos.add_child(_rotulo(detalhe, "texto", 19, Tema.TEXTO_SUAVE))

	var estado := VBoxContainer.new()
	estado.alignment = BoxContainer.ALIGNMENT_CENTER
	estado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(estado)
	if not conhecido:
		estado.add_child(_rotulo("PRÓXIMO RIVAL", "texto_negrito", 22, Tema.OURO, HORIZONTAL_ALIGNMENT_RIGHT))
		estado.add_child(_rotulo(EscadaNpcs.pista(npc), "texto", 18, Tema.OURO_CLARO, HORIZONTAL_ALIGNMENT_RIGHT))
		return
	estado.add_child(_rotulo("NOVO ADVERSÁRIO", "texto_negrito", 22, Tema.OURO, HORIZONTAL_ALIGNMENT_RIGHT))
	estado.add_child(_rotulo("Destravado na escada da Rede", "texto", 18, Tema.TEXTO_SUAVE, HORIZONTAL_ALIGNMENT_RIGHT))


func _desenhar_cabecalho() -> void:
	var c := _cabecalho.size / 2.0
	var respiro := 0.85 + 0.15 * sin(_t * VELOCIDADE_PULSO)
	var cor := _cor_borda.lightened(0.15)
	var h := _cabecalho.size.y
	var w := minf(_cabecalho.size.x, 760.0)
	# Brilho suave (textura radial, sem os anéis dos círculos empilhados): um halo largo e baixo, um miolo mais
	# claro e um feixe fino na horizontal, como luz atravessando o título.
	_elipse_brilho(c, Vector2(w * 0.95, h * 1.25), Color(cor, 0.30 * respiro))
	_elipse_brilho(c, Vector2(w * 0.55, h * 0.8), Color(cor, 0.32 * respiro))
	_elipse_brilho(c, Vector2(w * 1.05, h * 0.16), Color(cor.lightened(0.4), 0.45 * respiro))
	# Filete dourado/vermelho embaixo do título.
	var y := _cabecalho.size.y - 6.0
	var meia := minf(260.0, _cabecalho.size.x * 0.35)
	_cabecalho.draw_line(Vector2(c.x - meia, y), Vector2(c.x + meia, y), Color(_cor_borda, 0.8), 2.0, true)
	_losango(_cabecalho, Vector2(c.x, y), 7.0, _cor_borda)


## Brilho atrás da carta ganha (etapa de recompensas), que respira como o do título.
func _desenhar_brilho_carta() -> void:
	var carta := %CartaLocal as Control
	if not _na_etapa_recompensas or not carta.visible:
		return
	var c := carta.position + carta.size / 2.0
	var respiro := 0.85 + 0.15 * sin(_t * VELOCIDADE_PULSO)
	var tamanho := Vector2(carta.size.x * 3.2, carta.size.y * 2.0)
	%CartaGanha.draw_texture_rect(_brilho(), Rect2(c - tamanho / 2.0, tamanho), false, Color(Tema.OURO, 0.85 * respiro))


## Fundo do painel que vai a transparente nas bordas (StyleBoxTexture com a textura de fade em 9 fatias): o miolo
## tem a cor cheia e as bordas esmaecem por ESMAECER px, metade dela para fora do conteúdo.
static func _fundo_esmaecido(cor: Color) -> StyleBoxTexture:
	var estilo := StyleBoxTexture.new()
	estilo.texture = _textura_esmaecer()
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		estilo.set_texture_margin(lado, ESMAECER)
		estilo.set_expand_margin(lado, ESMAECER * 0.5)
	estilo.modulate_color = cor
	return estilo


## Textura branca opaca no meio que some nas quatro bordas (curva suave), gerada uma vez.
static func _textura_esmaecer() -> ImageTexture:
	if _textura_fade != null:
		return _textura_fade
	var n := int(ESMAECER) * 2 + 2
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var dx := minf(x + 0.5, n - x - 0.5) / ESMAECER
			var dy := minf(y + 0.5, n - y - 0.5) / ESMAECER
			var a := smoothstep(0.0, 1.0, clampf(dx, 0.0, 1.0)) * smoothstep(0.0, 1.0, clampf(dy, 0.0, 1.0))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_textura_fade = ImageTexture.create_from_image(img)
	return _textura_fade


## Elipse de brilho centrada em `c` com o tamanho `tamanho`, desenhada no cabeçalho.
func _elipse_brilho(c: Vector2, tamanho: Vector2, cor: Color) -> void:
	_cabecalho.draw_texture_rect(_brilho(), Rect2(c - tamanho / 2.0, tamanho), false, cor)


## Textura radial branca que some do centro para a borda com queda suave (sem degraus).
static func _brilho() -> GradientTexture2D:
	if _textura_brilho != null:
		return _textura_brilho
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.32),
		Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.0)])
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	_textura_brilho = t
	return t


## Uma estrela cheia por rodada vencida; as vazias completam até o placar do vencedor.
func _desenhar_estrelas(ci: Control, do_jogador: bool) -> void:
	var vencidas := _rounds_jogador if do_jogador else _rounds_oponente
	var total := maxi(1, maxi(_rounds_jogador, _rounds_oponente))
	var cor := Tema.OURO if do_jogador else COR_DERROTA
	var raio := 20.0
	var passo := raio * 2.4
	var largura := passo * (total - 1)
	var inicio := Vector2(ci.size.x / 2.0 - largura / 2.0, ci.size.y / 2.0)
	for i in total:
		var c := inicio + Vector2(passo * i, 0)
		var pontos := _estrela(c, raio)
		if i < vencidas:
			Tema.brilho_radial(ci, c, raio * 1.7, Color(cor, 0.5), 8)
			ci.draw_colored_polygon(pontos, cor)
			pontos.append(pontos[0])
			ci.draw_polyline(pontos, cor.lightened(0.5), 1.5, true)
		else:
			ci.draw_colored_polygon(pontos, Color(0, 0, 0, 0.35))
			pontos.append(pontos[0])
			ci.draw_polyline(pontos, Tema.MEDIO.lightened(0.2), 2.0, true)


func _desenhar_moldura_retrato() -> void:
	var ci: Control = %MolduraRetrato
	var r := Rect2(Vector2.ZERO, ci.size)
	var cor := Tema.MEDIO
	var escura := Tema.CARVAO
	if _monstro_npc != null and _monstro_npc.faccao != null:
		cor = _monstro_npc.faccao.cor
		escura = _monstro_npc.faccao.cor_escura
	if _npc_fala != null:
		cor = VisualDuelista.cor_do_npc(_npc_fala, VisualDuelista.do_npc(_npc_fala))
		escura = cor.darkened(0.75)
	# Sombra, depois fundo em degradê e retrato recortados no mesmo canto arredondado da borda (antes eram
	# retângulos retos e vazavam pelos cantos; playtest 2026-12-19). A borda vem por cima de tudo.
	var sombra := Tema.caixa(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, RAIO_RETRATO, Color(0, 0, 0, 0.5), 6)
	ci.draw_style_box(sombra, r)
	var dentro := r.grow(-1.0)
	var contorno := _retangulo_arredondado(dentro, RAIO_RETRATO - 1.0)
	var cores := PackedColorArray()
	for p in contorno:
		var k := (p.y - dentro.position.y) / dentro.size.y
		cores.append(Color(cor.darkened(0.2), 0.95).lerp(Color(escura.darkened(0.3), 1.0), k))
	ci.draw_polygon(contorno, cores)
	var foto: Texture2D = %Imagem.texture
	if foto != null:
		ci.draw_polygon(contorno, PackedColorArray([Color.WHITE]), _uv_cobrindo(contorno, dentro, foto.get_size()), foto)
	var borda := Tema.caixa(Color(0, 0, 0, 0), Tema.OURO, 2, RAIO_RETRATO).duplicate() as StyleBoxFlat
	borda.draw_center = false
	ci.draw_style_box(borda, r)
	if %Criatura.texture != null:
		# Selo redondo da criatura no canto de baixo, por cima da moldura.
		var c := Vector2(ci.size.x - 16.0, ci.size.y - 16.0)
		ci.draw_circle(c, 27.0, Tema.OURO, true, -1.0, true)
		ci.draw_circle(c, 25.0, escura.lerp(Tema.CARVAO, 0.3), true, -1.0, true)


## Contorno de um retângulo de cantos arredondados (para recortar fundo e retrato no formato da borda).
static func _retangulo_arredondado(r: Rect2, raio: float, passos := 6) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	var cantos := [
		[r.position + Vector2(r.size.x - raio, raio), -PI / 2.0],
		[r.position + Vector2(r.size.x - raio, r.size.y - raio), 0.0],
		[r.position + Vector2(raio, r.size.y - raio), PI / 2.0],
		[r.position + Vector2(raio, raio), PI],
	]
	for canto: Array in cantos:
		for i in passos + 1:
			var a: float = canto[1] + (PI / 2.0) * i / passos
			pontos.append((canto[0] as Vector2) + Vector2(cos(a), sin(a)) * raio)
	return pontos


## UVs que fazem a textura cobrir o retângulo sem distorcer (corta as sobras, como KEEP_ASPECT_COVERED).
static func _uv_cobrindo(pontos: PackedVector2Array, r: Rect2, tamanho_tex: Vector2) -> PackedVector2Array:
	var escala := maxf(r.size.x / tamanho_tex.x, r.size.y / tamanho_tex.y)
	var visivel := r.size / (tamanho_tex * escala)
	var inicio := (Vector2.ONE - visivel) / 2.0
	var uvs := PackedVector2Array()
	for p in pontos:
		uvs.append(inicio + (p - r.position) / r.size * visivel)
	return uvs


## Rabicho do balão apontando para o retrato. A base entra no balão para cobrir a borda dele: antes, o traço da
## borda continuava visível atravessando o rabicho (playtest 2026-12-19).
func _desenhar_rabicho() -> void:
	var ci: Control = %Balao
	var y := ci.size.y / 2.0
	var ponta := Vector2(-16, y)
	var cima := Vector2(1, y - 13)
	var baixo := Vector2(1, y + 13)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(6, y - 13), cima, ponta, baixo, Vector2(6, y + 13)]),
		Tema.PERGAMINHO)
	ci.draw_polyline(PackedVector2Array([cima, ponta, baixo]), Tema.OURO_ESCURO, 2.0, true)


static func _estrela(c: Vector2, raio: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in 10:
		var r := raio if i % 2 == 0 else raio * 0.45
		var a := -PI / 2.0 + i * PI / 5.0
		pontos.append(c + Vector2(cos(a), sin(a)) * r)
	return pontos


static func _losango(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), cor)


## Curva de "passa e volta" (ease-out back) para a entrada do título.
static func _suavizar_volta(k: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(k - 1.0, 3) + c1 * pow(k - 1.0, 2)


static func _formatar_tempo(segundos: float) -> String:
	var s := maxi(0, int(segundos))
	return "%d:%02d" % [floori(s / 60.0), s % 60]


## Caixa própria (não a do cache de Tema.caixa, que é compartilhada) com margens internas.
static func _caixa_com_margem(fundo: Color, borda: Color, largura: int, raio: int, margem_h: float, margem_v: float) -> StyleBoxFlat:
	var estilo := Tema.caixa(fundo, borda, largura, raio).duplicate() as StyleBoxFlat
	estilo.content_margin_left = margem_h
	estilo.content_margin_right = margem_h
	estilo.content_margin_top = margem_v
	estilo.content_margin_bottom = margem_v
	return estilo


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


## Foco na Revanche (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if _continuar.visible:
		_continuar.grab_focus()
	else:
		_revanche.grab_focus()
