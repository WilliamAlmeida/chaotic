class_name TelaPasta
extends Control
## Tela da pasta (tela-da-pasta.md), em etapas (design/ux/acervo-treino-conceitos.md, direção B + A):
## - Hub "Formação": a criatura escolhida no Cenário escolhido, em 3D ao fundo (FundoCriatura; tela cheia, conceito em
##   docs/gui-conceito/telas-novas/acervo.webp, 2026-12-22), e quatro cartões sem moldura (Criatura, Equipamento, Cenário,
##   Deck) com o resumo de cada escolha; o aviso do que falta, Voltar e Lutar embaixo. Cada cartão abre a etapa.
## - Etapas (barra no topo; LB/RB trocam): Criatura (DestaqueMonstro com a tira das cartas), Equipamento e
##   Cenário (grade de cartões para escolher) e Deck (marcadores, custo, a grade do deck com os espaços vazios e
##   a dos disponíveis com filtro; clicar ou A move o poder). À direita, o detalhe da carta em foco.
## Camada aberta pelo Salão via Fluxo.abrir_camada (ADR-0004); operável só com o controle (foco, ADR-0006):
## setas/D-pad movem o foco, A abre a etapa, escolhe a carta ou move o poder; B volta ao hub e, no hub, fecha.
## Na Pré-luta (subclasse PreLuta, modo PRE_LUTA) mostra também a faixa do oponente e o Lutar.
## Limites do deck (pedido de 2026-12-20): a etapa Deck não deixa passar do máximo de cartas nem do orçamento (um balão
## diz por quê). Se as regras mudarem e a Formação salva ficar acima, a JanelaLimite abre ao entrar e leva à etapa
## Deck; até o deck voltar ao limite, a tela não deixa sair (Voltar, Formação, B, abas) e o Lutar fica bloqueado.
## Deck incompleto (pedido de 2026-12-20): no Acervo, sair (Voltar ou B no hub) com o deck abaixo do mínimo abre a
## mesma janela, que leva à etapa Deck ou completa o deck com o Sugerir; o aviso vermelho do hub não aparece (o
## cartão Deck já mostra em vermelho). Não abre ao entrar: montar o deck aos poucos é normal; só a saída é barrada.

## Fechar (Voltar ou ui_cancel); a montagem editada vai junto para o Salão gravar no Jogo.
signal fechar_pedido(montagem: Montagem)
## Uma carta com selo NOVA foi mostrada; o Salão pede ao Jogo para marcá-la como vista.
signal carta_vista(scan: ScanDados)
## Lutar com a montagem válida (só na Pré-luta).
signal lutar_pedido(config: ConfigPartida, montagem: Montagem)
## Um poder entrou no deck (som de carta).
signal carta_entrou(poder: PoderDados)
## Um poder saiu do deck.
signal carta_saiu(poder: PoderDados)

const CENA_FICHA := preload("res://cenas/ui/pasta/ficha_deck.tscn")
const CENA_VAZIO := preload("res://cenas/ui/pasta/espaco_vazio_deck.tscn")
const CENA_BALAO := preload("res://cenas/ui/pasta/balao_aviso.tscn")
## Largura mínima das células das grades: as duas colunas ficam sempre iguais.
const LARGURA_CELULA := 300.0
## Etapas da Formação, na ordem da barra: [id, título].
const ETAPAS := [[&"criatura", "Criatura"], [&"equipamento", "Equipamento"], [&"local", "Cenário"],
	[&"deck", "Deck"]]
## Tamanho de um cartão de opção (Equipamento, Cenário).
const CARTAO_OPCAO := Vector2(330.0, 340.0)

## Estado em edição (dado por abrir()).
var estado: EstadoTelaPasta
## Gerador do sorteio do Local no Lutar (injetado pelo Salão; ADR-0005).
var rng: RandomNumberGenerator

## Etapa aberta (&"" = o hub).
var etapa: StringName = &""

var _vistas: Array[ScanDados] = []
var _cantico := false
## Topo e base originais (offset) da barra de etapas, do corpo e do hub, para o ajuste do cabeçalho.
var _topos: Dictionary[Control, Vector2] = {}
## Cartões do hub do Acervo (posição no Hub e lado da tela); a Preparação arruma os dela.
const CARTOES_ACERVO := {
	&"criatura": [Vector2(28.0, 40.0), -1], &"equipamento": [Vector2(28.0, 448.0), -1],
	&"local": [Vector2(1368.0, 40.0), 1], &"deck": [Vector2(1368.0, 448.0), 1],
}
const TAMANHO_CARTAO_ACERVO := Vector2(460.0, 388.0)
## Lados escuros do fundo: no hub, só atrás dos cartões (px no Palco); numa etapa, a tela toda (frações).
const LADOS_HUB := Vector2(576.0, 1344.0)
const LADOS_ETAPA := Vector2(1.2, -0.2)

@onready var _monstro: DestaqueMonstro = %Monstro
@onready var _etapas: BarraEtapas = %Etapas
@onready var _cartoes: Dictionary[StringName, CartaoArte] = {
	&"criatura": %CartaoCriatura, &"equipamento": %CartaoEquipamento, &"local": %CartaoLocal, &"deck": %CartaoDeck,
}
@onready var _detalhe: PainelDetalhe = %Detalhe
@onready var _aviso: AvisoMontagem = %Aviso
var _balao: BalaoAviso
@onready var _filtro: FiltroColecao = %Filtro
@onready var _janela: JanelaLimite = %JanelaLimite


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	_cantico = CartaVisual.cantico_habilitado()
	_monstro.mudou.connect(_trocar.bind(&"monstro"))
	_monstro.escolhido.connect(_escolher_monstro)
	_monstro.focado.connect(_detalhar_item.bind(_monstro))
	_monstro.mouse_exited.connect(_detalhar_foco)
	_etapas.definir("Formação", ETAPAS)
	_etapas.escolhida.connect(abrir_etapa)
	var numero := 0
	for e: Array in ETAPAS:
		numero += 1
		var cartao: CartaoArte = _cartoes[e[0]]
		cartao.titulo = String(e[1]).to_upper()
		cartao.numero = numero
		cartao.linhas_reservadas = 2
		cartao.reservar_alerta = true
		cartao.pressed.connect(abrir_etapa.bind(StringName(e[0])))
	_filtro.mudou.connect(func(_arquetipo: String) -> void: atualizar())
	%Sugerir.pressed.connect(_sugerir)
	%Limpar.pressed.connect(_limpar)
	%Pronto.pressed.connect(abrir_etapa.bind(&""))
	%Voltar.pressed.connect(fechar)
	# O B faz o que estes botões fazem: o glifo dele fica dentro deles (auditoria de controle de 2026-12-13).
	GlifoBotao.no_botao(%Pronto, &"voltar")
	GlifoBotao.no_botao(%Voltar, &"voltar")
	# Voltar e Lutar sem ícone, só com a tag (pedido de 2026-12-20: a seta e a espada não agradavam).
	# No controle, Y sugere e X limpa o deck (playtest de 2026-12-19); no teclado e mouse, sem tecla: clica.
	GlifoBotao.no_botao(%Sugerir, &"interface_sugerir", 28.0, true)
	GlifoBotao.no_botao(%Limpar, &"interface_limpar", 28.0, true)
	# Tag do A nos botões de ação com o foco; nas grades (cartões, fichas), nenhuma tag: o foco já mostra a escolha.
	for b: Button in [%Lutar, %Voltar, %Pronto, %Sugerir, %Limpar]:
		GlifoBotao.no_foco(b)
	%Lutar.pressed.connect(lutar)
	_compactar_lutar()
	_janela.ajustar_pedido.connect(_ajustar_limite)
	_janela.sugerir_pedido.connect(_sugerir_pela_janela)
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)
	get_viewport().gui_focus_changed.connect(_ao_mudar_foco)


func _exit_tree() -> void:
	var janela := get_viewport()
	if janela != null and janela.gui_focus_changed.is_connected(_ao_mudar_foco):
		janela.gui_focus_changed.disconnect(_ao_mudar_foco)


func _draw() -> void:
	Tema.gradiente(self, Rect2(Vector2.ZERO, size), Color("#0c121c"), Color("#151d2b"))


func _unhandled_input(event: InputEvent) -> void:
	if _janela.aberta():
		# Com a janela de ajuste aberta, só ela responde: B vale o "Ajustar o deck"; o resto não passa para a tela.
		if event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			_ajustar_limite()
			return
		for acao: StringName in [&"interface_sugerir", &"interface_limpar", &"interface_montagem_ant",
				&"interface_montagem_prox"]:
			if event.is_action_pressed(acao):
				get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		# Numa etapa, B volta ao hub; no hub, fecha a tela.
		if etapa != &"":
			abrir_etapa(&"")
		else:
			fechar()
	elif etapa == &"deck" and event.is_action_pressed(&"interface_sugerir"):
		get_viewport().set_input_as_handled()
		if not %Sugerir.disabled:
			_sugerir()
	elif etapa == &"deck" and event.is_action_pressed(&"interface_limpar"):
		get_viewport().set_input_as_handled()
		_limpar()
	elif event.is_action_pressed(&"interface_montagem_ant") or event.is_action_pressed(&"interface_montagem_prox"):
		get_viewport().set_input_as_handled()
		abrir_etapa(_etapas.vizinha(-1 if event.is_action_pressed(&"interface_montagem_ant") else 1))


## Mostra o estado (começa no hub) e dá o foco inicial. Se a Formação passou do limite (rebalanceamento), abre a
## janela de ajuste por cima.
func abrir(p_estado: EstadoTelaPasta) -> void:
	estado = p_estado
	etapa = &""
	_janela.fechar()
	abrir_etapa(&"")
	verificar_limites()


## Confere a Formação contra os limites atuais do deck; acima deles, abre a janela de ajuste. Devolve se abriu.
func verificar_limites() -> bool:
	if estado == null or not estado.acima_do_limite():
		return false
	_janela.mostrar(_frases_limite())
	return true


## Janela de ajuste da Formação (testes e capturas).
func janela_limite() -> JanelaLimite:
	return _janela


## O jogador pode sair da tela (ou da etapa Deck): a Formação está dentro do máximo de cartas e do orçamento.
func pode_sair() -> bool:
	return estado == null or not estado.acima_do_limite()


## "Ajustar o deck" (ou B) na janela: fecha a janela e abre a etapa Deck.
func _ajustar_limite() -> void:
	_janela.fechar()
	abrir_etapa(&"deck")


## "Sugerir deck" na janela do deck incompleto: completa o deck e volta ao hub com o foco no Voltar (o cartão Deck
## mostra o deck novo; entrar na etapa Deck continua a um A de distância).
func _sugerir_pela_janela() -> void:
	_janela.fechar()
	estado.sugerir()
	abrir_etapa(&"")
	if is_inside_tree():
		%Voltar.grab_focus()


## Frases curtas do que passou do limite ("9 habilidades de no máximo 8.", "Custo 22 de no máximo 20.").
func _frases_limite() -> PackedStringArray:
	var frases := PackedStringArray()
	for motivo in estado.limites_estourados():
		if motivo == ResultadoValidacao.Motivo.DECK_LONGO:
			frases.append("%d habilidades de no máximo %d." % [estado.montagem.poderes.size(), estado.deck_max()])
		else:
			frases.append("Custo %d de no máximo %d." % [estado.custo(), estado.orcamento()])
	return frases


## Balão sobre `alvo` dizendo por que ainda não dá para sair (Formação acima do limite).
func _avisar_limite(alvo: Control) -> void:
	balao().mostrar("AJUSTE O DECK", "A Formação passou do limite: %s Tire habilidades do deck para sair."
		% " ".join(_frases_limite()), alvo)


## O Lutar na altura do Voltar (pedido de 2026-12-20: os dois com a altura padrão dos botões, lado a lado): a moldura
## grande do BotaoLutar reserva muito respiro em cima e embaixo; aqui o respiro do texto diminui, a moldura fica.
func _compactar_lutar() -> void:
	var lutar := %Lutar as Button
	for estado_botao: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed", &"focus"]:
		var caixa := lutar.get_theme_stylebox(estado_botao)
		if caixa == null:
			continue
		var copia := caixa.duplicate() as StyleBox
		var desce := 2.0 if estado_botao in [&"pressed", &"hover_pressed"] else 0.0
		copia.content_margin_top = 4.0 + desce
		copia.content_margin_bottom = 4.0 - desce
		lutar.add_theme_stylebox_override(estado_botao, copia)


## Mostra `botao` ou só guarda o lugar dele (alfa 0, sem foco nem clique): o layout não muda.
func _reservar(botao: Button, mostrar: bool) -> void:
	botao.visible = true
	botao.modulate.a = 1.0 if mostrar else 0.0
	botao.focus_mode = Control.FOCUS_ALL if mostrar else Control.FOCUS_NONE
	botao.mouse_filter = Control.MOUSE_FILTER_STOP if mostrar else Control.MOUSE_FILTER_IGNORE


## Abre a etapa `id` (&"" = o hub), refaz a tela e põe o foco no primeiro item dela.
func abrir_etapa(id: StringName) -> void:
	# Acima do limite, a etapa Deck só fecha depois do ajuste (Formação, B, LB/RB e as abas ficam presos aqui).
	if etapa == &"deck" and id != &"deck" and not pode_sair():
		_etapas.marcar(etapa)
		_avisar_limite(%Pronto)
		return
	var anterior := etapa
	etapa = id
	_etapas.marcar(id)
	%Hub.visible = id == &""
	%Corpo.visible = id != &""
	# Layout estável (guia de interface): Criatura, Equipamento e Cenário têm as mesmas colunas (a criatura à
	# esquerda, com o bônus do equipamento, e a grade de 2 colunas); o rodapé guarda o lugar de Sugerir e Limpar
	# fora do Deck, para o Formação não mudar de lugar (playtest de 2026-12-13: a tela "ficava mexendo").
	var com_opcoes := id == &"criatura" or id == &"equipamento" or id == &"local"
	$Palco/Corpo/ColunaTime.visible = com_opcoes
	%PaginaOpcoes.visible = com_opcoes
	(%GradeOpcoes as GridContainer).columns = 2
	$Palco/Corpo/PainelDeck.visible = id == &"deck"
	_reservar(%Sugerir, id == &"deck")
	_reservar(%Limpar, id == &"deck")
	$Palco/IndicadorDeck.visible = id == &"deck"
	$Palco/IndicadorColecao.visible = id == &"deck"
	$Palco/IndicadorOpcoes.visible = %PaginaOpcoes.visible
	atualizar()
	if is_inside_tree():
		foco_inicial(anterior)


## Foco ao abrir uma página: no hub, o cartão da etapa de onde veio (ou o Lutar pronto na Preparação, ou o
## cartão da Criatura); numa etapa, o primeiro item dela.
func foco_inicial(veio_de: StringName = &"") -> void:
	if estado == null:
		return
	if _janela.aberta():
		_janela.foco_inicial()
		return
	match etapa:
		&"":
			if veio_de != &"" and _cartoes.has(veio_de):
				_cartoes[veio_de].grab_focus()
			elif estado.sem_monstro():
				_cartoes[&"criatura"].grab_focus()
			elif estado.modo == EstadoTelaPasta.Modo.PRE_LUTA and lutar_habilitado():
				%Lutar.grab_focus()
			else:
				_cartoes[&"criatura"].grab_focus()
		&"criatura", &"equipamento", &"local":
			var opcoes := cartoes_opcao()
			var escolhido: CartaoArte = null
			for c in opcoes:
				if c.selecionado:
					escolhido = c
			if escolhido != null:
				escolhido.grab_focus()
			elif not opcoes.is_empty():
				opcoes[0].grab_focus()
			else:
				%Pronto.grab_focus()
		&"deck":
			var todas: Array[FichaDeck] = fichas_deck()
			todas.append_array(fichas_disponiveis())
			if not todas.is_empty():
				todas[0].grab_focus()
			else:
				%Sugerir.grab_focus()


## Fecha a tela (Voltar ou B no hub); acima do limite do deck, não fecha e diz por quê; no Acervo com o deck abaixo
## do mínimo, abre a janela do deck incompleto.
func fechar() -> void:
	if not pode_sair():
		_avisar_limite(%Voltar if etapa == &"" else %Pronto)
		return
	if estado != null and estado.deck_curto_prende_a_saida():
		_janela.mostrar_incompleto(estado.montagem.poderes.size(), estado.deck_min(), true)
		return
	fechar_pedido.emit(estado.montagem)


## Lutar: só com a montagem válida; o Local é sorteado aqui, na saída para a Rede.
func lutar() -> void:
	if not lutar_habilitado():
		return
	var gerador: RandomNumberGenerator = rng if rng != null else Sorteio.gerador(0, &"pre_luta")
	var config := estado.montar_config(gerador)
	if config != null:
		lutar_pedido.emit(config, estado.montagem)


func lutar_habilitado() -> bool:
	return estado != null and estado.pode_lutar()


## Texto do aviso ao lado das ações: a dica, ou os motivos do bloqueio.
func dica_texto() -> String:
	return _aviso.texto()


## O painel do monstro mostra o selo de carta nova.
func selo_nova_visivel() -> bool:
	return _monstro.nova_visivel()


## Fichas da grade do deck, na ordem da tela.
func fichas_deck() -> Array[FichaDeck]:
	return _fichas(%BlocoDeck)


## Fichas da grade "Disponíveis" (já com o filtro de tipo), na ordem da tela.
func fichas_disponiveis() -> Array[FichaDeck]:
	return _fichas(%BlocoDisponiveis)


## Painel de detalhe (carta em foco ou resumo do time).
func detalhe() -> PainelDetalhe:
	return _detalhe


## Aviso ao lado das ações (dica, pronto ou o que falta).
func aviso() -> AvisoMontagem:
	return _aviso


## Filtro de tipo da grade "Disponíveis".
func filtro() -> FiltroColecao:
	return _filtro


## Redesenha a tela a partir do estado. `foco_id`: poder que deve ficar com o foco depois de refazer as grades.
func atualizar(foco_id: StringName = &"") -> void:
	if estado == null:
		return
	if foco_id == &"":
		# Refazer as grades não pode perder o foco: a ficha focada volta a tê-lo.
		var focada := get_viewport().gui_get_focus_owner() as FichaDeck if is_inside_tree() else null
		if focada != null and focada.poder != null and is_ancestor_of(focada):
			foco_id = StringName(focada.poder.id)
	var pre := estado.modo == EstadoTelaPasta.Modo.PRE_LUTA
	%Titulo.text = "PREPARAÇÃO" if pre else "ACERVO"
	%Subtitulo.text = "Confira a Formação e entre na Rede." if pre else ""
	%Subtitulo.visible = pre
	_ajustar_cabecalho(pre)
	_mostrar_monstro()
	_mostrar_hub()
	if etapa == &"criatura" or etapa == &"equipamento" or etapa == &"local":
		_montar_opcoes(etapa)
	_mostrar_medidores()
	_montar_grades(foco_id)
	_mostrar_aviso(pre)
	%Sugerir.disabled = estado.montagem.scan == null
	%Lutar.visible = pre
	%Lutar.disabled = not lutar_habilitado()
	%Oponente.visible = pre
	# Sem o resumo "SEU ACERVO · ..." no topo (playtest de 2026-12-19): os cartões já dizem o que há.
	%ResumoColecao.visible = false
	%FundoFormacao.visible = not pre
	%TituloFaixa.visible = not pre
	%Titulo.visible = pre
	if pre:
		_mostrar_oponente()
	else:
		%ResumoColecao.text = _texto_colecao()
		_mostrar_fundo()
	_detalhar_foco()


## Move o poder entre o deck e a coleção e mantém o foco nele. O que não pode entrar (habilidade inata, exclusiva
## de outra espécie, deck cheio ou acima do orçamento) não entra: um balão sobre a ficha diz por quê.
func mover(id: StringName) -> void:
	var estava := estado.no_deck(id)
	var p := Dados.poder(id)
	var bloqueio := estado.bloqueio_entrada(id)
	if not estado.mover_poder(id):
		_avisar_bloqueio(p, bloqueio)
		return
	if p != null and estado.no_deck(id) != estava:
		(carta_saiu if estava else carta_entrou).emit(p)
	atualizar(id)


## Balão sobre a ficha que o jogador tentou pôr no deck, com o motivo do bloqueio (EstadoTelaPasta.Bloqueio).
func _avisar_bloqueio(p: PoderDados, bloqueio: int) -> void:
	if p == null:
		return
	var alvo: Control = null
	for f in fichas_disponiveis():
		if f.poder == p:
			alvo = f
	if alvo == null:
		return
	var m := estado.monstro_dados()
	match bloqueio:
		EstadoTelaPasta.Bloqueio.EXCLUSIVA:
			var dona := Dados.monstro(p.origem)
			balao().mostrar("CARTA EXCLUSIVA", "%s é exclusiva de %s. Só essa criatura leva no deck." % [p.nome,
				dona.nome if dona != null else "outra espécie"], alvo)
		EstadoTelaPasta.Bloqueio.INATA:
			balao().mostrar("HABILIDADE INATA", "%s já vem com %s na luta. Ela não entra no deck."
				% [p.nome, m.nome if m != null else "a criatura"], alvo)
		EstadoTelaPasta.Bloqueio.DECK_CHEIO:
			balao().mostrar("DECK CHEIO", "O deck já tem %d de no máximo %d habilidades. Tire uma para pôr %s."
				% [estado.montagem.poderes.size(), estado.deck_max(), p.nome], alvo)
		EstadoTelaPasta.Bloqueio.ORCAMENTO:
			balao().mostrar("PASSA DO ORÇAMENTO", "Com %s, o custo iria a %d de no máximo %d. Tire uma habilidade do deck antes."
				% [p.nome, estado.custo() + p.custo, estado.orcamento()], alvo)


## Balão de aviso da tela (criado na primeira vez).
func balao() -> BalaoAviso:
	if _balao == null:
		_balao = CENA_BALAO.instantiate()
		add_child(_balao)
	return _balao


func _recarga(p: PoderDados) -> float:
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	if aj == null:
		return p.recarga_base
	return Atributos.recarga_carta_base(p.custo, aj)


func _mostrar_medidores() -> void:
	var quantidade := estado.montagem.poderes.size()
	var custo := estado.custo()
	(%Marcadores as MarcadoresDeck).definir(quantidade, estado.deck_min(), estado.deck_max())
	(%Custo as BarraCustoDeck).definir(custo, estado.orcamento())
	var fora := quantidade < estado.deck_min() or quantidade > estado.deck_max()
	# O mínimo não vai no texto (pedido de 2026-12-20): os marcadores ao lado já sublinham os espaços obrigatórios.
	%Contagem.text = "%d de %d habilidades" % [quantidade, estado.deck_max()]
	%Contagem.add_theme_color_override(&"font_color", EstiloPasta.COR_ERRO if fora else EstiloPasta.COR_DECK)


## Sem subtítulo (Acervo), a barra de etapas e o conteúdo sobem o espaço dele, e o conteúdo ganha essa altura
## (playtest de 2026-12-19: o subtítulo saiu e ficou um buraco). Na Preparação, tudo volta ao lugar.
func _ajustar_cabecalho(com_subtitulo: bool) -> void:
	var etapas := %Etapas as Control
	var blocos: Array[Control] = [%Corpo as Control, %Hub as Control]
	if _topos.is_empty():
		for no: Control in [etapas] + blocos:
			_topos[no] = Vector2(no.offset_top, no.offset_bottom)
	var subir := 0.0
	if not com_subtitulo:
		subir = (%Subtitulo as Control).offset_bottom - (%Titulo as Control).offset_bottom
	etapas.offset_top = _topos[etapas].x - subir
	etapas.offset_bottom = _topos[etapas].y - subir
	for no: Control in blocos:
		no.offset_top = _topos[no].x - subir


## Refaz as duas grades. O filtro de tipo (na linha do custo) vale para as duas (playtest de 2026-12-19): com
## "Todos", o deck mostra também os espaços vazios tracejados; com um tipo escolhido, só as fichas desse tipo.
func _montar_grades(foco_id: StringName = &"") -> void:
	for grade: Control in [%BlocoDeck, %BlocoDisponiveis]:
		for filho in grade.get_children():
			grade.remove_child(filho)
			filho.queue_free()
	var elementos := estado.elementos_time()
	var foco: FichaDeck = null
	var no_deck := estado.poderes_no_deck()
	for p: PoderDados in no_deck:
		if not _filtro.aceita(p):
			continue
		var ficha := _criar_ficha(p, true, elementos, %BlocoDeck)
		if StringName(p.id) == foco_id:
			foco = ficha
	var vazios := maxi(0, estado.deck_max() - no_deck.size()) if _filtro.atual == "" else 0
	for i in vazios:
		var vazio: EspacoVazioDeck = CENA_VAZIO.instantiate()
		vazio.custom_minimum_size.x = LARGURA_CELULA
		vazio.obrigatorio = no_deck.size() + i < estado.deck_min()
		%BlocoDeck.add_child(vazio)
	var livres := estado.poderes_livres()
	# As inatas da criatura escolhida e as exclusivas de outra espécie (cinza, não entram) vão para o fim.
	var livres_ordem: Array[PoderDados] = []
	var inatas: Array[PoderDados] = []
	for p: PoderDados in livres:
		(inatas if estado.inata(p) or estado.exclusiva_de_outra(p) else livres_ordem).append(p)
	livres_ordem.append_array(inatas)
	var mostrados := 0
	for p: PoderDados in livres_ordem:
		if not _filtro.aceita(p):
			continue
		mostrados += 1
		var ficha := _criar_ficha(p, false, elementos, %BlocoDisponiveis)
		if StringName(p.id) == foco_id:
			foco = ficha
	if mostrados == 1:
		# Uma ficha só: um espaçador segura a segunda coluna, para a ficha não esticar na largura toda.
		var espacador := Control.new()
		espacador.custom_minimum_size.x = LARGURA_CELULA
		espacador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		espacador.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%BlocoDisponiveis.add_child(espacador)
	%BlocoDisponiveis.visible = mostrados > 0
	var vazia: ColecaoVazia = %ColecaoVazia
	vazia.visible = mostrados == 0
	if livres.is_empty():
		vazia.mostrar("Todas as habilidades no deck", "Escaneie criaturas na Região para aprender habilidades novas.")
	else:
		vazia.mostrar("Nenhuma habilidade desse tipo", "Troque o filtro para ver as outras habilidades disponíveis.", false)
	%CabecalhoDisponiveis.text = "DISPONÍVEIS (%d)" % livres.size() if mostrados == livres.size() \
		else "DISPONÍVEIS (%d de %d)" % [mostrados, livres.size()]
	_ligar_foco()
	if foco != null:
		foco.grab_focus()
	elif foco_id != &"":
		# O poder movido saiu da vista (filtro): o foco vai para a primeira ficha, para não se perder.
		var resto: Array[FichaDeck] = fichas_deck()
		resto.append_array(fichas_disponiveis())
		if not resto.is_empty():
			resto[0].grab_focus()
		else:
			%Sugerir.grab_focus()


## Espaços vazios da grade do deck, na ordem da tela.
func espacos_vazios() -> Array[EspacoVazioDeck]:
	var lista: Array[EspacoVazioDeck] = []
	for filho in %BlocoDeck.get_children():
		if filho is EspacoVazioDeck and not filho.is_queued_for_deletion():
			lista.append(filho)
	return lista


## Liga a ordem do foco (setas/D-pad) da página aberta, sem saltos. Hub: os cartões em duas colunas e as ações
## embaixo. Criatura: o painel, a tira das cartas e o Formação. Deck: as fichas do deck (os espaços vazios não têm foco), os
## chips do filtro, os disponíveis e as ações à direita. Nas bordas o foco fica onde está.
func _ligar_foco() -> void:
	var c := _cartoes
	var lutar: Control = %Lutar if %Lutar.visible else null
	_vizinhos(c[&"criatura"], null, null, c[&"local"], c[&"equipamento"])
	_vizinhos(c[&"equipamento"], null, c[&"criatura"], %Voltar, %Voltar)
	_vizinhos(c[&"local"], c[&"criatura"], null, null, c[&"deck"])
	_vizinhos(c[&"deck"], lutar if lutar != null else %Voltar, c[&"local"], null, lutar if lutar != null else %Voltar)
	_vizinhos(%Voltar, c[&"equipamento"], c[&"equipamento"], lutar if lutar != null else c[&"deck"], null)
	if lutar != null:
		_vizinhos(lutar, %Voltar, c[&"deck"], c[&"deck"], null)
	# Criatura: o quadro da esquerda só mostra (sem foco); a escolha é nos cartões de "Suas cartas".
	var opcoes := cartoes_opcao()
	# Deck: centro e ações.
	var deck: Array[Control] = []
	deck.append_array(fichas_deck())
	var livres: Array[Control] = []
	livres.append_array(fichas_disponiveis())
	var chips := _filtro.botoes()
	var chip: Control = _filtro.botao_ativo()
	var centro_baixo: Control = chip
	if not deck.is_empty():
		centro_baixo = deck[deck.size() - 1]
	if not livres.is_empty():
		centro_baixo = livres[0]
	# Equipamento e Cenário: o Pronto volta para a última opção da grade (antes, os vizinhos dele eram ele mesmo).
	var ultima_opcao: Control = opcoes[opcoes.size() - 1] if not opcoes.is_empty() else null
	var acao_volta: Control = %Sugerir if etapa == &"deck" else ultima_opcao
	# Os chips ficam na linha do custo, acima das duas grades: deck embaixo deles, disponíveis embaixo do deck.
	var abaixo_dos_chips: Control = deck[0] if not deck.is_empty() else (livres[0] if not livres.is_empty() else null)
	var fim_deck: Control = deck[deck.size() - 1] if not deck.is_empty() else chip
	_ligar_grade(deck, null, chip, livres[0] if not livres.is_empty() else null, %Sugerir)
	_ligar_grade(livres, null, fim_deck, null, %Sugerir)
	for i in chips.size():
		_vizinhos(chips[i], chips[i - 1] if i > 0 else null, null,
			chips[i + 1] if i + 1 < chips.size() else %Sugerir, abaixo_dos_chips)
	# Ações: Sugerir e Limpar numa linha (só no Deck) e o Formação embaixo, na largura toda.
	if etapa == &"deck":
		_vizinhos(%Sugerir, centro_baixo, null, %Limpar, %Pronto)
		_vizinhos(%Limpar, %Sugerir, null, null, %Pronto)
		_vizinhos(%Pronto, centro_baixo, %Sugerir, null, null)
	else:
		var acima: Control = ultima_opcao if etapa in [&"criatura", &"equipamento", &"local"] else null
		_vizinhos(%Pronto, acao_volta, acima, null, null)


## Vizinhos de foco de uma grade de duas colunas; fora dela, `esquerda`, `cima`, `baixo` e `direita`.
func _ligar_grade(fichas: Array[Control], esquerda: Control, cima: Control, baixo: Control, direita: Control) -> void:
	var n := fichas.size()
	for i in n:
		var primeira_coluna := i % 2 == 0
		var e: Control = esquerda if primeira_coluna else fichas[i - 1]
		var d: Control = fichas[i + 1] if primeira_coluna and i + 1 < n else direita
		var c: Control = fichas[i - 2] if i >= 2 else cima
		var b: Control = fichas[i + 2] if i + 2 < n else baixo
		_vizinhos(fichas[i], e, c, d, b)


## Define os vizinhos de foco de `controle`; null = o foco não sai por aquele lado.
func _vizinhos(controle: Control, esquerda: Control, cima: Control, direita: Control, baixo: Control) -> void:
	controle.focus_neighbor_left = controle.get_path_to(esquerda if esquerda != null else controle)
	controle.focus_neighbor_top = controle.get_path_to(cima if cima != null else controle)
	controle.focus_neighbor_right = controle.get_path_to(direita if direita != null else controle)
	controle.focus_neighbor_bottom = controle.get_path_to(baixo if baixo != null else controle)


func _criar_ficha(p: PoderDados, no_deck: bool, elementos: Array, grade: Control) -> FichaDeck:
	var ficha: FichaDeck = CENA_FICHA.instantiate()
	ficha.custom_minimum_size.x = LARGURA_CELULA
	grade.add_child(ficha)
	ficha.definir(p, no_deck, elementos, _recarga(p), _cantico)
	ficha.bloqueada = estado.inata(p) or estado.exclusiva_de_outra(p)
	ficha.ativada.connect(func(f: FichaDeck) -> void: mover(StringName(f.poder.id)))
	ficha.focada.connect(_detalhar_item)
	ficha.mouse_exited.connect(_detalhar_foco)
	return ficha


func _fichas(grade: Control) -> Array[FichaDeck]:
	var lista: Array[FichaDeck] = []
	for filho in grade.get_children():
		if filho is FichaDeck and not filho.is_queued_for_deletion():
			lista.append(filho)
	return lista


## Aviso ao lado das ações: o que falta (vermelho), pronto para lutar (verde) ou a dica da tela.
## Na Preparação (pedido de 2026-12-20), o aviso some quando não diz nada novo: pronta para lutar (o botão Lutar já
## diz) ou só problemas de tamanho/custo do deck (o cartão Deck já mostra em vermelho e o Lutar fica desabilitado).
## No Acervo, a dica fica; o vermelho some quando só repete o cartão Deck (a janela explica ao tentar sair).
func _mostrar_aviso(pre: bool) -> void:
	var com_problema := not estado.motivos_frases().is_empty()
	_aviso.visible = not ((pre or com_problema) and _aviso_redundante())
	if not _aviso.visible:
		return
	var frases := estado.motivos_frases()
	if not frases.is_empty():
		var titulo := "FALTA PARA LUTAR" if pre else "AJUSTE A MONTAGEM"
		if estado.sem_monstro():
			titulo = "SEM CARTA DE CRIATURA"
		_aviso.mostrar(AvisoMontagem.Tipo.ERRO, titulo, "\n".join(frases))
	elif pre:
		_aviso.mostrar(AvisoMontagem.Tipo.PRONTO, "PRONTO PARA LUTAR", estado.dica())
	else:
		var dica := estado.dica().trim_prefix("DICA: ")
		_aviso.mostrar(AvisoMontagem.Tipo.DICA, "DICA", dica.left(1).to_upper() + dica.substr(1))


## true quando o aviso da Preparação repetiria o que a tela já mostra: nenhum problema, ou só os do cartão Deck.
func _aviso_redundante() -> bool:
	if estado.sem_monstro():
		return false
	var deck: Array[ResultadoValidacao.Motivo] = [ResultadoValidacao.Motivo.DECK_CURTO,
			ResultadoValidacao.Motivo.DECK_LONGO, ResultadoValidacao.Motivo.ORCAMENTO]
	for m in estado.validacao().motivos:
		if not deck.has(m):
			return false
	return true


## "SUA COLEÇÃO · 3 monstros · 20 poderes · 4 equipamentos · 3 Locais" (cabeçalho da estação Pasta).
func _texto_colecao() -> String:
	var col := estado.colecao
	var partes := PackedStringArray(["SEU ACERVO"])
	partes.append("%d %s" % [col.scans.size(), "criatura" if col.scans.size() == 1 else "criaturas"])
	var poderes := estado.poderes_disponiveis().size()
	partes.append("%d %s" % [poderes, "habilidade" if poderes == 1 else "habilidades"])
	partes.append("%d %s" % [col.equipamentos.size(), "equipamento" if col.equipamentos.size() == 1 else "equipamentos"])
	partes.append("%d %s" % [col.locais.size(), "Cenário" if col.locais.size() == 1 else "Cenários"])
	return "  ·  ".join(partes)


## Acervo em tela cheia: a criatura e o Cenário da Formação ao fundo e os cartões do hub encostados nos lados.
func _mostrar_fundo() -> void:
	for id: StringName in CARTOES_ACERVO:
		var c := _cartoes[id]
		c.lado_leve = CARTOES_ACERVO[id][1]
		c.position = CARTOES_ACERVO[id][0]
		c.size = TAMANHO_CARTAO_ACERVO
	# Aviso e Voltar terminam na altura dos cartões de baixo.
	($Palco/Hub/ColunaHub as Control).offset_bottom = CARTOES_ACERVO[&"deck"][0].y + TAMANHO_CARTAO_ACERVO.y
	var local := estado.local_jogador()
	if local == null:
		local = Dados.local(&"central_da_rede")
	%FundoFormacao.mostrar_em(local, estado.monstro_dados())
	var lados := LADOS_ETAPA
	if etapa == &"":
		lados = (LADOS_HUB + Vector2.ONE * ($Palco as Control).position.x) / maxf(size.x, 1.0)
	%FundoFormacao.escurecer_lados(lados.x, lados.y)


func _mostrar_oponente() -> void:
	var especie: MonstroDados = null
	if estado.npc != null and estado.npc.monstro != null:
		especie = estado.cat.monstros.get(String(estado.npc.monstro.especie_id))
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	(%Oponente as FaixaOponente).mostrar(estado.npc, especie, estado.candidatos_local(),
		aj.rounds_para_vencer if aj != null else 2)


func _mostrar_monstro() -> void:
	if estado.sem_monstro():
		_monstro.bloquear("Escaneie uma criatura na Região para ganhar a sua primeira carta de criatura.")
		return
	var scan := estado.montagem.scan
	var na_colecao := estado.carta_monstro()
	var m := estado.monstro_dados()
	if na_colecao == null or m == null:
		_monstro.bloquear(ResultadoValidacao.texto(ResultadoValidacao.Motivo.INCOMPLETA)
			+ ".\nEnter, A ou clique para escolher.")
		return
	var nova := na_colecao.nova or _vistas.has(na_colecao)
	if na_colecao.nova and not _vistas.has(na_colecao):
		_vistas.append(na_colecao)
		carta_vista.emit(na_colecao)
	_monstro.mostrar(m, scan, estado.opcoes_monstro(), estado.indice_monstro(), nova, estado.equipamento_dados(),
		estado.elementos_time(), estado.cat.monstros)


## Os quatro cartões do hub e a criatura do centro, com o resumo de cada escolha.
func _mostrar_hub() -> void:
	var m := estado.monstro_dados()
	var scan := estado.montagem.scan
	var criatura: CartaoArte = _cartoes[&"criatura"]
	var total := estado.opcoes_monstro().size()
	criatura.canto = "%d de %d" % [estado.indice_monstro() + 1, total] if total > 1 and m != null else ""
	if m != null and scan != null:
		# Elementos como ícones (pedido de 2026-12-20), os mesmos do cabeçalho da criatura e do bônus das habilidades;
		# o estado da carta em estrelas, na linha de baixo.
		criatura.icones = _icones_elementos(m)
		criatura.estrelas = scan.estado
		_arte_criatura(criatura, m, m.nome, PackedStringArray())
		criatura.alerta = ""
	else:
		criatura.icones = []
		criatura.estrelas = &""
		criatura.definir("Nenhuma criatura", PackedStringArray(["Escaneie uma na Região."]), null,
			CartaoArte.Modo.CONTER)
		criatura.alerta = "Falta escolher" if not estado.sem_monstro() else ""
	var eq := estado.equipamento_dados()
	var cartao_eq: CartaoArte = _cartoes[&"equipamento"]
	cartao_eq.canto = "%d de %d" % [estado.posicao(&"equipamento") + 1, estado.total(&"equipamento")] \
		if eq != null else ""
	if eq != null:
		cartao_eq.icones = SlotPasta.icones_equipamento(eq)
		cartao_eq.definir(eq.nome, PackedStringArray(), ArteHud.equipamento(eq.id),
			CartaoArte.Modo.CONTER)
	else:
		cartao_eq.icones = []
		cartao_eq.definir("Sem equipamento", PackedStringArray([]), null, CartaoArte.Modo.CONTER)
	var loc := estado.local_jogador()
	var cartao_loc: CartaoArte = _cartoes[&"local"]
	cartao_loc.canto = "%d de %d" % [estado.posicao(&"local") + 1, estado.total(&"local")] if loc != null else ""
	if loc != null:
		cartao_loc.definir(loc.nome, PackedStringArray([SlotPasta.resumo_local(loc)]), ArteLocal.textura(loc))
	else:
		cartao_loc.definir("Sem Cenário", PackedStringArray([]), null)
	var no_deck := estado.poderes_no_deck()
	var cartao_deck: CartaoArte = _cartoes[&"deck"]
	cartao_deck.canto = "%d de %d" % [no_deck.size(), estado.deck_max()]
	var leque: Array[PoderDados] = []
	leque.assign(no_deck.slice(0, 6))
	cartao_deck.leque = leque
	cartao_deck.definir("%d %s" % [no_deck.size(), "habilidade" if no_deck.size() == 1 else "habilidades"],
		PackedStringArray(["Custo %d de %d" % [estado.custo(), estado.orcamento()]]), null, CartaoArte.Modo.LEQUE)
	var fora := no_deck.size() < estado.deck_min() or no_deck.size() > estado.deck_max() \
		or estado.custo() > estado.orcamento()
	# "Máximo" e "orçamento" só aparecem se as regras mudarem depois (a etapa Deck não deixa passar deles).
	cartao_deck.alerta = "Mínimo %d habilidades" % estado.deck_min() if no_deck.size() < estado.deck_min() \
		else ("Máximo %d habilidades" % estado.deck_max() if no_deck.size() > estado.deck_max() \
		else ("Acima do orçamento" if fora else ""))


## Grade de escolha da etapa Equipamento ou Cenário: um cartão por carta da coleção; a escolhida acesa.
func _montar_opcoes(tipo: StringName) -> void:
	var grade: GridContainer = %GradeOpcoes
	for filho in grade.get_children():
		grade.remove_child(filho)
		filho.queue_free()
	if tipo == &"criatura":
		_montar_criaturas(grade)
		return
	var eh_local := tipo == &"local"
	%TituloOpcoes.text = "ESCOLHA O CENÁRIO" if eh_local else "ESCOLHA O EQUIPAMENTO"
	var ids: Array[StringName] = estado.colecao.locais if eh_local else estado.colecao.equipamentos
	var atual: StringName = estado.montagem.local_id if eh_local else estado.montagem.equipamento_id
	for id: StringName in ids:
		var cartao := CartaoArte.new()
		cartao.custom_minimum_size = CARTAO_OPCAO
		grade.add_child(cartao)
		if eh_local:
			var loc: LocalDados = estado.cat.locais.get(String(id))
			if loc == null:
				continue
			# Bônus de elemento ("+5") e o atributo da iniciativa em ícones, como na Sala de Treino.
			cartao.icones = SlotPasta.icones_local(loc)
			cartao.definir(loc.nome, PackedStringArray(), ArteLocal.textura(loc))
		else:
			var eq: EquipamentoDados = estado.cat.equipamentos.get(String(id))
			if eq == null:
				continue
			cartao.cor = Tema.MOLDURA_EQUIPAMENTO[1]
			cartao.icones = SlotPasta.icones_equipamento(eq)
			cartao.definir(eq.nome, PackedStringArray(), ArteHud.equipamento(eq.id), CartaoArte.Modo.CONTER)
		cartao.selecionado = id == atual
		cartao.set_meta(&"id", id)
		cartao.pressed.connect(_escolher_opcao.bind(tipo, id))
		cartao.focus_entered.connect(_detalhar_item.bind(cartao))
		cartao.mouse_entered.connect(_detalhar_item.bind(cartao))
		cartao.mouse_exited.connect(_detalhar_foco)


## Grade das cartas de criatura da coleção (da mais forte para a mais fraca); a da Formação acesa.
func _montar_criaturas(grade: GridContainer) -> void:
	%TituloOpcoes.text = "SUAS CARTAS DE CRIATURA"
	var atual := estado.indice_monstro()
	var lista := estado.opcoes_monstro()
	for i in lista.size():
		var scan: ScanDados = lista[i]
		var m: MonstroDados = estado.cat.monstros.get(String(scan.especie_id))
		if m == null:
			continue
		var cartao := CartaoArte.new()
		cartao.custom_minimum_size = CARTAO_OPCAO
		grade.add_child(cartao)
		cartao.cor = DesenhoEstrelas.cor(scan.estado)
		# Elementos como ícones e os atributos somados como punho + número (pedido de 2026-12-20: menos texto).
		var icones := _icones_elementos(m)
		icones.append({"tipo": &"icone", "chave": &"punho", "texto": str(EstadoTelaPasta.forca_total(scan))})
		cartao.icones = icones
		cartao.linhas_reservadas = 2
		cartao.estrelas = scan.estado
		_arte_criatura(cartao, m, m.nome, PackedStringArray())
		cartao.selecionado = i == atual
		cartao.set_meta(&"indice", i)
		cartao.pressed.connect(func() -> void:
			_escolher_monstro(i)
			for c in cartoes_opcao():
				if c.get_meta(&"indice", -1) == i:
					c.grab_focus())
		cartao.focus_entered.connect(_detalhar_item.bind(cartao))
		cartao.mouse_entered.connect(_detalhar_item.bind(cartao))
		cartao.mouse_exited.connect(_detalhar_foco)


## Cartões da grade de escolha (Criatura, Equipamento ou Cenário), na ordem da tela.
func cartoes_opcao() -> Array[CartaoArte]:
	var lista: Array[CartaoArte] = []
	for filho in %GradeOpcoes.get_children():
		if filho is CartaoArte and not filho.is_queued_for_deletion():
			lista.append(filho)
	return lista


## Cartão do hub de uma etapa (para teste).
func cartao(id: StringName) -> CartaoArte:
	return _cartoes.get(id)


func _escolher_opcao(tipo: StringName, id: StringName) -> void:
	estado.escolher(tipo, id)
	atualizar()
	for c in cartoes_opcao():
		if c.get_meta(&"id") == id:
			c.grab_focus()


## Cartão de criatura com o retrato pintado (ui/retratos/<id>.png, ArteHud) cobrindo a área da arte; sem retrato,
## a imagem do rosto gerada do modelo, contida e menor (pedido de 2026-12-20: os retratos ficam melhores aqui; o
## corpo inteiro continua no destaque da esquerda).
func _arte_criatura(cartao: CartaoArte, m: MonstroDados, nome: String, linhas: PackedStringArray) -> void:
	var retrato := ArteHud.retrato(m.id)
	if retrato != null:
		cartao.definir(nome, linhas, retrato, CartaoArte.Modo.COBRIR)
		cartao.escala_arte = 1.0
	else:
		cartao.definir(nome, linhas, _imagem_criatura(m, "rosto"), CartaoArte.Modo.CONTER)
		cartao.escala_arte = 0.7


func _imagem_criatura(m: MonstroDados, enq: String) -> Texture2D:
	var caminho := RetratoMonstro.caminho_assado(m.id, enq)
	return load(caminho) as Texture2D if ResourceLoader.exists(caminho) else null


## Linha de ícones (CartaoArte.icones) com os elementos da espécie.
func _icones_elementos(m: MonstroDados) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for el: String in m.elementos:
		if Regras.ELEMENTOS.has(el):
			lista.append({"tipo": &"elemento", "chave": el})
	return lista


## Mostra no painel de detalhe a carta de `item` (ficha de poder, painel do monstro ou slot); sem carta, o resumo.
func _detalhar_item(item: Control) -> void:
	if estado == null:
		return
	var ficha := item as FichaDeck
	if ficha != null and ficha.poder != null:
		_detalhe.mostrar_poder(ficha.poder, ficha.no_deck, ficha.elementos_dono, _recarga(ficha.poder), _cantico)
	elif (item == _monstro or item == _monstro.tira()) and _monstro.tem_carta():
		_detalhe.mostrar_monstro(estado.monstro_dados(), estado.montagem.scan, estado.equipamento_dados(),
			estado.elementos_time())
	elif item is CartaoArte and item.has_meta(&"indice"):
		var lista := estado.opcoes_monstro()
		var i: int = item.get_meta(&"indice")
		if i < lista.size():
			var scan: ScanDados = lista[i]
			_detalhe.mostrar_monstro(estado.cat.monstros.get(String(scan.especie_id)), scan, estado.equipamento_dados(),
				estado.elementos_time())
	elif item is CartaoArte and item.has_meta(&"id") and etapa == &"equipamento":
		var eq: EquipamentoDados = estado.cat.equipamentos.get(String(item.get_meta(&"id")))
		if eq != null:
			_detalhe.mostrar_equipamento(eq)
	elif item is CartaoArte and item.has_meta(&"id") and etapa == &"local":
		var loc: LocalDados = estado.cat.locais.get(String(item.get_meta(&"id")))
		var pre := estado.modo == EstadoTelaPasta.Modo.PRE_LUTA
		if loc != null:
			_detalhe.mostrar_local(loc,
				"Na Preparação, o Cenário da luta é sorteado entre o seu e o do oponente." if pre else "")
	else:
		_detalhe.mostrar_resumo(ResumoTime.linhas(estado))


## O painel de detalhe segue o foco: a carta focada, ou o resumo do time com o foco num botão.
func _detalhar_foco() -> void:
	if estado == null or not is_inside_tree():
		return
	_detalhar_item(get_viewport().gui_get_focus_owner())


func _ao_mudar_foco(no: Control) -> void:
	if no != null and is_ancestor_of(no):
		_detalhar_foco()


func _trocar(passo: int, tipo: StringName) -> void:
	estado.trocar(tipo, passo)
	atualizar()


func _escolher_monstro(indice: int) -> void:
	_trocar(indice - estado.indice_monstro(), &"monstro")


func _sugerir() -> void:
	estado.sugerir()
	atualizar()


func _limpar() -> void:
	estado.limpar()
	atualizar()


func _ao_mudar_dispositivo(tipo: StringName) -> void:
	if tipo == Entrada.CONTROLE and is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null:
		foco_inicial()
