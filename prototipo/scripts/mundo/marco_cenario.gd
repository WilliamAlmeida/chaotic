class_name MarcoCenario
extends Node3D
## Marco de cenário (segredos de Teralume, design/conteudo/mundo-de-teralume.md): pedestal com a carta de Cenário
## flutuando e brilhando, visível de longe ("ver o prêmio antes de alcançar"). Escanear o marco (mirar e segurar
## Escanear, como numa criatura) por `tempo_scan` s põe a carta no Acervo (Jogo.ganhar_local). Já ganha, a carta
## some e o pedestal fica apagado. Lê o Explorador e a câmera da Regiao ancestral.

signal escaneado(local: LocalDados)

## Distância (m) até onde o nome aparece.
const ROTULO_ALCANCE := 14.0

## Carta de Cenário que o marco dá.
@export var local: LocalDados
## Segundos de scan contínuo para ganhar a carta.
@export var tempo_scan := 1.4
## Distância máxima (m) e ângulo máximo (graus) entre o raio do visor e o marco.
@export var alcance := 16.0
@export var angulo_visor := 7.0
## Quanto (m) o explorador pode estar abaixo do pé do marco para escanear; 0 = sem limite. Para o marco no alto de um
## puzzle: a carta se vê de baixo, mas só se escaneia de cima.
@export var desnivel_max := 0.0
## false = não lê Input (testes chamam passo()).
var usar_entrada := true
## Progresso do scan (0..1).
var progresso := 0.0

var _regiao: Regiao
var _carta: MeshInstance3D
var _brilho: OmniLight3D
var _rotulo: Label3D
var _relogio := 0.0
var _mat_pedra: StandardMaterial3D


## true se a carta já está na coleção.
func ganho() -> bool:
	return local != null and Jogo.estado != null and Jogo.estado.colecao.locais.has(StringName(local.id))


## Centro da carta (para mirar).
func centro() -> Vector3:
	return global_position + Vector3.UP * 1.9


func _ready() -> void:
	_montar()
	var n: Node = get_parent()
	while n != null and not (n is Regiao):
		n = n.get_parent()
	_regiao = n as Regiao
	_atualizar_visual()


func _physics_process(delta: float) -> void:
	_relogio += delta
	if _carta != null and _carta.visible:
		_carta.position.y = 1.9 + sin(_relogio * 1.6) * 0.08
		_carta.rotation.y = _relogio * 0.7
	if not usar_entrada or _regiao == null or ganho():
		return
	var mirando := _regiao.explorador != null and _regiao.explorador.mirando
	var tentando := mirando and Input.is_action_pressed(&"expl_escanear") \
			and Entrada.em(Entrada.Contexto.EXPLORACAO) and no_visor()
	var na_altura := altura_serve(_regiao.explorador.global_position.y)
	passo(delta, tentando and na_altura)
	var avisar := tentando and not na_altura
	# O aviso aparece de qualquer distância de scan; o nome, só de perto.
	_rotulo.visibility_range_end = 0.0 if avisar else ROTULO_ALCANCE
	if avisar:
		_rotulo.text = "%s\nSuba até a carta para escanear" % _titulo()


## true se um explorador com os pés na altura `y` (global) pode escanear o marco (desnivel_max).
func altura_serve(y: float) -> bool:
	return desnivel_max <= 0.0 or global_position.y - y <= desnivel_max


## Avança o scan: enchendo enquanto `escaneando`, esvaziando rápido fora dele. Concluído, ganha a carta.
func passo(delta: float, escaneando: bool) -> void:
	if ganho():
		return
	if escaneando:
		progresso = minf(1.0, progresso + delta / tempo_scan)
	else:
		progresso = maxf(0.0, progresso - delta * 2.0)
	_rotulo.text = "%s\n%s" % [_titulo(), "ESCANEANDO %d%%" % roundi(progresso * 100.0) if progresso > 0.0
			else "Marco de cenário"]
	if progresso >= 1.0:
		_concluir()


## true se o marco está no visor da câmera, perto e sem nada no meio.
func no_visor() -> bool:
	if _regiao == null or _regiao.camera == null or _regiao.explorador == null:
		return false
	var c := centro()
	if _regiao.explorador.global_position.distance_to(c) > alcance:
		return false
	var r: Dictionary = _regiao.camera.raio_visor()
	var o: Vector3 = r["origem"]
	var dir: Vector3 = r["direcao"]
	if rad_to_deg(dir.angle_to(c - o)) > angulo_visor:
		return false
	var q := PhysicsRayQueryParameters3D.create(o, c, Camadas.TERRENO | Camadas.OBSTACULOS)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(c) < 1.2


func _concluir() -> void:
	if not Jogo.ganhar_local(StringName(local.id)):
		return
	escaneado.emit(local)
	if _regiao != null and _regiao.hud_exploracao != null:
		_regiao.hud_exploracao.mostrar_aviso("CARTA DE CENÁRIO NOVA: %s" % local.nome, Tema.OURO_CLARO, 40,
				Vector2(0.5, 0.32), 3.5)
	var tw := create_tween()
	tw.tween_property(_carta, "scale", Vector3.ONE * 1.6, 0.25)
	tw.tween_property(_carta, "scale", Vector3.ZERO, 0.35)
	tw.tween_callback(_atualizar_visual)


func _titulo() -> String:
	return local.nome if local != null else "?"


func _atualizar_visual() -> void:
	var tem := not ganho()
	_carta.visible = tem
	_brilho.visible = tem
	_carta.scale = Vector3.ONE
	_rotulo.text = "%s\nMarco de cenário" % _titulo() if tem else "%s\n(no Acervo)" % _titulo()
	_rotulo.modulate = Color(1, 0.92, 0.7) if tem else Color(0.7, 0.7, 0.7, 0.7)
	_mat_pedra.emission_enabled = tem


func _montar() -> void:
	_mat_pedra = StandardMaterial3D.new()
	_mat_pedra.albedo_color = Color(0.62, 0.6, 0.54)
	_mat_pedra.emission = Color(1.0, 0.75, 0.3)
	_mat_pedra.emission_energy_multiplier = 0.25
	var base := CylinderMesh.new()
	base.top_radius = 0.55
	base.bottom_radius = 0.75
	base.height = 1.0
	base.radial_segments = 8
	base.material = _mat_pedra
	var mb := MeshInstance3D.new()
	mb.mesh = base
	mb.position.y = 0.5
	add_child(mb)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Camadas.OBSTACULOS
	corpo.collision_mask = 0
	var forma := CylinderShape3D.new()
	forma.radius = 0.7
	forma.height = 1.0
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position.y = 0.5
	corpo.add_child(cs)
	add_child(corpo)
	# A carta: moldura dourada com a cor do céu da carta na frente, girando devagar.
	_carta = MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.9, 1.26, 0.05)
	var mc := StandardMaterial3D.new()
	mc.albedo_color = local.cor_ceu_topo if local != null else Color(0.4, 0.5, 0.7)
	mc.emission_enabled = true
	mc.emission = Color(1.0, 0.85, 0.5)
	mc.emission_energy_multiplier = 0.6
	caixa.material = mc
	_carta.mesh = caixa
	_carta.position.y = 1.9
	add_child(_carta)
	var moldura := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(1.0, 1.36, 0.04)
	var mo := StandardMaterial3D.new()
	mo.albedo_color = Tema.OURO
	mo.emission_enabled = true
	mo.emission = Tema.OURO
	mo.emission_energy_multiplier = 1.2
	mm.material = mo
	moldura.mesh = mm
	_carta.add_child(moldura)
	_brilho = OmniLight3D.new()
	_brilho.light_color = Color(1.0, 0.82, 0.45)
	_brilho.light_energy = 1.6
	_brilho.omni_range = 5.0
	_brilho.position.y = 1.8
	add_child(_brilho)
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.font_size = 40
	_rotulo.outline_size = 10
	_rotulo.pixel_size = 0.008
	_rotulo.position.y = 3.3
	# O nome só aparece perto (de longe, a carta brilhando já chama; o texto não briga com a marca do bloqueio).
	_rotulo.visibility_range_end = ROTULO_ALCANCE
	add_child(_rotulo)
