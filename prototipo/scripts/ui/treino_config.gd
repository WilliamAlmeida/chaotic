class_name TreinoConfig
extends Control
## Tela de configuração da Sala de Treino (cena treino_config.tscn; camada aberta pela estação Treino do Salão
## ou por F2). Duas abas: "Luta de treino" (confronto Você × Oponente com os modelos 3D, deck em fichas, opções
## da luta) e "Criatura no mundo" (bestiário). Ignora a coleção: qualquer monstro, poder e Local do catálogo.
## A cena é feita de nós; este script só liga os dados e os sinais. Emite entrar_pedido (a raiz monta a partida)
## ou bestiario_pedido (Criatura no mundo). Operável com mouse, teclado ou controle (foco; B/Esc fecha).

signal entrar_pedido(cfg: ConfigTreino)
signal bestiario_pedido(especie_id: StringName)
signal fechar_pedido
## Um poder entrou no deck do treino (som de carta).
signal carta_entrou(poder: PoderDados)
## Um poder saiu do deck do treino.
signal carta_saiu(poder: PoderDados)

const CENA_FICHA := preload("res://cenas/ui/treino/ficha_poder.tscn")
const CENA_MINIATURA_LOCAL := preload("res://cenas/ui/treino/miniatura_local.tscn")
const ABA_LUTA: StringName = &"luta"
const ABA_MUNDO: StringName = &"mundo"
## Arquétipo de cada chip de filtro, na ordem dos botões ("" = todos).
const FILTROS: Array[String] = ["", "projetil", "area", "investida", "salto"]
const COR_ERRO := Color("#ff8a78")
const COR_RESUMO := Color("#d3dbe6")
const COR_VALIDO := Color("#7fe09d")

## Últimas escolhas (a tela reabre com elas, inclusive pelo "Voltar à configuração" da Pausa).
static var ultima: ConfigTreino
## Aba de onde o jogador saiu por último (a tela reabre nela quando há `ultima`).
static var ultima_aba: StringName = ABA_LUTA

## Escolhas atuais.
var config: ConfigTreino
## Aba aberta (ABA_LUTA ou ABA_MUNDO).
var aba: StringName = ABA_LUTA
## Arquétipo do filtro do deck ("" = todos).
var filtro := ""

var _aj: AjustesFluxo
var _monstros: Array[MonstroDados] = []
var _poderes: Array[PoderDados] = []
var _locais: Array[LocalDados] = []
var _com_assinatura: Array[MonstroDados] = []
var _fichas: Array[FichaPoderTreino] = []
var _miniaturas_local: Array[MiniaturaLocalTreino] = []
var _aviso := ""
var _poder_em_foco: PoderDados
var _local_em_foco: LocalDados

@onready var _painel_voce: PainelCombatenteTreino = %PainelVoce
@onready var _painel_oponente: PainelCombatenteTreino = %PainelOponente
@onready var _painel_criatura: PainelCombatenteTreino = %PainelCriatura
@onready var _cache: CacheRetratosTreino = %CacheRetratos
@onready var _detalhe: DetalhePoderTreino = %Detalhe


func _ready() -> void:
	_aj = Dados.ajustes(&"fluxo") as AjustesFluxo
	_monstros.assign(Dados.catalogo.monstros)
	_poderes.assign(Dados.catalogo.poderes)
	_poderes.sort_custom(func(a: PoderDados, b: PoderDados) -> bool: return a.nome < b.nome)
	_locais.assign(Dados.catalogo.locais)
	# Só as espécies com dados de mundo (poderes-assinatura) aparecem no bestiário.
	for m in _monstros:
		if not m.poderes_assinatura.is_empty():
			_com_assinatura.append(m)
	_montar_grades()
	_ligar_sinais()
	_cache.pedir(_monstros)
	if config == null:
		abrir(ultima)


func _draw() -> void:
	Tema.gradiente(self, Rect2(Vector2.ZERO, size), Color("#0c121c"), Color("#151d2b"))
	# Faixa de luz atrás do confronto, para a tela não ficar chapada.
	Tema.gradiente(self, Rect2(0, 0, size.x, size.y * 0.36), Color(0.16, 0.2, 0.3, 0.3), Color(0.16, 0.2, 0.3, 0.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar_pedido.emit()


## Mostra as escolhas de `anterior` (cópia, na aba de onde o jogador saiu) ou as padrão e dá o foco inicial.
func abrir(anterior: ConfigTreino) -> void:
	config = _copia(anterior) if anterior != null else padrao()
	aba = ultima_aba if anterior != null else ABA_LUTA
	if is_node_ready():
		_aviso = ""
		atualizar()
		foco_inicial.call_deferred()


## Escolhas padrão: o Fumarel (ou o 1º) contra o 2º monstro, deck sugerido (3 a 8), Local Central, boneco parado.
func padrao() -> ConfigTreino:
	var c := ConfigTreino.new()
	var aj: AjustesFluxo = _aj if _aj else Dados.ajustes(&"fluxo") as AjustesFluxo
	var monstros: Array = Dados.catalogo.monstros
	var m: MonstroDados = Dados.monstro(&"fumarel") if Dados.monstro(&"fumarel") else monstros[0] as MonstroDados
	c.monstro_id = StringName(m.id)
	var outro: MonstroDados = monstros[1] as MonstroDados if monstros.size() > 1 and monstros[0] == m else monstros[0] as MonstroDados
	c.oponente_id = StringName(outro.id)
	for p: PoderDados in Dados.deck_sugerido(m):
		if c.deck_ids.size() < aj.deck_treino_max:
			c.deck_ids.append(StringName(p.id))
	for p: PoderDados in Dados.catalogo.poderes:
		if c.deck_ids.size() >= aj.deck_treino_min:
			break
		if not c.deck_ids.has(StringName(p.id)):
			c.deck_ids.append(StringName(p.id))
	var central: LocalDados = Dados.local(&"central_da_rede")
	c.local_id = StringName(central.id if central else (Dados.catalogo.locais[0] as LocalDados).id)
	c.especie_mundo_id = c.monstro_id if not m.poderes_assinatura.is_empty() else &""
	return c


## Motivo de não poder entrar na luta de treino ("" = pode).
func motivo() -> String:
	return config.validar(_aj)


## Botão Entrar na aba da luta: valida e pede a luta de treino. false se inválida.
func entrar() -> bool:
	var m := motivo()
	if m != "":
		_aviso = ""
		_atualizar_rodape()
		return false
	ultima = _copia(config)
	ultima_aba = ABA_LUTA
	entrar_pedido.emit(_copia(config))
	return true


## Botão Entrar na aba "Criatura no mundo": pede o bestiário da espécie escolhida. false se nenhuma.
func abrir_bestiario() -> bool:
	var m: MonstroDados = Dados.monstro(config.especie_mundo_id)
	if m == null or m.poderes_assinatura.is_empty():
		_aviso = "Escolha uma criatura."
		_atualizar_rodape()
		return false
	ultima = _copia(config)
	ultima_aba = ABA_MUNDO
	bestiario_pedido.emit(config.especie_mundo_id)
	return true


## Troca de aba (ABA_LUTA ou ABA_MUNDO). Só a aba visível renderiza os modelos 3D.
func mostrar_aba(nova: StringName) -> void:
	aba = nova
	_aviso = ""
	if aba == ABA_MUNDO and Dados.monstro(config.especie_mundo_id) not in _com_assinatura and not _com_assinatura.is_empty():
		config.especie_mundo_id = StringName(_com_assinatura[0].id)
	atualizar()


## Põe o poder `id` no deck ou tira. false se o deck está cheio (o rodapé explica).
func alternar_poder(id: StringName) -> bool:
	_aviso = ""
	if config.deck_ids.has(id):
		config.deck_ids.erase(id)
		carta_saiu.emit(Dados.poder(id))
	elif config.deck_ids.size() >= _aj.deck_treino_max:
		_aviso = "O deck já tem %d habilidades. Tire um para pôr outro." % _aj.deck_treino_max
		atualizar()
		return false
	else:
		config.deck_ids.append(id)
		carta_entrou.emit(Dados.poder(id))
	atualizar()
	return true


## Filtra as fichas do deck por arquétipo ("" = todos).
func filtrar(arquetipo: String) -> void:
	filtro = arquetipo
	atualizar()
	%RolagemDeck.scroll_vertical = 0


## Foco no monstro escolhido da aba aberta (teclado e controle).
func foco_inicial() -> void:
	var painel: PainelCombatenteTreino = _painel_voce if aba == ABA_LUTA else _painel_criatura
	var mini := painel.miniatura_escolhida()
	if mini == null and not painel.miniaturas().is_empty():
		mini = painel.miniaturas()[0]
	if mini != null and mini.is_visible_in_tree():
		mini.grab_focus()
	else:
		%Fechar.grab_focus()


## Fichas de poder da grade do deck, na ordem da tela (inclusive as escondidas pelo filtro).
func fichas() -> Array[FichaPoderTreino]:
	return _fichas


## Ficha do poder `id` (null se não existe).
func ficha(id: StringName) -> FichaPoderTreino:
	for f in _fichas:
		if StringName(f.poder.id) == id:
			return f
	return null


## Miniaturas de Local, na ordem da tela.
func miniaturas_local() -> Array[MiniaturaLocalTreino]:
	return _miniaturas_local


## Espécies que aparecem na aba "Criatura no mundo".
func criaturas_do_mundo() -> Array[MonstroDados]:
	return _com_assinatura


## Texto do rodapé (motivo do bloqueio, aviso ou resumo das escolhas).
func texto_rodape() -> String:
	return %Motivo.text


## Texto do contador do deck ("5/8 (mín. 3)").
func texto_contador() -> String:
	return %Contador.text


## Redesenha a tela inteira a partir de `config`.
func atualizar() -> void:
	%AbaLuta.set_pressed_no_signal(aba == ABA_LUTA)
	%AbaMundo.set_pressed_no_signal(aba == ABA_MUNDO)
	%PaginaLuta.visible = aba == ABA_LUTA
	%PaginaMundo.visible = aba == ABA_MUNDO
	_painel_voce.animar(aba == ABA_LUTA)
	_painel_oponente.animar(aba == ABA_LUTA)
	_painel_criatura.animar(aba == ABA_MUNDO)
	_atualizar_confronto()
	_atualizar_deck()
	_atualizar_opcoes()
	_atualizar_mundo()
	_atualizar_rodape()


# ---------------------------------------------------------------------
# Montagem das grades (uma vez) e sinais
# ---------------------------------------------------------------------

func _montar_grades() -> void:
	_painel_voce.preparar(_monstros, _cache)
	_painel_oponente.preparar(_monstros, _cache)
	_painel_criatura.preparar(_com_assinatura, _cache)
	for p in _poderes:
		var f: FichaPoderTreino = CENA_FICHA.instantiate()
		f.name = "Ficha_%s" % p.id
		%GradeDeck.add_child(f)
		f.definir(p)
		f.ativada.connect(_ao_ativar_ficha)
		f.focada.connect(_ao_focar_ficha)
		_fichas.append(f)
	for l in _locais:
		var mini: MiniaturaLocalTreino = CENA_MINIATURA_LOCAL.instantiate()
		mini.name = "Local_%s" % l.id
		%GradeLocais.add_child(mini)
		mini.definir(l)
		mini.escolhido.connect(_ao_escolher_local)
		mini.realcado.connect(_ao_realcar_local)
		mini.solto.connect(_ao_soltar_local)
		_miniaturas_local.append(mini)
	for opcao: OptionButton in [%OpcaoE, %OpcaoF]:
		opcao.add_item("Nenhuma")
		for p in _poderes:
			opcao.add_item(p.nome)
		opcao.get_popup().max_size = Vector2i(520, 640)


func _ligar_sinais() -> void:
	%AbaLuta.pressed.connect(mostrar_aba.bind(ABA_LUTA))
	%AbaMundo.pressed.connect(mostrar_aba.bind(ABA_MUNDO))
	_painel_voce.monstro_escolhido.connect(_ao_escolher_monstro)
	_painel_oponente.monstro_escolhido.connect(_ao_escolher_oponente)
	_painel_criatura.monstro_escolhido.connect(_ao_escolher_criatura)
	var chips: Array[Node] = %Filtros.get_children()
	for i in chips.size():
		(chips[i] as Button).pressed.connect(filtrar.bind(FILTROS[i]))
	%Sugerido.pressed.connect(_ao_sugerir)
	%Limpar.pressed.connect(_ao_limpar)
	%Trocar.alternado.connect(_ao_trocar)
	%OpcaoE.item_selected.connect(_ao_assinatura.bind(0))
	%OpcaoF.item_selected.connect(_ao_assinatura.bind(1))
	var comportamentos: Array[Node] = %Comportamentos.get_children()
	for i in comportamentos.size():
		(comportamentos[i] as Button).pressed.connect(_ao_comportamento.bind(i))
	%EnergiaInfinita.alternado.connect(func(v: bool) -> void:
		config.energia_infinita = v
		atualizar())
	%RecargasInstantaneas.alternado.connect(func(v: bool) -> void:
		config.recargas_instantaneas = v
		atualizar())
	%CameraLenta.alternado.connect(func(v: bool) -> void:
		config.camera_lenta = v
		atualizar())
	%Fechar.pressed.connect(fechar_pedido.emit)
	%Entrar.pressed.connect(_ao_apertar_entrar)


# ---------------------------------------------------------------------
# Mudanças vindas dos componentes
# ---------------------------------------------------------------------

func _ao_escolher_monstro(m: MonstroDados) -> void:
	config.monstro_id = StringName(m.id)
	_aviso = ""
	atualizar()


func _ao_escolher_oponente(m: MonstroDados) -> void:
	config.oponente_id = StringName(m.id)
	_aviso = ""
	atualizar()


func _ao_escolher_criatura(m: MonstroDados) -> void:
	config.especie_mundo_id = StringName(m.id)
	_aviso = ""
	atualizar()


func _ao_ativar_ficha(f: FichaPoderTreino) -> void:
	_poder_em_foco = f.poder
	alternar_poder(StringName(f.poder.id))


func _ao_focar_ficha(f: FichaPoderTreino) -> void:
	_poder_em_foco = f.poder
	_atualizar_detalhe()


func _ao_sugerir() -> void:
	config.deck_ids.clear()
	for p: PoderDados in Dados.deck_sugerido(Dados.monstro(config.monstro_id)):
		if config.deck_ids.size() < _aj.deck_treino_max:
			config.deck_ids.append(StringName(p.id))
	_aviso = ""
	atualizar()


func _ao_limpar() -> void:
	config.deck_ids.clear()
	_aviso = ""
	atualizar()


func _ao_trocar(v: bool) -> void:
	config.trocar_assinaturas = v
	atualizar()


func _ao_assinatura(i: int, vaga: int) -> void:
	config.assinatura_ids[vaga] = &"" if i == 0 else StringName(_poderes[i - 1].id)
	atualizar()


func _ao_escolher_local(l: LocalDados) -> void:
	config.local_id = StringName(l.id)
	atualizar()


func _ao_realcar_local(l: LocalDados) -> void:
	_local_em_foco = l
	_atualizar_local()


func _ao_soltar_local(_l: LocalDados) -> void:
	_local_em_foco = null
	_atualizar_local()


func _ao_comportamento(i: int) -> void:
	config.comportamento = i as ConfigTreino.Comportamento
	atualizar()


func _ao_apertar_entrar() -> void:
	if aba == ABA_MUNDO:
		abrir_bestiario()
	else:
		entrar()


# ---------------------------------------------------------------------
# Dados -> nós
# ---------------------------------------------------------------------

func _atualizar_confronto() -> void:
	var m: MonstroDados = Dados.monstro(config.monstro_id)
	_painel_voce.mostrar(m, config.assinaturas_efetivas())
	var o: MonstroDados = Dados.monstro(config.oponente_id)
	_painel_oponente.mostrar(o, _assinaturas_de(o))


func _atualizar_deck() -> void:
	var n: int = config.deck_ids.size()
	var cheio: bool = n >= _aj.deck_treino_max
	for f in _fichas:
		var no_deck: bool = config.deck_ids.has(StringName(f.poder.id))
		f.visible = filtro == "" or f.poder.arquetipo == filtro
		f.marcar(no_deck, cheio and not no_deck)
	%Contador.text = "%d/%d (mín. %d)" % [n, _aj.deck_treino_max, _aj.deck_treino_min]
	var valido: bool = n >= _aj.deck_treino_min and n <= _aj.deck_treino_max
	%Contador.add_theme_color_override(&"font_color", COR_VALIDO if valido else COR_ERRO)
	var chips: Array[Node] = %Filtros.get_children()
	for i in chips.size():
		(chips[i] as Button).set_pressed_no_signal(FILTROS[i] == filtro)
	_atualizar_detalhe()


func _atualizar_detalhe() -> void:
	if _poder_em_foco == null:
		_detalhe.limpar()
		return
	_detalhe.mostrar(_poder_em_foco, "", "NO DECK" if config.deck_ids.has(StringName(_poder_em_foco.id)) else "")


func _atualizar_opcoes() -> void:
	%Trocar.definir(config.trocar_assinaturas)
	var opcoes: Array[OptionButton] = [%OpcaoE as OptionButton, %OpcaoF as OptionButton]
	for i in opcoes.size():
		opcoes[i].disabled = not config.trocar_assinaturas
		opcoes[i].focus_mode = Control.FOCUS_ALL if config.trocar_assinaturas else Control.FOCUS_NONE
		opcoes[i].selected = _poderes.find(Dados.poder(config.assinatura_ids[i])) + 1
	_atualizar_local()
	var comportamentos: Array[Node] = %Comportamentos.get_children()
	for i in comportamentos.size():
		(comportamentos[i] as Button).set_pressed_no_signal(i == int(config.comportamento))
	%EnergiaInfinita.definir(config.energia_infinita)
	%RecargasInstantaneas.definir(config.recargas_instantaneas)
	%CameraLenta.definir(config.camera_lenta)


func _atualizar_local() -> void:
	var escolhido: LocalDados = Dados.local(config.local_id)
	for mini in _miniaturas_local:
		mini.selecionado = mini.local == escolhido
	var mostrado: LocalDados = _local_em_foco if _local_em_foco != null else escolhido
	%NomeLocal.text = mostrado.nome if mostrado != null else "Nenhum Cenário"
	%InfoLocal.text = _texto_local(mostrado) if mostrado != null else ""


func _atualizar_mundo() -> void:
	var c: MonstroDados = Dados.monstro(config.especie_mundo_id)
	if c != null and c not in _com_assinatura:
		c = null
	var poderes := _assinaturas_de(c)
	_painel_criatura.mostrar(c, poderes)
	%NomeCriatura.text = c.nome if c != null else "Nenhuma criatura"
	%DescricaoCriatura.text = c.descricao if c != null else ""
	%PoderMundo1.mostrar(poderes[0] if poderes.size() > 0 else null, "1")
	%PoderMundo2.mostrar(poderes[1] if poderes.size() > 1 else null, "2")


func _atualizar_rodape() -> void:
	var texto := ""
	var cor := COR_RESUMO
	var bloqueado := false
	if aba == ABA_MUNDO:
		var c: MonstroDados = Dados.monstro(config.especie_mundo_id)
		bloqueado = c == null or c not in _com_assinatura
		texto = "Escolha uma criatura." if bloqueado else "%s solto na sala cinza." % c.nome
	else:
		texto = motivo()
		bloqueado = texto != ""
		if not bloqueado:
			texto = "%s × %s  ·  %s  ·  %d habilidades no deck" % [Dados.monstro(config.monstro_id).nome,
				Dados.monstro(config.oponente_id).nome, Dados.local(config.local_id).nome, config.deck_ids.size()]
	if bloqueado:
		cor = COR_ERRO
	elif _aviso != "":
		texto = _aviso
		cor = Tema.OURO_CLARO
	%Motivo.text = texto
	%Motivo.add_theme_color_override(&"font_color", cor)
	%Entrar.disabled = bloqueado


## Cópia independente: Resource.duplicate() divide as listas (deck e assinaturas) com o original.
func _copia(c: ConfigTreino) -> ConfigTreino:
	var nova := c.duplicate() as ConfigTreino
	nova.deck_ids = c.deck_ids.duplicate()
	nova.assinatura_ids = c.assinatura_ids.duplicate()
	return nova


func _assinaturas_de(m: MonstroDados) -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	if m != null:
		lista.assign(m.poderes_assinatura.slice(0, 2))
	return lista


## Duas linhas: "Bônus: Brasa +5" e "Iniciativa: Força  ·  Vento".
func _texto_local(l: LocalDados) -> String:
	var bonus := PackedStringArray()
	for el: String in l.modificadores:
		if Regras.ELEMENTOS.has(el):
			bonus.append("%s +%d" % [str(Regras.ELEMENTOS[el]["nome"]), l.modificadores[el]])
	var linha := "Iniciativa: %s" % str(Regras.ATRIBUTOS.get(l.iniciativa, l.iniciativa))
	if l.vento:
		linha += "  ·  Vento"
	return ("Bônus: " + ", ".join(bonus) if not bonus.is_empty() else "Sem bônus de elemento") + "\n" + linha
