class_name Provocacao
extends Node
## Provocação com a pedra (design/gdd/provocacao-e-estimulos.md, regras 6–11 e 16; playtest do Marco A: sem ela o
## scan vira espera). Componente do Explorador; só funciona depois de configurar() (a Região injeta; no Salão fica
## desligado). Segurar Provocar (F / Y) mostra o arco e o ponto de queda; soltar arremessa; Interagir (E / X)
## enquanto segura cancela (A2). A pedra é infinita, tem recarga e nunca fere: ao cair emite um Estimulo `som`
## para as criaturas em volta, e ao acertar uma criatura emite `impacto_direto` só para ela. A reação é da IA
## (CerebroCriatura). Os números vêm de AjustesExploracao (grupo Provocação).

## A mira do arremesso apareceu ou sumiu.
signal mira_mudou(ativa: bool)
signal pedra_arremessada(alvo: Vector3)
## A pedra tocou o chão, um objeto ou uma criatura (`atingida` é null se não acertou nenhuma).
signal pedra_caiu(ponto: Vector3, atingida: Criatura)
## A pedra quicou depois do primeiro impacto (só apresentação: o "tic" e as lasquinhas). Não é estímulo.
signal pedra_quicou(ponto: Vector3)

enum Fase { PRONTO, MIRANDO, ARREMESSANDO, RECARREGANDO }

const PONTOS_ARCO := 22
const COR_ARCO := Color(1.0, 0.9, 0.45, 1.0)
const COR_ALVO_FORTE := Color(0.35, 1.0, 0.5, 1.0)

## false = a entrada vem de passo() chamado de fora (testes e ferramentas de captura).
var usar_entrada := true
var ajustes: AjustesExploracao
var camera: CameraOrbita
var explorador: Node3D
var fase: Fase = Fase.PRONTO
## Ponto de queda da mira atual (válido em MIRANDO).
var ponto_queda := Vector3.ZERO
## Criatura que a pedra faria reagir se caísse em ponto_queda agora (null se nenhuma).
var alvo_forte: Criatura
## Total de pedras arremessadas desde configurar().
var arremessos := 0

var _criaturas: Array[Criatura] = []
var _pai: Node3D
var _tempo := 0.0
var _bloqueado := false
var _raio_reacao := 0.0
var _pedras: Array[Dictionary] = []

## Normal.y a partir da qual a superfície conta como chão (a pedra assenta); abaixo disso ela quica.
const LIMIAR_CHAO := 0.6
## Quanto da velocidade sobra a cada quique.
const AMORTECIMENTO_QUIQUE := 0.35
## Depois de tantos quiques a pedra assenta onde estiver.
const MAX_QUIQUES := 4
## Giro da pedra no voo (rad/s).
const GIRO_PEDRA := 9.0
## Variações de seixo (a forma muda a cada arremesso, sem gerar malha nova toda vez).
const VARIACOES_SEIXO := 4
## Cor do seixo: base e topo (mais claro, como pedra pegando luz).
const COR_SEIXO := Color(0.33, 0.32, 0.31)
const COR_SEIXO_TOPO := Color(0.5, 0.48, 0.45)
static var _seixos: Dictionary = {}
## Malha da última pedra arremessada (teste e depuração).
var ultima_pedra: MeshInstance3D
var _arco: MultiMeshInstance3D
var _marca: MeshInstance3D
var _mat_arco: StandardMaterial3D
var _mat_marca: StandardMaterial3D


func _ready() -> void:
	process_physics_priority = Prioridades.CONTROLE
	set_physics_process(false)


## Injeção pela raiz (Regiao). pai_efeitos recebe a pedra, o arco e a poeira. limiar_reagir (AjustesCriatura) só
## serve para pintar o ponto de queda de verde quando a pedra cairia perto o bastante para a criatura reagir.
func configurar(p_camera: CameraOrbita, p_explorador: Node3D, criaturas: Array[Criatura],
		p_ajustes: AjustesExploracao, pai_efeitos: Node3D, limiar_reagir: float) -> void:
	camera = p_camera
	explorador = p_explorador
	ajustes = p_ajustes
	_criaturas = criaturas.duplicate()
	_pai = pai_efeitos
	_raio_reacao = RegrasProvocacao.distancia_limite(ajustes.intensidade_som, ajustes.raio_som, limiar_reagir)
	fase = Fase.PRONTO
	arremessos = 0
	_tempo = 0.0
	_montar_mira()
	set_physics_process(true)


## true enquanto o jogador segura Provocar com a mira aberta.
func mirando() -> bool:
	return fase == Fase.MIRANDO


## true com o arco e o ponto de queda na tela.
func mira_visivel() -> bool:
	return is_instance_valid(_arco) and _arco.visible


## Fração da recarga já cumprida (1 = pronta para arremessar).
func recarga_fracao() -> float:
	if ajustes == null:
		return 1.0
	var total: float = ajustes.pausa_arremesso + ajustes.recarga_arremesso
	match fase:
		Fase.ARREMESSANDO:
			return clampf((ajustes.pausa_arremesso - _tempo) / total, 0.0, 1.0)
		Fase.RECARREGANDO:
			return clampf((total - _tempo) / total, 0.0, 1.0)
	return 1.0


func _physics_process(delta: float) -> void:
	if usar_entrada:
		var ativo: bool = Entrada.em(Entrada.Contexto.EXPLORACAO)
		passo(delta, ativo and Input.is_action_pressed(&"expl_provocar"),
				ativo and Input.is_action_just_pressed(&"expl_interagir"))
	avancar_pedras(delta)


## Um quadro da máquina do arremesso: Pronto → Mirando → Arremessando → Recarregando (States and Transitions).
func passo(delta: float, segurando: bool, cancelar: bool) -> void:
	if ajustes == null:
		return
	match fase:
		Fase.PRONTO:
			if not segurando:
				_bloqueado = false
			elif not _bloqueado:
				fase = Fase.MIRANDO
				_atualizar_mira()
				mira_mudou.emit(true)
		Fase.MIRANDO:
			if cancelar:
				# A2: cancela a mira; só volta a mirar depois de soltar o botão.
				_bloqueado = true
				_esconder_mira()
				fase = Fase.PRONTO
			elif segurando:
				_atualizar_mira()
			else:
				_esconder_mira()
				fase = Fase.PRONTO
				arremessar_para(ponto_queda)
		Fase.ARREMESSANDO:
			_tempo -= delta
			if _tempo <= 0.0:
				fase = Fase.RECARREGANDO
				_tempo = ajustes.recarga_arremesso
		Fase.RECARREGANDO:
			_tempo -= delta
			if _tempo <= 0.0:
				fase = Fase.PRONTO


## Arremessa a pedra para `alvo` (preso ao alcance). Devolve false durante o arremesso ou a recarga (regra 8).
func arremessar_para(alvo: Vector3) -> bool:
	if ajustes == null or fase == Fase.ARREMESSANDO or fase == Fase.RECARREGANDO:
		return false
	if fase == Fase.MIRANDO:
		_esconder_mira()
	var mao: Vector3 = _mao()
	var destino: Vector3 = RegrasProvocacao.limitar_alvo(mao, alvo, ajustes.alcance_arremesso)
	var v0: float = RegrasProvocacao.velocidade_inicial(ajustes.gravidade_pedra, ajustes.alcance_arremesso)
	var vel: Vector3 = RegrasProvocacao.velocidade_lancamento(mao, destino, v0, ajustes.gravidade_pedra)
	# Pedra de verdade (pedido de 2026-12-20: a esfera clara parecia bola de neve): seixo facetado, cinza com o
	# topo mais claro, contorno do cenário, e girando no voo.
	var no := MeshInstance3D.new()
	no.mesh = _malha_seixo(arremessos, ajustes.raio_pedra)
	no.material_override = FormasCenario.material(true, 0.0)
	no.top_level = true
	_pai.add_child(no)
	ultima_pedra = no
	no.global_position = mao
	# Eixo do giro: de lado em relação ao voo (a pedra rola para a frente), variando um pouco a cada arremesso; sem RNG
	# global (determinismo, ADR-0005).
	var lado := Vector3(vel.z, 0.0, -vel.x).normalized()
	if lado == Vector3.ZERO:
		lado = Vector3.RIGHT
	var eixo := lado.rotated(Vector3.UP, 0.4 * sin(float(arremessos) * 2.3)).normalized()
	_pedras.append({"no": no, "pos": mao, "vel": vel, "origem": explorador.global_position, "vida": 6.0,
		"eixo": eixo})
	fase = Fase.ARREMESSANDO
	_tempo = ajustes.pausa_arremesso
	arremessos += 1
	# Regra 9: o explorador para durante a animação do arremesso.
	if explorador.has_method(&"travar"):
		explorador.call(&"travar", ajustes.pausa_arremesso)
	pedra_arremessada.emit(destino)
	return true


## Avança as pedras em voo (balística + 1 raycast por pedra por quadro) e resolve o impacto. O primeiro toque
## (criatura, parede ou chão) gera o estímulo (regra 10). Se o toque não foi num chão (criatura ou superfície em pé),
## a pedra quica e continua caindo até assentar num chão (playtest 2026-12-12: "a pedra fica presa no ar").
func avancar_pedras(delta: float) -> void:
	if _pedras.is_empty() or not explorador.is_inside_tree():
		return
	var espaco: PhysicsDirectSpaceState3D = explorador.get_world_3d().direct_space_state
	for i: int in range(_pedras.size() - 1, -1, -1):
		var p: Dictionary = _pedras[i]
		var no: MeshInstance3D = p["no"] as MeshInstance3D
		var pos: Vector3 = p["pos"]
		var vel: Vector3 = p["vel"]
		vel.y -= ajustes.gravidade_pedra * delta
		var nova: Vector3 = pos + vel * delta
		var quiques: int = int(p.get("quiques", 0))
		# Depois do primeiro toque a pedra não acerta mais criaturas (só cai até o chão).
		var mascara: int = Camadas.TERRENO | Camadas.OBSTACULOS
		if quiques == 0:
			mascara |= Camadas.CRIATURAS
		var q := PhysicsRayQueryParameters3D.create(pos, nova, mascara)
		var hit: Dictionary = espaco.intersect_ray(q)
		var vida: float = float(p["vida"]) - delta
		if not hit.is_empty():
			var ponto: Vector3 = hit["position"]
			var normal: Vector3 = hit["normal"]
			var criatura := hit["collider"] as Criatura
			if quiques == 0:
				_impacto(ponto, criatura, p["origem"])
			else:
				pedra_quicou.emit(ponto)
			var chao: bool = criatura == null and normal.y >= LIMIAR_CHAO
			if chao or quiques >= MAX_QUIQUES:
				_pedras.remove_at(i)
				if is_instance_valid(no):
					no.global_position = ponto + normal * ajustes.raio_pedra
					var tw: Tween = no.create_tween()
					tw.tween_interval(ajustes.tempo_pedra_no_chao)
					tw.tween_property(no, "scale", Vector3.ONE * 0.05, 0.35).set_ease(Tween.EASE_IN)
					tw.tween_callback(no.queue_free)
				continue
			# Quica: reflete na superfície, perde força e se afasta um pouco dela para não grudar.
			if criatura != null:
				normal = Vector3(pos.x - ponto.x, 0.0, pos.z - ponto.z).normalized()
				if normal == Vector3.ZERO:
					normal = -Vector3(vel.x, 0.0, vel.z).normalized()
			p["vel"] = vel.bounce(normal) * AMORTECIMENTO_QUIQUE
			p["pos"] = ponto + normal * (ajustes.raio_pedra + 0.02)
			p["quiques"] = quiques + 1
			p["vida"] = vida
			if is_instance_valid(no):
				no.global_position = p["pos"]
		elif vida <= 0.0:
			_pedras.remove_at(i)
			if is_instance_valid(no):
				no.queue_free()
		else:
			p["pos"] = nova
			p["vel"] = vel
			p["vida"] = vida
			if is_instance_valid(no):
				no.global_position = nova
				no.rotate(p["eixo"], GIRO_PEDRA * delta)


## Quantas pedras ainda estão no ar (voando ou quicando).
func pedras_no_ar() -> int:
	return _pedras.size()


## Regra 10: acertou uma criatura → impacto_direto nela (origem = onde o explorador estava) e um som fraco em
## volta; senão um som no ponto. Nunca causa dano (regra 14).
func _impacto(ponto: Vector3, atingida: Criatura, origem: Vector3) -> void:
	for c: Criatura in _criaturas:
		if not is_instance_valid(c) or not c.is_inside_tree():
			continue
		if c == atingida:
			c.receber_estimulo(Estimulo.criar(Estimulo.IMPACTO_DIRETO, ponto, ajustes.intensidade_impacto, 0.0,
					true, origem))
		else:
			var i: float = ajustes.intensidade_som_impacto if atingida != null else ajustes.intensidade_som
			c.receber_estimulo(Estimulo.criar(Estimulo.SOM, ponto, i, ajustes.raio_som))
	_poeira(ponto)
	pedra_caiu.emit(ponto, atingida)


## Ponto de onde a pedra sai (mão do explorador).
func _mao() -> Vector3:
	return explorador.global_position + Vector3.UP * ajustes.altura_arremesso


## Ponto de queda: onde o raio do visor toca o mundo, preso ao alcance no plano (cai no chão sob o limite).
func _ponto_mira() -> Vector3:
	var r: Dictionary = camera.raio_visor()
	var o: Vector3 = r["origem"]
	var dir: Vector3 = r["direcao"]
	var mao: Vector3 = _mao()
	var espaco: PhysicsDirectSpaceState3D = explorador.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(o, o + dir * ajustes.alcance_mira_pedra,
			Camadas.TERRENO | Camadas.OBSTACULOS | Camadas.CRIATURAS)
	var hit: Dictionary = espaco.intersect_ray(q)
	var alvo: Vector3 = o + dir * ajustes.alcance_arremesso
	if not hit.is_empty():
		alvo = hit["position"]
	var limitado: Vector3 = RegrasProvocacao.limitar_alvo(mao, alvo, ajustes.alcance_arremesso)
	if hit.is_empty() or not limitado.is_equal_approx(alvo):
		var q2 := PhysicsRayQueryParameters3D.create(Vector3(limitado.x, mao.y + 12.0, limitado.z),
				Vector3(limitado.x, mao.y - 40.0, limitado.z), Camadas.TERRENO | Camadas.OBSTACULOS)
		var chao: Dictionary = espaco.intersect_ray(q2)
		if not chao.is_empty():
			limitado = chao["position"]
	return limitado


func _atualizar_mira() -> void:
	if camera == null or not explorador.is_inside_tree():
		return
	ponto_queda = _ponto_mira()
	alvo_forte = null
	var melhor: float = INF
	for c: Criatura in _criaturas:
		if not is_instance_valid(c) or not c.is_inside_tree():
			continue
		var d: float = (c.global_position + Vector3.UP * 0.7).distance_to(ponto_queda)
		if d <= maxf(_raio_reacao, 1.0) and d < melhor:
			melhor = d
			alvo_forte = c
	var cor: Color = COR_ALVO_FORTE if alvo_forte != null else COR_ARCO
	_mat_arco.albedo_color = cor
	_mat_marca.albedo_color = Color(cor, 0.75)
	var mao: Vector3 = _mao()
	var v0: float = RegrasProvocacao.velocidade_inicial(ajustes.gravidade_pedra, ajustes.alcance_arremesso)
	var vel: Vector3 = RegrasProvocacao.velocidade_lancamento(mao, ponto_queda, v0, ajustes.gravidade_pedra)
	var total: float = maxf(0.05, RegrasProvocacao.tempo_voo(mao, ponto_queda, vel))
	var mm: MultiMesh = _arco.multimesh
	for i: int in PONTOS_ARCO:
		var t: float = total * float(i + 1) / float(PONTOS_ARCO)
		var p: Vector3 = RegrasProvocacao.ponto_trajetoria(mao, vel, ajustes.gravidade_pedra, t)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	_arco.visible = true
	_marca.global_position = ponto_queda + Vector3.UP * 0.05
	_marca.visible = true


func _esconder_mira() -> void:
	if _arco:
		_arco.visible = false
		_marca.visible = false
	alvo_forte = null
	mira_mudou.emit(false)


func _montar_mira() -> void:
	if is_instance_valid(_arco):
		_arco.queue_free()
	if is_instance_valid(_marca):
		_marca.queue_free()
	_mat_arco = StandardMaterial3D.new()
	_mat_arco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_arco.albedo_color = COR_ARCO
	var bolinha := SphereMesh.new()
	bolinha.radius = 0.08
	bolinha.height = 0.16
	bolinha.radial_segments = 8
	bolinha.rings = 4
	bolinha.material = _mat_arco
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bolinha
	mm.instance_count = PONTOS_ARCO
	_arco = MultiMeshInstance3D.new()
	_arco.multimesh = mm
	_arco.top_level = true
	_arco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arco.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 150, 400))
	_arco.visible = false
	_pai.add_child(_arco)
	_arco.global_transform = Transform3D.IDENTITY
	_mat_marca = StandardMaterial3D.new()
	_mat_marca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_marca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_marca.albedo_color = Color(COR_ARCO, 0.75)
	_mat_marca.no_depth_test = true
	var disco := CylinderMesh.new()
	disco.top_radius = 0.7
	disco.bottom_radius = 0.7
	disco.height = 0.05
	disco.material = _mat_marca
	_marca = MeshInstance3D.new()
	_marca.mesh = disco
	_marca.top_level = true
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marca.visible = false
	_pai.add_child(_marca)


## Seixo facetado de baixo polígono (ConstrutorMalha), achatado e amassado; `n` escolhe uma das variações.
static func _malha_seixo(n: int, raio: float) -> ArrayMesh:
	var chave := "%d|%.3f" % [n % VARIACOES_SEIXO, raio]
	if not _seixos.has(chave):
		var g := RandomNumberGenerator.new()
		g.seed = 7919 + n % VARIACOES_SEIXO
		var c := ConstrutorMalha.new()
		var raios := Vector3(raio * g.randf_range(1.1, 1.3), raio * g.randf_range(0.7, 0.85), raio * g.randf_range(0.9, 1.05))
		c.esfera(ConstrutorMalha.t(Vector3.ZERO), raios, COR_SEIXO, 6, 4, 0.28, g, true, COR_SEIXO_TOPO)
		_seixos[chave] = c.malha()
	return _seixos[chave]


## Poeira de terra no ponto de queda: um disco baixo, marrom, que abre e some (não uma bola clara, que lia como
## neve se desmanchando).
func _poeira(ponto: Vector3) -> void:
	if not is_instance_valid(_pai) or not _pai.is_inside_tree():
		return
	var no := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.3
	esfera.height = 0.6
	no.mesh = esfera
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.55, 0.47, 0.37, 0.45)
	no.material_override = mat
	no.top_level = true
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pai.add_child(no)
	no.global_position = ponto
	no.scale = Vector3(0.6, 0.25, 0.6)
	var tw: Tween = no.create_tween()
	tw.set_parallel(true)
	tw.tween_property(no, "scale", Vector3(1.8, 0.5, 1.8), 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(no.queue_free)
