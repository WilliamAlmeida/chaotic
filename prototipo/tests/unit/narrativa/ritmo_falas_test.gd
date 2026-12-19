extends GdUnitTestSuite
## RitmoFalas (narrativa-exploracao.md, "Regras do Lume"): intervalos, urgência, "uma vez" e rodízio.


func _fala(gatilho: StringName, textos: PackedStringArray, intervalo := 0.0, urgente := false,
		uma_vez := false) -> FalaDados:
	var f := FalaDados.new()
	f.gatilho = gatilho
	f.textos = textos
	f.intervalo = intervalo
	f.urgente = urgente
	f.uma_vez = uma_vez
	return f


func _ritmo(falas: Array[FalaDados]) -> RitmoFalas:
	var cat := CatalogoFalas.new()
	cat.falas = falas
	var r := RitmoFalas.new(cat)
	r.intervalo_minimo = 8.0
	return r


func test_intervalo_minimo_cala_a_fala_comum_e_a_urgente_passa() -> void:
	var r := _ritmo([_fala(&"carta", ["a"]), _fala(&"alerta", ["cuidado"], 0.0, true)])
	assert_str(r.pedir(&"carta", 0.0)).is_equal("A")
	assert_str(r.pedir(&"carta", 3.0)).is_equal("")
	assert_str(r.pedir(&"alerta", 3.0)).is_equal("Cuidado")
	assert_str(r.pedir(&"carta", 11.5)).is_equal("A")


func test_intervalo_do_gatilho_impede_repetir_cedo() -> void:
	var r := _ritmo([_fala(&"auge", ["brilho"], 45.0)])
	assert_str(r.pedir(&"auge", 0.0)).is_not_empty()
	assert_str(r.pedir(&"auge", 20.0)).is_equal("")
	assert_str(r.pedir(&"auge", 46.0)).is_not_empty()


func test_uma_vez_vale_por_especie() -> void:
	var r := _ritmo([_fala(&"especie_nova", ["nova: {especie}"], 0.0, false, true)])
	assert_str(r.pedir(&"especie_nova", 0.0, {"especie": "Craguil"})).is_equal("Nova: Craguil")
	assert_str(r.pedir(&"especie_nova", 20.0, {"especie": "Craguil"})).is_equal("")
	assert_str(r.pedir(&"especie_nova", 40.0, {"especie": "Velamar"})).is_equal("Nova: Velamar")


func test_textos_em_rodizio() -> void:
	var r := _ritmo([_fala(&"carta", ["um", "dois"])])
	assert_str(r.pedir(&"carta", 0.0)).is_equal("Um")
	assert_str(r.pedir(&"carta", 10.0)).is_equal("Dois")
	assert_str(r.pedir(&"carta", 20.0)).is_equal("Um")


func test_gatilho_sem_fala_fica_calado() -> void:
	var r := _ritmo([])
	assert_str(r.pedir(&"carta", 0.0)).is_equal("")


func test_preencher_troca_as_marcas_e_poe_maiuscula() -> void:
	assert_str(RitmoFalas.preencher("{clima}. Tem criatura que gosta.", {"clima": "chuva fina"})) \
		.is_equal("Chuva fina. Tem criatura que gosta.")
