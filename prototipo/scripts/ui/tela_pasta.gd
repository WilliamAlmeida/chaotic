class_name TelaPasta
extends Control
## Tela da pasta (tela-da-pasta.md, Marco A), em três colunas:
## - Seu time: o monstro em destaque (DestaqueMonstro) e, embaixo, os slots compactos de Equipamento e Local
##   (o do Cântico só aparece com AjustesCombate.cantico_habilitado).
## - Deck: marcadores de espaço, barra de custo, a grade do deck (com os espaços vazios) e a grade dos poderes
##   disponíveis, com filtro por tipo. Clicar ou A/Enter move o poder entre as duas.
## - Detalhe e ações: o texto completo da carta em foco (ou o resumo do time), o aviso do que falta e os botões.
## Camada aberta pelo Salão via Fluxo.abrir_camada (ADR-0004); operável só com o controle (foco, ADR-0006):
## setas/D-pad movem o foco, A troca a carta do slot ou move o poder, B fecha.
## Na Pré-luta (subclasse PreLuta, modo PRE_LUTA) mostra também a faixa do oponente e o Lutar.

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
## Largura mínima das células das grades: as duas colunas ficam sempre iguais.
const LARGURA_CELULA := 300.0

## Estado em edição (dado por abrir()).
var estado: EstadoTelaPasta
## Gerador do sorteio do Local no Lutar (injetado pelo Salão; ADR-0005).
var rng: RandomNumberGenerator

var _vistas: Array[ScanDados] = []
var _cantico := false

@onready var _monstro: DestaqueMonstro = %Monstro
@onready var _slots: Dictionary = {
	&"equipamento": %SlotEquipamento, &"cantico": %SlotCantico, &"local": %SlotLocal,
}
@onready var _detalhe: PainelDetalhe = %Detalhe
@onready var _aviso: AvisoMontagem = %Aviso
@onready var _filtro: FiltroColecao = %Filtro


func _ready() -> void:
	_cantico = CartaVisual.cantico_habilitado()
	%SlotCantico.visible = _cantico
	_monstro.mudou.connect(_trocar.bind(&"monstro"))
	_monstro.escolhido.connect(_escolher_monstro)
	_monstro.focado.connect(_detalhar_item.bind(_monstro))
	_monstro.mouse_exited.connect(_detalhar_foco)
	for tipo: StringName in [&"equipamento", &"local"]:
		var slot: SlotPasta = _slots[tipo]
		slot.mudou.connect(_trocar.bind(tipo))
		slot.focado.connect(_detalhar_item.bind(slot))
		slot.mouse_exited.connect(_detalhar_foco)
	_filtro.mudou.connect(func(_arquetipo: String) -> void: atualizar())
	%Sugerir.pressed.connect(_sugerir)
	%Limpar.pressed.connect(_limpar)
	%Voltar.pressed.connect(fechar)
	%Lutar.pressed.connect(lutar)
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)
	get_viewport().gui_focus_changed.connect(_ao_mudar_foco)


func _exit_tree() -> void:
	var janela := get_viewport()
	if janela != null and janela.gui_focus_changed.is_connected(_ao_mudar_foco):
		janela.gui_focus_changed.disconnect(_ao_mudar_foco)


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
	foco_inicial()


## Foco no painel do monstro (ou no Voltar, sem nenhuma carta de monstro).
func foco_inicial() -> void:
	if estado != null and estado.sem_monstro():
		%Voltar.grab_focus()
	else:
		_monstro.grab_focus()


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
	%Subtitulo.text = "Confira a Formação e entre na Rede." if pre \
		else "Monte a sua Formação: criatura, equipamento, Cenário e o deck de habilidades."
	_mostrar_monstro()
	_mostrar_equipamento()
	if _cantico:
		(_slots[&"cantico"] as SlotPasta).bloquear("Em breve")
	_mostrar_local()
	_mostrar_medidores()
	_montar_grades(foco_id)
	_mostrar_aviso(pre)
	%Sugerir.disabled = estado.montagem.scan == null
	%Lutar.visible = pre
	%Lutar.disabled = not lutar_habilitado()
	%Oponente.visible = pre
	%ResumoColecao.visible = not pre
	if pre:
		_mostrar_oponente()
	else:
		%ResumoColecao.text = _texto_colecao()
	_detalhar_foco()


## Move o poder entre o deck e a coleção e mantém o foco nele.
func mover(id: StringName) -> void:
	var estava := estado.no_deck(id)
	estado.mover_poder(id)
	var p := Dados.poder(id)
	if p != null and estado.no_deck(id) != estava:
		(carta_saiu if estava else carta_entrou).emit(p)
	atualizar(id)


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
	%Contagem.text = "%d de %d habilidades  ·  mínimo %d" % [quantidade, estado.deck_max(), estado.deck_min()]
	%Contagem.add_theme_color_override(&"font_color", EstiloPasta.COR_ERRO if fora else EstiloPasta.COR_DECK)


## Refaz as duas grades. O deck mostra todos os espaços (os vazios tracejados); "Disponíveis" passa pelo filtro.
func _montar_grades(foco_id: StringName = &"") -> void:
	for grade: Control in [%BlocoDeck, %BlocoDisponiveis]:
		for filho in grade.get_children():
			grade.remove_child(filho)
			filho.queue_free()
	var elementos := estado.elementos_time()
	var foco: FichaDeck = null
	var no_deck := estado.poderes_no_deck()
	for p: PoderDados in no_deck:
		var ficha := _criar_ficha(p, true, elementos, %BlocoDeck)
		if StringName(p.id) == foco_id:
			foco = ficha
	for i in maxi(0, estado.deck_max() - no_deck.size()):
		var vazio: EspacoVazioDeck = CENA_VAZIO.instantiate()
		vazio.custom_minimum_size.x = LARGURA_CELULA
		vazio.obrigatorio = no_deck.size() + i < estado.deck_min()
		vazio.clicado.connect(_ao_clicar_vazio)
		%BlocoDeck.add_child(vazio)
	var livres := estado.poderes_livres()
	var mostrados := 0
	for p: PoderDados in livres:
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
			%Voltar.grab_focus()


## Espaços vazios da grade do deck, na ordem da tela.
func espacos_vazios() -> Array[EspacoVazioDeck]:
	var lista: Array[EspacoVazioDeck] = []
	for filho in %BlocoDeck.get_children():
		if filho is EspacoVazioDeck and not filho.is_queued_for_deletion():
			lista.append(filho)
	return lista


## Liga a ordem do foco (setas/D-pad) entre as três colunas, sem saltos: time à esquerda (monstro, a tira de
## miniaturas quando há mais de uma carta, e os slots), grades no centro (deck com os espaços vazios, chips do
## filtro, disponíveis) e ações à direita. Nas bordas o foco fica onde está.
func _ligar_foco() -> void:
	var deck: Array[Control] = []
	deck.append_array(fichas_deck())
	deck.append_array(espacos_vazios())
	var livres: Array[Control] = []
	livres.append_array(fichas_disponiveis())
	var chips := _filtro.botoes()
	var chip: Control = _filtro.botao_ativo()
	var centro_alto: Control = chip
	var centro_baixo: Control = chip
	if not deck.is_empty():
		centro_alto = deck[0]
		centro_baixo = deck[deck.size() - 1]
	if not livres.is_empty():
		centro_baixo = livres[0]
		if deck.is_empty():
			centro_alto = livres[0]
	var lutar: Control = %Lutar if %Lutar.visible else null
	# Coluna do time.
	var slots: Array[Control] = [_slots[&"equipamento"]]
	if _cantico:
		slots.append(_slots[&"cantico"])
	slots.append(_slots[&"local"])
	var tira: TiraScans = _monstro.tira()
	var abaixo_monstro: Control = _monstro
	if tira.visible and _monstro.tem_carta():
		# A tira troca a carta com esquerda/direita: os vizinhos dela são só em cima e embaixo.
		_vizinhos(tira, null, _monstro, null, slots[0])
		abaixo_monstro = tira
	_vizinhos(_monstro, null, null, centro_alto, abaixo_monstro if abaixo_monstro != _monstro else slots[0])
	for i in slots.size():
		_vizinhos(slots[i], slots[i - 1] if i > 0 else null, abaixo_monstro,
			slots[i + 1] if i + 1 < slots.size() else centro_baixo, null)
	# Centro: deck, chips do filtro e disponíveis.
	_ligar_grade(deck, _monstro, null, chip, %Sugerir)
	_ligar_grade(livres, slots[slots.size() - 1], chip, null, %Sugerir)
	for i in chips.size():
		_vizinhos(chips[i], chips[i - 1] if i > 0 else slots[slots.size() - 1],
			deck[deck.size() - 1] if not deck.is_empty() else null,
			chips[i + 1] if i + 1 < chips.size() else %Sugerir,
			livres[0] if not livres.is_empty() else null)
	# Ações.
	var acoes: Array[Control] = [%Sugerir, %Limpar, %Voltar]
	for i in acoes.size():
		_vizinhos(acoes[i], acoes[i - 1] if i > 0 else centro_baixo, null,
			acoes[i + 1] if i + 1 < acoes.size() else null, lutar)
	_vizinhos(%Lutar, centro_baixo, %Sugerir, null, null)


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
func _mostrar_aviso(pre: bool) -> void:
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


func _mostrar_equipamento() -> void:
	var slot: SlotPasta = _slots[&"equipamento"]
	var eq := estado.equipamento_dados()
	if eq == null:
		slot.bloquear("Sem equipamento")
	else:
		slot.mostrar(eq, SlotPasta.resumo_equipamento(eq), estado.posicao(&"equipamento"), estado.total(&"equipamento"))


func _mostrar_local() -> void:
	var slot: SlotPasta = _slots[&"local"]
	var loc := estado.local_jogador()
	if loc == null:
		slot.bloquear("Sem Cenário")
	else:
		slot.mostrar(loc, SlotPasta.resumo_local(loc), estado.posicao(&"local"), estado.total(&"local"))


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
	elif item == _slots[&"equipamento"] and estado.equipamento_dados() != null:
		_detalhe.mostrar_equipamento(estado.equipamento_dados())
	elif item == _slots[&"local"] and estado.local_jogador() != null:
		var pre := estado.modo == EstadoTelaPasta.Modo.PRE_LUTA
		_detalhe.mostrar_local(estado.local_jogador(),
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


func _ao_clicar_vazio() -> void:
	var livres := fichas_disponiveis()
	if not livres.is_empty():
		livres[0].grab_focus()


func _sugerir() -> void:
	estado.sugerir()
	atualizar()


func _limpar() -> void:
	estado.limpar()
	atualizar()


func _ao_mudar_dispositivo(tipo: StringName) -> void:
	if tipo == Entrada.CONTROLE and is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null:
		foco_inicial()
