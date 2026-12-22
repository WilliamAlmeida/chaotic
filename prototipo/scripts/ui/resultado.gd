class_name TelaResultado
extends Control
## Camada de Resultado (fluxo-de-cenas R6, R9; ADR-0004), em tela cheia sobre a própria arena (PalcoResultado mostra a
## criatura do jogador à direita): à esquerda, o título na faixa diagonal, o placar com um losango por rodada, a duração e
## a fala do rival; na derrota, a dica para a revanche. Conceito em docs/gui-conceito/resultado (2026-12-22).
## Funciona só com o controle: A = o botão com o foco e B = Voltar ao Salão direto (o A também é o pulo da luta e era
## consumido antes de chegar ao botão; playtest 2026-12-13).
## Com recompensa, a tela tem duas etapas (playtest 2026-12-19): primeiro o resultado, com "Ver recompensas"; depois a
## carta de Cenário ganha em destaque e o próximo rival (ia-de-duelista.md, regra 12), com Revanche e Voltar ao Salão.

signal revanche_pedida
signal voltar_pedido

const TITULO_VITORIA := "VITÓRIA"
const TITULO_DERROTA := "DERROTA"
const TITULO_RECOMPENSAS := "RECOMPENSAS"
const FOCO_OURO := Color("#fff6d0")
const COR_DERROTA := Color("#e0414b")
## Degradê do título (topo, meio, base) e a cor do contorno, na vitória e na derrota.
const METAL_VITORIA: Array[Color] = [Color("#fff2b8"), Color("#f3c25a"), Color("#a8641f"), Color("#2a1606")]
const METAL_DERROTA: Array[Color] = [Color("#f6dcd8"), Color("#d58f8c"), Color("#8f3a40"), Color("#2a070c")]
## Largura (px) que o título pode ocupar e o maior tamanho de fonte dele.
const LARGURA_TITULO := 760.0
const FONTE_TITULO := 176
## Entrada: o véu escurece, a faixa e a coluna deslizam da esquerda, o título encolhe até o tamanho final.
const DURACAO_ENTRADA := 0.45
const DESLIZE := 420.0
const DURACAO_TITULO := 0.5
const ESCALA_TITULO_INICIAL := 1.35
## Velocidade da respiração do brilho atrás da carta.
const VELOCIDADE_PULSO := 2.4
## Losangos do placar: meia altura e passo (px).
const RAIO_MARCA := 27.0
const PASSO_MARCA := 68.0
## Raio do retrato redondo do rival.
const RAIO_RETRATO := 62.0
## Segundos depois de abrir em que A e B do controle são ignorados: o A apertado no fim da luta não dispara a
## Revanche sem querer.
const CARENCIA_ENTRADA := 0.4
## Segundos depois de passar às recompensas em que o A é ignorado (o mesmo toque não vira Revanche).
const CARENCIA_ETAPA := 0.3
## Entrada da etapa de recompensas: o conteúdo aparece e a carta cresce até o tamanho final.
const DURACAO_REVELAR := 0.45
const ESCALA_CARTA_INICIAL := 0.6
## Textura de brilho radial suave (gerada uma vez), atrás da carta ganha.
static var _textura_brilho: GradientTexture2D

var _vitoria := true
var _rounds_jogador := 0
var _rounds_oponente := 0
## Rodadas que decidem a luta: losangos de cada lado.
var _rounds_para_vencer := 2
## Rival que fala na faixa (cor de fundo do retrato).
var _npc_fala: NpcDados
var _t := 0.0
## A vitória trouxe carta ou adversário novo: a tela tem a etapa de recompensas.
var _tem_recompensa := false
var _tem_carta := false
var _na_etapa_recompensas := false
var _t_etapa := 0.0

@onready var _titulo: Label = %Titulo
@onready var _detalhe: Label = %Detalhe
@onready var _revanche: Button = %Revanche
@onready var _voltar: Button = %Voltar
@onready var _continuar: Button = %Continuar


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	_revanche.pressed.connect(revanche_pedida.emit)
	_voltar.pressed.connect(voltar_pedido.emit)
	_continuar.pressed.connect(ver_recompensas)
	%CartaGanha.draw.connect(_desenhar_brilho_carta)
	%MarcasJogador.draw.connect(_desenhar_marcas.bind(%MarcasJogador, true))
	%MarcasOponente.draw.connect(_desenhar_marcas.bind(%MarcasOponente, false))
	%MolduraRetrato.draw.connect(_desenhar_retrato)
	resized.connect(_posicionar_brasas)
	_posicionar_brasas()
	var relogio := Icone.criar(&"relogio", 38)
	relogio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	%Duracao.add_child(relogio)
	%Duracao.move_child(relogio, 0)
	%Placar.visible = false
	%Fala.visible = false
	_definir_titulo(TITULO_VITORIA)
	_aplicar_cores()
	_entrar()
	foco_inicial.call_deferred()
	# B fixo no Voltar (o B sempre volta); o A aperta o botão com o foco, e a dica dele vai junto. Sem ícones.
	GlifoBotao.no_botao(_voltar, &"voltar")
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
## (playtest 2026-12-19). Depois disso, só o brilho atrás da carta respira.
func _process(delta: float) -> void:
	_t += delta
	_t_etapa += delta
	var k := clampf(_t / DURACAO_TITULO, 0.0, 1.0)
	_titulo.scale = Vector2.ONE * (lerpf(ESCALA_TITULO_INICIAL, 1.0, _suavizar_volta(k)) if k < 1.0 else 1.0)
	if _na_etapa_recompensas:
		%CartaGanha.queue_redraw()


## Preenche a tela com o resultado da luta.
func mostrar(resultado: ResultadoLuta) -> void:
	_vitoria = resultado.vitoria_jogador
	_definir_titulo(TITULO_VITORIA if _vitoria else TITULO_DERROTA)
	_aplicar_cores()
	_mostrar_placar(resultado.rounds)
	_detalhe.text = _formatar_tempo(resultado.tempo)
	_detalhe.tooltip_text = "Duração da luta"

	var npc: NpcDados = resultado.config.npc if resultado.config != null else null
	if resultado.config != null and resultado.config.modo_treino:
		npc = null
	_mostrar_fala(npc)

	_tem_carta = resultado.local_ganho != null
	%TextosCarta.visible = _tem_carta
	if _tem_carta:
		%Recompensa.text = resultado.local_ganho.nome
		(%CartaLocal as CartaVisual).definir("local", resultado.local_ganho)
	var seguinte: NpcDados = null
	if resultado.primeira_vitoria and npc != null:
		seguinte = EscadaNpcs.npc_seguinte(npc, Dados.npcs_em_ordem())
	_montar_novo_adversario(seguinte)
	_tem_recompensa = _vitoria and (_tem_carta or seguinte != null)
	_na_etapa_recompensas = false
	# Com recompensa, ela fica para a 2ª etapa; a 1ª mostra só o resultado.
	%Recompensas.visible = false
	%CartaGanha.visible = false
	_continuar.visible = _tem_recompensa
	_revanche.visible = not _tem_recompensa
	%Dica.visible = not _vitoria
	if not _vitoria:
		%TituloDica.text = DicaRevanche.TITULO
		%TextoDica.text = DicaRevanche.texto(resultado.motivo, npc)
	foco_inicial()


## 2ª etapa (só com recompensa): troca o placar e a fala pela carta ganha em destaque e o próximo rival, e os botões
## passam a Revanche e Voltar ao Salão. A criatura ao fundo vai para o canto (PalcoResultado).
func ver_recompensas() -> void:
	if not _tem_recompensa or _na_etapa_recompensas:
		return
	_na_etapa_recompensas = true
	_t_etapa = 0.0
	_definir_titulo(TITULO_RECOMPENSAS)
	for no: CanvasItem in [%Placar, %Duracao, %Fala, %Folga]:
		no.visible = false
	%Recompensas.visible = true
	%CartaGanha.visible = _tem_carta
	_continuar.visible = false
	_revanche.visible = true
	_revanche.grab_focus()
	if _tem_carta:
		get_tree().call_group(PalcoResultado.GRUPO, &"afastar")
	%Recompensas.modulate.a = 0.0
	%NovoAdversario.modulate.a = 0.0
	%CartaGanha.modulate.a = 0.0
	%CartaGanha.scale = Vector2.ONE * ESCALA_CARTA_INICIAL
	var tw := create_tween().set_parallel()
	tw.tween_property(%Recompensas, ^"modulate:a", 1.0, DURACAO_REVELAR * 0.5)
	tw.tween_property(%CartaGanha, ^"modulate:a", 1.0, DURACAO_REVELAR * 0.4)
	tw.tween_property(%CartaGanha, ^"scale", Vector2.ONE, DURACAO_REVELAR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(%NovoAdversario, ^"modulate:a", 1.0, DURACAO_REVELAR * 0.6).set_delay(DURACAO_REVELAR * 0.6)


## true na etapa das recompensas.
func na_etapa_recompensas() -> bool:
	return _na_etapa_recompensas


## Texto da dica de revanche à vista ("" na vitória).
func dica_revanche() -> String:
	return %TextoDica.text if %Dica.visible else ""


## true se a carta de Cenário ganha aparece.
func recompensa_aparece() -> bool:
	return %Recompensas.visible and %CartaGanha.visible


## Foco no botão principal (Fluxo.GRUPO_FOCO): Ver recompensas, quando há, ou Revanche.
func foco_inicial() -> void:
	if _continuar.visible:
		_continuar.grab_focus()
	else:
		_revanche.grab_focus()


## Véu, faixa do título e coluna entram; os botões aparecem por último.
func _entrar() -> void:
	_t = 0.0
	var tw := create_tween().set_parallel()
	%Fundo.modulate.a = 0.0
	tw.tween_property(%Fundo, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.6)
	for no: Control in [%Faixa, %Coluna]:
		var x := no.position.x
		no.position.x = x - DESLIZE
		no.modulate.a = 0.0
		var atraso := 0.0 if no == %Faixa else 0.12
		tw.tween_property(no, ^"position:x", x, DURACAO_ENTRADA).set_delay(atraso) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(no, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.6).set_delay(atraso)
	%Botoes.modulate.a = 0.0
	tw.tween_property(%Botoes, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.6).set_delay(0.25)


## Escreve o título no maior tamanho que cabe em LARGURA_TITULO e ajusta o degradê a ele.
func _definir_titulo(texto: String) -> void:
	_titulo.text = texto
	var fonte := _titulo.get_theme_font(&"font")
	var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_TITULO).x
	var tamanho := mini(FONTE_TITULO, floori(FONTE_TITULO * LARGURA_TITULO / maxf(largura, 1.0)))
	_titulo.add_theme_font_size_override(&"font_size", tamanho)
	_titulo.pivot_offset = _titulo.size / 2.0
	var mat := _titulo.material as ShaderMaterial
	# O degradê vai da borda de cima do texto até a de baixo; o Label centraliza a linha na altura dele.
	mat.set_shader_parameter(&"altura", _titulo.size.y)
	mat.set_shader_parameter(&"largura", LARGURA_TITULO)


func _aplicar_cores() -> void:
	%Faixa.vitoria = _vitoria
	var metal := METAL_VITORIA if _vitoria else METAL_DERROTA
	var mat := _titulo.material as ShaderMaterial
	mat.set_shader_parameter(&"topo", metal[0])
	mat.set_shader_parameter(&"meio", metal[1])
	mat.set_shader_parameter(&"base", metal[2])
	_titulo.add_theme_color_override(&"font_outline_color", metal[3])
	# Derrota: arena fria e quase sem cor; vitória: luz dourada.
	var veu := %Fundo.material as ShaderMaterial
	veu.set_shader_parameter(&"tinta", Color("#fff0d6") if _vitoria else Color("#b9c6dc"))
	veu.set_shader_parameter(&"saturacao", 1.0 if _vitoria else 0.35)
	veu.set_shader_parameter(&"brilho", 0.82 if _vitoria else 0.62)
	%Brasas.texture = _brilho()
	%Brasas.color = Color("#ffb347") if _vitoria else Color("#c8553d")
	%Brasas.amount = 46 if _vitoria else 16
	%Fala.filete = Tema.OURO if _vitoria else COR_DERROTA
	# Um botão em destaque (dourado ou vermelho); Voltar fica sempre no azul padrão.
	for b: Button in [_continuar, _revanche]:
		b.theme_type_variation = &"BotaoOuro" if _vitoria else &"BotaoPerigo"
		# Anel de foco claro no dourado: o ciano padrão deixava o ouro esverdeado.
		if _vitoria:
			b.add_theme_stylebox_override(&"focus", ConstrutorTema.foco_moldura("botao_ouro", FOCO_OURO))
		else:
			b.remove_theme_stylebox_override(&"focus")


func _posicionar_brasas() -> void:
	%Brasas.position = Vector2(size.x * 0.5, size.y + 30.0)
	%Brasas.emission_rect_extents = Vector2(size.x * 0.55, 30.0)


func _mostrar_placar(rounds: String) -> void:
	var partes := rounds.split("-")
	var valido := partes.size() == 2 and partes[0].strip_edges().is_valid_int() and partes[1].strip_edges().is_valid_int()
	%Placar.visible = valido
	if not valido:
		return
	_rounds_jogador = partes[0].strip_edges().to_int()
	_rounds_oponente = partes[1].strip_edges().to_int()
	_rounds_para_vencer = maxi(1, maxi(_rounds_jogador, _rounds_oponente))
	%PlacarTexto.text = "%d – %d" % [_rounds_jogador, _rounds_oponente]
	%MarcasJogador.queue_redraw()
	%MarcasOponente.queue_redraw()


## Faixa com a fala do NPC (derrota dele quando o jogador vence) e o retrato dele (RetratoDuelista; plano v1, G1).
func _mostrar_fala(npc: NpcDados) -> void:
	var fala := ""
	if npc != null:
		fala = npc.fala_derrota if _vitoria else npc.fala_vitoria
	%Fala.visible = fala != ""
	if fala == "":
		return
	%NomeNpc.text = npc.nome
	%TextoFala.text = "“%s”" % fala
	_npc_fala = npc
	var rosto := RetratoDuelista.textura(npc, "rosto")
	if rosto == null and npc.monstro != null:
		# Sem o retrato do rival (não gerado), aparece a criatura dele.
		rosto = RetratoDuelista.criatura(Dados.monstro(npc.monstro.especie_id))
	%Imagem.texture = rosto
	%MolduraRetrato.visible = rosto != null
	%MolduraRetrato.queue_redraw()


## Linha do adversário destravado.
func _montar_novo_adversario(npc: NpcDados) -> void:
	var caixa: PanelContainer = %NovoAdversario
	for filho in caixa.get_children():
		caixa.remove_child(filho)
		filho.queue_free()
	caixa.visible = npc != null
	if npc == null:
		return
	# H1: rival ainda não encontrado na região dele: silhueta e a pista de onde procurá-lo, no lugar de "destravado".
	var conhecido := Jogo.estado == null or EscadaNpcs.conhecido(npc, Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override(&"separation", 28)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(linha)

	var mini := MiniaturaRival.new()
	mini.custom_minimum_size = Vector2(112, 112)
	mini.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.definir(npc, MiniaturaRival.Estado.DISPONIVEL if conhecido else MiniaturaRival.Estado.BLOQUEADO)
	linha.add_child(mini)

	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override(&"separation", 0)
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)
	textos.add_child(_rotulo("NOVO ADVERSÁRIO" if conhecido else "PRÓXIMO RIVAL", "texto_negrito", 22, Tema.OURO))
	textos.add_child(_rotulo(npc.nome, "texto_negrito", 32, Tema.TEXTO))
	textos.add_child(_rotulo("Destravado na escada da Rede" if conhecido else EscadaNpcs.pista(npc), "texto", 23,
			Tema.OURO_CLARO))


## Brilho atrás da carta ganha, que respira devagar.
func _desenhar_brilho_carta() -> void:
	var c: Vector2 = %CartaGanha.size / 2.0
	var respiro := 0.85 + 0.15 * sin(_t * VELOCIDADE_PULSO)
	var tamanho: Vector2 = %CartaGanha.size * Vector2(2.6, 1.9)
	%CartaGanha.draw_texture_rect(_brilho(), Rect2(c - tamanho / 2.0, tamanho), false, Color(Tema.OURO, 0.8 * respiro))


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


## Um losango por rodada que decide a luta: cheio e brilhando nas vencidas, escuro nas outras.
func _desenhar_marcas(ci: Control, do_jogador: bool) -> void:
	var vencidas := _rounds_jogador if do_jogador else _rounds_oponente
	var cor := Tema.OURO if do_jogador else COR_DERROTA
	for i in _rounds_para_vencer:
		# As vencidas ficam do lado do placar.
		var ordem := _rounds_para_vencer - 1 - i if do_jogador else i
		var c := Vector2(ci.size.x / 2.0 + (i - (_rounds_para_vencer - 1) / 2.0) * PASSO_MARCA, ci.size.y / 2.0)
		if ordem < vencidas:
			var t := Vector2.ONE * RAIO_MARCA * 4.0
			ci.draw_texture_rect(_brilho(), Rect2(c - t / 2.0, t), false, Color(cor, 0.55))
			_losango(ci, c, RAIO_MARCA, cor.darkened(0.25), cor.lightened(0.45))
			_losango(ci, c, RAIO_MARCA * 0.62, cor.lightened(0.3), Color(cor, 0.0))
		else:
			_losango(ci, c, RAIO_MARCA, Color("#121c30"), Color("#7f8ba3"))


## Retrato redondo do rival, maior que a faixa, com o anel dourado por cima.
func _desenhar_retrato() -> void:
	var cor := Tema.MEDIO
	if _npc_fala != null:
		cor = VisualDuelista.cor_do_npc(_npc_fala, VisualDuelista.do_npc(_npc_fala))
	desenhar_retrato_redondo(%MolduraRetrato, %Imagem.texture, cor, RAIO_RETRATO)


## `foto` recortada num círculo no meio de `ci`, com fundo escuro da `cor` e anel dourado (também na Preparação).
static func desenhar_retrato_redondo(ci: Control, foto: Texture2D, cor: Color, raio: float) -> void:
	var c := ci.size / 2.0
	var contorno := PackedVector2Array()
	for i in 64:
		contorno.append(c + Vector2.from_angle(TAU * i / 64.0) * raio)
	ci.draw_circle(c + Vector2(0, 4), raio + 5.0, Color(0, 0, 0, 0.4), true, -1.0, true)
	ci.draw_colored_polygon(contorno, cor.darkened(0.55))
	if foto != null:
		var r := Rect2(c - Vector2.ONE * raio, Vector2.ONE * raio * 2.0)
		ci.draw_polygon(contorno, PackedColorArray([Color.WHITE]), _uv_cobrindo(contorno, r, foto.get_size()), foto)
	ci.draw_circle(c, raio, Tema.OURO, false, 4.0, true)


## UVs que fazem a textura cobrir o retângulo sem distorcer (corta as sobras, como KEEP_ASPECT_COVERED).
static func _uv_cobrindo(pontos: PackedVector2Array, r: Rect2, tamanho_tex: Vector2) -> PackedVector2Array:
	var escala := maxf(r.size.x / tamanho_tex.x, r.size.y / tamanho_tex.y)
	var visivel := r.size / (tamanho_tex * escala)
	var inicio := (Vector2.ONE - visivel) / 2.0
	var uvs := PackedVector2Array()
	for p in pontos:
		uvs.append(inicio + (p - r.position) / r.size * visivel)
	return uvs


static func _losango(ci: CanvasItem, c: Vector2, r: float, cor: Color, borda: Color) -> void:
	var pontos := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	ci.draw_colored_polygon(pontos, cor)
	if borda.a > 0.0:
		pontos.append(pontos[0])
		ci.draw_polyline(pontos, borda, 2.5, true)


## Curva de "passa e volta" (ease-out back) para a entrada do título.
static func _suavizar_volta(k: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(k - 1.0, 3) + c1 * pow(k - 1.0, 2)


static func _formatar_tempo(segundos: float) -> String:
	var s := maxi(0, int(segundos))
	return "%d:%02d" % [floori(s / 60.0), s % 60]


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
