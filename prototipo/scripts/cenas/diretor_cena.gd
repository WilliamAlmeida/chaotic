class_name DiretorCena
extends Node
## Executa uma CenaDados: assume a imagem com uma câmera própria, passa pelos planos, toca as vozes e devolve para a
## câmera do jogo sem salto (a mesma ideia da CameraTransformacao da luta). Enquanto dura, nenhuma criatura percebe nem
## acerta o Leitor e o relógio do mundo para. Dois modos: `tocar` (tempo próprio, com legenda e pular) e `acompanhar`
## (um plano por fala da ConversaRival, no ritmo do jogador).

## Um plano com `evento` começou.
signal evento(nome: StringName)
## Acabou e o controle já voltou; `completa` = false quando o jogador pulou.
signal terminada(completa: bool)

## Tempo (s) da volta para a câmera do jogo no fim de uma conversa.
const VOLTA_CONVERSA := 0.8
## A lente nunca passa abaixo do chão mais isto (m).
const FOLGA_CHAO := 0.35

var cena: CenaDados
var mundo: MundoTeralume
## Alvos: {nome: Callable que devolve [pé (Vector3), rumo (rad)]}.
var alvos: Dictionary = {}
var camera: Camera3D
var voz: VozCena
var faixa: FaixaCena

var _conversa: ConversaRival
var _indice := -1
var _t := 0.0
var _dur := 1.0
var _voltando := -1.0
var _de_volta: Transform3D
var _fov_volta := 50.0
var _fechado := false
var _camada_solta: CanvasLayer


## Toca a cena inteira no tempo dela.
static func tocar(p_mundo: MundoTeralume, p_cena: CenaDados, p_alvos: Dictionary) -> DiretorCena:
	var d := DiretorCena.new()
	d._preparar(p_mundo, p_cena, p_alvos)
	return d


## Acompanha uma conversa já aberta: o plano N vale para a fala N; acaba junto com ela.
static func acompanhar(p_mundo: MundoTeralume, p_cena: CenaDados, p_alvos: Dictionary,
		conversa: ConversaRival) -> DiretorCena:
	var d := DiretorCena.new()
	d._conversa = conversa
	d._preparar(p_mundo, p_cena, p_alvos)
	return d


## Índice do plano na tela (-1 = ainda não começou).
func plano_atual() -> int:
	return _indice


## Passa ao próximo plano (o último encerra).
func avancar() -> void:
	if _fechado or _conversa != null:
		return
	if _indice + 1 >= cena.planos.size():
		encerrar(true)
	else:
		_ir_para(_indice + 1)


## Pula a cena: dispara os eventos que faltavam, para o jogo ficar igual a quem assistiu.
func pular() -> void:
	if _fechado or _conversa != null:
		return
	for i in range(_indice + 1, cena.planos.size()):
		if cena.planos[i].evento != &"":
			evento.emit(cena.planos[i].evento)
	encerrar(false)


## Devolve a imagem, o controle e o mundo. Pode ser chamado mais de uma vez.
func encerrar(completa: bool) -> void:
	if _fechado:
		return
	_fechado = true
	_devolver()
	terminada.emit(completa)
	queue_free()


func _preparar(p_mundo: MundoTeralume, p_cena: CenaDados, p_alvos: Dictionary) -> void:
	name = "DiretorCena"
	mundo = p_mundo
	cena = p_cena
	alvos = p_alvos
	mundo.add_child(self)
	camera = Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	voz = VozCena.new()
	add_child(voz)
	faixa = FaixaCena.new()
	faixa.com_controles = _conversa == null
	_abrir_faixa()
	faixa.avancar_pedido.connect(avancar)
	faixa.pular_pedido.connect(pular)
	_proteger(true)
	if cena.som != &"":
		Som.tocar(cena.som)
	if _conversa != null:
		_conversa.fala_mudou.connect(_ao_mudar_fala)
		_conversa.terminada.connect(_ao_fechar_conversa)
		_ir_para(_conversa.indice)
	else:
		_ir_para(0)
	camera.make_current()


func _process(delta: float) -> void:
	if _fechado:
		return
	_t += delta
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.lume.falar_com_voz(voz.playing and _fala_do_lume(), voz.energia())
	if _voltando >= 0.0:
		_voltando += delta / VOLTA_CONVERSA
		var u := RegrasCena.suave(_voltando)
		camera.global_transform = _de_volta.interpolate_with(mundo.camera.camera.global_transform, u)
		camera.fov = lerpf(_fov_volta, mundo.camera.camera.fov, u)
		if _voltando >= 1.0:
			encerrar(true)
		return
	_enquadrar()
	if _conversa == null and _t >= _dur:
		avancar()


func _exit_tree() -> void:
	# A cena do jogo saiu no meio (voltou ao Salão pela Pausa): solta tudo sem avisar ninguém.
	if not _fechado:
		_fechado = true
		_devolver()


func _ir_para(i: int) -> void:
	_indice = clampi(i, 0, cena.planos.size() - 1)
	_t = 0.0
	var p := cena.planos[_indice]
	_dur = RegrasCena.duracao(p, voz.falar(p.fala))
	faixa.legendar(p.fala)
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.lume.mostrar(p.expressao_lume)
	if p.evento != &"":
		evento.emit(p.evento)
	_enquadrar()


func _enquadrar() -> void:
	var p := cena.planos[_indice]
	var u := clampf(_t / _dur, 0.0, 1.0)
	var a := _alvo(p.alvo)
	var b := _alvo(p.alvo_fim) if p.alvo_fim != &"" else a
	var x := RegrasCena.enquadrar(p, u, a[0], a[1], b[0], b[1])
	x.origin.y = maxf(x.origin.y, mundo.altura_chao(x.origin.x, x.origin.z) + FOLGA_CHAO)
	var fov := lerpf(p.fov.x, p.fov.y, RegrasCena.suave(u))
	var f := RegrasCena.fusao(p, u)
	if f > 0.0:
		x = x.interpolate_with(mundo.camera.camera.global_transform, f)
		fov = lerpf(fov, mundo.camera.camera.fov, f)
	camera.global_transform = x
	camera.fov = fov


func _alvo(nome: StringName) -> Array:
	if alvos.has(nome):
		return (alvos[nome] as Callable).call()
	push_warning("DiretorCena: a cena '%s' pede o alvo '%s', que não existe aqui." % [cena.id, nome])
	return [mundo.explorador.global_position, mundo.explorador.global_rotation.y]


func _fala_do_lume() -> bool:
	var p := cena.planos[_indice]
	return p.fala != null and p.fala.quem == "Lume"


func _ao_mudar_fala(i: int) -> void:
	_ir_para(i)


func _ao_fechar_conversa(_npc: NpcDados, _completa: bool) -> void:
	voz.stop()
	_de_volta = camera.global_transform
	_fov_volta = camera.fov
	_voltando = 0.0


func _abrir_faixa() -> void:
	if _conversa == null and Fluxo.abrir_camada_no(faixa):
		return
	# Sem a moldura do Fluxo, ou sob a caixa da conversa (que já é a camada): uma camada própria, atrás dela.
	_camada_solta = CanvasLayer.new()
	_camada_solta.layer = 5
	add_child(_camada_solta)
	_camada_solta.add_child(faixa)


## Liga (ou desfaz) a proteção: criaturas voltam à rotina e não percebem nem acertam; relógio parado; HUD escondida.
func _proteger(ligar: bool) -> void:
	for c in mundo.lista_criaturas():
		if is_instance_valid(c) and c.percepcao != null:
			c.percepcao.suspensa = ligar
			if ligar:
				c.percepcao.medidor.zerar()
				c.cerebro.voltar_a_rotina()
	mundo.explorador.protegido = ligar
	if mundo.relogio != null:
		if ligar:
			mundo.relogio.pausar()
		else:
			mundo.relogio.retomar()
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.mudo = ligar
	var hud := mundo.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null and (_conversa == null or _conversa.get_parent() != hud):
		hud.visible = not ligar


func _devolver() -> void:
	voz.stop()
	if is_instance_valid(mundo):
		_proteger(false)
		if mundo.ouvinte_lume != null:
			mundo.ouvinte_lume.lume.sair_do_palco()
			mundo.ouvinte_lume.lume.mostrar(FiguraLume.Expressao.NEUTRO)
		if mundo.is_inside_tree():
			mundo.camera.camera.make_current()
	if _camada_solta == null and is_instance_valid(faixa):
		Fluxo.fechar_camada(faixa)
