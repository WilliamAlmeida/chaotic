class_name TreinoConfig
extends Control
## Tela de configuração da Sala de Treino (cena treino_config.tscn; camada aberta pela estação Treino do Salão
## ou por F2). Duas abas: "Luta de treino" e "Criatura no mundo" (bestiário). A luta de treino é em etapas
## (design/ux/acervo-treino-conceitos.md, direção D): um resumo com a faixa da luta (Você, o Cenário e o
## Oponente) e quatro cartões (Deck, Habilidades inatas, Oponente faz, Regras); cada um abre a sua etapa (Lutadores, Deck,
## Cenário, Regras), com a barra de etapas no topo (LB/RB trocam; B volta ao resumo e, no resumo, fecha). Ignora a coleção: qualquer monstro, poder e Local do catálogo.
## A cena é feita de nós; este script só liga os dados e os sinais. Emite entrar_pedido (a raiz monta a partida)
## ou bestiario_pedido (Criatura no mundo). Operável com mouse, teclado ou controle (foco; B/Esc fecha).
## O resumo é em tela cheia (docs/gui-conceito/telas-novas/treino.webp, 2026-12-22): as duas criaturas na arena
## escolhida (FundoConfronto), o nome de cada uma no seu lado e o resto numa barra de cartões baixos.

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
## Etapas da luta de treino, na ordem da barra: [id, título].
const ETAPAS := [[&"lutadores", "Lutadores"], [&"deck", "Deck"], [&"cenario", "Cenário"], [&"regras", "Regras"]]
## Nós de ColunaOpcoes de cada etapa que usa o painel de opções.
const OPCOES_CENARIO: Array[String] = ["LinhaCenario"]
const OPCOES_REGRAS: Array[String] = ["TituloAssinaturas", "Trocar", "LinhaE", "LinhaF", "EspacoOponente",
	"TituloOponente", "Comportamentos", "EspacoModificadores", "TituloModificadores", "EnergiaInfinita",
	"RecargasInstantaneas", "CameraLenta"]
## Tamanho das miniaturas de Cenário na etapa Cenário (fotos grandes).
const MINIATURA_GRANDE := Vector2(320.0, 250.0)
const COR_VOCE := Color("#6fb6ff")
const COR_OPONENTE := Color("#ff7a5c")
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
## Etapa aberta da luta de treino (&"" = o resumo).
var etapa: StringName = &""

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
	add_to_group(Fluxo.GRUPO_FOCO)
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
	_montar_resumo()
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
		# Numa etapa, B volta ao resumo; no resumo (e na aba do mundo), fecha.
		if aba == ABA_LUTA and etapa != &"":
			abrir_etapa(&"")
		else:
			fechar_pedido.emit()
	elif aba == ABA_LUTA and etapa == &"deck" and event.is_action_pressed(&"interface_sugerir"):
		# Y sugere e X limpa o deck, como no Acervo (pedido de 2026-12-20).
		get_viewport().set_input_as_handled()
		_ao_sugerir()
	elif aba == ABA_LUTA and etapa == &"deck" and event.is_action_pressed(&"interface_limpar"):
		get_viewport().set_input_as_handled()
		_ao_limpar()
	elif event.is_action_pressed(&"interface_montagem_ant") or event.is_action_pressed(&"interface_montagem_prox"):
		get_viewport().set_input_as_handled()
		passar_pagina(-1 if event.is_action_pressed(&"interface_montagem_ant") else 1)


## LB/RB: uma fileira só de páginas, na ordem da tela: o resumo e as etapas da luta, e depois a aba "Criatura no
## mundo" (auditoria de controle de 2026-12-13: na aba do mundo, LB/RB não faziam nada e só se chegava às abas
## subindo com o D-pad). As pontas dão a volta.
func passar_pagina(passo: int) -> void:
	if aba == ABA_MUNDO:
		mostrar_aba(ABA_LUTA)
		abrir_etapa(&"")
		if passo < 0:
			abrir_etapa(%EtapasTreino.vizinha(-1))
		return
	var proxima: StringName = %EtapasTreino.vizinha(passo)
	if (passo > 0 and proxima == &"") or (passo < 0 and etapa == &""):
		mostrar_aba(ABA_MUNDO)
		if is_inside_tree():
			foco_inicial()
		return
	abrir_etapa(proxima)


## Abre a etapa `id` da luta de treino (&"" = o resumo) e põe o foco no primeiro item dela.
func abrir_etapa(id: StringName) -> void:
	var anterior := etapa
	etapa = id
	_aviso = ""
	atualizar()
	if is_inside_tree():
		foco_inicial(anterior)


## Cartão do resumo (para teste): &"voce", &"arena", &"oponente", &"deck", &"inatas", &"comportamento", &"regras".
func cartao(id: StringName) -> CartaoArte:
	return _cartoes_resumo().get(id)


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


## Foco ao abrir: no resumo, o cartão da etapa de onde veio (ou o Entrar, pronto); numa etapa, o primeiro item
## dela; na aba do mundo, a criatura escolhida.
func foco_inicial(veio_de: StringName = &"") -> void:
	if aba == ABA_LUTA:
		match etapa:
			&"":
				var cartoes := _cartoes_resumo()
				var de_onde := {&"lutadores": &"voce", &"deck": &"deck", &"cenario": &"arena", &"regras": &"regras"}
				if de_onde.has(veio_de):
					cartoes[de_onde[veio_de]].grab_focus()
				elif motivo() == "":
					%Entrar.grab_focus()
				else:
					cartoes[&"deck"].grab_focus()
				return
			&"deck":
				for f in _fichas:
					if f.visible:
						f.grab_focus()
						return
			&"cenario":
				for mini in _miniaturas_local:
					if mini.selecionado:
						mini.grab_focus()
						return
			&"regras":
				%Trocar.grab_focus()
				return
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


## Texto do contador do deck ("5 de 8 habilidades", igual ao Acervo).
func texto_contador() -> String:
	return %Contador.text


## Redesenha a tela inteira a partir de `config`.
func atualizar() -> void:
	%AbaLuta.set_pressed_no_signal(aba == ABA_LUTA)
	%AbaMundo.set_pressed_no_signal(aba == ABA_MUNDO)
	var luta := aba == ABA_LUTA
	%EtapasTreino.visible = luta
	%EtapasTreino.marcar(etapa)
	%PaginaResumo.visible = luta and etapa == &""
	%PaginaLuta.visible = luta and etapa != &""
	%PaginaMundo.visible = aba == ABA_MUNDO
	%FundoResumo.visible = luta
	%FundoResumo.recuar(etapa != &"")
	%TituloFaixa.visible = luta and etapa == &""
	# O título comum guarda o lugar dele no resumo: a barra de etapas não anda.
	%Titulos.modulate.a = 0.0 if luta and etapa == &"" else 1.0
	%Confronto.visible = etapa == &"lutadores"
	%PainelDeck.visible = etapa == &"deck"
	%PainelOpcoes.visible = etapa == &"cenario" or etapa == &"regras"
	_mostrar_opcoes_da_etapa()
	_painel_voce.animar(luta and etapa == &"lutadores")
	_painel_oponente.animar(luta and etapa == &"lutadores")
	_painel_criatura.animar(aba == ABA_MUNDO)
	_atualizar_confronto()
	_atualizar_deck()
	_atualizar_opcoes()
	_atualizar_mundo()
	_atualizar_resumo()
	_atualizar_rodape()


# ---------------------------------------------------------------------
# Resumo e etapas
# ---------------------------------------------------------------------

func _cartoes_resumo() -> Dictionary[StringName, CartaoArte]:
	return {&"voce": %CartaoVoce, &"arena": %CartaoArena, &"oponente": %CartaoOponente, &"deck": %CartaoDeckTreino,
		&"inatas": %CartaoInatas, &"comportamento": %CartaoComportamento, &"regras": %CartaoRegras}


## Liga o resumo uma vez: títulos, cores e a etapa que cada cartão abre.
func _montar_resumo() -> void:
	%EtapasTreino.definir("Resumo", ETAPAS)
	%EtapasTreino.escolhida.connect(abrir_etapa)
	var c := _cartoes_resumo()
	var destino := {&"voce": &"lutadores", &"arena": &"cenario", &"oponente": &"lutadores", &"deck": &"deck",
		&"inatas": &"regras", &"comportamento": &"regras", &"regras": &"regras"}
	var titulos := {&"voce": "VOCÊ", &"arena": "CENÁRIO", &"oponente": "OPONENTE", &"deck": "DECK",
		&"inatas": "HABILIDADES", &"comportamento": "OPONENTE FAZ", &"regras": "REGRAS"}
	for id: StringName in c:
		c[id].titulo = titulos[id]
		c[id].pressed.connect(abrir_etapa.bind(destino[id]))
	for id: StringName in [&"arena", &"deck", &"inatas", &"comportamento", &"regras"]:
		c[id].compacto = true
		c[id].arte_compacta = 1.0
	# Regras não tem arte: o texto começa na borda do cartão.
	c[&"regras"].texto_no_topo = true
	c[&"voce"].lado_leve = -1
	c[&"oponente"].lado_leve = 1
	for id: StringName in [&"voce", &"oponente"]:
		c[id].texto_no_topo = true
	%Cartoes.draw.connect(_desenhar_barra)
	# Foco: os dois lutadores em cima, a barra embaixo, o rodapé por último.
	var barra: Array[Control] = [c[&"arena"], c[&"deck"], c[&"inatas"], c[&"comportamento"], c[&"regras"]]
	_vizinhos(c[&"voce"], null, %AbaLuta, c[&"oponente"], barra[0])
	_vizinhos(c[&"oponente"], c[&"voce"], %AbaLuta, null, barra[4])
	for i in barra.size():
		_vizinhos(barra[i], barra[i - 1] if i > 0 else null, c[&"voce"] if i < 3 else c[&"oponente"],
			barra[i + 1] if i + 1 < barra.size() else null, %Entrar if i >= 2 else %Fechar)


## Faixa escura de lado a lado atrás dos cartões da barra, como na Preparação.
func _desenhar_barra() -> void:
	var barra := %Cartoes as Control
	var r := Rect2(-barra.global_position.x, -12.0, size.x, barra.size.y + 24.0)
	barra.draw_rect(r, Color(0.035, 0.055, 0.105, 0.9))
	for y: float in [r.position.y, r.end.y - 2.0]:
		barra.draw_rect(Rect2(r.position.x, y, r.size.x, 2.0), Color(Tema.OURO, 0.75))


func _vizinhos(controle: Control, esquerda: Control, cima: Control, direita: Control, baixo: Control) -> void:
	controle.focus_neighbor_left = controle.get_path_to(esquerda if esquerda != null else controle)
	controle.focus_neighbor_top = controle.get_path_to(cima if cima != null else controle)
	controle.focus_neighbor_right = controle.get_path_to(direita if direita != null else controle)
	controle.focus_neighbor_bottom = controle.get_path_to(baixo if baixo != null else controle)


## Os cartões do resumo a partir de `config`.
func _atualizar_resumo() -> void:
	var c := _cartoes_resumo()
	var m: MonstroDados = Dados.monstro(config.monstro_id)
	var o: MonstroDados = Dados.monstro(config.oponente_id)
	for par: Array in [[c[&"voce"], m], [c[&"oponente"], o]]:
		var especie: MonstroDados = par[1]
		# Elementos como ícones (os mesmos do Acervo), não por extenso (pedido de 2026-12-20).
		var cartao: CartaoArte = par[0]
		cartao.icones = []
		if especie != null:
			for el: String in especie.elementos:
				cartao.icones.append({"tipo": &"elemento", "chave": el, "texto": ""})
		_arte_retrato(cartao, especie, especie.nome if especie != null else "—", PackedStringArray())
	var loc: LocalDados = Dados.local(config.local_id)
	%FundoResumo.definir(loc, m, loc, o)
	c[&"arena"].definir(loc.nome if loc != null else "Nenhum Cenário",
		PackedStringArray([_texto_local(loc).replace("\n", "  ·  ")]) if loc != null else PackedStringArray(),
		ArteLocal.textura(loc))
	var inatas := config.assinaturas_efetivas()
	var linhas_inatas := PackedStringArray()
	for i in inatas.size():
		linhas_inatas.append("%s   %s" % [["E", "F"][i] if i < 2 else "", inatas[i].nome])
	var cartao_i: CartaoArte = c[&"inatas"]
	cartao_i.leque.assign(inatas)
	cartao_i.definir("Nenhuma" if inatas.is_empty() else ("Trocadas" if config.trocar_assinaturas else "Da criatura"),
		linhas_inatas if not linhas_inatas.is_empty() else PackedStringArray(["Nenhuma"]), null,
		CartaoArte.Modo.LEQUE)
	var deck: Array[PoderDados] = []
	for id in config.deck_ids:
		var p := Dados.poder(id)
		if p != null:
			deck.append(p)
	var cartao_d: CartaoArte = c[&"deck"]
	cartao_d.leque.assign(deck.slice(0, 6))
	cartao_d.canto = "%d de %d" % [deck.size(), _aj.deck_treino_max]
	cartao_d.definir("%d %s" % [deck.size(), "habilidade" if deck.size() == 1 else "habilidades"], PackedStringArray([]),
		null, CartaoArte.Modo.LEQUE)
	cartao_d.alerta = "Mínimo %d" % _aj.deck_treino_min if deck.size() < _aj.deck_treino_min else ""
	_arte_retrato(c[&"comportamento"], o, ConfigTreino.NOMES_COMPORTAMENTO[int(config.comportamento)],
		PackedStringArray(["O que o oponente faz na luta."]))
	var regras := PackedStringArray()
	if config.energia_infinita:
		regras.append("Vida infinita")
	if config.recargas_instantaneas:
		regras.append("Recargas instantâneas")
	if config.camera_lenta:
		regras.append("Câmera lenta")
	if config.trocar_assinaturas:
		regras.append("Habilidades inatas trocadas")
	c[&"regras"].definir("%d ativa%s" % [regras.size(), "" if regras.size() == 1 else "s"] if not regras.is_empty()
		else "Nenhuma regra extra", regras.slice(0, 3) if not regras.is_empty()
		else PackedStringArray(["Luta normal."]), null, CartaoArte.Modo.CONTER)


## Cartão com o retrato pintado da criatura (ui/retratos/<id>.png) cobrindo a área da arte, no mesmo desenho do
## cartão Criatura do Acervo; sem brilho atrás (pedido de 2026-12-20: antes era a imagem do modelo 3D com uma luz
## redonda). Sem retrato pintado, a imagem do rosto gerada do modelo, contida e menor.
func _arte_retrato(cartao_m: CartaoArte, m: MonstroDados, nome: String, linhas: PackedStringArray) -> void:
	var retrato := ArteHud.retrato(m.id) if m != null else null
	if retrato != null:
		cartao_m.escala_arte = 1.0
		cartao_m.definir(nome, linhas, retrato, CartaoArte.Modo.COBRIR)
	else:
		cartao_m.escala_arte = 0.7
		cartao_m.definir(nome, linhas, _imagem(m, "rosto"), CartaoArte.Modo.CONTER)


func _imagem(m: MonstroDados, enq: String) -> Texture2D:
	if m == null:
		return null
	var caminho := RetratoMonstro.caminho_assado(m.id, enq)
	return load(caminho) as Texture2D if ResourceLoader.exists(caminho) else null


## Mostra no painel de opções só os itens da etapa (Cenário ou Regras); no Cenário, as fotos ficam grandes.
func _mostrar_opcoes_da_etapa() -> void:
	var coluna: Node = %PainelOpcoes.get_node("ColunaOpcoes")
	var cenario := etapa == &"cenario"
	for no: Node in coluna.get_children():
		var nome := String(no.name)
		if nome == "TituloOpcoes":
			(no as Label).text = "ESCOLHA O CENÁRIO" if cenario else "REGRAS DA LUTA"
		elif OPCOES_CENARIO.has(nome):
			(no as Control).visible = cenario
		elif OPCOES_REGRAS.has(nome):
			(no as Control).visible = etapa == &"regras"
		elif no is Control:
			(no as Control).visible = false
	%PainelOpcoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL if cenario else Control.SIZE_SHRINK_CENTER
	%PainelOpcoes.custom_minimum_size.x = 0.0 if cenario else 720.0
	for mini in _miniaturas_local:
		mini.custom_minimum_size = MINIATURA_GRANDE if cenario else Vector2(80, 54)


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
		f.definir_poder(p)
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
	# No controle, Y sugere e X limpa (a tag fica no botão); no teclado e mouse, sem tecla: clica.
	GlifoBotao.no_botao(%Sugerido, &"interface_sugerir", 28.0, true)
	GlifoBotao.no_botao(%Limpar, &"interface_limpar", 28.0, true)
	%Trocar.alternado.connect(_ao_trocar)
	%OpcaoE.item_selected.connect(_ao_assinatura.bind(0))
	%OpcaoF.item_selected.connect(_ao_assinatura.bind(1))
	# Oponente faz: uma opção por linha, com o nome do ConfigTreino (o mesmo do cartão do resumo e do log).
	var comportamentos: Array[Node] = %Comportamentos.get_children()
	for i in comportamentos.size():
		(comportamentos[i] as Button).text = ConfigTreino.NOMES_COMPORTAMENTO[i]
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
	# Na aba do mundo e no resumo, o B fecha a tela. Sem a tag fixa do B/Esc nem ícone de play no Entrar (pedido de
	# 2026-12-20): quem chega à Sala de Treino já conhece o B e o Esc; o A/Enter aparece no botão com o foco.
	# Tag do A nos botões de ação com o foco; nas grades (cartões, fichas), nenhuma tag: o foco já mostra a escolha.
	for b: Button in [%Entrar, %Sugerido, %Limpar, %Fechar]:
		GlifoBotao.no_foco(b)
	_montar_dicas_mundo()
	%Entrar.add_theme_stylebox_override(&"focus", ConstrutorTema.foco_moldura("botao_ouro", TelaResultado.FOCO_OURO))
	_baixar_entrar()
	%Entrar.pressed.connect(_ao_apertar_entrar)


## Entrar na altura padrão, a mesma do Fechar (pedido de 2026-12-20): a moldura dourada do BotaoOuro tem margem
## interna alta (botão grande da Preparação); aqui ela encolhe em cima e embaixo, mantendo o desce do apertado.
func _baixar_entrar() -> void:
	var entrar := %Entrar as Button
	var alvo := entrar.custom_minimum_size.y
	for estado: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed", &"focus"]:
		var original := entrar.get_theme_stylebox(estado)
		if original == null:
			continue
		var caixa := original.duplicate() as StyleBox
		var texto := entrar.get_theme_font(&"font").get_height(entrar.get_theme_font_size(&"font_size"))
		var excesso := maxf(0.0, (caixa.content_margin_top + caixa.content_margin_bottom + texto - alvo) * 0.5)
		caixa.content_margin_top -= excesso
		caixa.content_margin_bottom -= excesso
		entrar.add_theme_stylebox_override(estado, caixa)


## Aba Mundo: as dicas usam glifos do Input Map em vez de teclas escritas à mão. A pausa vira glifo; o menu da sala
## (forçar habilidades e registro, com glifo próprio) aparece sempre; os atalhos 1, 2 e L, que só existem no teclado,
## somem no controle.
func _montar_dicas_mundo() -> void:
	var coluna := get_node("Margem/Coluna/Paginas/PaginaMundo/PainelMundo/MargemMundo/ColunaMundo") as Control
	var tecla_esc := coluna.get_node("Dica3/TeclaEsc") as Control
	var glifo_pausa := GlifoBotao.criar(&"pausa", 30.0)
	glifo_pausa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tecla_esc.add_sibling(glifo_pausa)
	tecla_esc.visible = false
	var dica_menu := (coluna.get_node("Dica3") as Control).duplicate() as HBoxContainer
	dica_menu.name = "DicaMenu"
	for filho: Node in dica_menu.get_children():
		if not filho is Label or filho.name != "Texto":
			filho.queue_free()
	var glifo_menu := GlifoBotao.criar(&"treino_menu", 30.0)
	glifo_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dica_menu.add_child(glifo_menu)
	dica_menu.move_child(glifo_menu, 0)
	(dica_menu.get_node("Texto") as Label).text = "abre o menu da sala: forçar habilidades e mostrar o registro."
	coluna.add_child(dica_menu)
	coluna.move_child(dica_menu, coluna.get_node("Dica1").get_index())
	var atalhos := [coluna.get_node("Dica1"), coluna.get_node("Dica2")]
	var trocar := func(_t: StringName) -> void:
		for d: CanvasItem in atalhos:
			d.visible = Entrada.dispositivo == Entrada.TECLADO_MOUSE
	trocar.call(&"")
	Entrada.ligar_enquanto(self, trocar)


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
	var dono: MonstroDados = Dados.monstro(config.monstro_id)
	var elementos: Array = dono.elementos if dono != null else []
	for f in _fichas:
		f.usar_elementos(elementos)
		var no_deck: bool = config.deck_ids.has(StringName(f.poder.id))
		f.visible = filtro == "" or f.poder.arquetipo == filtro
		f.marcar(no_deck, cheio and not no_deck)
	%Contador.text = "%d de %d habilidades" % [n, _aj.deck_treino_max]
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
	# O foco que sai de uma miniatura ao fechar a tela chega aqui com a cena já sendo solta.
	if get_node_or_null(^"%NomeLocal") == null:
		return
	var escolhido: LocalDados = Dados.local(config.local_id)
	for mini in _miniaturas_local:
		mini.selecionado = mini.local == escolhido
	var mostrado: LocalDados = _local_em_foco if _local_em_foco != null else escolhido
	%NomeLocal.text = mostrado.nome if mostrado != null else "Nenhum Cenário"
	%InfoLocal.text = _detalhe_local(mostrado) if mostrado != null else ""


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
		texto = "Escolha uma criatura." if bloqueado else ""
	else:
		# Sem o resumo das escolhas (pedido de 2026-12-20): os cartões já mostram quem, onde e o deck. O rodapé só
		# fala quando algo impede de entrar ou há um aviso.
		texto = motivo()
		bloqueado = texto != ""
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


## Detalhe do Cenário no painel ao lado da grade, igual ao do Acervo (PainelDetalhe.mostrar_local): a descrição e as
## regras em linhas curtas.
func _detalhe_local(l: LocalDados) -> String:
	var linhas := PackedStringArray()
	if l.descricao != "":
		linhas.append("[color=#a9b4c4]%s[/color]" % l.descricao)
	var ouro := "[b][color=#e8b75a]%s:[/color][/b] %s"
	linhas.append(ouro % ["Começa", "quem tiver mais %s" % str(Regras.ATRIBUTOS.get(l.iniciativa, l.iniciativa))])
	var mods := PackedStringArray()
	for el: String in l.modificadores:
		mods.append("+%d de dano em %s" % [l.modificadores[el], EstiloPasta.bb_elemento(el)])
	linhas.append(ouro % ["Bônus", ", ".join(mods) if not mods.is_empty() else "nenhum (neutro)"])
	var perigos := PainelDetalhe.perigos_do_local(l)
	if not perigos.is_empty():
		linhas.append(ouro % ["Perigos", ", ".join(perigos)])
	var surpresas := PainelDetalhe.surpresas_do_local(l)
	if not surpresas.is_empty():
		linhas.append(ouro % ["Surpresa", ", ".join(surpresas)])
	var mudancas := PainelDetalhe.mudancas_do_local(l)
	if not mudancas.is_empty():
		linhas.append(ouro % ["Rodadas", ", ".join(mudancas)])
	return "\n".join(linhas)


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
