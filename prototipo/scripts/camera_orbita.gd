class_name CameraOrbita
extends Node3D
## Câmera em 3ª pessoa (cena camera_orbita.tscn; camera-terceira-pessoa.md).
## Modos (regra 6): Explorar e Mirar no mundo; Luta mantém o comportamento do protótipo ("travada" enquadra o
## oponente; destravada, o mouse e o analógico direito giram livre). No mundo, só a camada `terreno` empurra a câmera e os obstáculos
## do grupo `fino` ficam semitransparentes (regra 7). Visor do scanner: regra 9.
## Move-se em _process (sem interpolação de física própria) seguindo a posição interpolada do alvo, que anda no
## passo de física (ADR-0007): fica lisa em 120/144 Hz.

enum Modo { EXPLORAR, MIRAR, LUTA }

const GRUPO_FINO: StringName = &"fino"
## Quantos obstáculos finos um mesmo raio atravessa no máximo por quadro.
const MAX_FINOS_POR_RAIO: int = 4

## Enquadramento do modo Luta (substitui os campos *_luta de AjustesExploracao, que o modo Luta não lê mais).
## A órbita fica alta (inclinação) e a lente é erguida por `inclinacao_olhar_luta`: o fundo ganha tela sem
## achatar os círculos de aviso no chão. Valores medidos em 720p com a HUD (barras ~110 px em cima, cartas
## ~190 px embaixo); a conta está em production/qa/evidence/arena-v3-*.
@export_group("Luta")
## Distância da lente ao pivô (m).
@export var distancia_luta: float = 8.5
## Deslocamento lateral da lente (m): o jogador fica um pouco à esquerda do centro.
@export var lateral_luta: float = 0.8
## Campo de visão vertical (graus).
@export var fov_luta: float = 74.0
## Inclinação da órbita (rad, negativa = olhando para baixo): define a altura da lente.
@export var pitch_luta: float = -0.30
## Quanto a lente olha para cima da linha da órbita (rad): mostra mais horizonte sem baixar a lente.
@export var inclinacao_olhar_luta: float = 0.13
## Altura do pivô sobre o chão, vezes a escala do lutador (m).
@export var altura_pivo_luta: float = 1.0

## Valores de câmera (Dados.ajustes(&"exploracao")).
var ajustes: AjustesExploracao
var modo: Modo = Modo.LUTA
## Graus somados ao FOV (só apresentação): em Explorar/Mirar o JuiceScan fecha a lente ao marcar e dá socos; na Luta
## a Batalha dá o soco do crítico. 0 = nada.
var fov_extra := 0.0
## Quem a câmera segue (Lutador ou Explorador; lê `escala` se existir).
var alvo: Node3D
## Oponente enquadrado pela trava da luta.
var foco: Lutador
var pitch := -0.32
var yaw := 0.0
var travada := true

var _zona_morta := 0.35
var _altura_pivo := 1.6
var _distancia_modo := 7.5
var _lateral := 0.8
var _distancia := 7.5
var _distancia_livre := INF
var _retornando := false
var _consulta := PhysicsShapeQueryParameters3D.new()
var _esfera := SphereShape3D.new()
var _finos: Array[GeometryInstance3D] = []
var _alvo_transparente := false
## MeshInstance3D esmaecido -> material_override original (para restaurar).
var _materiais_originais: Dictionary = {}

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	ajustes = Dados.ajustes(&"exploracao") as AjustesExploracao
	var aj_entrada := Dados.ajustes(&"entrada") as AjustesEntrada
	if aj_entrada:
		_zona_morta = aj_entrada.zona_morta
	_consulta.shape = _esfera
	_consulta.collision_mask = Camadas.TERRENO


## Modo Luta: segue `seguir` e começa travada em `enquadrar` (comportamento do protótipo).
func iniciar(seguir: Node3D, enquadrar: Lutador) -> void:
	alvo = seguir
	foco = enquadrar
	modo = Modo.LUTA
	travada = true
	pitch = pitch_luta
	_altura_pivo = altura_pivo_luta
	_lateral = lateral_luta
	_distancia_modo = distancia_luta
	_distancia = _distancia_modo
	camera.position = Vector3(_lateral, 0, _distancia)
	camera.rotation = Vector3(inclinacao_olhar_luta, 0, 0)
	camera.fov = fov_luta
	global_position = _destino(alvo.global_position)
	var d := foco.global_position - alvo.global_position
	yaw = atan2(-d.x, -d.z)
	rotation = Vector3(pitch, yaw, 0)
	camera.make_current()


## Modo Explorar: segue `seguir`, livre, com o giro inicial dado (início de cena; reposiciona sem suavizar).
func iniciar_exploracao(seguir: Node3D, yaw_inicial: float) -> void:
	alvo = seguir
	foco = null
	modo = Modo.EXPLORAR
	travada = false
	pitch = ajustes.pitch_explorar
	_altura_pivo = ajustes.altura_pivo
	camera.rotation = Vector3.ZERO
	yaw = yaw_inicial
	_lateral = ajustes.lateral_explorar * Preferencias.lado_mira()
	_distancia_modo = ajustes.distancia_explorar
	_distancia = _distancia_modo
	_retornando = false
	camera.fov = ajustes.fov_explorar
	global_position = _destino(seguir.global_position)
	rotation = Vector3(pitch, yaw, 0)
	camera.position = _posicao_lente()
	camera.make_current()


## Troca entre Explorar e Mirar (a Luta não troca de modo por aqui).
func definir_modo(m: Modo) -> void:
	if modo == Modo.LUTA or m == Modo.LUTA:
		return
	modo = m


## Para de seguir (fim da luta) e devolve ao normal os obstáculos que estavam semitransparentes.
func encerrar() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	for g in _finos:
		if is_instance_valid(g):
			_restaurar(g)
	_finos.clear()


## Distância atual da lente ao pivô (m).
func distancia_atual() -> float:
	return _distancia


## Ponto do visor do scanner na viewport (regra 9).
func ponto_visor() -> Vector2:
	return RegrasCamera.ponto_visor(get_viewport().get_visible_rect().size, ajustes.visor_y)


## Raio do scanner: sai da câmera passando pelo visor. {"origem": Vector3, "direcao": Vector3}.
func raio_visor() -> Dictionary:
	var p := ponto_visor()
	return {"origem": camera.project_ray_origin(p), "direcao": camera.project_ray_normal(p)}


## Frente da câmera no plano do chão (movimento relativo à câmera).
func frente_plana() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


func _unhandled_input(event: InputEvent) -> void:
	var movimento := event as InputEventMouseMotion
	if movimento and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar_por_mouse(movimento.relative)
	if modo == Modo.LUTA and event.is_action_pressed(&"travar_camera"):
		travada = not travada


## Gira a câmera pelo movimento do mouse (pixels). A sensibilidade e o eixo Y são preferências do jogador (Opções);
## o valor dos ajustes é a base.
func girar_por_mouse(relativo: Vector2) -> void:
	var sens := ajustes.sensibilidade_mouse * Preferencias.sensibilidade_mouse()
	pitch = RegrasCamera.limitar_inclinacao(pitch - relativo.y * sens * Preferencias.sinal_eixo_y(),
			ajustes.inclinacao_min, ajustes.inclinacao_max)
	if not travada:
		yaw -= relativo.x * sens


func _process(delta: float) -> void:
	if not is_instance_valid(alvo):
		return
	var pos_alvo := alvo.get_global_transform_interpolated().origin
	global_position = global_position.lerp(_destino(pos_alvo), 1.0 - exp(-ajustes.k_seguir * delta))
	if modo == Modo.LUTA:
		_alinhar_trava(pos_alvo, delta)
		# Destravada, o analógico direito gira a câmera como o mouse (playtest 2026-12-19: antes só o mouse girava).
		if not travada and Entrada.em(Entrada.Contexto.REDE):
			girar_por_analogico(delta)
	elif Entrada.em(Entrada.Contexto.EXPLORACAO):
		girar_por_analogico(delta)
	rotation = Vector3(pitch, yaw, 0)
	if modo != Modo.LUTA:
		_enquadrar(delta)
	else:
		camera.fov = fov_luta + fov_extra
		_atualizar_obstrucoes_luta()


func _destino(pos: Vector3) -> Vector3:
	var escala: Variant = alvo.get(&"escala") if is_instance_valid(alvo) else null
	var e: float = float(escala) if escala != null else 1.0
	return pos + Vector3(0, _altura_pivo * e, 0)


func _alinhar_trava(pos_alvo: Vector3, delta: float) -> void:
	if travada and is_instance_valid(foco) and foco.vivo():
		var d := foco.get_global_transform_interpolated().origin - pos_alvo
		d.y = 0.0
		if d.length() > 1.0:
			yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-ajustes.k_trava * delta))


## Gira a câmera pelo analógico direito (ações camera_*) durante `delta` s. Quem chama confere o contexto.
func girar_por_analogico(delta: float) -> void:
	var eixo := Input.get_vector(&"camera_esq", &"camera_dir", &"camera_cima", &"camera_baixo", 0.0)
	var giro_max := ajustes.giro_analogico_max * Preferencias.sensibilidade_analogico()
	yaw -= RegrasCamera.giro_analogico(eixo.x, giro_max, _zona_morta) * delta
	pitch = RegrasCamera.limitar_inclinacao(
			pitch - RegrasCamera.giro_analogico(eixo.y, giro_max, _zona_morta) * delta * Preferencias.sinal_eixo_y(),
			ajustes.inclinacao_min, ajustes.inclinacao_max)


## Explorar/Mirar: transição suave de modo, colisão com o terreno e transparência dos finos.
func _enquadrar(delta: float) -> void:
	var mirar := modo == Modo.MIRAR
	var k := ajustes.k_modo
	_distancia_modo = RegrasCamera.suavizar(_distancia_modo,
			ajustes.distancia_mirar if mirar else ajustes.distancia_explorar, k, delta)
	# O lado (ombro direito ou esquerdo) é preferência do jogador (Pausa); trocar desliza a lente.
	var lateral_alvo: float = (ajustes.lateral_mirar if mirar else ajustes.lateral_explorar) * Preferencias.lado_mira()
	_lateral = RegrasCamera.suavizar(_lateral, lateral_alvo, k, delta)
	camera.fov = RegrasCamera.suavizar(camera.fov,
			(ajustes.fov_mirar if mirar else ajustes.fov_explorar) + fov_extra, k, delta)

	_distancia_livre = _medir_distancia_livre()
	var efetiva := RegrasCamera.distancia_efetiva(_distancia_livre, ajustes.margem_colisao,
			ajustes.distancia_min, _distancia_modo)
	var obstruida := _distancia_livre - ajustes.margem_colisao < _distancia_modo
	if efetiva < _distancia:
		# Encurtar é imediato: nunca mostra o outro lado da parede.
		_distancia = efetiva
		_retornando = obstruida
	elif _retornando:
		# Voltar é suave (k_retorno), sem "soco" de zoom.
		_distancia = RegrasCamera.suavizar(_distancia, efetiva, ajustes.k_retorno, delta)
		if efetiva - _distancia < 0.01:
			_retornando = false
	else:
		_distancia = efetiva
	camera.position = _posicao_lente()
	_atualizar_finos()
	_definir_alvo_transparente(_distancia_livre - ajustes.margem_colisao < ajustes.distancia_min)


## Direção da lente (atrás e ao lado do pivô; o lado vem de Preferencias.lado_mira) vezes a distância atual: a lente fica a `_distancia` do pivô.
func _posicao_lente() -> Vector3:
	return Vector3(_lateral, 0, _distancia_modo).normalized() * _distancia


## Distância livre do pivô até o primeiro colisor da camada `terreno` (esfera de raio_colisao).
func _medir_distancia_livre() -> float:
	var espaco := get_world_3d().direct_space_state
	var origem := global_position
	var fim := global_transform * (Vector3(_lateral, 0, _distancia_modo).normalized() * _distancia_modo)
	_esfera.radius = ajustes.raio_colisao
	_consulta.transform = Transform3D(Basis.IDENTITY, origem)
	_consulta.motion = fim - origem
	var r: PackedFloat32Array = espaco.cast_motion(_consulta)
	if r.is_empty() or r[0] >= 1.0:
		return INF  # nada no caminho: sem margem, a lente fica na distância do modo
	return r[0] * _distancia_modo


## Obstáculos do grupo `fino` entre o pivô e a lente ficam semitransparentes; os que saíram voltam ao normal.
func _atualizar_finos() -> void:
	var novos: Array[GeometryInstance3D] = []
	var espaco := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position, camera.global_position, Camadas.FINO)
	var excluir: Array[RID] = []
	for i in MAX_FINOS_POR_RAIO:
		var hit := espaco.intersect_ray(q)
		if hit.is_empty():
			break
		excluir.append(hit["rid"])
		q.exclude = excluir
		var no_fino := _ancestral_fino(hit["collider"] as Node)
		if no_fino:
			for g in no_fino.find_children("*", "GeometryInstance3D", true, false):
				novos.append(g as GeometryInstance3D)
	for g in _finos:
		if is_instance_valid(g) and not novos.has(g):
			_restaurar(g)
	for g in novos:
		_esmaecer(g)
	_finos = novos


## Luta: obstáculos da arena entre o lutador e a lente ficam semitransparentes, para os pilares não
## taparem a ação (camera-terceira-pessoa.md: obstáculos transparentes; achado do playtest de 2026-11-21).
func _atualizar_obstrucoes_luta() -> void:
	var novos: Array[GeometryInstance3D] = []
	var espaco := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position, camera.global_position)
	var excluir: Array[RID] = []
	for i in MAX_FINOS_POR_RAIO:
		q.exclude = excluir
		var hit := espaco.intersect_ray(q)
		if hit.is_empty():
			break
		excluir.append(hit["rid"])
		var colisor := hit["collider"] as Node
		# Lutadores e o chão (normal para cima) não esmaecem.
		if colisor == null or colisor is CharacterBody3D or (hit["normal"] as Vector3).y > 0.7:
			continue
		for g in colisor.find_children("*", "GeometryInstance3D", true, false):
			novos.append(g as GeometryInstance3D)
	for g in _finos:
		if is_instance_valid(g) and not novos.has(g):
			_restaurar(g)
	for g in novos:
		_esmaecer(g)
	_finos = novos


## Semitransparência por material com alfa: GeometryInstance3D.transparency não aparece no renderer
## Compatibility (visto na captura da story exploracao-e-scan/001).
func _esmaecer(g: GeometryInstance3D) -> void:
	var m := g as MeshInstance3D
	if m == null:
		g.transparency = 1.0 - ajustes.opacidade_fino
		return
	if _materiais_originais.has(m):
		return
	_materiais_originais[m] = m.material_override
	var base: Material = m.material_override
	if base == null and m.mesh and m.mesh.get_surface_count() > 0:
		base = m.mesh.surface_get_material(0)
	var mat: StandardMaterial3D = (base.duplicate() as StandardMaterial3D) if base is StandardMaterial3D 			else StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = ajustes.opacidade_fino
	m.material_override = mat


func _restaurar(g: GeometryInstance3D) -> void:
	g.transparency = 0.0
	var m := g as MeshInstance3D
	if m and _materiais_originais.has(m):
		m.material_override = _materiais_originais[m]
		_materiais_originais.erase(m)


func _ancestral_fino(n: Node) -> Node:
	while n and n != self:
		if n.is_in_group(GRUPO_FINO):
			return n
		n = n.get_parent()
	return null


func _definir_alvo_transparente(transparente: bool) -> void:
	if transparente == _alvo_transparente:
		return
	_alvo_transparente = transparente
	if alvo.has_method(&"definir_transparencia_camera"):
		alvo.call(&"definir_transparencia_camera", 1.0 - ajustes.opacidade_alvo_perto if transparente else 0.0)
