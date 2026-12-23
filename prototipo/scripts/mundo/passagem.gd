class_name Passagem
extends Area3D
## Passagem na borda de uma região (fluxo-de-cenas.md, regra 9; plano de regiões, E1, 2026-12-13): o Explorador
## entra nela e o Fluxo carrega a região vizinha, pondo-o na passagem correspondente de lá (`chegada_no_destino`).
## A frente da passagem (+Z local) aponta para DENTRO da região: quem chega aparece alguns metros para dentro,
## olhando para o interior, fora da área da passagem (não volta sem querer).

## Grupo das passagens (a região acha a chegada por ele).
const GRUPO: StringName = &"passagem"

## Id desta passagem nesta região (é o `no` que o Fluxo passa ao chegar por ela).
@export var id_passagem: StringName = &""
## Região de destino (id de AjustesFluxo.cenas_regiao).
@export var destino: StringName = &""
## Id da passagem de chegada na região de destino.
@export var chegada_no_destino: StringName = &""
## Nome mostrado na placa ("Para as Cinzas").
@export var nome_destino := ""
## Tamanho da área de entrada (m): largura, altura e profundidade.
@export var tamanho := Vector3(8.0, 4.0, 3.0)
## Distância (m) da chegada para dentro da região, a partir da passagem.
@export var distancia_chegada := 7.0
## Segundos depois de a cena entrar em que a passagem ainda não leva a lugar nenhum (quem acabou de chegar).
@export var espera_inicial := 1.0

## Pedido de viagem (testes e quem não usa o Fluxo): destino e passagem de chegada.
signal atravessou(destino: StringName, chegada: StringName)

var _armada := false


func _ready() -> void:
	add_to_group(GRUPO)
	collision_layer = Camadas.ZONAS
	collision_mask = Camadas.ATORES
	monitorable = false
	if get_node_or_null(^"Forma") == null:
		var forma := CollisionShape3D.new()
		forma.name = "Forma"
		var caixa := BoxShape3D.new()
		caixa.size = tamanho
		forma.shape = caixa
		forma.position = Vector3(0, tamanho.y * 0.5, 0)
		add_child(forma)
	if nome_destino != "" and get_node_or_null(^"Placa") == null:
		var placa := Label3D.new()
		placa.name = "Placa"
		# A placa da passagem é da Rede: acompanha o nome da região (a Costa perde letras perto do fim).
		var id := RegrasOrientacao.regiao_do_destino(destino)
		var regiao := Dados.regiao(id)
		placa.text = "Para %s" % (nome_destino if regiao == null else nome_destino.replace(regiao.nome,
			Jogo.nome_da_regiao(id)))
		placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		placa.font_size = 64
		placa.outline_size = 14
		# Letras de ~0,7 m: dá para ler do começo do desfiladeiro (~35 m).
		placa.pixel_size = 0.011
		placa.position = Vector3(0, tamanho.y + 0.8, 0)
		add_child(placa)
	body_entered.connect(_ao_entrar)
	if espera_inicial > 0.0 and is_inside_tree():
		get_tree().create_timer(espera_inicial, false).timeout.connect(func() -> void: _armada = true)
	else:
		_armada = true


## true se já leva o Explorador (passou a espera inicial).
func armada() -> bool:
	return _armada


## Ponto de chegada: para dentro da região, olhando para o interior (yaw do Explorador, frente = -Z).
func transformacao_chegada() -> Transform3D:
	var dentro := global_basis.z
	dentro.y = 0.0
	dentro = dentro.normalized() if dentro.length() > 0.001 else Vector3.BACK
	var pos := global_position + dentro * distancia_chegada
	return Transform3D(Basis(Vector3.UP, atan2(-dentro.x, -dentro.z)), pos)


## Atravessa: pede a região vizinha (pelo Fluxo, se houver moldura) e avisa quem escuta.
func atravessar() -> void:
	if destino == &"":
		push_warning("Passagem '%s' sem destino." % id_passagem)
		return
	_armada = false
	atravessou.emit(destino, chegada_no_destino)
	# Só troca de cena se a região desta passagem é a cena do Fluxo (no jogo); em testes e ferramentas, só avisa.
	var regiao := _regiao()
	if regiao != null and Fluxo.cena() == regiao:
		Fluxo.ir_para_regiao(destino, chegada_no_destino)


func _regiao() -> Node:
	var n := get_parent()
	while n != null and not (n is Regiao):
		n = n.get_parent()
	return n


func _ao_entrar(corpo: Node3D) -> void:
	if _armada and corpo is Explorador:
		atravessar()
