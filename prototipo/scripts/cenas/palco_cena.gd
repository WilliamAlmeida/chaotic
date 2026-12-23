class_name PalcoCena
extends RefCounted
## O lugar onde uma cena de câmera acontece: o que o DiretorCena precisa de qualquer cena do jogo (o Leitor, a câmera do
## jogo, o chão, o HUD e o Lume, se ele está lá). O mundo acrescenta as criaturas e o relógio (PalcoMundo).

## Nó que recebe o diretor.
var raiz: Node3D
var explorador: Explorador
var camera: CameraOrbita
var hud: CanvasLayer


static func criar(p_raiz: Node3D, p_explorador: Explorador, p_camera: CameraOrbita, p_hud: CanvasLayer) -> PalcoCena:
	var p := PalcoCena.new()
	p.definir(p_raiz, p_explorador, p_camera, p_hud)
	return p


func definir(p_raiz: Node3D, p_explorador: Explorador, p_camera: CameraOrbita, p_hud: CanvasLayer) -> void:
	raiz = p_raiz
	explorador = p_explorador
	camera = p_camera
	hud = p_hud


## true enquanto o lugar ainda existe.
func valido() -> bool:
	return is_instance_valid(raiz)


## O Lume deste lugar (null = não está aqui).
func lume() -> Companheiro:
	return null


## Altura do chão em (x, z); sem relevo, a do Leitor.
func altura_chao(_x: float, _z: float) -> float:
	return explorador.global_position.y


## Fim da cena: a imagem volta para a câmera do jogo.
func devolver_camera() -> void:
	camera.camera.make_current()


## Liga (ou desfaz) a proteção: nada acerta o Leitor; com `esconder_hud`, o HUD some.
func proteger(ligar: bool, esconder_hud: bool) -> void:
	explorador.protegido = ligar
	if ligar:
		explorador.zerar_comando()
	if hud != null and esconder_hud:
		hud.visible = not ligar
