class_name CameraTransformacao
extends Camera3D
## Câmera da abertura da luta (H6): começa de frente para a pessoa do jogador (3/4, perto), segura até o clarão e
## depois gira para trás dela até casar com a câmera da luta, que volta a ser a atual no fim. Não mexe na
## CameraOrbita: só lê a transformação dela.

## O Lutador do jogador (centro do giro).
var alvo: Node3D
## A câmera da luta (destino do giro).
var camera_jogo: Camera3D
var ajustes: AjustesTransformacao


## Posiciona a câmera para a fração `volta` (0 = de frente para a pessoa, 1 = igual à câmera da luta).
func aplicar(volta: float) -> void:
	if alvo == null or camera_jogo == null or not is_instance_valid(alvo) or not is_instance_valid(camera_jogo):
		return
	volta = clampf(volta, 0.0, 1.0)
	var frente := -alvo.global_basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var pivo := alvo.global_position + Vector3.UP * 1.0
	# Ângulo em volta da pessoa: de 3/4 de frente até atrás dela (meio giro), raio crescendo até o da luta.
	var destino := camera_jogo.global_transform
	var rel := destino.origin - pivo
	var ang_fim := atan2(rel.x, rel.z)
	var ang_ini := atan2(frente.x, frente.z) + deg_to_rad(ajustes.angulo_camera)
	var delta_ang := wrapf(ang_fim - ang_ini, -PI, PI)
	# Gira pelo lado do ângulo inicial (não atravessa a pessoa nem troca de lado no meio).
	if signf(delta_ang) == signf(ajustes.angulo_camera) and absf(delta_ang) < PI * 0.5:
		delta_ang -= TAU * signf(delta_ang)
	var ang := ang_ini + delta_ang * volta
	var raio_fim := Vector2(rel.x, rel.z).length()
	var raio := lerpf(ajustes.distancia_camera, raio_fim, volta)
	var altura := lerpf(ajustes.altura_camera - 1.0, rel.y, volta)
	var pos := pivo + Vector3(sin(ang) * raio, altura, cos(ang) * raio)
	var olhar := pivo + Vector3.UP * 0.1
	var t := Transform3D(Basis.looking_at(olhar - pos, Vector3.UP), pos)
	# Último trecho: funde com a transformação exata da câmera da luta (sem degrau na troca).
	var fusao := smoothstep(0.75, 1.0, volta)
	global_transform = t.interpolate_with(destino, fusao)
	fov = lerpf(ajustes.fov_camera, camera_jogo.fov, volta)


## Devolve a vez à câmera da luta.
func devolver() -> void:
	if camera_jogo != null and is_instance_valid(camera_jogo):
		camera_jogo.make_current()
