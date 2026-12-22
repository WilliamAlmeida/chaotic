class_name Companheiro
extends Node3D
## O Lume no mundo (cena companheiro.tscn; narrativa-exploracao.md): flutua acima do ombro do Leitor, do lado direito
## da câmera, olhando para onde o Leitor olha. Quando fala, vira para a câmera, os olhos crescem e ele brilha mais. O
## corpo e o rosto são da FiguraLume. Só visual: não colide, não faz ruído e não é percebido pelas criaturas.

## Posição em relação ao Leitor, nos eixos da câmera: x = direita, y = altura, z = para trás.
@export var deslocamento := Vector3(0.75, 1.9, 0.25)
## Rapidez com que alcança o lugar (1/s; maior = mais grudado).
@export var seguimento := 4.0
## Altura (m) e velocidade (rad/s) do balanço.
@export var balanco := 0.08
@export var velocidade_balanco := 2.2
## Rapidez (1/s) com que vira o corpo.
@export var rapidez_virar := 6.0
## Segundos olhando para a câmera depois de cada fala do balão.
@export var tempo_olhar := 2.6

## Quem o Lume segue.
var alvo: Node3D
## Câmera que define o lado direito (null = os eixos do próprio alvo).
var camera: Camera3D

var _tempo := 0.0
var _pulso := 0.0
var _olhando := 0.0
## Ponto fixo onde ele fica durante uma cena de câmera (null = segue o Leitor) e para onde olha lá.
var _palco: Variant = null
var _olhar_palco := Vector3.ZERO
var _falando := false


## Começa ao lado de `p_alvo` (sem vir voando do zero).
func seguir(p_alvo: Node3D, p_camera: Camera3D = null) -> void:
	alvo = p_alvo
	camera = p_camera
	if alvo != null and is_inside_tree():
		global_position = lugar()


## Pulso de fala.
func falar() -> void:
	_pulso = 1.0
	_olhando = tempo_olhar


## Fala com voz: enquanto `ligada`, os olhos e o brilho acompanham `energia` (0 a 1, o volume da voz).
func falar_com_voz(ligada: bool, energia := 0.0) -> void:
	_falando = ligada
	if ligada:
		_pulso = maxf(_pulso, clampf(energia, 0.0, 1.0))


## Troca a expressão do rosto.
func mostrar(e: FiguraLume.Expressao) -> void:
	(%Figura as FiguraLume).mostrar(e)


## Cena de câmera: fica em `ponto` (mundo) olhando para `olhar`. `de_uma_vez` = sem voar até lá.
func ir_ao_palco(ponto: Vector3, olhar: Vector3, de_uma_vez := false) -> void:
	_palco = ponto
	_olhar_palco = olhar
	if de_uma_vez:
		global_position = ponto
		%Figura.rotation.y = _rumo(olhar)


## Fim da cena: volta a seguir o Leitor.
func sair_do_palco() -> void:
	_palco = null
	_falando = false


## Onde o Lume quer estar agora.
func lugar() -> Vector3:
	var base := camera.global_basis if camera != null else alvo.global_basis
	var direita := Vector3(base.x.x, 0.0, base.x.z).normalized()
	var tras := Vector3(base.z.x, 0.0, base.z.z).normalized()
	return alvo.global_position + direita * deslocamento.x + Vector3.UP * deslocamento.y + tras * deslocamento.z


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		return
	_tempo += delta
	_pulso = move_toward(_pulso, 0.0, delta * (5.0 if _falando else 1.6))
	_olhando = maxf(0.0, _olhando - delta)
	var base: Vector3 = _palco if _palco != null else lugar()
	var destino := base + Vector3.UP * sin(_tempo * velocidade_balanco) * balanco
	global_position = global_position.lerp(destino, clampf(seguimento * delta, 0.0, 1.0))
	var figura := %Figura as FiguraLume
	figura.energia = _pulso
	figura.rotation.y = lerp_angle(figura.rotation.y, _rumo(_para_onde()), 1.0 - exp(-rapidez_virar * delta))
	%Luz.light_energy = 0.6 + _pulso * 1.4


## Ponto (mundo) para onde ele vira: a câmera ao falar; senão, o mesmo rumo do Leitor.
func _para_onde() -> Vector3:
	if _palco != null:
		return _olhar_palco
	if _olhando > 0.0 and camera != null:
		return camera.global_position
	return global_position - alvo.global_basis.z * 4.0


## Para onde o corpo está virado agora (rad, no mundo).
func rumo_atual() -> float:
	return (%Figura as Node3D).global_rotation.y


## Giro (rad) no plano para olhar `ponto`; em cima dele, mantém o atual.
func _rumo(ponto: Vector3) -> float:
	var d := ponto - global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return %Figura.rotation.y
	return atan2(-d.x, -d.z)
