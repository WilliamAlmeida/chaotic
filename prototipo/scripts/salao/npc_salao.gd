class_name NpcSalao
extends Node3D
## Pessoa do Salão que cuida de uma estação (NpcSalaoDados; gerar_salao.py a põe dentro do nó da estação): a
## FiguraDuelista dela, que vira para o Explorador quando ele chega perto, e o losango dourado (`Sinal`) sobre a cabeça
## até a primeira conversa. Quem abre a conversa e a estação é o Salao. Espaço local: +Z é a frente da estação.

## A primeira conversa já aconteceu quando este id está em EstadoJogo.cenas_vistas.
const PREFIXO_VISTA := "conversa_"

@export var dados: NpcSalaoDados
## Distância (m) em que a pessoa passa a virar para o Explorador.
@export var raio_atencao := 7.0
## Rapidez (1/s) com que ela vira.
@export var rapidez_virar := 4.0

var figura: FiguraDuelista
## Para quem ela olha (null = ninguém: fica de frente).
var visitante: Node3D

@onready var _sinal: Node3D = $Sinal


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	figura = FiguraDuelista.do_npc(dados)
	figura.rotation.y = PI
	add_child(figura)
	figura.definir_sombra(true)
	_atualizar_sinal()


## Id da primeira conversa em EstadoJogo.cenas_vistas.
func id_vista() -> StringName:
	return StringName(PREFIXO_VISTA + dados.id)


## O jogador já teve a primeira conversa.
func conhecida() -> bool:
	return Jogo.estado != null and Jogo.estado.cenas_vistas.has(id_vista())


## Falas de agora: estação travada, primeira conversa ou as outras vezes.
func falas(travada: bool) -> PackedStringArray:
	if travada:
		return dados.falas_travada
	return dados.falas_volta if conhecida() else dados.falas_primeira


## Cumprimenta (ao começar a conversa).
func reagir() -> void:
	if not figura.em_gesto():
		figura.gesto_escolhido()


## Guarda que a primeira conversa aconteceu. true = foi agora.
func marcar_conhecida() -> bool:
	var agora := Jogo.marcar_cena_vista(id_vista())
	_atualizar_sinal()
	return agora


## Losango de "tem alguém para conhecer" aceso.
func tem_sinal() -> bool:
	return _sinal.visible


func _atualizar_sinal() -> void:
	_sinal.visible = not conhecida()


func _process(delta: float) -> void:
	var alvo := PI
	if is_instance_valid(visitante):
		var local := to_local(visitante.global_position)
		if Vector2(local.x, local.z).length() <= raio_atencao:
			alvo = atan2(-local.x, -local.z)
	figura.rotation.y = lerp_angle(figura.rotation.y, alvo, 1.0 - exp(-rapidez_virar * delta))
