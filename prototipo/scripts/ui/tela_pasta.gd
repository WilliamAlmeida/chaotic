class_name TelaPasta
extends Control
## Tela da pasta (tela-da-pasta.md, Marco A): colunas Monstro, Equipamento e Local (a do Cântico só aparece
## com AjustesCombate.cantico_habilitado), o deck em dois blocos ("No deck" em cima, "Disponíveis" embaixo) em
## linhas largas, e um painel de detalhe com a carta em foco ou sob o mouse. A dica dá os motivos de bloqueio
## numa frase. Camada aberta pelo Salão via Fluxo.abrir_camada (ADR-0004); operável só com o controle (foco,
## ADR-0006): setas/D-pad movem o foco, A troca a carta da coluna ou move o poder de bloco, B fecha.
## Na Pré-luta (subclasse PreLuta, modo PRE_LUTA) mostra também o oponente, os dois candidatos a Local e o Lutar.

## Fechar (Voltar ou ui_cancel); a montagem editada vai junto para o Salão gravar no Jogo.
signal fechar_pedido(montagem: Montagem)
## Uma carta com selo NOVA foi mostrada; o Salão pede ao Jogo para marcá-la como vista.
signal carta_vista(scan: ScanDados)
## Lutar com a montagem válida (só na Pré-luta).
signal lutar_pedido(config: ConfigPartida, montagem: Montagem)

const CENA_LINHA := preload("res://cenas/ui/linha_poder.tscn")
const COR_ERRO := Color("#ff8a78")
const COR_DICA := Color("#d3dbe6")
const COR_PRONTA := Color("#7fe09d")

## Estado em edição (dado por abrir()).
var estado: EstadoTelaPasta
## Gerador do sorteio do Local no Lutar (injetado pelo Salão; ADR-0005).
var rng: RandomNumberGenerator

var _vistas: Array[ScanDados] = []
var _cantico := false

@onready var _colunas: Dictionary = {
	&"monstro": %ColunaMonstro, &"equipamento": %ColunaEquipamento, &"cantico": %ColunaCantico, &"local": %ColunaLocal,
}
@onready var _detalhe: PainelDetalhe = %Detalhe


func _ready() -> void:
	_cantico = CartaVisual.cantico_habilitado()
	%ColunaCantico.visible = _cantico
	for tipo: StringName in [&"monstro", &"equipamento", &"local"]:
		var coluna: ColunaLoadout = _colunas[tipo]
		coluna.mudou.connect(_trocar.bind(tipo))
		var carta := coluna.carta()
		carta.focus_mode = Control.FOCUS_ALL
		carta.focus_entered.connect(_detalhar_coluna.bind(tipo))
		carta.mouse_entered.connect(_detalhar_coluna.bind(tipo))
	%Sugerir.pressed.connect(_sugerir)
	%Limpar.pressed.connect(_limpar)
	%Voltar.pressed.connect(fechar)
	%Lutar.pressed.connect(lutar)
	%FundoDeck.draw.connect(func() -> void:
		%FundoDeck.draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.7), Color(Tema.OURO, 0.45), 2, 12),
			Rect2(Vector2.ZERO, %FundoDeck.size)))
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)


func _draw() -> void:
	Tema.gradiente(self, Rect2(Vector2.ZERO, size), Color("#0c121c"), Color("#151d2b"))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()


## Mostra o estado e dá o foco inicial.
func abrir(p_estado: EstadoTelaPasta) -> void:
	estado = p_estado
	atualizar()
	_detalhar_coluna(&"monstro")
	foco_inicial()


## Foco na carta de monstro (ou no Voltar, sem carta de monstro).
func foco_inicial() -> void:
	var carta := (_colunas[&"monstro"] as ColunaLoadout).carta()
	if carta.visible:
		carta.grab_focus()
	else:
		%Voltar.grab_focus()


func fechar() -> void:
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


func dica_texto() -> String:
	return %Dica.text


## A coluna Monstro mostra o selo NOVA.
func selo_nova_visivel() -> bool:
	return (_colunas[&"monstro"] as ColunaLoadout).selo().contains("NOVA")


## Linhas do bloco "No deck", na ordem da tela.
func linhas_deck() -> Array[LinhaPoder]:
	return _linhas(%BlocoDeck)


## Linhas do bloco "Disponíveis", na ordem da tela.
func linhas_disponiveis() -> Array[LinhaPoder]:
	return _linhas(%BlocoDisponiveis)


## Painel de detalhe (carta em foco).
func detalhe() -> PainelDetalhe:
	return _detalhe


## Redesenha a tela a partir do estado.
func atualizar() -> void:
	if estado == null:
		return
	var pre := estado.modo == EstadoTelaPasta.Modo.PRE_LUTA
	%Titulo.text = "PRÉ-LUTA" if pre else "PASTA"
	%Subtitulo.text = "Confira as cartas e entre na Rede." if pre \
		else "Suas cartas: monstro, equipamento, Local e o deck de poderes."
	_mostrar_monstro()
	_mostrar_equipamento()
	if _cantico:
		(_colunas[&"cantico"] as ColunaLoadout).bloquear("em breve")
	_mostrar_local(pre)
	_montar_blocos()
	var custo := estado.custo()
	var estourou := custo > estado.orcamento()
	%CustoTotal.text = "de %d a %d cartas" % [estado.deck_min(), estado.deck_max()]
	%CustoTotal.add_theme_color_override("font_color", Tema.OURO_CLARO)
	%Contagem.text = "NO DECK (%d/%d)  ·  CUSTO %d/%d" % [estado.montagem.poderes.size(), estado.deck_max(),
		custo, estado.orcamento()]
	%Sugerir.disabled = estado.montagem.scan == null
	var valida := estado.validacao().ok()
	%Contagem.add_theme_color_override("font_color", LinhaPoder.COR_DECK if valida and not estourou else COR_ERRO)
	%Dica.text = estado.dica()
	var cor_dica := COR_DICA
	if not valida:
		cor_dica = COR_ERRO
	elif pre:
		cor_dica = COR_PRONTA
	%Dica.add_theme_color_override("font_color", cor_dica)
	%InfoLuta.visible = pre
	%Lutar.visible = pre
	%Lutar.disabled = not lutar_habilitado()
	if pre:
		%Oponente.text = "Oponente: %s" % (estado.npc.nome if estado.npc != null else "—")
		var c := estado.candidatos_local()
		%Candidatos.text = "O Local é sorteado ao entrar na Rede, entre:\n•  %s (seu)\n•  %s (do oponente)" % [
			c[0].nome if c[0] != null else "?", c[1].nome if c[1] != null else "?"]


func _elementos() -> Array:
	if estado.montagem.scan == null:
		return []
	var m: MonstroDados = estado.cat.monstros.get(String(estado.montagem.scan.especie_id))
	return m.elementos if m != null else []


func _recarga(p: PoderDados) -> float:
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	if aj == null:
		return p.recarga_base
	return Atributos.recarga_carta_base(p.custo, aj)


## Refaz os dois blocos; o foco que estava numa linha fica na mesma carta (agora no outro bloco).
func _montar_blocos(foco_id: StringName = &"") -> void:
	for bloco: Control in [%BlocoDeck, %BlocoDisponiveis]:
		for filho in bloco.get_children():
			bloco.remove_child(filho)
			filho.queue_free()
	var elementos := _elementos()
	var foco: LinhaPoder = null
	for p: PoderDados in estado.poderes_no_deck():
		var linha := _criar_linha(p, true, elementos, %BlocoDeck)
		if StringName(p.id) == foco_id:
			foco = linha
	for p: PoderDados in estado.poderes_livres():
		var linha := _criar_linha(p, false, elementos, %BlocoDisponiveis)
		if StringName(p.id) == foco_id:
			foco = linha
	%DeckVazio.visible = %BlocoDeck.get_child_count() == 0
	%TodasNoDeck.visible = %BlocoDisponiveis.get_child_count() == 0
	%CabecalhoDisponiveis.text = "DISPONÍVEIS (%d)" % %BlocoDisponiveis.get_child_count()
	if foco != null:
		foco.grab_focus()


func _criar_linha(p: PoderDados, no_deck: bool, elementos: Array, bloco: Control) -> LinhaPoder:
	var linha: LinhaPoder = CENA_LINHA.instantiate()
	bloco.add_child(linha)
	linha.definir(p, no_deck, elementos, _recarga(p), _cantico)
	linha.ativada.connect(func(l: LinhaPoder) -> void: mover(StringName(l.poder.id)))
	linha.focada.connect(func(l: LinhaPoder) -> void:
		_detalhe.mostrar_poder(l.poder, l.no_deck, l.elementos_dono, _recarga(l.poder), _cantico))
	return linha


func _linhas(bloco: Control) -> Array[LinhaPoder]:
	var lista: Array[LinhaPoder] = []
	for filho in bloco.get_children():
		if filho is LinhaPoder and not filho.is_queued_for_deletion():
			lista.append(filho)
	return lista


## Move o poder de um bloco para o outro e mantém o foco nele.
func mover(id: StringName) -> void:
	estado.mover_poder(id)
	atualizar()
	_montar_blocos(id)
	var p: PoderDados = estado.cat.poderes.get(String(id))
	if p != null:
		_detalhe.mostrar_poder(p, estado.no_deck(id), _elementos(), _recarga(p), _cantico)


func _detalhar_coluna(tipo: StringName) -> void:
	if estado == null:
		return
	var coluna: ColunaLoadout = _colunas[tipo]
	if coluna.recurso == null:
		return
	match tipo:
		&"monstro":
			_detalhe.mostrar_monstro(coluna.recurso as MonstroDados, estado.montagem.scan)
		&"equipamento":
			_detalhe.mostrar_equipamento(coluna.recurso as EquipamentoDados)
		&"local":
			var pre := estado.modo == EstadoTelaPasta.Modo.PRE_LUTA
			_detalhe.mostrar_local(coluna.recurso as LocalDados,
				"Na Pré-luta, o Local da luta é sorteado entre o seu e o do oponente." if pre else "")


func _mostrar_monstro() -> MonstroDados:
	var coluna: ColunaLoadout = _colunas[&"monstro"]
	if estado.sem_monstro():
		coluna.bloquear("Escaneie uma criatura")
		return null
	var scan := estado.montagem.scan
	var na_colecao := estado.carta_monstro()
	var m: MonstroDados = null
	if scan != null:
		m = estado.cat.monstros.get(String(scan.especie_id))
	if na_colecao == null or m == null:
		coluna.bloquear(ResultadoValidacao.texto(ResultadoValidacao.Motivo.INCOMPLETA))
		return null
	coluna.mostrar(m, "Agi %d   For %d   Men %d   Âni %d" % [scan.agilidade, scan.forca, scan.mente, scan.animo],
		m.faccao.cor.lightened(0.15))
	var nova := na_colecao.nova or _vistas.has(na_colecao)
	if na_colecao.nova and not _vistas.has(na_colecao):
		_vistas.append(na_colecao)
		carta_vista.emit(na_colecao)
	var selo := String(scan.estado).to_upper()
	if nova:
		selo = "NOVA  •  " + selo
	coluna.definir_selo(selo, Tema.OURO_CLARO if nova else Tema.TEXTO_SUAVE)
	return m


func _mostrar_equipamento() -> void:
	var coluna: ColunaLoadout = _colunas[&"equipamento"]
	var eq: EquipamentoDados = estado.cat.equipamentos.get(String(estado.montagem.equipamento_id))
	if eq == null:
		coluna.bloquear("Sem equipamento")
	else:
		coluna.mostrar(eq, "Revelado no início da luta", Tema.MOLDURA_EQUIPAMENTO[1])


func _mostrar_local(pre: bool) -> void:
	var coluna: ColunaLoadout = _colunas[&"local"]
	var loc := estado.local_jogador()
	if loc == null:
		coluna.bloquear("Sem Local")
		return
	var legenda := "Iniciativa: " + str(Regras.ATRIBUTOS[loc.iniciativa])
	if pre:
		legenda = "Seu Local  •  " + str(Regras.ATRIBUTOS[loc.iniciativa])
	coluna.mostrar(loc, legenda, Tema.OURO)


func _trocar(passo: int, tipo: StringName) -> void:
	estado.trocar(tipo, passo)
	atualizar()
	_detalhar_coluna(tipo)


func _sugerir() -> void:
	estado.sugerir()
	atualizar()


func _limpar() -> void:
	estado.limpar()
	atualizar()


func _ao_mudar_dispositivo(tipo: StringName) -> void:
	if tipo == Entrada.CONTROLE and is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null:
		foco_inicial()
