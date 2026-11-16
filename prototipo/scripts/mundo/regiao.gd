class_name Regiao
extends Node3D
## Raiz de composição de uma Região (ADR-0004): injeta a câmera no controle do Explorador, aplica as camadas
## de colisão do cenário (Camadas, ADR-0007) e cumpre o contrato configurar/ao_sair do Fluxo.
## Cenário: StaticBody3D filhos de "Cenario"; os do grupo `fino` vão para obstáculos+fino (a câmera não os
## testa), os demais para `terreno`. Pontos de spawn: Marker3D em "Spawns", nomeados pelo id do Nó.

const GRUPO_FINO: StringName = &"fino"
## Spawn usado quando o contexto não traz um Nó conhecido.
const SPAWN_PADRAO: StringName = &"Inicio"

## Id da região (chave do EstadoRegiao no Jogo).
@export var id_regiao: StringName = &"regiao_cinza"
## Contexto recebido no último configurar.
var contexto: Dictionary = {}

@onready var explorador: Explorador = $Explorador
@onready var camera: CameraOrbita = $Camera
@onready var spawns: Node3D = $Spawns
@onready var cenario: Node3D = $Cenario
@onready var pontos_interesse: Node3D = $PontosInteresse


func _ready() -> void:
	_aplicar_camadas()
	($Explorador/Controle as ControleExplorador).camera = camera
	posicionar_explorador(SPAWN_PADRAO)


## Chamado pelo Fluxo depois do add_child, antes do fade de entrada. ctx: {"id", "no"}.
func configurar(ctx: Dictionary) -> void:
	contexto = ctx
	posicionar_explorador(StringName(ctx.get("no", SPAWN_PADRAO)))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Chamado pelo Fluxo ao sair; a Região grava o próprio estado.
func ao_sair() -> void:
	Jogo.salvar_estado_regiao(id_regiao, Jogo.estado_regiao(id_regiao))


## Marker3D do spawn do Nó `no`, ou o spawn padrão.
func ponto_spawn(no: StringName) -> Marker3D:
	var nome := String(no)
	if nome != "" and spawns.has_node(NodePath(nome)):
		return spawns.get_node(NodePath(nome)) as Marker3D
	return spawns.get_node(NodePath(String(SPAWN_PADRAO))) as Marker3D


## Coloca o Explorador no spawn e reinicia a câmera atrás dele, sem suavizar.
func posicionar_explorador(no: StringName) -> void:
	var m := ponto_spawn(no)
	explorador.teleportar(m.global_transform)
	camera.iniciar_exploracao(explorador, m.global_rotation.y)


func _aplicar_camadas() -> void:
	for corpo in cenario.find_children("*", "StaticBody3D", true, false):
		var c := corpo as StaticBody3D
		c.collision_mask = 0
		if c.is_in_group(GRUPO_FINO):
			c.collision_layer = Camadas.OBSTACULOS | Camadas.FINO
		else:
			c.collision_layer = Camadas.TERRENO
