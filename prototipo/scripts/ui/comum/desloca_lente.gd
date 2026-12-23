class_name DeslocaLente
extends Node
## Desloca a lente da câmera da cena enquanto a tela que tem este nó está aberta, para o personagem ficar à direita dos
## textos (Pausa, Guia de controles e Portal da Rede), e devolve ao sair. Uma tela aberta por cima de outra que já
## deslocou a lente não mexe em nada.

## Quanto a lente anda para a esquerda (m), o que leva o personagem para a direita da tela.
const DESLOCAMENTO := 1.5
const DURACAO_ENTRADA := 0.35
const DURACAO_VOLTA := 0.2
const META_ORIGEM: StringName = &"h_offset_de_origem"
const META_VOLTA: StringName = &"volta_da_lente"

var _camera: Camera3D
var _origem := 0.0


func _ready() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or (camera.has_meta(META_ORIGEM) and not camera.has_meta(META_VOLTA)):
		return
	_camera = camera
	if _camera.has_meta(META_VOLTA):
		(_camera.get_meta(META_VOLTA) as Tween).kill()
		_camera.remove_meta(META_VOLTA)
	_origem = _camera.get_meta(META_ORIGEM, _camera.h_offset)
	_camera.set_meta(META_ORIGEM, _origem)
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) \
			.tween_property(_camera, ^"h_offset", _origem - DESLOCAMENTO, DURACAO_ENTRADA)


func _exit_tree() -> void:
	# A lente volta deslizando; o valor de origem fica guardado na câmera até lá, para uma tela reaberta no meio da
	# volta não tomar o valor de passagem por original.
	if not is_instance_valid(_camera) or not _camera.is_inside_tree():
		return
	var camera := _camera
	_camera = null
	var volta := camera.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	volta.tween_property(camera, ^"h_offset", _origem, DURACAO_VOLTA)
	volta.tween_callback(func() -> void:
		camera.remove_meta(META_ORIGEM)
		camera.remove_meta(META_VOLTA))
	camera.set_meta(META_VOLTA, volta)
