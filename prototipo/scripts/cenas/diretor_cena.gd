class_name DiretorCena
extends Node
## Executa uma CenaDados: assume a imagem com uma câmera própria, passa pelos planos, toca as vozes e devolve para a
## câmera do jogo sem salto (a mesma ideia da CameraTransformacao da luta). Enquanto dura, nenhuma criatura percebe nem
## acerta o Leitor e o relógio do mundo para. Dois modos: `tocar` (tempo próprio, com legenda e pular) e `acompanhar`
## (um plano por fala da ConversaRival, no ritmo do jogador).

## Um plano com `evento` começou.
signal evento(nome: StringName)
## A, num plano que espera o jogador (PlanoDados.esperar).
signal confirmou
## Acabou e o controle já voltou; `completa` = false quando o jogador pulou.
signal terminada(completa: bool)

## Tempo (s) da volta para a câmera do jogo no fim de uma conversa.
const VOLTA_CONVERSA := 0.8
## A lente nunca passa abaixo do chão mais isto (m).
const FOLGA_CHAO := 0.35
## Distância (m) que a lente guarda do obstáculo que ficaria entre ela e o alvo.
const FOLGA_OBSTACULO := 0.3

var cena: CenaDados
var palco: PalcoCena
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
static func tocar(p_palco: PalcoCena, p_cena: CenaDados, p_alvos: Dictionary) -> DiretorCena:
	var d := DiretorCena.new()
	d._preparar(p_palco, p_cena, p_alvos)
	return d


## Acompanha uma conversa já aberta: o plano N vale para a fala N; acaba junto com ela.
static func acompanhar(p_palco: PalcoCena, p_cena: CenaDados, p_alvos: Dictionary,
		conversa: ConversaRival) -> DiretorCena:
	var d := DiretorCena.new()
	d._conversa = conversa
	d._preparar(p_palco, p_cena, p_alvos)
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


func _ao_confirmar() -> void:
	if not _fechado and cena.planos[_indice].esperar:
		confirmou.emit()
	else:
		avancar()


## Pula a cena: dispara os eventos que faltavam, para o jogo ficar igual a quem assistiu.
func pular() -> void:
	if _fechado or _conversa != null:
		return
	for i in range(_indice + 1, cena.planos.size()):
		if cena.planos[i].evento != &"":
			evento.emit(cena.planos[i].evento)
	encerrar(false)


## Devolve a imagem, o controle e o palco. Pode ser chamado mais de uma vez.
func encerrar(completa: bool) -> void:
	if _fechado:
		return
	_fechado = true
	_devolver()
	terminada.emit(completa)
	queue_free()


func _preparar(p_palco: PalcoCena, p_cena: CenaDados, p_alvos: Dictionary) -> void:
	name = "DiretorCena"
	palco = p_palco
	cena = p_cena
	alvos = p_alvos
	palco.raiz.add_child(self)
	camera = Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	voz = VozCena.new()
	add_child(voz)
	faixa = FaixaCena.new()
	faixa.com_controles = _conversa == null
	_abrir_faixa()
	faixa.avancar_pedido.connect(_ao_confirmar)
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
	var lume := palco.lume()
	if lume != null:
		lume.falar_com_voz(voz.playing and _fala_do_lume(), voz.energia())
	if _voltando >= 0.0:
		_voltando += delta / VOLTA_CONVERSA
		var u := RegrasCena.suave(_voltando)
		camera.global_transform = _de_volta.interpolate_with(palco.camera.camera.global_transform, u)
		camera.fov = lerpf(_fov_volta, palco.camera.camera.fov, u)
		if _voltando >= 1.0:
			encerrar(true)
		return
	_enquadrar()
	if _conversa == null and _t >= _dur and not cena.planos[_indice].esperar:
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
	var lume := palco.lume()
	if lume != null:
		lume.mostrar(p.expressao_lume)
	if p.evento != &"":
		evento.emit(p.evento)
	_enquadrar()


func _enquadrar() -> void:
	var p := cena.planos[_indice]
	var u := clampf(_t / _dur, 0.0, 1.0)
	var a := _alvo(p.alvo)
	var b := _alvo(p.alvo_fim) if p.alvo_fim != &"" else a
	var x := RegrasCena.enquadrar(p, u, a[0], a[1], b[0], b[1])
	x.origin = _desviar(p, x.origin, a[0].lerp(b[0], RegrasCena.suave(u)))
	x.origin.y = maxf(x.origin.y, palco.altura_chao(x.origin.x, x.origin.z) + FOLGA_CHAO)
	var fov := lerpf(p.fov.x, p.fov.y, RegrasCena.suave(u))
	var f := RegrasCena.fusao(p, u)
	if f > 0.0:
		x = x.interpolate_with(palco.camera.camera.global_transform, f)
		fov = lerpf(fov, palco.camera.camera.fov, f)
	camera.global_transform = x
	camera.fov = fov


## Lente do lado de cá de uma parede, pedra ou árvore entre ela e o alvo: quem chega a pé pode estar em qualquer lugar.
## O marco fica de fora: ele é longe e grande, e o próprio corpo dele barraria a lente.
func _desviar(p: PlanoDados, lente: Vector3, pe: Vector3) -> Vector3:
	if p.alvo == &"marco" or not palco.raiz.is_inside_tree():
		return lente
	var de := pe + Vector3.UP * maxf(p.olhar.x, 0.0)
	var raio := PhysicsRayQueryParameters3D.create(de, lente, Camadas.TERRENO | Camadas.OBSTACULOS)
	var bateu := palco.raiz.get_world_3d().direct_space_state.intersect_ray(raio)
	if bateu.is_empty():
		return lente
	var d := maxf(de.distance_to(bateu["position"]) - FOLGA_OBSTACULO, 0.4)
	return de + (lente - de).normalized() * d


func _alvo(nome: StringName) -> Array:
	if alvos.has(nome):
		return (alvos[nome] as Callable).call()
	push_warning("DiretorCena: a cena '%s' pede o alvo '%s', que não existe aqui." % [cena.id, nome])
	return [palco.explorador.global_position, palco.explorador.global_rotation.y]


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


## Com a conversa dentro do próprio HUD (sem a moldura do Fluxo), ele não pode sumir.
func _proteger(ligar: bool) -> void:
	palco.proteger(ligar, _conversa == null or _conversa.get_parent() != palco.hud)


func _devolver() -> void:
	voz.stop()
	if palco.valido():
		_proteger(false)
		var lume := palco.lume()
		if lume != null:
			lume.sair_do_palco()
			lume.mostrar(FiguraLume.Expressao.NEUTRO)
		if palco.raiz.is_inside_tree():
			palco.devolver_camera()
	if _camada_solta == null and is_instance_valid(faixa):
		Fluxo.fechar_camada(faixa)
