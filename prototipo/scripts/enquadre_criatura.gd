class_name EnquadreCriatura
extends RefCounted
## Mede uma criatura ao longo de um clipe e diz a que distância uma câmera precisa ficar para ela caber numa parte da
## tela. Usado pelos palcos que mostram a criatura grande (PalcoResultado, LadoConfronto).

## Os ossos ficam dentro do corpo: quanto a medida cresce para contar pele, chifres e fumaça.
const FOLGA_CORPO := 1.25
const DISTANCIA_MIN := 3.0
## Mede um vértice da malha a cada tantos (a silhueta não precisa de todos).
const PASSO_VERTICES := 5

## Centro da criatura no mundo.
var centro := Vector3.ZERO
## Largura e altura (m) vistas da câmera.
var tamanho := Vector2.ONE
## Quanto (m) o corpo avança do ponto em que ela pisa na direção da câmera.
var a_frente := 0.0


## Mede `modelo` (na árvore, já virado) visto por uma câmera na direção `direcao` (da criatura para a câmera): os
## ossos ao longo do clipe mais a silhueta das malhas em pé (cabeças largas, cascos e chifres passam muito dos ossos).
static func medir(modelo: ModeloMonstro, direcao: Vector3, clipe: StringName) -> EnquadreCriatura:
	var e := EnquadreCriatura.new()
	var pontos := modelo.pontos_do_clipe(clipe)
	var lado := Vector3.UP.cross(direcao)
	var origem := modelo.global_position
	var menor := Vector2.INF
	var maior := -Vector2.INF
	for p in pontos:
		var relativo := modelo.global_transform * p - origem
		var q := Vector2(relativo.dot(lado), relativo.y)
		e.a_frente = maxf(e.a_frente, relativo.dot(direcao))
		menor = menor.min(q)
		maior = maior.max(q)
	if not pontos.is_empty():
		var folga := (maior - menor) * (FOLGA_CORPO - 1.0) * 0.5
		menor -= folga
		maior += folga
	for no: Node in modelo.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		if malha.mesh == null or not malha.visible:
			continue
		for i in malha.mesh.get_surface_count():
			var vertices: PackedVector3Array = malha.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for k in range(0, vertices.size(), PASSO_VERTICES):
				var relativo := malha.global_transform * vertices[k] - origem
				var q := Vector2(relativo.dot(lado), relativo.y)
				menor = menor.min(q)
				maior = maior.max(q)
	var meio := (menor + maior) * 0.5
	e.centro = origem + lado * meio.x + Vector3.UP * meio.y
	e.tamanho = maior - menor
	return e


## Enquadra o modelo 3D de um RetratoMonstro (com forcar_modelo) para ele encher a imagem: `fracao` da largura e da
## altura, virado `virada` rad. Devolve a altura (0 a 1) em que ele pisa.
static func no_retrato(retrato: RetratoMonstro, virada: float, fov: float, fracao: Vector2) -> float:
	var pivo := retrato.get_node(^"Pivo") as Node3D
	var modelo := pivo.get_child(pivo.get_child_count() - 1) as ModeloMonstro
	pivo.rotation.y = virada
	var direcao := Vector3.FORWARD
	var e := EnquadreCriatura.medir(modelo, direcao, &"parado")
	var d := e.distancia(fov, fracao, float(retrato.size.x) / maxf(retrato.size.y, 1.0))
	var camera := retrato.get_node(^"Camera") as Camera3D
	camera.fov = fov
	camera.position = e.centro + direcao * d + Vector3.UP * d * 0.14
	camera.look_at(e.centro, Vector3.UP)
	return camera.unproject_position(modelo.global_position).y / retrato.size.y


## Distância da câmera (campo vertical `fov`, em graus) para a criatura ocupar no máximo a fração `fracao` (largura,
## altura) de uma tela de proporção `aspecto`. Conta a partir da parte do corpo mais perto da lente, que cresce mais.
func distancia(fov: float, fracao: Vector2, aspecto: float) -> float:
	var tangente := 2.0 * tan(deg_to_rad(fov * 0.5))
	return maxf(DISTANCIA_MIN, maxf(tamanho.y / (fracao.y * tangente),
			tamanho.x / (fracao.x * tangente * aspecto))) + a_frente
