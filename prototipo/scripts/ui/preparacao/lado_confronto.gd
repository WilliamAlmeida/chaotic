class_name LadoConfronto
extends SubViewport
## Um lado do confronto da Preparação (e o habitat do Bestiário): a arena de um Cenário com uma criatura em pé, de três
## quartos, virada para o meio da tela. Mundo 3D próprio; as cenas são carregadas em segundo plano para a tela abrir sem travar.

## A arena e a criatura pedidas por último já estão à vista.
signal pronto

const FOV := 34.0
## Preto puro: o fundo do Bestiário reconhece o vulto por ele (shaders/habitat.gdshader).
const COR_SILHUETA := Color.BLACK
## Altura (m) da câmera acima do centro da criatura, em fração da distância.
const SUBIDA := 0.1
## Distâncias ao centro da arena e quantos ângulos são tentados até achar um lugar sem obstáculo.
const RAIOS: Array[float] = [3.0, 4.5, 6.0, 1.5, 7.5]
const ANGULOS := 16
## Folga (m) em volta da criatura e do caminho até a câmera, e o quanto (m) atrás dela também fica livre.
const FOLGA := 1.4
const ALCANCE_CAMERA := 8.0
const ALCANCE_FUNDO := 4.0
## Altura (m) da base iluminada.
const ALTURA_BASE := 0.16

## 1 = lado esquerdo (a criatura olha para a direita da tela); -1 = lado direito.
var sentido := 1.0
## Quanto a criatura vira para o meio da tela (rad; 0 = de frente para a câmera).
var virada := 0.75
## Parte da imagem que a criatura pode ocupar (largura, altura).
var fracao := Vector2(0.56, 0.43)
## Centro da criatura na textura (-1 a 1).
var na_tela := Vector2(-0.24, 0.12)
## Base redonda iluminada debaixo da criatura (Acervo).
var pedestal := false
## Esconde a criatura e deixa só a arena (fundo das etapas).
var so_arena := false:
	set(v):
		so_arena = v
		if _modelo != null:
			_modelo.visible = not v

var _local: LocalDados
var _monstro: MonstroDados
## Só o vulto escuro da criatura (espécie ainda não escaneada).
var _silhueta := false
var _arena: Arena
var _modelo: ModeloMonstro
var _camera := Camera3D.new()
var _centro := Vector3.ZERO
## Onde a criatura pisa.
var _chao := Vector3.ZERO
var _montado := false
var _direcao := Vector3.BACK
var _distancia := 6.0
var _t := 0.0
var _base: Node3D
## Caminhos das cenas que ainda estão carregando.
var _pedidos: Array[String] = []


func _init() -> void:
	own_world_3d = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	_camera.fov = FOV
	add_child(_camera)
	size_changed.connect(_enquadrar)


## Mostra `monstro` na arena de `local`. Só refaz o que mudou.
func definir(local: LocalDados, monstro: MonstroDados, silhueta := false) -> void:
	if mostra(local, monstro, silhueta):
		return
	_silhueta = silhueta
	# A última imagem fica parada até o palco novo estar pronto (sem piscar vazio).
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	if local != _local and _arena != null:
		_arena.queue_free()
		_arena = null
	if _modelo != null:
		_modelo.queue_free()
		_modelo = null
	if _base != null:
		_base.queue_free()
		_base = null
	_montado = false
	_local = local
	_monstro = monstro
	_pedidos.clear()
	if _arena == null and local != null:
		_pedir(local.cena_arena)
	if monstro != null and monstro.cena == null:
		_monstro = null


## true se já é isso que está (ou vai estar) no palco.
func mostra(local: LocalDados, monstro: MonstroDados, silhueta := false) -> bool:
	return local == _local and monstro == _monstro and silhueta == _silhueta


## true se a arena à vista é a de `local`.
func mostra_local(local: LocalDados) -> bool:
	return _arena != null and local == _local


## A arena (e a criatura, se há uma) já está no palco.
func montado() -> bool:
	return _montado


func _pedir(caminho: String) -> void:
	if ResourceLoader.load_threaded_request(caminho) == OK:
		_pedidos.append(caminho)


func _process(delta: float) -> void:
	_t += delta
	for caminho: String in _pedidos.duplicate():
		if ResourceLoader.load_threaded_get_status(caminho) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_pedidos.erase(caminho)
			_montar_arena(ResourceLoader.load_threaded_get(caminho) as PackedScene)
	if _pedidos.is_empty() and _arena != null and not _montado:
		_montar_palco()
	if _modelo != null:
		_modelo.animar_mundo(Vector3.ZERO, "")
	if _montado:
		_posicionar()


func _montar_arena(cena: PackedScene) -> void:
	if cena == null:
		return
	_arena = cena.instantiate() as Arena
	add_child(_arena)


func _montar_palco() -> void:
	var lugar := lugar_livre(_arena.resumo())
	var ponto: Vector2 = lugar["ponto"]
	var direcao: Vector2 = lugar["direcao"]
	_direcao = Vector3(direcao.x, 0.0, direcao.y)
	_montado = true
	_chao = Vector3(ponto.x, 0.0, ponto.y)
	if _monstro != null:
		_modelo = _monstro.cena.instantiate() as ModeloMonstro
		_modelo.escala_base = _monstro.escala
		_modelo.visible = not so_arena
		add_child(_modelo)
		_modelo.basis = Basis.looking_at(_direcao, Vector3.UP).rotated(Vector3.UP, virada * sentido)
		_modelo.position = _chao + Vector3.UP * (ALTURA_BASE if pedestal else 0.0)
		if _silhueta:
			_escurecer()
	_enquadrar()
	_camera.make_current()
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	pronto.emit()


func _escurecer() -> void:
	var vulto := StandardMaterial3D.new()
	vulto.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vulto.albedo_color = COR_SILHUETA
	vulto.disable_fog = true
	for malha: Node in _modelo.find_children("*", "GeometryInstance3D", true, false):
		(malha as GeometryInstance3D).material_override = vulto


func _enquadrar() -> void:
	if not _montado:
		return
	var raio := 1.4
	if _modelo != null:
		var e := EnquadreCriatura.medir(_modelo, _direcao, &"parado")
		_centro = e.centro
		_distancia = e.distancia(FOV, fracao, float(size.x) / maxf(size.y, 1.0))
		raio = clampf(e.tamanho.x * 0.62, 1.1, 3.0)
	else:
		# Sem criatura: só o lugar (e a base vazia), na distância de uma criatura média.
		_centro = _chao + Vector3.UP * 1.1
		_distancia = 8.0
	if pedestal and _base == null:
		_montar_base(raio)
	_posicionar()


## Disco escuro com dois anéis dourados acesos, da largura da criatura.
func _montar_base(raio: float) -> void:
	_base = Node3D.new()
	_base.position = _chao
	add_child(_base)
	var disco := CylinderMesh.new()
	disco.top_radius = raio
	disco.bottom_radius = raio * 1.06
	disco.height = ALTURA_BASE
	_adicionar_peca(disco, ALTURA_BASE * 0.5, Color("#16233d"), false)
	for r: float in [0.97, 0.74]:
		var anel := TorusMesh.new()
		anel.outer_radius = raio * r
		anel.inner_radius = raio * r - (0.05 if r > 0.9 else 0.025)
		anel.rings = 64
		anel.ring_segments = 6
		_adicionar_peca(anel, ALTURA_BASE, Tema.OURO.lightened(0.15) if r > 0.9 else Tema.OURO, true)


func _adicionar_peca(malha: Mesh, y: float, cor: Color, acesa: bool) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.disable_fog = true
	if acesa:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.material_override = mat
	no.position.y = y
	_base.add_child(no)


## Câmera na frente da criatura, com a lente deslocada para ela cair em `na_tela`; balança bem devagar.
func _posicionar() -> void:
	var lado := Vector3.UP.cross(_direcao)
	_camera.position = _centro + _direcao * _distancia + Vector3.UP * (SUBIDA * _distancia) \
			+ lado * (0.12 * sin(_t * 0.4) * sentido)
	_camera.look_at(_centro, Vector3.UP)
	_camera.near = _distancia * 0.3
	var meia := tan(deg_to_rad(FOV * 0.5)) * _distancia
	_camera.h_offset = -na_tela.x * meia * float(size.x) / maxf(size.y, 1.0)
	_camera.v_offset = -na_tela.y * meia


## Lugar (plano XZ) para a criatura numa arena, pelo Arena.resumo() dela: {"ponto": Vector2, "direcao": Vector2 (da
## criatura para a câmera)}. O caminho até a câmera e um trecho atrás dela ficam sem obstáculo nem perigo; se nenhum
## servir, o que tem mais espaço.
static func lugar_livre(resumo: Dictionary) -> Dictionary:
	var pecas: Array[Dictionary] = []
	for chave: String in ["obstaculos", "perigos"]:
		for o: Dictionary in resumo.get(chave, []):
			pecas.append(o)
	var melhor := {"ponto": Vector2(0.0, 4.0), "direcao": Vector2(0.0, 1.0)}
	var melhor_espaco := -INF
	for r in RAIOS:
		for i in ANGULOS:
			var direcao := Vector2.from_angle(PI * 0.5 + TAU * i / ANGULOS)
			var ponto := direcao * r
			var espaco := INF
			for o in pecas:
				var perto := Geometry2D.get_closest_point_to_segment(o["posicao"], ponto - direcao * ALCANCE_FUNDO,
						ponto + direcao * ALCANCE_CAMERA)
				espaco = minf(espaco, perto.distance_to(o["posicao"]) - float(o["raio"]))
			if espaco > melhor_espaco:
				melhor_espaco = espaco
				melhor = {"ponto": ponto, "direcao": direcao}
			if espaco >= FOLGA:
				return melhor
	return melhor
