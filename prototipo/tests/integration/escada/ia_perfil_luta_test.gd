extends GdUnitTestSuite
## IA com perfil dentro de uma luta de verdade (ia-de-duelista.md, regra 13 e fórmula chance_esquiva): o teto de
## 70% da esquiva do Mestre, o Novato sem teto (IA de antes dos perfis), a leitura do aviso de área e o
## terreno (direção do perigo perto do alvo).

const SIMULADOR := preload("res://ferramentas/simular_balanco.gd")

var _b: Batalha


## Luta contra o NPC; `no_local_do_npc` força o Local dele (em vez do sorteio).
func _batalha(npc_id: StringName, no_local_do_npc := false) -> Batalha:
	var cfg: ConfigPartida = SIMULADOR.config_contra_npc(Dados.npc(npc_id), &"fumarel", "rede", 77)
	if no_local_do_npc:
		cfg.local = Dados.npc(npc_id).local
	var b := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	b.config = cfg
	add_child(b)
	_b = b
	return b


func after_test() -> void:
	if is_instance_valid(_b):
		_b.free()


func _ia(b: Batalha) -> ControleIA:
	return b.inimigo.get_node(^"Controle") as ControleIA


func test_esquiva_do_mestre_para_no_teto_de_70() -> void:
	var ia := _ia(_batalha(&"mestre"))
	await get_tree().physics_frame
	ia.mult_esquiva = 5.0
	assert_float(ia.chance_esquiva()).is_equal_approx(0.7, 0.0001)


func test_esquiva_do_novato_nao_tem_teto() -> void:
	var ia := _ia(_batalha(&"novato"))
	await get_tree().physics_frame
	ia.mult_esquiva = 5.0
	assert_float(ia.chance_esquiva()).is_greater(0.7)


func test_aviso_de_area_do_oponente_e_lido_dentro_do_circulo() -> void:
	var b := _batalha(&"duelista")
	var ia := _ia(b)
	await get_tree().physics_frame
	# Área em volta do oponente (não lançada) com a IA colada nele: dentro do aviso.
	var area := Dados.poder(&"arco_cinereo")
	assert_bool(area.area_lancada()).is_false()
	b.inimigo.global_position = b.jogador.global_position + Vector3(1.0, 0.0, 0.0)
	ia.call(&"_ao_alvo_usar_poder", area, false)
	assert_bool(ia.dentro_do_aviso()).is_true()
	# Longe do círculo: fora.
	b.inimigo.global_position = b.jogador.global_position + Vector3(area.raio() + ia.perfil.folga_aviso + 3.0, 0.0, 0.0)
	assert_bool(ia.dentro_do_aviso()).is_false()


func test_projetil_do_oponente_nao_vira_aviso_de_area() -> void:
	var b := _batalha(&"duelista")
	var ia := _ia(b)
	await get_tree().physics_frame
	b.inimigo.global_position = b.jogador.global_position + Vector3(30.0, 0.0, 0.0)
	ia.call(&"_ao_alvo_usar_poder", Dados.poder(&"lanca_vidro"), false)
	# Nenhum aviso pendente: o centro continua na origem e a IA, longe dela, não está dentro.
	assert_bool(ia.dentro_do_aviso()).is_false()


func test_terreno_aponta_para_o_perigo_perto_do_alvo() -> void:
	# Terraço das Marés (Local do Mestre) tem água.
	var b := _batalha(&"mestre", true)
	var ia := _ia(b)
	await get_tree().physics_frame
	var perigo: Perigo = null
	for p in b.arena.perigos():
		if ia.perfil.perigos_alvo.has(p.tipo):
			perigo = p
	assert_object(perigo).is_not_null()
	var fora := Vector3(perigo.global_position.x + perigo.raio + 1.5, b.jogador.global_position.y, perigo.global_position.z)
	b.jogador.global_position = fora
	assert_float(ia.direcao_perigo_do_alvo().dot(Vector3.LEFT)).is_greater(0.9)
