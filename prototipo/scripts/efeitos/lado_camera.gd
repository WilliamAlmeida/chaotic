class_name LadoCamera
extends RefCounted
## Onde a câmera está em relação a um efeito (frente H3): o golpe que acerta um lutador nasce no meio ou atrás do
## corpo dele, e a câmera da luta (atrás do jogador) não vê. Estas contas dizem para que lado puxar as peças que
## precisam ser lidas (para a câmera, para cima, para os lados) sem mudar onde o golpe acerta.
## Só apresentação: sem câmera (testes, ferramentas sem janela) tudo devolve zero e o efeito fica onde estava.

## Quanto (m) o acerto num lutador é puxado para a frente dele, do lado da câmera (meio corpo de uma criatura).
const AVANCO_ACERTO := 0.75
## Quanto (m) o acerto sobe quando quem ataca fica entre a câmera e o alvo (investida vista de trás).
const SUBIDA_ENCOBERTO := 0.9
## Acima disto (cosseno) a câmera está "atrás" de quem ataca: o corpo dele tapa o acerto.
const COS_ATRAS := 0.5


## Rumo horizontal (normalizado) de `pos` para a câmera atual; zero se não houver câmera.
static func rumo(no: Node, pos: Vector3) -> Vector3:
	var cam := camera(no)
	if cam == null:
		return Vector3.ZERO
	var v: Vector3 = cam.global_position - pos
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.ZERO


## Câmera que está desenhando `no` (null fora da árvore ou sem câmera).
static func camera(no: Node) -> Camera3D:
	if no == null or not no.is_inside_tree():
		return null
	var vp := no.get_viewport()
	return vp.get_camera_3d() if vp != null else null


## Ponto do acerto num lutador visto pela câmera: `pos` puxado `avanco` metros para o lado da câmera, para as peças
## do impacto não nascerem dentro (ou atrás) do corpo do alvo.
static func acerto_visivel(no: Node, pos: Vector3, avanco := AVANCO_ACERTO) -> Vector3:
	return pos + rumo(no, pos) * avanco


## true se a câmera olha o golpe por trás de quem ataca (`dir` = de quem ataca para o alvo): o corpo de quem ataca
## fica entre a câmera e o acerto.
static func atras_de_quem_ataca(no: Node, pos: Vector3, dir: Vector3) -> bool:
	var d := Vector3(dir.x, 0.0, dir.z)
	var r := rumo(no, pos)
	if d.length() < 0.01 or r == Vector3.ZERO:
		return false
	return d.normalized().dot(-r) > COS_ATRAS
