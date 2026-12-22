class_name PreLuta
extends TelaPasta
## Pré-luta (fluxo-de-cenas.md, UI; tela-da-pasta.md regra 10): a Tela da pasta no modo PRE_LUTA. O hub é um confronto
## em tela cheia (docs/gui-conceito/telas-novas/preparacao.webp, 2026-12-22): a sua criatura no seu Cenário de um lado
## e a do oponente no dele do outro (FundoConfronto), o VS no meio e a Formação numa barra de quatro cartões baixos.
## Os cartões abrem as mesmas etapas do Acervo, com a faixa do oponente no topo. O Lutar fica bloqueado com o motivo no
## aviso acima da barra quando a montagem é inválida (A6).

## O foco inicial no Lutar (montagem pronta) fica em TelaPasta.foco_inicial, no hub.

const FOCO_OURO := Color("#fff6d0")
## Cartões da Formação na barra: tamanho, vão e topo no Hub (px).
const CARTAO := Vector2(442.0, 108.0)
const VAO := 16.0
const TOPO_CARTOES := 622.0
const RAIO_RETRATO := 62.0
## Entrada: as faixas deslizam de cada lado, a barra sobe e o VS cai no meio com um clarão.
const DESLIZE := 420.0
const DURACAO_ENTRADA := 0.45
const ATRASO_VS := 0.35
const QUEDA_VS := 0.22
const ESCALA_VS := 2.6


func _ready() -> void:
	super()
	var i := 0
	for id: StringName in [&"criatura", &"equipamento", &"local", &"deck"]:
		var c := cartao(id)
		c.compacto = true
		c.position = Vector2(20.0 + i * (CARTAO.x + VAO), TOPO_CARTOES)
		c.size = CARTAO
		i += 1
	%HubCriatura.visible = false
	%RetratoOponente.draw.connect(_desenhar_retrato)
	%Barra.draw.connect(_desenhar_barra)
	_arrumar_acoes()


## Lutar e Voltar embaixo da barra, no visual do Resultado: o principal dourado à esquerda, o outro azul.
func _arrumar_acoes() -> void:
	var coluna := %Lutar.get_parent().get_parent() as VBoxContainer
	coluna.offset_top = 380.0
	coluna.offset_bottom = 844.0
	coluna.offset_left = 484.0
	coluna.offset_right = 1372.0
	# O aviso fica logo acima da barra dos cartões; os botões, abaixo dela.
	coluna.add_theme_constant_override(&"separation", 160)
	var linha := %Lutar.get_parent() as HBoxContainer
	linha.move_child(%Lutar, 0)
	linha.add_theme_constant_override(&"separation", 48)
	for estado_botao: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed", &"focus"]:
		%Lutar.remove_theme_stylebox_override(estado_botao)
	%Lutar.theme_type_variation = &"BotaoOuro"
	%Lutar.add_theme_stylebox_override(&"focus", ConstrutorTema.foco_moldura("botao_ouro", FOCO_OURO))
	%Lutar.text = "Lutar"
	%Voltar.theme_type_variation = &""
	for b: Button in [%Lutar, %Voltar]:
		b.custom_minimum_size = Vector2(420.0, 72.0)
		b.add_theme_font_override(&"font", Tema.fonte("titulo"))
		b.add_theme_font_size_override(&"font_size", 30)


func abrir(p_estado: EstadoTelaPasta) -> void:
	super(p_estado)
	_entrar()


func atualizar(foco_id: StringName = &"") -> void:
	super(foco_id)
	if estado == null:
		return
	var no_hub := etapa == &""
	%Confronto.visible = no_hub
	for no: CanvasItem in [%Titulo, %Subtitulo, %Etapas, %Oponente]:
		no.visible = not no_hub
	# O modelo do hub do Acervo não aparece aqui: para de ser desenhado.
	%HubCriatura.mostrar(null)
	if no_hub:
		_mostrar_confronto()


func _mostrar_confronto() -> void:
	var candidatos := estado.candidatos_local()
	var seu: LocalDados = candidatos[0] if candidatos.size() > 0 else null
	var dele: LocalDados = candidatos[1] if candidatos.size() > 1 else null
	var m := estado.monstro_dados()
	var rival: MonstroDados = null
	if estado.npc != null and estado.npc.monstro != null:
		rival = estado.cat.monstros.get(String(estado.npc.monstro.especie_id))
	%FundoConfronto.definir(seu, m, dele, rival)
	%NomeVoce.text = m.nome if m != null else "Sem criatura"
	%ElementosVoce.definir(m.elementos if m != null else [])
	%CenarioVoce.text = seu.nome if seu != null else ""
	%NomeOponente.text = estado.npc.nome if estado.npc != null and estado.npc.nome != "" else "Oponente"
	%CriaturaOponente.text = rival.nome if rival != null else "Criatura desconhecida"
	%ElementosOponente.definir(rival.elementos if rival != null else [])
	%CenarioOponente.text = dele.nome if dele != null else ""
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	%FormatoConfronto.text = "MELHOR DE %d" % ((aj.rounds_para_vencer if aj != null else 2) * 2 - 1)
	%SorteioConfronto.text = "Cenário sorteado entre os dois" if seu != dele else "Os dois escolheram este Cenário"
	%RetratoOponente.queue_redraw()


## Hub: os quatro cartões numa fileira e, embaixo, Lutar e Voltar. As etapas continuam como no Acervo.
func _ligar_foco() -> void:
	super()
	var fila: Array[Control] = [cartao(&"criatura"), cartao(&"equipamento"), cartao(&"local"), cartao(&"deck")]
	for i in fila.size():
		_vizinhos(fila[i], fila[i - 1] if i > 0 else null, null, fila[i + 1] if i + 1 < fila.size() else null,
				%Lutar if i < 2 else %Voltar)
	_vizinhos(%Lutar, null, fila[1], %Voltar, null)
	_vizinhos(%Voltar, %Lutar, fila[2], null, null)


func _entrar() -> void:
	if not is_inside_tree():
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for par: Array in [[%FaixaTitulo, -1.0], [%TituloConfronto, -1.0], [%LadoVoce, -1.0], [%LadoOponente, 1.0]]:
		var no: Control = par[0]
		var x := no.position.x
		no.position.x = x + DESLIZE * float(par[1])
		no.modulate.a = 0.0
		tw.tween_property(no, ^"position:x", x, DURACAO_ENTRADA)
		tw.tween_property(no, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.6)
	for no: CanvasItem in [%Barra, %Hub]:
		no.modulate.a = 0.0
		tw.tween_property(no, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.7).set_delay(0.15)
	%Meio.scale = Vector2.ONE * ESCALA_VS
	%Meio.modulate.a = 0.0
	tw.tween_property(%Meio, ^"modulate:a", 1.0, QUEDA_VS * 0.6).set_delay(ATRASO_VS)
	tw.tween_property(%Meio, ^"scale", Vector2.ONE, QUEDA_VS).set_delay(ATRASO_VS).set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_IN)
	tw.tween_callback(%FundoConfronto.clarear).set_delay(ATRASO_VS + QUEDA_VS)


## Faixa escura de lado a lado atrás dos cartões da Formação.
func _desenhar_barra() -> void:
	var r := Rect2(Vector2.ZERO, %Barra.size)
	%Barra.draw_rect(r, Color(0.035, 0.055, 0.105, 0.9))
	for y: float in [0.0, r.size.y - 2.0]:
		%Barra.draw_rect(Rect2(0.0, y, r.size.x, 2.0), Color(Tema.OURO, 0.75))


func _desenhar_retrato() -> void:
	if estado == null or estado.npc == null:
		return
	var cor := VisualDuelista.cor_do_npc(estado.npc, VisualDuelista.do_npc(estado.npc))
	TelaResultado.desenhar_retrato_redondo(%RetratoOponente, RetratoDuelista.textura(estado.npc, "rosto"), cor,
			RAIO_RETRATO)
