class_name RivaisNaRegiao
extends Node
## Rivais dentro das regiões (plano de finalização v1, H1): monta os acampamentos dos rivais desta cena (os NpcDados
## cujo acampamento fica nela), mostra a dica "Conversar com <rival>" quando o Explorador chega perto, abre a
## ConversaRival com o botão de interagir e, ao fim da conversa, grava o rival como conhecido (Jogo.conhecer_rival)
## e salva o jogo. Daí em diante, na escada e nas bases
## do Salão, ele fica desafiável assim que o anterior for vencido.
## Uso: RivaisNaRegiao.criar(regiao) depois do _ready da Região (o mundo de Teralume e as cenas de região).

## A conversa com o rival abriu.
signal conversa_aberta(npc: NpcDados)
## A conversa terminou; `novo` = o rival passou a ser conhecido agora.
signal rival_conhecido(npc: NpcDados, novo: bool)

const CENA_CONVERSA := "res://cenas/mundo/rivais/conversa_rival.tscn"

var regiao: MundoTeralume
var acampamentos: Array[AcampamentoRival] = []
## Acampamento ao alcance da conversa (null se nenhum).
var perto: AcampamentoRival
## Conversa aberta agora (null = fechada).
var conversa: ConversaRival

var _raiz: Node3D
var _dica: DicaInteracao
## Aviso "na sua escada" depois da 1ª conversa (criado na 1ª vez).
var aviso: AvisoRival


## Cria a peça como filha de `p_regiao`, com os acampamentos dos rivais desta cena e a dica na HUD dela. Devolve a
## peça (sem acampamento na cena, ela fica parada).
static func criar(p_regiao: MundoTeralume) -> RivaisNaRegiao:
	var r := RivaisNaRegiao.new()
	r.name = "RivaisNaRegiao"
	r.regiao = p_regiao
	p_regiao.add_child(r)
	r._montar()
	return r


## Rivais com acampamento na cena `id_cena`, na ordem da escada.
static func rivais_da_cena(id_cena: StringName, ordem: Array[NpcDados]) -> Array[NpcDados]:
	var r: Array[NpcDados] = []
	for npc in ordem:
		if npc.acampamento != null and npc.acampamento.cena() == id_cena:
			r.append(npc)
	return r


## Acampamento de um rival (null se ele não está nesta cena).
func acampamento(npc: NpcDados) -> AcampamentoRival:
	for a in acampamentos:
		if a.npc == npc:
			return a
	return null


## Texto da dica visível ("" se escondida).
func texto_dica() -> String:
	return _dica.texto() if _dica != null else ""


func _montar() -> void:
	_raiz = Node3D.new()
	_raiz.name = "Rivais"
	regiao.add_child(_raiz)
	var ordem := Dados.npcs_em_ordem()
	for npc in rivais_da_cena(regiao.id_regiao, ordem):
		var a := AcampamentoRival.criar(npc)
		var p := npc.acampamento.posicao
		var alvo := npc.acampamento.olhar_para
		a.position = Vector3(p.x, regiao.altura_chao(p.x, p.y), p.y)
		if alvo != p:
			a.rotation.y = atan2(-(alvo.x - p.x), -(alvo.y - p.y))
		_raiz.add_child(a)
		a.definir_conhecido(_conhecido(npc))
		acampamentos.append(a)
	var hud := regiao.get_node_or_null(^"HUD")
	if hud != null and not acampamentos.is_empty():
		_dica = DicaInteracao.criar(hud)
	set_physics_process(not acampamentos.is_empty())
	set_process_unhandled_input(not acampamentos.is_empty())


func _conhecido(npc: NpcDados) -> bool:
	return Jogo.estado != null and EscadaNpcs.conhecido(npc, Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos,
		Jogo.estado.npcs_conhecidos)


func _physics_process(_delta: float) -> void:
	var p := regiao.explorador.global_position
	var novo: AcampamentoRival = null
	if _pode_conversar():
		var menor := INF
		for a in acampamentos:
			var d := a.distancia(p)
			if a.ao_alcance(p) and d < menor:
				menor = d
				novo = a
	for a in acampamentos:
		if conversa == null:
			a.atender(p if a.distancia(p) <= a.raio_atencao else null)
	if novo != perto:
		perto = novo
		_atualizar_dica()


func _unhandled_input(event: InputEvent) -> void:
	if perto == null or not event.is_action_pressed(&"expl_interagir") or not _pode_conversar():
		return
	get_viewport().set_input_as_handled()
	abrir_conversa(perto)


## Abre a conversa com o rival do acampamento (camada do Fluxo; sem moldura, vai para a HUD da Região).
func abrir_conversa(a: AcampamentoRival) -> ConversaRival:
	if a == null or is_instance_valid(conversa):
		return null
	conversa = (load(CENA_CONVERSA) as PackedScene).instantiate() as ConversaRival
	if not Fluxo.abrir_camada_no(conversa):
		regiao.get_node(^"HUD").add_child(conversa)
		Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	conversa.mostrar(a.npc, _falas_novas(a.npc))
	conversa.terminada.connect(_ao_terminar.bind(a), CONNECT_ONE_SHOT)
	a.atender(regiao.explorador.global_position)
	a.reagir()
	_esconder_hud(true)
	perto = null
	_atualizar_dica()
	conversa_aberta.emit(a.npc)
	return conversa


func _falas_novas(npc: NpcDados) -> PackedStringArray:
	return npc.acampamento.falas_novas(_conhecido(npc), Jogo.estado.cenas_vistas) if Jogo.estado != null else PackedStringArray()


## Id da cena de câmera da conversa que está abrindo com `npc`.
func cena_da_conversa(npc: NpcDados) -> StringName:
	return StringName("encontro_%s" % npc.id) if _falas_novas(npc).is_empty() else npc.acampamento.cena_depois


func _ao_terminar(npc: NpcDados, _completa: bool, a: AcampamentoRival) -> void:
	var camada := conversa
	conversa = null
	if camada.get_parent() != null and camada.get_parent() != regiao.get_node(^"HUD"):
		Fluxo.fechar_camada(camada)
	else:
		camada.queue_free()
		Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_esconder_hud(false)
	var novo := Jogo.conhecer_rival(npc)
	a.definir_conhecido(true)
	if novo:
		Fluxo.autosalvar(&"rival_conhecido")
		_avisar(npc)
	rival_conhecido.emit(npc, novo)


## Aviso depois da 1ª conversa: o rival entrou na escada, e o que falta para desafiá-lo.
func _avisar(npc: NpcDados) -> void:
	var hud := regiao.get_node_or_null(^"HUD")
	if hud == null or Jogo.estado == null:
		return
	var falta := EscadaNpcs.requisito(npc, Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos,
		Jogo.estado.npcs_conhecidos)
	if aviso == null:
		aviso = AvisoRival.criar(hud)
	aviso.mostrar(npc, "Desafie no Salão." if falta == "" else "%s para desafiar." % falta)


## Durante a conversa, a HUD da exploração (título da região, bússola, avisos) e as lições somem, como sob a roda
## de ecos: nada atravessa a caixa da conversa.
func _esconder_hud(esconder: bool) -> void:
	for no: CanvasItem in [regiao.hud_exploracao, regiao.tutor]:
		if is_instance_valid(no):
			no.modulate.a = 0.0 if esconder else 1.0


func _pode_conversar() -> bool:
	return conversa == null and Entrada.em(Entrada.Contexto.EXPLORACAO) and not regiao.perto_saida \
		and not regiao.provocacao.mirando()


func _atualizar_dica() -> void:
	if _dica == null:
		return
	if perto == null:
		_dica.esconder()
	else:
		_dica.mostrar("Conversar com %s" % EscadaNpcs.nome_com_artigo(perto.npc))
