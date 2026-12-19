class_name EstacaoSalao
extends Node3D
## Estação do Salão da Rede (Pasta, Desafiar, Treino, Saída). O nome do nó é o id da estação (salao.gd).
## Quando o Explorador entra no alcance, o anel do chão acende. O rótulo é uma placa do mundo, não texto de
## HUD: some suave quando a câmera chega perto dele ou quando a estação está ativa (o aviso "[E]" já diz o
## que ela é) e nunca passa de um tamanho máximo na tela. Travada (jogo novo, antes do primeiro scan): a placa fica
## cinza e fraca e o anel não acende.

## Cor da estação (anel e tom do rótulo).
@export var cor: Color = Color.WHITE

@export_group("Rótulo")
## Câmera mais perto que isto (m): rótulo invisível.
@export var distancia_sumir: float = 4.0
## Câmera a partir disto (m): rótulo inteiro.
@export var distancia_aparecer: float = 7.0
## A partir desta distância (m) o rótulo tem o tamanho de mundo; mais perto ele encolhe junto com a
## distância, então na tela nunca fica maior do que é visto daqui.
@export var distancia_tamanho_cheio: float = 12.0
## Menor fração do tamanho de mundo a que o rótulo encolhe.
@export_range(0.05, 1.0) var escala_minima: float = 0.25
## Compensa o esticão da perspectiva perto da borda da tela (lente aberta): 0 = não compensa; 1,5 mantém o
## rótulo com quase o mesmo tamanho no centro e no canto.
@export_range(0.0, 2.0) var compensacao_borda: float = 1.5
## Rapidez do aparecer/sumir (opacidade por segundo).
@export var rapidez_rotulo: float = 5.0
## Quanto da cor da estação entra no rótulo (0 = branco).
@export_range(0.0, 1.0) var tom_rotulo: float = 0.3

## O Explorador está no alcance desta estação.
var ativa: bool = false
## Ainda não abre (Salao.TRAVADAS_SEM_SCAN): apagada.
var travada: bool = false
## Opacidade máxima da placa de uma estação travada.
const OPACIDADE_TRAVADA := 0.35

var _opacidade: float = 1.0
var _escala_rotulo: Vector3 = Vector3.ONE

@onready var _anel: BrilhoAtivavel = get_node_or_null(^"Anel") as BrilhoAtivavel
@onready var _rotulo: Label3D = get_node_or_null(^"Rotulo") as Label3D


func _ready() -> void:
	if _anel:
		_anel.definir_ativa(ativa)
	if _rotulo:
		_rotulo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_escala_rotulo = _rotulo.scale
		var tom: Color = Color.WHITE.lerp(cor, tom_rotulo)
		_rotulo.modulate = Color(tom.r, tom.g, tom.b, 1.0)
	set_process(_rotulo != null)


## Acende (Explorador no alcance) ou apaga a estação.
func definir_ativa(valor: bool) -> void:
	if valor == ativa:
		return
	ativa = valor
	if _anel:
		_anel.definir_ativa(ativa)


## Trava (apaga) ou destrava a estação.
func definir_travada(valor: bool) -> void:
	travada = valor
	if travada:
		definir_ativa(false)
	if _rotulo:
		var tom: Color = Color(0.55, 0.57, 0.62) if travada else Color.WHITE.lerp(cor, tom_rotulo)
		_rotulo.modulate = Color(tom.r, tom.g, tom.b, _rotulo.modulate.a)


## Opacidade atual do rótulo (0 = sumiu, 1 = inteiro).
func opacidade_rotulo() -> float:
	return _opacidade


## Opacidade que o rótulo deve ter com a câmera a `distancia` metros dele.
func opacidade_alvo(distancia: float) -> float:
	if ativa:
		return 0.0
	var a := smoothstep(distancia_sumir, distancia_aparecer, distancia)
	return a * OPACIDADE_TRAVADA if travada else a


## Fração do tamanho de mundo do rótulo com a câmera a `distancia` metros dele. `alinhamento` é o cosseno
## do ângulo entre a frente da câmera e a direção do rótulo (1 = no centro da tela).
func fator_tamanho(distancia: float, alinhamento: float = 1.0) -> float:
	var borda: float = pow(clampf(alinhamento, 0.35, 1.0), compensacao_borda)
	return clampf(distancia / maxf(distancia_tamanho_cheio, 0.01), escala_minima, 1.0) * borda


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var ate_rotulo: Vector3 = _rotulo.global_position - camera.global_position
	var distancia: float = ate_rotulo.length()
	var alinhamento: float = (-camera.global_basis.z).dot(ate_rotulo / maxf(distancia, 0.001))
	_opacidade = move_toward(_opacidade, opacidade_alvo(distancia), rapidez_rotulo * delta)
	_rotulo.visible = _opacidade > 0.01
	_rotulo.modulate.a = _opacidade
	_rotulo.outline_modulate.a = _opacidade
	_rotulo.scale = _escala_rotulo * fator_tamanho(distancia, alinhamento)
