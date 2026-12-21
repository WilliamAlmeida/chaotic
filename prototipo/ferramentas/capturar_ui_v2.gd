extends Node
## Evidência do Acervo e da Preparação em etapas (v4, design/ux/acervo-treino-conceitos.md: hub "Formação" com
## quatro cartões e uma página por etapa). Gera as capturas com o prefixo "acervo-v4-". Rodar sem --headless, uma vez por resolução:
##   godot --path prototipo --resolution 1920x1080 res://ferramentas/capturar_ui_v2.tscn -- --pasta=C:/.../evidence --sufixo=1080
##   godot --path prototipo res://ferramentas/capturar_ui_v2.tscn -- --pasta=C:/.../evidence --sufixo=720
## A coleção de teste (três scans, poderes, equipamentos e Locais extras) é registrada só aqui, pela API do Jogo.

const PREFIXO := "acervo-v4-"

var _pasta := ""
var _sufixo := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--sufixo="):
			_sufixo = "-" + arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Jogo.novo_jogo(7)
	Fluxo.fades_zero = true
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(30)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	# O mouse de verdade não entra na captura (senão a ficha embaixo dele aparece em destaque e muda o detalhe).
	get_viewport().gui_disable_input = true
	await _quadros(10)

	# Jogador novo, ainda sem carta de monstro: a tela pede o scan.
	# (Desde o commit def576b a estação fica travada até o primeiro scan: sem tela, sem essa foto.)
	var vazia := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	if vazia != null:
		await _quadros(30)
		await _foto("pasta-sem-monstro")
		vazia.fechar()
		await _quadros(5)
	# Primeira carta escaneada, só com o kit inicial da Rede (3 poderes, 2 equipamentos, 1 Local).
	_scan(&"cindravil", &"auge", [62, 71, 48, 55], 265, 1)
	var inicial := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	await _quadros(50)
	await _foto("pasta-kit-inicial")
	inicial.fechar()
	await _quadros(5)

	# Coleção crescida. Pré-luta com o monstro mais forte e o deck cheio; o foco fica no LUTAR (resumo do time).
	_montar_colecao()
	var pre := salao.interagir(Salao.ESTACAO_DESAFIAR) as PreLuta
	pre.estado.trocar(&"monstro", -pre.estado.indice_monstro())
	_encher_deck(pre.estado)
	pre.atualizar()
	pre.foco_inicial()
	await _quadros(50)
	await _foto("pre-luta")
	# Deck inválido: o aviso diz o que falta e o LUTAR fica bloqueado.
	pre.estado.limpar()
	var livres := pre.estado.poderes_livres()
	if not livres.is_empty():
		pre.estado.mover_poder(StringName(livres[0].id))
	pre.atualizar()
	pre.foco_inicial()
	await _quadros(30)
	await _foto("pre-luta-invalida")
	# O poder de texto mais longo em foco, com o LUTAR bloqueado: o detalhe encolhe a letra e não corta nada.
	var longa: FichaDeck = null
	for ficha in pre.fichas_disponiveis():
		if longa == null or FichaDeck.texto_efeito(ficha.poder, false).length() \
				> FichaDeck.texto_efeito(longa.poder, false).length():
			longa = ficha
	if longa != null:
		longa.grab_focus()
	await _quadros(20)
	await _foto("pre-luta-poder-efeito-longo")
	pre.fechar()
	await _quadros(5)

	# Pasta com o deck cheio (8 poderes) e vários disponíveis; o foco no monstro mostra o detalhe dele.
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	_encher_deck(tela.estado)
	tela.atualizar()
	tela.foco_inicial()
	await _quadros(50)
	await _foto("pasta-hub")
	for id: StringName in [&"criatura", &"equipamento", &"local", &"deck"]:
		tela.abrir_etapa(id)
		await _quadros(30)
		await _foto("pasta-etapa-%s" % id)
	# Um poder do deck em foco: o texto completo vai para o detalhe.
	var fichas := tela.fichas_deck()
	if fichas.size() > 2:
		fichas[2].grab_focus()
	await _quadros(20)
	await _foto("pasta-poder-em-foco")
	# Filtro por tipo na coleção, com um poder disponível em foco.
	tela.filtro().escolher("area")
	await _quadros(10)
	var filtradas := tela.fichas_disponiveis()
	if not filtradas.is_empty():
		filtradas[0].grab_focus()
	await _quadros(20)
	await _foto("pasta-filtro-area")
	# Custo estourado: pela tela não dá mais (a etapa Deck barra o que passa do orçamento); simula um save antigo
	# acima do limite (rebalanceamento) e captura a janela de ajuste que a tela abre ao entrar.
	tela.filtro().escolher("")
	tela.abrir_etapa(&"")
	_estourar_custo(tela.estado)
	tela.abrir(tela.estado)
	await _quadros(30)
	await _foto("pasta-custo-estourado")
	# "Ajustar o deck": vai direto para a etapa Deck, com o custo em vermelho.
	tela.janela_limite().botao().pressed.emit()
	await _quadros(30)
	await _foto("pasta-custo-estourado-deck")
	get_tree().quit()


## Mais duas cartas de monstro (três com a primeira), poderes da Rede e de scan, dois equipamentos e dois Locais.
func _montar_colecao() -> void:
	_scan(&"fumarel", &"auge", [70, 78, 52, 60], 280, 3)
	_scan(&"craguil", &"ferida", [30, 52, 38, 44], 240, 2)
	var ids: Array[StringName] = []
	var todos: Array = Dados.poderes.keys()
	todos.sort()
	for id: String in todos:
		var p: PoderDados = Dados.poderes[id]
		if p.origem == &"rede" or p.origem == &"craguil":
			ids.append(StringName(id))
	Jogo.registrar_poderes(ids.slice(0, 20))
	var col := Jogo.estado.colecao
	for id: StringName in [&"cutelo_brasal", &"lamina_basalto", &"broquel_cinza", &"selo_prismatico",
			&"sabre_siroco", &"talisma_duna"]:
		if Dados.equipamentos.has(String(id)) and not col.equipamentos.has(id):
			col.equipamentos.append(id)
	for id: StringName in [&"caldeira_rubra", &"pedreira_viva", &"dunas_vidro", &"bosque_sussurrante",
			&"terraco_mares"]:
		if Dados.locais.has(String(id)) and not col.locais.has(id):
			col.locais.append(id)


func _scan(especie: StringName, estado: StringName, atributos: Array[int], energia: int, data: int) -> void:
	if Dados.monstro(especie) == null:
		return
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = estado
	s.agilidade = atributos[0]
	s.forca = atributos[1]
	s.mente = atributos[2]
	s.animo = atributos[3]
	s.energia = energia
	s.data_scan = data
	Jogo.registrar_scan(s)


## Sugerir e, se sobrar espaço, os mais baratos que ainda cabem no orçamento, até o máximo do deck.
func _encher_deck(estado: EstadoTelaPasta) -> void:
	estado.sugerir()
	for p: PoderDados in estado.poderes_livres():
		if estado.montagem.poderes.size() >= estado.deck_max():
			break
		var assinatura := estado.montagem.scan != null and p.origem == estado.montagem.scan.especie_id
		if not assinatura and estado.custo() + p.custo <= estado.orcamento():
			estado.mover_poder(StringName(p.id))


## Põe os poderes mais caros da coleção no deck até o custo passar do orçamento.
func _estourar_custo(estado: EstadoTelaPasta) -> void:
	estado.limpar()
	var caros := estado.poderes_disponiveis()
	caros.reverse()
	for p: PoderDados in caros:
		if estado.montagem.poderes.size() >= estado.deck_max() - 1:
			break
		if estado.inata(p) or estado.exclusiva_de_outra(p):
			continue
		estado.alternar_poder(StringName(p.id))


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var caminho := _pasta.path_join("%s%s%s.png" % [PREFIXO, nome, _sufixo])
	get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("Captura: ", caminho)
