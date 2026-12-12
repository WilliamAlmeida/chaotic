extends GdUnitTestSuite
## Dados de travessia (poderes-assinatura.md, regras 5–7 e A8; travessia-e-bloqueios.md, regra 1): toda habilidade
## inata tem uso de terreno (e o de movimento, quando tem, é da lista fechada); as básicas da Rede não têm; o catálogo
## de bloqueios tem os 7 tipos (névoa e vento separados) com o efeito principal de cada um.


func test_toda_habilidade_inata_tem_uso_de_terreno_da_lista() -> void:
	var n := 0
	for id: String in Dados.poderes:
		var p: PoderDados = Dados.poderes[id]
		if p.origem == &"rede":
			continue
		n += 1
		assert_bool(RegrasTravessia.TERRENO.has(p.uso_terreno)).override_failure_message(
				"%s sem uso de terreno válido (%s)" % [id, p.uso_terreno]).is_true()
		assert_bool(p.efeito_movimento == RegrasTravessia.NENHUM or RegrasTravessia.MOVIMENTO.has(p.efeito_movimento)) \
				.override_failure_message("%s com movimento inválido (%s)" % [id, p.efeito_movimento]).is_true()
	assert_int(n).is_equal(30)


func test_habilidades_da_rede_nao_tem_uso_de_travessia() -> void:
	for id: String in Dados.poderes:
		var p: PoderDados = Dados.poderes[id]
		if p.origem != &"rede":
			continue
		assert_bool(RegrasEcos.serve_de_eco(p)).override_failure_message("%s da Rede com travessia" % id).is_false()


func test_cada_efeito_tem_ao_menos_uma_habilidade() -> void:
	var achados := {}
	for id: String in Dados.poderes:
		for e: StringName in RegrasTravessia.efeitos_do_poder(Dados.poderes[id]):
			achados[e] = true
	for e: StringName in RegrasTravessia.TERRENO + RegrasTravessia.MOVIMENTO:
		assert_bool(achados.has(e)).override_failure_message("ninguém tem %s" % e).is_true()


func test_bosque_tem_incendiar_e_quebrar_antes_da_grota() -> void:
	# Regra 7 / AC 9: as espécies do Bosque (Fumarel, Craguil) dão a chave do espinheiro obrigatório.
	var efeitos := {}
	for especie: StringName in [&"fumarel", &"craguil"]:
		for p: PoderDados in Dados.monstro(especie).poderes_assinatura:
			for e: StringName in RegrasTravessia.efeitos_do_poder(p):
				efeitos[e] = true
	assert_bool(efeitos.has(&"incendiar")).is_true()
	assert_bool(efeitos.has(&"quebrar")).is_true()
	assert_bool(efeitos.has(&"saltar_alto")).is_true()


func test_catalogo_de_bloqueios_do_gdd() -> void:
	var esperado := {&"espinheiro_seco": &"incendiar", &"rocha_rachada": &"quebrar", &"poco_seco": &"encharcar",
		&"borda_alta": &"saltar_alto", &"nevoa_densa": &"soprar", &"corrente_vento": &"soprar", &"vao": &"investir",
		&"agua_funda": &"ponte"}
	for id: StringName in esperado:
		var d := load("res://dados/bloqueios/%s.tres" % id) as BloqueioDados
		assert_object(d).is_not_null()
		assert_str(String(d.efeito_principal)).is_equal(String(esperado[id]))
	var espinheiro := load("res://dados/bloqueios/espinheiro_seco.tres") as BloqueioDados
	assert_str(String(espinheiro.efeito_alternativo)).is_equal("quebrar")
	assert_int(espinheiro.usos_alternativa).is_equal(2)
