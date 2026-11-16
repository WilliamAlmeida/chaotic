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
@onready var agendador: AgendadorIA = $AgendadorIA
## Criaturas da Região (instâncias de criatura.tscn com a espécie definida na cena; a posição na cena é a origem).
@onready var criaturas: Node3D = $Criaturas
## Scan por observação (componente do Explorador) e o painel dele na HUD (story exploracao-e-scan/003).
@onready var scan: Scan = $Explorador/Scan
@onready var barra_scan: BarraScan = $HUD/BarraScan
## Ponto de saída para o Salão (o Nó central; story luta-com-carta/003) e o aviso dele na HUD.
@onready var saida: Node3D = $Saida
@onready var _aviso: Label = $HUD/Aviso

## Distância (m) para o aviso e a interação da Saída. Origem: igual ao raio das estações do Salão.
@export var raio_saida := 2.6
## true com o Explorador perto da Saída.
var perto_saida := false


func _ready() -> void:
	_aplicar_camadas()
	_configurar_criaturas()
	_configurar_scan()
	($Explorador/Controle as ControleExplorador).camera = camera
	posicionar_explorador(SPAWN_PADRAO)
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)
	_atualizar_aviso()


func _physics_process(_delta: float) -> void:
	var perto := false
	if Entrada.em(Entrada.Contexto.EXPLORACAO):
		var p := explorador.global_position
		perto = Vector2(saida.global_position.x - p.x, saida.global_position.z - p.z).length() <= raio_saida
	if perto != perto_saida:
		perto_saida = perto
		_atualizar_aviso()


func _unhandled_input(event: InputEvent) -> void:
	if perto_saida and Entrada.em(Entrada.Contexto.EXPLORACAO) and event.is_action_pressed(&"expl_interagir"):
		get_viewport().set_input_as_handled()
		voltar_ao_salao()


## Volta ao Salão pelo Nó central (a troca de cena é sempre do Fluxo).
func voltar_ao_salao() -> void:
	Jogo.registrar_no(Jogo.NO_INICIAL)
	Fluxo.ir_para_salao()


## Texto do aviso da Saída ("" quando escondido).
func texto_aviso() -> String:
	return _aviso.text if _aviso.visible else ""


## Chamado pelo Fluxo depois do add_child, antes do fade de entrada. ctx: {"id", "no"}.
func configurar(ctx: Dictionary) -> void:
	contexto = ctx
	posicionar_explorador(StringName(ctx.get("no", SPAWN_PADRAO)))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Chamado pelo Fluxo ao sair; a Região grava o próprio estado.
func ao_sair() -> void:
	scan.zerar()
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


## Configura cada criatura (ADR-0010 §1, §8): renasce na origem, com um gerador derivado de semente_mundo e do
## índice (mesma semente e mesmo índice = mesma criatura). Relógio e canal de estímulos: null no Marco A.
func _configurar_criaturas() -> void:
	var ajustes := Dados.ajustes(&"criatura") as AjustesCriatura
	agendador.configurar(ajustes)
	var pontos := PackedVector3Array()
	for p in pontos_interesse.get_children():
		pontos.append((p as Node3D).global_position)
	var semente: int = Jogo.estado.semente_mundo if Jogo.estado else 0
	var i := 0
	for no in criaturas.get_children():
		var c := no as Criatura
		if c == null or c.especie == null:
			continue
		var rng := Sorteio.gerador(semente, StringName("regiao:%s:criatura:%d" % [id_regiao, i]))
		c.configurar(c.especie, c.global_position, pontos, null, null, rng, ajustes, agendador)
		i += 1


## Injeta câmera, explorador, criaturas e ajustes no Scan e liga carta_concluida -> Jogo.registrar_scan (ADR-0002).
func _configurar_scan() -> void:
	var lista: Array[Criatura] = []
	for no in criaturas.get_children():
		var c := no as Criatura
		if c != null and c.especie != null:
			lista.append(c)
	scan.configurar(camera, explorador, lista, Dados.ajustes(&"scan") as AjustesScan,
			Dados.ajustes(&"combate") as AjustesCombate)
	if not scan.carta_concluida.is_connected(_ao_concluir_scan):
		scan.carta_concluida.connect(_ao_concluir_scan)
	barra_scan.ligar(scan)


## A raiz é quem escreve no Jogo: a carta entra na coleção com o selo NOVA.
func _ao_concluir_scan(s: ScanDados) -> void:
	Jogo.registrar_scan(s)


func _aplicar_camadas() -> void:
	for corpo in cenario.find_children("*", "StaticBody3D", true, false):
		var c := corpo as StaticBody3D
		c.collision_mask = 0
		if c.is_in_group(GRUPO_FINO):
			c.collision_layer = Camadas.OBSTACULOS | Camadas.FINO
		else:
			c.collision_layer = Camadas.TERRENO


func _ao_mudar_dispositivo(_tipo: StringName) -> void:
	_atualizar_aviso()


func _atualizar_aviso() -> void:
	_aviso.visible = perto_saida
	var botao := "E" if Entrada.dispositivo == Entrada.TECLADO_MOUSE else "X"
	_aviso.text = "[%s]  Voltar ao Salão" % botao
