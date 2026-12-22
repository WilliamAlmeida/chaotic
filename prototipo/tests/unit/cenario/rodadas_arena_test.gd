extends GdUnitTestSuite
## A arena muda a cada rodada (EstadoRodada, Arena.aplicar_rodada): cresce, volta ao que era, respeita o começo dos lutadores
## e dispara armadilhas sozinha.

const TICK := 1.0 / 60.0
const SEMENTES := 60


func _locais() -> Array[LocalDados]:
	var lista: Array[LocalDados] = []
	for l: LocalDados in Dados.catalogo.locais:
		if l.arrumacao != null and not l.arrumacao.rodadas.is_empty():
			lista.append(l)
	return lista


func _plano(l: LocalDados, semente: int) -> Dictionary:
	return SorteioArrumacao.sortear(l.arrumacao, Sorteio.gerador(semente, &"arrumacao"))


func _arena(id: StringName, semente := 3) -> Arena:
	var l := Dados.local(id)
	var a: Arena = auto_free(l.carregar_arena().instantiate())
	a.arrumacao = l.arrumacao
	a.arrumar(_plano(l, semente))
	add_child(a)
	return a


func _raios(a: Arena) -> Array:
	return a.perigos().map(func(p: Perigo) -> float: return p.raio)


func test_seis_arenas_mudam_e_cada_mudanca_tem_aviso() -> void:
	assert_int(_locais().size()).is_equal(6)
	for l: LocalDados in _locais():
		assert_int(l.arrumacao.rodadas.size()).is_equal(2)
		assert_object(l.arrumacao.rodada(1)).is_null()
		# Rodadas a mais (não existem hoje) repetem a última.
		assert_object(l.arrumacao.rodada(4)).is_same(l.arrumacao.rodada(3))
		for e: EstadoRodada in l.arrumacao.rodadas:
			assert_str(e.titulo).is_not_empty()
		assert_int(PainelDetalhe.mudancas_do_local(l).size()).is_equal(2)


func test_perigo_que_cresce_existe_na_arena() -> void:
	for l: LocalDados in _locais():
		var tipos := l.arrumacao.perigos.map(func(p: PecaArrumacao) -> String: return p.forma)
		for e: EstadoRodada in l.arrumacao.rodadas:
			for tipo: String in e.escala_perigos:
				assert_bool(tipo in tipos).override_failure_message("%s: %s não existe" % [l.id, tipo]).is_true()


func test_cada_rodada_cresce_e_a_primeira_volta() -> void:
	for l: LocalDados in _locais():
		var a := _arena(StringName(l.id))
		var antes := _raios(a)
		for n: int in [2, 3]:
			a.aplicar_rodada(n)
			var e := l.arrumacao.rodada(n)
			for i: int in antes.size():
				var fator: float = e.escala_perigos.get(a.perigos()[i].tipo, 1.0)
				assert_float(a.perigos()[i].raio).is_equal_approx(antes[i] * fator, 0.001)
			# Rodada refeita: nada acumula.
			var uma_vez := _raios(a)
			a.aplicar_rodada(n)
			assert_array(_raios(a)).is_equal(uma_vez)
		a.aplicar_rodada(1)
		assert_array(_raios(a)).is_equal(antes)


func test_nevoa_do_bosque_so_na_segunda_rodada() -> void:
	var a := _arena(&"bosque_sussurrante")
	var nevoas := func() -> int: return a.perigos().filter(func(p: Perigo) -> bool: return p.tipo == "nevoa").size()
	assert_int(nevoas.call()).is_equal(0)
	a.aplicar_rodada(2)
	assert_int(nevoas.call()).is_equal(2)
	a.aplicar_rodada(3)
	assert_int(nevoas.call()).is_equal(0)


func test_nada_que_cresce_alcanca_o_comeco_dos_lutadores() -> void:
	for l: LocalDados in _locais():
		for s: int in SEMENTES:
			var plano := _plano(l, s)
			for n: int in l.arrumacao.rodadas.size():
				var e := l.arrumacao.rodadas[n]
				for p: Dictionary in (plano["perigos"] as Array) + (plano["extras"][n] as Array):
					var raio: float = float(p["raio"]) * float(e.escala_perigos.get(p["tipo"], 1.0))
					for inicio: Vector2 in SorteioArrumacao.INICIOS:
						assert_float((p["posicao"] as Vector2).distance_to(inicio) - raio).override_failure_message(
							"%s, semente %d, rodada %d: %s em cima do começo" % [l.id, s, n + 2, p["tipo"]]).is_greater(0.5)


func test_armadilhas_disparam_sozinhas_uma_de_cada_vez() -> void:
	for id: StringName in [&"caldeira_rubra", &"terraco_mares", &"pedreira_viva", &"dunas_vidro", &"jardim_condutores"]:
		var a := _arena(id)
		var espera := Dados.local(id).arrumacao.rodada(3).armadilhas_sozinhas
		a.aplicar_rodada(3)
		a.reiniciar_armadilhas()
		var ativas := func() -> int: return a.armadilhas().filter(
			func(x: Armadilha) -> bool: return x.estado != Armadilha.Fase.PRONTA).size()
		for _i: int in roundi((espera - 0.2) / TICK):
			a.processar_armadilhas(TICK, [])
		assert_int(ativas.call()).override_failure_message("%s: cedo demais" % id).is_equal(0)
		for _i: int in roundi(0.4 / TICK):
			a.processar_armadilhas(TICK, [])
		assert_int(ativas.call()).override_failure_message("%s: não disparou" % id).is_equal(1)


func test_na_primeira_rodada_nada_dispara_sozinho() -> void:
	var a := _arena(&"caldeira_rubra")
	for _i: int in roundi(20.0 / TICK):
		a.processar_armadilhas(TICK, [])
	for x: Armadilha in a.armadilhas():
		assert_int(x.estado).is_equal(Armadilha.Fase.PRONTA)


func test_pilar_rachado_cede_com_metade() -> void:
	var a := _arena(&"pedreira_viva")
	a.aplicar_rodada(2)
	a.reiniciar_armadilhas()
	var pilar := a.armadilhas()[0]
	a.danificar_area(pilar.global_position + Vector3(1.5, 0, 0), 1.0, a.ajustes_armadilhas.pilar_resistencia * 0.55)
	a.processar_armadilhas(TICK, [])
	assert_int(pilar.estado).is_equal(Armadilha.Fase.AVISO)
