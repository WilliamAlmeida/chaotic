extends GdUnitTestSuite
## Clipes de vida das criaturas (ferramentas/criaturas/animacoes_vida.py, frente G4): toda espécie com ModeloGlb tem
## recuo, vitória e as duas esperas no AnimationPlayer e na AnimationTree; a vitória repete enquanto o round acaba, as
## esperas tocam uma vez e voltam ao parado, e a derrota nova dura o bastante para cambalear, cair e assentar.

const CLIPES_VIDA: Array[StringName] = [&"recuo", &"vitoria", &"espera_olhar", &"espera_sacudir"]
## Duração mínima (s) da derrota com peso (54 quadros a 30 por segundo = 1,8 s).
const DERROTA_MINIMA := 1.7


func _modelos() -> Array[ModeloGlb]:
	var saida: Array[ModeloGlb] = []
	for m: MonstroDados in Dados.catalogo.monstros:
		var modelo := m.cena.instantiate() as ModeloGlb
		if modelo != null:
			saida.append(modelo)
	return saida


func test_toda_especie_tem_os_clipes_de_vida_no_modelo_e_na_arvore() -> void:
	var modelos := _modelos()
	assert_int(modelos.size()).is_equal(Dados.catalogo.monstros.size())
	for modelo in modelos:
		for clipe in CLIPES_VIDA:
			assert_bool(modelo.animacoes.has_animation(clipe)) \
				.override_failure_message("%s sem o clipe %s" % [modelo.name, clipe]).is_true()
			assert_bool(modelo.arvore.tree_root.has_node(clipe)) \
				.override_failure_message("%s: a árvore não tem %s" % [modelo.name, clipe]).is_true()
		modelo.free()


func test_vitoria_repete_e_esperas_tocam_uma_vez() -> void:
	for modelo in _modelos():
		var vitoria := modelo.animacoes.get_animation(&"vitoria")
		assert_int(vitoria.loop_mode).override_failure_message("%s: vitória sem loop" % modelo.name) \
			.is_not_equal(Animation.LOOP_NONE)
		for espera: StringName in [&"espera_olhar", &"espera_sacudir"]:
			assert_int(modelo.animacoes.get_animation(espera).loop_mode) \
				.override_failure_message("%s: %s em loop" % [modelo.name, espera]).is_equal(Animation.LOOP_NONE)
		modelo.free()


func test_derrota_com_peso_dura_mais_que_o_tombo_antigo() -> void:
	for modelo in _modelos():
		assert_float(modelo.animacoes.get_animation(&"derrota").length) \
			.override_failure_message("%s: derrota curta" % modelo.name).is_greater_equal(DERROTA_MINIMA)
		modelo.free()


func test_parado_por_muito_tempo_toca_uma_espera_e_volta_ao_parado() -> void:
	var modelo := auto_free(Dados.monstro(&"fumarel").cena.instantiate()) as ModeloGlb
	add_child(modelo)
	var espera := ""
	# Até 15 s de quadros parados (o intervalo sorteado é de no máximo ModeloGlb.INTERVALO_ESPERA.y).
	for _i in 15 * 60:
		modelo.animar_mundo(Vector3.ZERO, "")
		if modelo._atual in ModeloGlb.ESPERAS:
			espera = modelo._atual
			break
	assert_str(espera).override_failure_message("ficou 15 s parado sem nenhuma espera").is_not_empty()
	# Depois da espera inteira, volta ao parado.
	var quadros := ceili(modelo.animacoes.get_animation(espera).length * 60.0) + 2
	for _i in quadros:
		modelo.animar_mundo(Vector3.ZERO, "")
	assert_str(modelo._atual).is_equal("parado")
