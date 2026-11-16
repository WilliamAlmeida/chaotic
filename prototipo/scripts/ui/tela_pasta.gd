class_name TelaPasta
extends Control
## Tela da pasta (tela-da-pasta.md, versão mínima do Marco A): colunas Monstro, Equipamento, Cântico (bloqueada,
## "em breve", A4) e Local, deck à direita com Sugerir e Limpar, e a dica com os motivos da montagem inválida.
## Camada aberta pelo Salão via Fluxo.abrir_camada (ADR-0004); operável só com o controle (foco, ADR-0006):
## setas/D-pad movem o foco, A troca a carta da coluna ou põe/tira o poder, B fecha. LB/RB ficam para a Marco C.
## Na Pré-luta (subclasse PreLuta, modo PRE_LUTA) mostra também o oponente, os dois candidatos a Local e o Lutar.

## Fechar (Voltar ou ui_cancel); a montagem editada vai junto para o Salão gravar no Jogo.
signal fechar_pedido(montagem: Montagem)
## Uma carta com selo NOVA foi mostrada; o Salão pede ao Jogo para marcá-la como vista (R12).
signal carta_vista(scan: ScanDados)
## Lutar com a montagem válida (só na Pré-luta).
signal lutar_pedido(config: ConfigPartida, montagem: Montagem)

const CENA_CARTA := preload("res://cenas/ui/carta.tscn")
const TAMANHO_CARTA_DECK := Vector2(160, 200)
const COR_ERRO := Color("#ff7a66")

## Estado em edição (dado por abrir()).
var estado: EstadoTelaPasta
## Gerador do sorteio do Local no Lutar (injetado pelo Salão; ADR-0005).
var rng: RandomNumberGenerator

var _cartas_deck: Dictionary = {}
var _vistas: Array[ScanDados] = []

@onready var _colunas: Dictionary = {
	&"monstro": %ColunaMonstro, &"equipamento": %ColunaEquipamento, &"cantico": %ColunaCantico, &"local": %ColunaLocal,
}


func _ready() -> void:
	for tipo: StringName in [&"monstro", &"equipamento", &"local"]:
		var coluna: ColunaLoadout = _colunas[tipo]
		coluna.mudou.connect(_trocar.bind(tipo))
		coluna.carta().focus_mode = Control.FOCUS_ALL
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
	_criar_cartas_deck()
	atualizar()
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


## Lutar: só com a montagem válida; o Local é sorteado aqui, na saída para a Rede (R7).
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


## Redesenha a tela a partir do estado.
func atualizar() -> void:
	if estado == null:
		return
	var pre := estado.modo == EstadoTelaPasta.Modo.PRE_LUTA
	%Titulo.text = "PRÉ-LUTA" if pre else "PASTA"
	%Subtitulo.text = "CONFIRA A PASTA E ENTRE NA REDE." if pre else "SUAS CARTAS: MONSTRO, EQUIPAMENTO, LOCAL E DECK."
	var m := _mostrar_monstro()
	_mostrar_equipamento()
	(_colunas[&"cantico"] as ColunaLoadout).bloquear("em breve")
	_mostrar_local(pre)
	var elementos: Array = []
	if m != null:
		elementos = m.elementos
	for id: StringName in _cartas_deck:
		var carta: CartaVisual = _cartas_deck[id]
		carta.selecionada = estado.montagem.poderes.has(id)
		carta.elementos_dono = elementos
		carta.queue_redraw()
	var custo := estado.custo()
	%CustoTotal.text = "%d/%d" % [custo, estado.orcamento()]
	%CustoTotal.add_theme_color_override("font_color", Tema.VERMELHO if custo > estado.orcamento() else Tema.OURO)
	%Contagem.text = "Cartas: %d (de %d a %d)" % [estado.montagem.poderes.size(), estado.deck_min(), estado.deck_max()]
	%Sugerir.disabled = estado.montagem.scan == null
	var valida := estado.validacao().ok()
	%Dica.text = estado.dica()
	%Dica.add_theme_color_override("font_color", Tema.TEXTO_SUAVE if valida else COR_ERRO)
	%InfoLuta.visible = pre
	%Lutar.visible = pre
	%Lutar.disabled = not lutar_habilitado()
	if pre:
		%Oponente.text = "Oponente: %s" % (estado.npc.nome if estado.npc != null else "—")
		var c := estado.candidatos_local()
		%Candidatos.text = "Local sorteado na entrada da Rede, entre:\n•  %s (seu)\n•  %s (do oponente)" % [
			c[0].nome if c[0] != null else "?", c[1].nome if c[1] != null else "?"]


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
		legenda = "Seu • " + str(Regras.ATRIBUTOS[loc.iniciativa])
	coluna.mostrar(loc, legenda, Tema.OURO)


func _criar_cartas_deck() -> void:
	for filho in %Grade.get_children():
		filho.queue_free()
	_cartas_deck.clear()
	for p in estado.poderes_disponiveis():
		var carta: CartaVisual = CENA_CARTA.instantiate()
		carta.custom_minimum_size = TAMANHO_CARTA_DECK
		carta.interativa = true
		carta.focus_mode = Control.FOCUS_ALL
		carta.definir("ataque", p)
		var id := StringName(p.id)
		carta.clicada.connect(func(_c: CartaVisual) -> void: _alternar(id))
		%Grade.add_child(carta)
		_cartas_deck[id] = carta


func _trocar(passo: int, tipo: StringName) -> void:
	estado.trocar(tipo, passo)
	atualizar()


func _alternar(id: StringName) -> void:
	estado.alternar_poder(id)
	atualizar()


func _sugerir() -> void:
	estado.sugerir()
	atualizar()


func _limpar() -> void:
	estado.limpar()
	atualizar()


func _ao_mudar_dispositivo(tipo: StringName) -> void:
	if tipo == Entrada.CONTROLE and is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null:
		foco_inicial()
