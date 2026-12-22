class_name PalcoResultado
extends Node3D
## Palco do Resultado: a própria arena da luta vira o fundo da tela. Põe a criatura do jogador num ponto livre, de três
## quartos para a câmera, comemorando ou abatida, esconde a HUD e o rival, e usa uma câmera própria que a enquadra na
## metade direita (a TelaResultado escreve na esquerda). Só apresentação: a Batalha cria isto depois do fim da luta.
## Na etapa das recompensas a TelaResultado chama `afastar` pelo grupo GRUPO, sem conhecer a Batalha.

const GRUPO: StringName = &"palco_resultado"
const FOV := 36.0
## Quanto a criatura vira para o lado dos textos (rad; 0 = de frente para a câmera).
const VIRADA := 0.55
## Fração da altura e da largura da tela que a criatura pode ocupar.
const FRACAO_ALTURA := 0.72
const FRACAO_LARGURA := 0.46
## Centro da criatura na tela (-1 a 1; x para a direita, y para cima): no resultado e nas recompensas.
const CENTRO_TELA := Vector2(0.44, -0.01)
const CENTRO_RECOMPENSAS := Vector2(0.8, -0.05)
## Espaço (m) sem obstáculo atrás da criatura que um bom ponto do palco tem.
const FUNDO_LIVRE := 5.0
const DISTANCIA_RECOMPENSAS := 1.75
## Entrada: a câmera chega de um pouco mais longe; depois só respira.
const DURACAO_ENTRADA := 1.6
const RECUO_ENTRADA := 1.18
const DURACAO_AFASTAR := 0.6
## Pontos tentados (distância ao centro da arena e direção em graus) até achar um sem obstáculo nem perigo.
const RAIOS: Array[float] = [4.0, 2.0, 6.0, 8.0]
const ANGULOS: Array[float] = [0.0, 180.0, 90.0, 270.0, 45.0, 135.0, 225.0, 315.0]

var _camera := Camera3D.new()
var _centro := Vector3.ZERO
var _direcao := Vector3.BACK
var _distancia := 6.0
## Multiplicador da distância e centro na tela, animados na entrada e em `afastar`.
var _afastamento := RECUO_ENTRADA
var _na_tela := CENTRO_TELA
var _t := 0.0


## Monta o palco sobre `batalha`, já encerrada.
static func criar(batalha: Batalha, vitoria: bool) -> PalcoResultado:
	var palco := PalcoResultado.new()
	palco.name = "PalcoResultado"
	batalha.add_child(palco)
	palco._montar(batalha, vitoria)
	return palco


func _montar(batalha: Batalha, vitoria: bool) -> void:
	add_to_group(GRUPO)
	batalha.hud.visible = false
	batalha.inimigo.visible = false
	for p: Node in get_tree().get_nodes_in_group(&"projeteis"):
		p.queue_free()
	batalha.camera.encerrar()
	var l := batalha.jogador
	for quem: Lutador in [l, batalha.inimigo]:
		var controle := quem.get_node_or_null(^"Controle")
		if controle != null:
			controle.process_mode = Node.PROCESS_MODE_DISABLED
	var raio := maxf(1.0, 1.2 * l.escala)
	var ponto := _escolher_ponto(batalha, raio)
	var frente := Basis.looking_at(_direcao, Vector3.UP).rotated(Vector3.UP, -VIRADA)
	l.preparar_round(Transform3D(frente, ponto))
	batalha.inimigo.set_physics_process(false)
	l.set_physics_process(false)
	_medir(l, vitoria)
	if vitoria:
		l.modelo().comemorar()
	else:
		l.modelo().abater()
	_camera.fov = FOV
	add_child(_camera)
	_posicionar()
	_camera.make_current()
	create_tween().tween_property(self, ^"_afastamento", 1.0, DURACAO_ENTRADA) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Etapa das recompensas: a criatura vai para o canto, menor, e deixa o meio para a carta.
func afastar() -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, ^"_afastamento", DISTANCIA_RECOMPENSAS, DURACAO_AFASTAR)
	tw.tween_property(self, ^"_na_tela", CENTRO_RECOMPENSAS, DURACAO_AFASTAR)


func _process(delta: float) -> void:
	_t += delta
	_posicionar()


## Câmera na frente da criatura, na altura do centro dela, com a lente deslocada para ela cair em `_na_tela`.
func _posicionar() -> void:
	var d := _distancia * _afastamento
	var lado := Vector3.UP.cross(_direcao)
	_camera.position = _centro + _direcao * d + Vector3.UP * (0.12 * d) + lado * (0.06 * sin(_t * 0.5))
	# Vaga-lumes e poeira da arena colados na lente viravam manchas grandes.
	_camera.near = d * 0.35
	_camera.look_at(_centro, Vector3.UP)
	var tela := get_viewport().get_visible_rect().size
	var meia := tan(deg_to_rad(FOV * 0.5)) * d
	_camera.h_offset = -_na_tela.x * meia * tela.x / maxf(tela.y, 1.0)
	_camera.v_offset = -_na_tela.y * meia


## Centro e distância em que a criatura cabe na parte dela da tela durante o clipe que vai fazer.
func _medir(l: Lutador, vitoria: bool) -> void:
	var e := EnquadreCriatura.medir(l.modelo(), _direcao, &"vitoria" if vitoria else &"atordoado")
	var tela := get_viewport().get_visible_rect().size
	_centro = e.centro
	_distancia = e.distancia(FOV, Vector2(FRACAO_LARGURA, FRACAO_ALTURA), tela.x / maxf(tela.y, 1.0))


## Primeiro ponto livre da arena, com o chão embaixo e o caminho até a câmera sem obstáculo; guarda a direção da
## câmera. Prefere os que também não têm nada logo atrás, do lado dos textos. Sem nenhum, onde o jogador começou.
func _escolher_ponto(batalha: Batalha, raio: float) -> Vector3:
	for com_fundo: bool in [true, false]:
		for r in RAIOS:
			for graus in ANGULOS:
				var dir := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(graus))
				var p := _ponto_livre(batalha, dir, r, raio, com_fundo)
				if p != Vector3.INF:
					_direcao = dir
					return p
	_direcao = Vector3.FORWARD
	return batalha.get_node(^"InicioJogador").global_position


## O ponto a `r` m do centro na direção `dir`, no chão, ou Vector3.INF se ele não serve de palco.
func _ponto_livre(batalha: Batalha, dir: Vector3, r: float, raio: float, com_fundo: bool) -> Vector3:
	var espaco := get_world_3d().direct_space_state
	var ignorar: Array[RID] = [batalha.jogador.get_rid(), batalha.inimigo.get_rid()]
	var chao := PhysicsRayQueryParameters3D.create(dir * r + Vector3.UP * 6.0, dir * r + Vector3.DOWN * 3.0)
	chao.exclude = ignorar
	var toque := espaco.intersect_ray(chao)
	if toque.is_empty() or absf((toque["position"] as Vector3).y) > 0.6:
		return Vector3.INF
	var p: Vector3 = toque["position"]
	# Nem dentro nem encostado em lava, água, moita ou armadilha (as bordas têm pedras que tapam os pés).
	var areas: Array[Node3D] = []
	areas.assign(batalha.arena.perigos())
	areas.append_array(batalha.arena.armadilhas())
	for area in areas:
		if Vector2(area.global_position.x - p.x, area.global_position.z - p.z).length() < float(area.get(&"raio")) + raio:
			return Vector3.INF
	var esfera := SphereShape3D.new()
	esfera.radius = raio * 0.8
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = esfera
	consulta.exclude = ignorar
	consulta.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (raio + 0.3))
	if not espaco.intersect_shape(consulta, 1).is_empty():
		return Vector3.INF
	consulta.motion = dir * raio * 5.0
	if espaco.cast_motion(consulta)[0] < 1.0:
		return Vector3.INF
	if com_fundo:
		esfera.radius = raio * 0.4
		for lado: float in [0.0, 0.5, 0.9]:
			consulta.motion = (-dir - Vector3.UP.cross(dir) * lado).normalized() * FUNDO_LIVRE
			if espaco.cast_motion(consulta)[0] < 1.0:
				return Vector3.INF
	return p
