class_name Scan
extends Node
## Scan por observação (design/gdd/scan-por-observacao.md, regras 1–10; story exploracao-e-scan/003).
## Componente do Explorador. Roda por último no quadro de exploração (Prioridades.SCAN, ADR-0005): marca no
## _physics_process (mirar + segurar Escanear, 1 raycast por quadro só enquanto marca), acompanha os anúncios de
## poder da criatura marcada (sem precisar mirar) e conclui no _process, lendo estado e traços do mesmo instante.
## Não escreve em Jogo.estado: emite carta_concluida e a raiz (Regiao) chama Jogo.registrar_scan (ADR-0002).
## As regras e os números ficam em RegrasScan e AjustesScan.

## A criatura enquadrada no visor mudou (null = nenhuma): o visor [ ] fica verde quando dá para marcar.
signal enquadramento_mudou(criatura: Criatura)
## Uma anciã entrou (ou saiu, null) no visor longe demais para marcar: o visor pede para chegar mais perto.
signal ancia_longe_mudou(criatura: Criatura)
## Barra de marcação mudou. estado: LIVRE, MARCANDO ou MARCADA.
signal marcacao_mudou(progresso: float, estado: StringName, criatura: Criatura)
## A criatura foi marcada (MARCADA!). total = número de poderes-assinatura da espécie.
signal criatura_marcada(criatura: Criatura, total: int)
## Um poder foi registrado (REGISTRADO: [poder]).
signal poder_registrado(poder: PoderDados, registrados: int, total: int)
## Um anúncio não contou; motivo é RegrasScan.NAO_MARCADA, FORA_DA_TELA ou JA_REGISTRADO.
signal poder_ignorado(poder: PoderDados, motivo: StringName)
## Contagem para perder a marca (s restantes); -1 quando a contagem para.
signal perda_marca_mudou(restante: float)
## A marca se perdeu por distância; os poderes registrados continuam (regra 8).
signal marca_perdida(criatura: Criatura)
## O progresso foi zerado (saiu de cena, região recarregada; regra 9).
signal progresso_zerado()
## Scan concluído: a raiz transforma em Jogo.registrar_scan.
signal carta_concluida(scan: ScanDados)

const LIVRE: StringName = &"livre"
const MARCANDO: StringName = &"marcando"
const MARCADA: StringName = &"marcada"

## false = a entrada vem de passo() chamado de fora (testes e ferramentas de captura).
var usar_entrada := true
## Assistência de mira ao marcar (regra 4; ângulo e força em AjustesScan).
var assistencia := true
var ajustes: AjustesScan
var ajustes_combate: AjustesCombate
var camera: CameraOrbita
var explorador: Node3D
## Barra de marcação da criatura sendo marcada (0 a 1).
var progresso := 0.0
## Criatura sendo marcada (null sem marcação em curso).
var alvo: Criatura
## Criatura marcada (só uma por vez, regra 5).
var marcada: Criatura
## Criatura dentro do visor, no alcance e com linha de visão (dá para marcar ao mirar e segurar Escanear).
var enquadrada: Criatura
## Anciã no visor, mas longe demais para marcar (alcance_marcar_ancia): o visor pede para chegar mais perto.
var ancia_longe: Criatura

## Criatura da última carta concluída (a Região grava a anciã escaneada).
var ultima_escaneada: Criatura
var _criaturas: Array[Criatura] = []
## Dono dos poderes registrados (regra 9: o progresso é da criatura).
var _dono: Criatura
var _registrados: Array[PoderDados] = []
var _tempo_longe := 0.0
var _pendente := false
var _ultimo_estado: StringName = LIVRE
var _ultimo_progresso := -1.0


func _ready() -> void:
	process_priority = Prioridades.SCAN
	process_physics_priority = Prioridades.SCAN
	set_process(false)
	set_physics_process(false)


## Injeção pela raiz (Regiao): câmera (raio_visor), explorador, criaturas da Região e ajustes.
func configurar(p_camera: CameraOrbita, p_explorador: Node3D, criaturas: Array[Criatura], p_ajustes: AjustesScan,
		p_ajustes_combate: AjustesCombate) -> void:
	camera = p_camera
	explorador = p_explorador
	ajustes = p_ajustes
	ajustes_combate = p_ajustes_combate
	_criaturas = criaturas.duplicate()
	for c in _criaturas:
		if not c.poder_anunciado.is_connected(_ao_anunciar):
			c.poder_anunciado.connect(_ao_anunciar)
			c.saiu_de_cena.connect(_ao_sair_de_cena)
			c.tree_exiting.connect(_ao_sair_de_cena.bind(c))
	zerar()
	set_process(true)
	set_physics_process(true)


## Estado atual da barra: LIVRE, MARCANDO ou MARCADA.
func estado_marcacao() -> StringName:
	if is_instance_valid(marcada):
		return MARCADA
	return MARCANDO if progresso > 0.0 else LIVRE


## Cópia dos poderes registrados da criatura dona do progresso.
func registrados() -> Array[PoderDados]:
	return _registrados.duplicate()


## Quantos poderes já foram registrados da criatura dona do progresso.
func n_registrados() -> int:
	return _registrados.size()


## Zera todo o progresso (regra 9; TR-scan-002).
func zerar() -> void:
	progresso = 0.0
	alvo = null
	marcada = null
	_dono = null
	_registrados.clear()
	_pendente = false
	_tempo_longe = 0.0
	progresso_zerado.emit()
	_emitir_marcacao(true)


func _physics_process(delta: float) -> void:
	if not usar_entrada:
		return
	var ativo := Entrada.em(Entrada.Contexto.EXPLORACAO)
	passo(delta, ativo and Input.is_action_pressed(&"expl_mirar"),
			ativo and Input.is_action_pressed(&"expl_escanear"))


func _process(_delta: float) -> void:
	concluir_pendente()


## Um quadro da marcação e da perda da marca. Escanear só funciona mirando (A2).
func passo(delta: float, mirando: bool, escaneando: bool) -> void:
	if ajustes == null:
		return
	if mirando and escaneando and not is_instance_valid(marcada):
		_assistir(delta)
	var visto: Criatura = _melhor_no_visor()
	if visto != enquadrada:
		enquadrada = visto
		enquadramento_mudou.emit(visto)
	var candidato: Criatura = visto if mirando and escaneando else null
	var enchendo := false
	if candidato != null and candidato != marcada:
		if not is_instance_valid(alvo) or progresso <= 0.0:
			alvo = candidato
		enchendo = candidato == alvo
	progresso = RegrasScan.progresso_marcacao(progresso, delta, enchendo, ajustes)
	if enchendo and progresso >= 1.0:
		_marcar(alvo)
	elif progresso <= 0.0:
		alvo = null
	_atualizar_perda(delta)
	_emitir_marcacao(false)


## Derrota do explorador (scan-por-observacao.md, regra 9 e AC 15; R12): se a última habilidade foi registrada
## neste quadro, a conclusão tem prioridade e a carta sai; só depois o progresso se perde. A raiz da Região chama.
## Devolve true se uma carta foi concluída.
func processar_derrota() -> bool:
	var concluiu := _pendente
	concluir_pendente()
	zerar()
	return concluiu


## Conclui no fim do quadro (R11): lê estado e traços do mesmo instante e cria UMA ScanDados. A derrota chama antes
## de zerar (processar_derrota, R12).
func concluir_pendente() -> void:
	if not _pendente:
		return
	_pendente = false
	var c := _dono
	if not is_instance_valid(c) or c.especie == null:
		return
	# Estado e traços do mesmo instante (R11): período, clima e região vêm do relógio da criatura (vazios sem ele).
	var estado := c.estado_momento()
	var tracos: Array[StringName] = c.tracos_momento()
	var id := StringName(c.especie.resource_path.get_file().get_basename())
	var s := RegrasScan.criar_scan(id, c.especie, estado, tracos, ajustes, ajustes_combate)
	# Momento do scan: distingue duas cartas da mesma espécie com os mesmos números (a Pasta ordena e troca por ele).
	s.data_scan = int(Time.get_unix_time_from_system())
	ultima_escaneada = c
	marcada = null
	_dono = null
	_registrados.clear()
	_tempo_longe = 0.0
	_emitir_marcacao(true)
	carta_concluida.emit(s)


func _marcar(c: Criatura) -> void:
	if _dono != c:
		_registrados.clear()
		_dono = c
	marcada = c
	alvo = null
	progresso = 0.0
	_tempo_longe = 0.0
	criatura_marcada.emit(c, c.especie.poderes_assinatura.size())


func _atualizar_perda(delta: float) -> void:
	if not is_instance_valid(marcada):
		return
	var antes := _tempo_longe
	_tempo_longe = RegrasScan.tempo_longe(_tempo_longe, _distancia(marcada), delta, ajustes)
	if RegrasScan.perdeu_marca(_tempo_longe, ajustes):
		var c := marcada
		marcada = null
		_tempo_longe = 0.0
		perda_marca_mudou.emit(-1.0)
		marca_perdida.emit(c)
	elif _tempo_longe > 0.0:
		perda_marca_mudou.emit(ajustes.tempo_perda_marca - _tempo_longe)
	elif antes > 0.0:
		perda_marca_mudou.emit(-1.0)


## Criatura com o menor ângulo dentro do visor e do alcance; 1 raycast de linha de visão só para ela.
func _melhor_no_visor() -> Criatura:
	if camera == null or not camera.is_inside_tree():
		return null
	var r := camera.raio_visor()
	var o: Vector3 = r["origem"]
	var dir: Vector3 = r["direcao"]
	var melhor: Criatura = null
	var melhor_ang := INF
	var melhor_dist := 0.0
	# Anciã no visor e no alcance comum, mas além do alcance dela (só se deixa marcar de perto).
	var longe: Criatura = null
	var longe_ang := INF
	for c in _criaturas:
		if not is_instance_valid(c) or c.mansa or not c.is_inside_tree():
			continue
		var ang := rad_to_deg(dir.angle_to(_ponto(c) - o))
		var dist := _distancia(c)
		if ang < melhor_ang and RegrasScan.pode_marcar(true, true, dist, ang, true, ajustes, c.ancia):
			melhor = c
			melhor_ang = ang
			melhor_dist = dist
		elif c.ancia and ang < longe_ang and RegrasScan.pode_marcar(true, true, dist, ang, true, ajustes):
			longe = c
			longe_ang = ang
	var visto: Criatura = null
	if melhor and RegrasScan.pode_marcar(true, true, melhor_dist, melhor_ang, _linha_visao(o, _ponto(melhor)),
			ajustes, melhor.ancia):
		visto = melhor
	if visto != null or (longe != null and not _linha_visao(o, _ponto(longe))):
		longe = null
	if longe != ancia_longe:
		ancia_longe = longe
		ancia_longe_mudou.emit(longe)
	return visto


## Assistência de mira (regra 4, AC 11): antes de marcar, gira a câmera para a criatura mais perto do eixo da mira,
## até angulo_assist, no alcance de marcar e com linha de visão (1 raycast a mais, só enquanto segura Escanear).
func _assistir(delta: float) -> void:
	if not assistencia or camera == null or camera.ajustes == null:
		return
	var r := camera.raio_visor()
	var o: Vector3 = r["origem"]
	var dir: Vector3 = r["direcao"]
	var melhor: Criatura = null
	var melhor_ang := INF
	for c in _criaturas:
		if not is_instance_valid(c) or c.mansa or not c.is_inside_tree():
			continue
		var ang := rad_to_deg(dir.angle_to(_ponto(c) - o))
		if ang <= ajustes.angulo_assist and ang < melhor_ang \
				and _distancia(c) <= RegrasScan.alcance_marcar(c.ancia, ajustes):
			melhor = c
			melhor_ang = ang
	if melhor == null or not _linha_visao(o, _ponto(melhor)):
		return
	var giro := RegrasScan.assistencia_mira(dir, _ponto(melhor) - o, delta, ajustes)
	camera.yaw += giro.x
	camera.pitch = RegrasCamera.limitar_inclinacao(camera.pitch + giro.y, camera.ajustes.inclinacao_min,
			camera.ajustes.inclinacao_max)
	camera.rotation = Vector3(camera.pitch, camera.yaw, 0.0)


func _ao_anunciar(poder: PoderDados, c: Criatura) -> void:
	if c != marcada or not is_instance_valid(c):
		if c == alvo:
			poder_ignorado.emit(poder, RegrasScan.NAO_MARCADA)
		return
	var p := _ponto(c)
	var olho := camera.camera
	var na_tela := olho.is_position_in_frustum(p)
	var visao := na_tela and (_linha_visao(olho.global_position, p)
			or _linha_visao(explorador.global_position + Vector3.UP * ajustes.altura_mira, p))
	var motivo := RegrasScan.avaliar_poder(true, na_tela, _distancia(c), visao, _registrados.has(poder), ajustes)
	if motivo != RegrasScan.REGISTRADO:
		poder_ignorado.emit(poder, motivo)
		return
	_registrados.append(poder)
	var total := c.especie.poderes_assinatura.size()
	poder_registrado.emit(poder, _registrados.size(), total)
	if RegrasScan.completo(_registrados, c.especie.poderes_assinatura):
		_pendente = true


func _ao_sair_de_cena(c: Criatura) -> void:
	if c == marcada or c == _dono or c == alvo:
		zerar()


func _ponto(c: Criatura) -> Vector3:
	return c.global_position + Vector3.UP * ajustes.altura_mira


func _distancia(c: Criatura) -> float:
	return explorador.global_position.distance_to(_ponto(c))


func _linha_visao(de: Vector3, ate: Vector3) -> bool:
	if not explorador.is_inside_tree():
		return false
	var q := PhysicsRayQueryParameters3D.create(de, ate, Camadas.TERRENO | Camadas.OBSTACULOS)
	return explorador.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _emitir_marcacao(forcar: bool) -> void:
	var e := estado_marcacao()
	if forcar or e != _ultimo_estado or not is_equal_approx(progresso, _ultimo_progresso):
		_ultimo_estado = e
		_ultimo_progresso = progresso
		marcacao_mudou.emit(progresso, e, marcada if e == MARCADA else alvo)
