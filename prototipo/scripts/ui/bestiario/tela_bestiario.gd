class_name TelaBestiario
extends Control
## Bestiário (cena bestiario.tscn; plano de finalização v1, F3): as 15 espécies de Teralume numa grade, o contador
## "x de 15" e as anciãs, o detalhe da espécie em foco e quantas já foram escaneadas em cada região. Só leitura:
## lê a coleção (`Jogo.estado.colecao`) e as anciãs escaneadas; não grava nada.
## Tela cheia (docs/gui-conceito/telas-novas/bestiario.webp, 2026-12-22): a espécie em foco aparece grande no lugar onde
## vive (HabitatEspecie), entre a grade e a coluna com os dados.
## Camada do Fluxo (ADR-0004), operável só com o controle: o D-pad anda pela grade (as pontas dão a volta) e o detalhe
## acompanha o foco; descendo da última linha chega no Voltar; B fecha (a tag do B fica dentro do botão Voltar).
## O A não faz nada nos cartões (só leitura), então não há dica de A ali.
## Quem abre faz: `var tela := CENA.instantiate(); camada.add_child(tela); tela.fechado.connect(...); tela.abrir()`.

## O jogador fechou o Bestiário (B, Esc ou o botão Voltar). Quem abriu remove a tela.
signal fechado

const COLUNAS := 5
const COR_ANCIA := Color("#c7e5ff")

## false = o mouse não move o foco dos cartões (testes e capturas).
var usar_mouse := true

var _entradas: Array[EntradaBestiario] = []
var _cartoes: Array[CartaoEspecie] = []
var _indice := 0
var _som_foco := false
var _pendente: Array = []

@onready var _grade: GridContainer = %Grade
@onready var _painel: PainelEspecie = %Painel
@onready var _habitat: HabitatEspecie = %Habitat
@onready var _voltar: Button = %Voltar


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_voltar.pressed.connect(fechar)
	# Sem a tag fixa do B/Esc no Voltar (pedido de 2026-12-22): quem abre o Bestiário já sabe que o B/Esc fecha. O A
	# aperta o botão com o foco, e a tag dele vai junto.
	GlifoBotao.no_foco(_voltar)
	# Trilho da barra de progresso visível sobre o fundo escuro (o preenchimento vem do tema).
	(%Barra as ProgressBar).add_theme_stylebox_override(&"background", Tema.caixa(Color("#0a0f17"), Color(Tema.MEDIO, 0.9), 1, 6))
	if not _pendente.is_empty():
		var p := _pendente
		_pendente = []
		abrir(p[0], p[1], p[2])


## Monta e mostra o Bestiário. Sem argumentos, lê o jogo em andamento (`Jogo.estado`). `colecao` e `ancias` (nomes
## dos nós das anciãs já escaneadas) existem para testes e capturas; `especie_foco` é a espécie que começa em foco
## (vazio = a primeira da grade). Pode ser chamado antes de a tela entrar na árvore.
func abrir(colecao: Colecao = null, ancias: Array[StringName] = [], especie_foco: StringName = &"") -> void:
	if not is_node_ready():
		_pendente = [colecao, ancias, especie_foco]
		return
	if colecao == null:
		var estado := Jogo.estado
		colecao = estado.colecao if estado != null else Colecao.new()
		ancias = estado.ancias_escaneadas if estado != null else ([] as Array[StringName])
	var monstros: Array[MonstroDados] = []
	monstros.assign(Dados.monstros.values())
	_entradas = RegrasBestiario.montar(monstros, colecao.scans, colecao.poderes_registrados, ancias)
	_montar_grade()
	_atualizar_cabecalho(colecao, ancias)
	visible = true
	_som_foco = false
	_indice = maxi(0, _indice_da_especie(especie_foco))
	_mostrar(_indice)
	foco_inicial.call_deferred()


## Fecha (o mesmo que B/Esc ou o botão Voltar): pausa o 3D do detalhe e avisa.
func fechar() -> void:
	_habitat.parar()
	fechado.emit()


## Foco no cartão da espécie mostrada (Fluxo.GRUPO_FOCO: o controle sem foco volta para cá).
func foco_inicial() -> void:
	if _cartoes.is_empty() or not is_inside_tree():
		return
	var c := _cartoes[clampi(_indice, 0, _cartoes.size() - 1)]
	c.grab_focus()
	_som_foco = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()


# --- Consultas (testes e capturas) -------------------------------------------------------------------------------

## Entradas na ordem da grade.
func entradas() -> Array[EntradaBestiario]:
	return _entradas


## Cartões na ordem da grade.
func cartoes() -> Array[CartaoEspecie]:
	return _cartoes


## Cartão da espécie (null se não existe).
func cartao(especie_id: StringName) -> CartaoEspecie:
	var i := _indice_da_especie(especie_id)
	return _cartoes[i] if i >= 0 else null


## Espécie do detalhe mostrado agora.
func especie_mostrada() -> StringName:
	return _painel.entrada.id if _painel.entrada != null else &""


## Painel de detalhe.
func painel() -> PainelEspecie:
	return _painel


## Fundo 3D com a espécie em foco.
func habitat() -> HabitatEspecie:
	return _habitat


## Botão Voltar.
func botao_voltar() -> Button:
	return _voltar


## Texto do contador do cabeçalho ("7 de 15 espécies").
func texto_contador() -> String:
	return (%ContadorTexto as Label).text


## Texto das anciãs ("Anciãs 1 de 2").
func texto_ancias() -> String:
	return (%AnciasTexto as Label).text


## Faixa de progresso por região.
func regioes() -> ProgressoRegioes:
	return %Regioes


# --- Montagem ------------------------------------------------------------------------------------------------

func _montar_grade() -> void:
	for c: CartaoEspecie in _cartoes:
		_grade.remove_child(c)
		c.queue_free()
	_cartoes.clear()
	var modelo := preload("res://cenas/ui/bestiario/cartao_especie.tscn")
	for i: int in _entradas.size():
		var c: CartaoEspecie = modelo.instantiate()
		_grade.add_child(c)
		c.usar_mouse = usar_mouse
		c.definir(_entradas[i])
		c.focado.connect(_ao_focar.bind(i))
		_cartoes.append(c)
	_ligar_vizinhos()


## Vizinhos de foco explícitos: tudo dá a volta (esquerda da primeira vai para a última, e assim por diante) e a
## última linha desce para o Voltar. O Voltar sobe para o cartão do meio da última linha.
func _ligar_vizinhos() -> void:
	var n := _cartoes.size()
	if n == 0:
		return
	var linhas := ceili(float(n) / COLUNAS)
	for i: int in n:
		var c := _cartoes[i]
		var col := i % COLUNAS
		var lin := i / COLUNAS
		var esquerda := i - 1 if col > 0 else mini(n - 1, lin * COLUNAS + COLUNAS - 1)
		var direita := i + 1 if (col < COLUNAS - 1 and i + 1 < n) else lin * COLUNAS
		var acima := i - COLUNAS if lin > 0 else _ultimo_da_coluna(col, linhas)
		c.focus_neighbor_left = c.get_path_to(_cartoes[esquerda])
		c.focus_neighbor_right = c.get_path_to(_cartoes[direita])
		c.focus_neighbor_top = c.get_path_to(_cartoes[acima])
		if i + COLUNAS < n:
			c.focus_neighbor_bottom = c.get_path_to(_cartoes[i + COLUNAS])
		else:
			c.focus_neighbor_bottom = c.get_path_to(_voltar)
	var meio := _cartoes[mini(n - 1, (linhas - 1) * COLUNAS + COLUNAS / 2)]
	_voltar.focus_neighbor_top = _voltar.get_path_to(meio)
	_voltar.focus_neighbor_bottom = _voltar.get_path_to(_cartoes[0])
	_voltar.focus_neighbor_left = _voltar.get_path_to(_voltar)
	_voltar.focus_neighbor_right = _voltar.get_path_to(_voltar)


func _ultimo_da_coluna(col: int, linhas: int) -> int:
	var n := _cartoes.size()
	for lin: int in range(linhas - 1, -1, -1):
		var i := lin * COLUNAS + col
		if i < n:
			return i
	return 0


func _atualizar_cabecalho(colecao: Colecao, ancias: Array[StringName]) -> void:
	var p := RegrasBestiario.progresso(_entradas)
	var completo := RegrasBestiario.completo(_entradas)
	var texto := RegrasBestiario.texto_contador(p) + " espécies"
	if completo:
		texto = "Coleção completa! %s" % RegrasBestiario.texto_contador(p)
	(%ContadorTexto as Label).text = texto
	(%ContadorTexto as Label).add_theme_color_override(&"font_color", Tema.OURO_CLARO if completo else Tema.TEXTO)
	(%Barra as ProgressBar).max_value = maxf(1.0, p.y)
	(%Barra as ProgressBar).value = p.x
	var pa := RegrasBestiario.progresso_ancias(ancias)
	(%AnciasTexto as Label).text = "Anciãs %s" % RegrasBestiario.texto_contador(pa)
	(%AnciasTexto as Label).add_theme_color_override(&"font_color", COR_ANCIA if pa.x > 0 else Tema.TEXTO_SUAVE)
	(%IconeAncia as Icone).desativado = pa.x == 0
	var nomes := _nomes_regioes()
	var cores := {}
	for id: StringName in RegrasViagem.REGIOES:
		var b := Dados.regiao(id)
		cores[id] = b.cor_destaque if b != null else Tema.OURO
	%Regioes.definir(RegrasBestiario.progresso_regioes(colecao.scans), nomes, cores)


func _nomes_regioes() -> Dictionary:
	var nomes := {}
	for id: StringName in RegrasViagem.REGIOES:
		var b := Dados.regiao(id)
		nomes[id] = b.nome if b != null else String(id)
	return nomes


func _indice_da_especie(especie_id: StringName) -> int:
	for i: int in _entradas.size():
		if _entradas[i].id == especie_id:
			return i
	return -1


func _mostrar(i: int) -> void:
	if i < 0 or i >= _entradas.size():
		return
	_indice = i
	_painel.mostrar(_entradas[i], _nomes_regioes())
	_habitat.mostrar(_entradas[i])


func _ao_focar(_entrada: EntradaBestiario, i: int) -> void:
	if _som_foco and i != _indice:
		Som.tocar(&"ui_foco")
	_mostrar(i)
