class_name OuvinteCenas
extends Node
## Decide quando cada cena de câmera toca no mundo (design/conteudo/historia-e-cenas.md): a primeira chegada a uma
## região, pelo Portal, por uma passagem ou andando (cena "chegada_<região>"), e a primeira conversa com um rival ("encontro_<id>"). Só pede a cena ao DiretorCena
## e grava que ela já foi vista. Sem arquivo da cena, o jogo segue como sempre.

## A cena de chegada mandou o Leitor aparecer (a MaterializarChegada espera por isto).
signal leitor_aparece
## A cena de chegada acabou; mesma forma do Fluxo.cena_trocada, para quem espera a chegada (guia de controles).
signal chegada_terminada(tipo: StringName)

const EVENTO_MATERIALIZAR: StringName = &"materializar"
## Onde o Lume espera na chegada, em relação ao spawn (x = direita, y = altura, z = para trás).
const PALCO_LUME := Vector3(0.55, 1.55, -0.6)
## E ao lado do Leitor, na conversa com um rival.
const PALCO_ENCONTRO := Vector3(0.62, 1.55, -0.15)

## Toca também em headless e nas ferramentas de captura (testes).
static var forcar := false

var mundo: MundoTeralume
var diretor: DiretorCena

var _chegada: CenaDados
## Cena da região em que o Leitor entrou andando, à espera de um momento calmo.
var _pendente: CenaDados


static func criar(p_mundo: MundoTeralume) -> OuvinteCenas:
	var o := OuvinteCenas.new()
	o.name = "OuvinteCenas"
	o.mundo = p_mundo
	p_mundo.add_child(o)
	# Antes do OuvinteCompanheiro se ligar: a cena cala a fala solta dele sobre a mesma região.
	p_mundo.regiao_mudou.connect(o._ao_mudar_regiao)
	if p_mundo.rivais != null:
		p_mundo.rivais.conversa_aberta.connect(o._ao_conversar)
	return o


## Sem tela, em simulação ou aberta por uma ferramenta (que fotografa o jogo normal): nenhuma cena toca.
func sem_tela() -> bool:
	return OuvinteCenas.sem_tela_em(mundo)


## O mesmo, para qualquer cena do jogo (`dona`).
static func sem_tela_em(dona: Node) -> bool:
	if forcar:
		return false
	var raiz := dona.get_tree().current_scene
	return DisplayServer.get_name() == "headless" or Fluxo.em_simulacao() or Fluxo.cena() != dona \
		or (raiz != null and raiz.scene_file_path.begins_with("res://ferramentas/"))


## Vê se a chegada por `no` (Portal ou passagem) tem cena para tocar agora (chamar antes de Regiao.configurar).
func preparar_chegada(no: StringName) -> bool:
	_chegada = null
	if Jogo.estado == null:
		return false
	var passagem := mundo.passagem_por_id(no)
	var p := passagem.transformacao_chegada().origin if passagem != null else mundo.ponto_spawn(no).global_position
	var regiao: StringName = mundo.terreno.geografia.regiao_em(p.x, p.z)["id"]
	var c := CenaDados.do_id(StringName("chegada_%s" % regiao))
	if RegrasCena.deve_tocar(c, Jogo.estado.cenas_vistas, sem_tela()):
		_chegada = c
	return _chegada != null


## true enquanto a chegada tem (ou está tocando) uma cena.
func com_chegada() -> bool:
	return _chegada != null


## Começa a cena de chegada (no quadro seguinte: o Fluxo ainda vai definir o contexto deste).
func tocar_chegada() -> void:
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.mudo = true
		mundo.ouvinte_lume.pular_chegada()
	_comecar_chegada.call_deferred()


## Entrou numa região sem troca de cena (o Bosque e a Colmeia são o mesmo mundo).
func _ao_mudar_regiao(_bioma: BiomaDados) -> void:
	_pendente = null
	if com_chegada() or Jogo.estado == null:
		return
	var c := CenaDados.do_id(StringName("chegada_%s" % mundo.regiao_atual))
	if RegrasCena.deve_tocar(c, Jogo.estado.cenas_vistas, sem_tela()):
		_pendente = c
		_tentar_a_pe()


func _process(_delta: float) -> void:
	if _pendente != null:
		_tentar_a_pe()


func _tentar_a_pe() -> void:
	if not momento_calmo():
		return
	_chegada = _pendente
	_pendente = null
	tocar_chegada()


## true quando tirar o controle não atrapalha: Leitor livre e no chão, sem mirar nem escanear, sem criatura de olho nele.
func momento_calmo() -> bool:
	if not Entrada.em(Entrada.Contexto.EXPLORACAO) or Fluxo.etapa != Fluxo.Etapa.OCIOSO or is_instance_valid(diretor):
		return false
	if not mundo.explorador.is_on_floor() or mundo.provocacao.mirando() or is_instance_valid(mundo.scan.marcada):
		return false
	for c in mundo.lista_criaturas():
		if is_instance_valid(c) and c.percepcao != null and c.percepcao.estado() != RegrasPercepcao.CALMA:
			return false
	return true


func _comecar_chegada() -> void:
	if not mundo.is_inside_tree():
		return
	var e := mundo.explorador
	var xf := e.global_transform
	if mundo.ouvinte_lume != null:
		var ponto := xf * PALCO_LUME
		mundo.ouvinte_lume.lume.ir_ao_palco(ponto, ponto - xf.basis.z * 4.0, true)
	var cena := _chegada
	diretor = DiretorCena.tocar(PalcoMundo.do_mundo(mundo), cena, _alvos(null, cena))
	diretor.evento.connect(_ao_evento)
	diretor.terminada.connect(_ao_terminar_chegada, CONNECT_ONE_SHOT)


func _ao_evento(nome: StringName) -> void:
	if nome == EVENTO_MATERIALIZAR:
		leitor_aparece.emit()
		if mundo.ouvinte_lume != null:
			mundo.ouvinte_lume.lume.sair_do_palco()


func _ao_terminar_chegada(_completa: bool) -> void:
	var cena := _chegada
	_chegada = null
	_ver(cena)
	mundo.anunciar_regiao_atual()
	chegada_terminada.emit(Fluxo.REGIAO)


func _ao_conversar(npc: NpcDados) -> void:
	var a := mundo.rivais.acampamento(npc)
	var cena := CenaDados.do_id(mundo.rivais.cena_da_conversa(npc))
	if a == null or Jogo.estado == null or not RegrasCena.deve_tocar(cena, Jogo.estado.cenas_vistas, sem_tela()):
		return
	var d := a.global_position - mundo.explorador.global_position
	mundo.explorador.rotation.y = atan2(-d.x, -d.z)
	mundo.explorador.zerar_comando()
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.lume.ir_ao_palco(mundo.explorador.global_transform * PALCO_ENCONTRO, a.global_position)
	diretor = DiretorCena.acompanhar(PalcoMundo.do_mundo(mundo), cena, _alvos(a, cena), mundo.rivais.conversa)
	diretor.terminada.connect(_ao_terminar_encontro.bind(cena), CONNECT_ONE_SHOT)


func _ao_terminar_encontro(_completa: bool, cena: CenaDados) -> void:
	_ver(cena)
	if cena.fala_depois != null and mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.dizer_com_voz(cena.fala_depois)


func _ver(cena: CenaDados) -> void:
	if Jogo.marcar_cena_vista(cena.id) and Fluxo.cena() == mundo:
		Fluxo.autosalvar(&"cena")


## Alvos dos planos, sempre com a posição de agora.
func _alvos(a: AcampamentoRival, cena: CenaDados) -> Dictionary:
	var e := mundo.explorador
	var r := {&"jogador": func() -> Array: return [e.global_position, e.global_rotation.y]}
	var m := cena.marco
	r[&"marco"] = func() -> Array:
		var pe := Vector3(m.x, mundo.altura_chao(m.x, m.y), m.y)
		return [pe, OuvinteCenas.rumo(pe, e.global_position)]
	if mundo.ouvinte_lume != null:
		var l := mundo.ouvinte_lume.lume
		r[&"lume"] = func() -> Array: return [l.global_position, l.rumo_atual()]
	if a != null:
		r[&"rival"] = func() -> Array: return [a.global_position, OuvinteCenas.rumo(a.global_position, e.global_position)]
		r[&"dupla"] = func() -> Array:
			return [(a.global_position + e.global_position) * 0.5, OuvinteCenas.rumo(a.global_position, e.global_position)]
	return r


## Giro (rad) de quem está em `de` olhando para `para`.
static func rumo(de: Vector3, para: Vector3) -> float:
	return atan2(-(para.x - de.x), -(para.z - de.z))
