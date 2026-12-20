extends GdUnitTestSuite
## Validação de conteúdo do catálogo (AC 5; ADR-0003 §5). Campo novo com faixa entra aqui.

## Espécies que ainda não têm assinaturas e afinidades (story de conteúdo). Esta lista só pode ENCOLHER:
## a espécie que ficar completa sai daqui, e espécie nova não pode entrar aqui.
const ESPECIES_PENDENTES: Array[String] = []
const TAMANHO_INICIAL_PENDENTES := 15


## Mensagens de problema da espécie (vazio = válida).
func _problemas_especie(m: MonstroDados) -> Array[String]:
	var p: Array[String] = []
	if m.poderes_assinatura.size() < 1 or m.poderes_assinatura.size() > 2:
		p.append("%s: precisa de 1 a 2 poderes de assinatura" % m.id)
	if m.periodos_favoritos.size() < 1 or m.periodos_favoritos.size() > 2:
		p.append("%s: precisa de 1 a 2 períodos favoritos" % m.id)
	if m.climas_favoritos.size() < 1 or m.climas_favoritos.size() > 2:
		p.append("%s: precisa de 1 a 2 climas favoritos" % m.id)
	return p


func _ids_unicos(lista: Array, pasta: String) -> void:
	var vistos: Dictionary = {}
	for r in lista:
		var id: String = r.resource_path.get_file().get_basename()
		assert_bool(vistos.has(id)).override_failure_message("id duplicado: " + id).is_false()
		vistos[id] = true
		assert_str(r.resource_path.get_base_dir().get_file()).override_failure_message(
			"%s fora de dados/%s/" % [id, pasta]).is_equal(pasta)


func test_ids_sao_unicos_e_iguais_ao_nome_do_arquivo() -> void:
	_ids_unicos(Dados.catalogo.monstros, "monstros")
	_ids_unicos(Dados.catalogo.poderes, "poderes")
	_ids_unicos(Dados.catalogo.locais, "locais")
	_ids_unicos(Dados.catalogo.equipamentos, "equipamentos")
	_ids_unicos(Dados.catalogo.canticos, "canticos")
	_ids_unicos(Dados.catalogo.npcs, "npcs")


func test_especies_tem_assinaturas_e_afinidades_exceto_as_pendentes() -> void:
	for m in Dados.catalogo.monstros:
		if ESPECIES_PENDENTES.has(m.id):
			continue
		var problemas := _problemas_especie(m)
		assert_array(problemas).override_failure_message(", ".join(problemas)).is_empty()


## Toda assinatura pertence a quem a declara, esta no catalogo e recarrega dentro da faixa (poderes-assinatura.md,
## regra 9); recarga_base 0 usa o padrao dos Ajustes.
func test_assinaturas_sao_da_propria_especie_e_recarregam_na_faixa() -> void:
	var aj := Dados.ajustes(&"poderes") as AjustesPoderes
	var donos: Dictionary = {}
	for m in Dados.catalogo.monstros:
		for p in m.poderes_assinatura:
			assert_str(String(p.origem)).override_failure_message(
				"%s: assinatura %s com origem %s" % [m.id, p.id, p.origem]).is_equal(m.id)
			assert_object(Dados.poder(StringName(p.id))).override_failure_message(
				"%s fora do catalogo" % p.id).is_same(p)
			assert_bool(donos.has(p.id)).override_failure_message("%s em duas especies" % p.id).is_false()
			donos[p.id] = m.id
			if p.recarga_base > 0.0:
				assert_float(p.recarga_base).override_failure_message(
					"%s: recarga %.1f fora da faixa" % [p.id, p.recarga_base]).is_between(
					aj.recarga_assinatura_min, aj.recarga_assinatura_max)


## Poder com origem de especie tem de ser assinatura dessa especie ou carta exclusiva dela (nada de orfa); a
## exclusiva leva o selo `exclusiva` e a assinatura não (poderes-assinatura.md, regra 11a).
func test_poder_com_origem_de_especie_e_assinatura_ou_exclusiva_dela() -> void:
	for p in Dados.catalogo.poderes:
		if p.origem == &"rede" or p.origem == &"":
			continue
		var m := Dados.monstro(p.origem)
		assert_object(m).override_failure_message("%s: origem %s nao existe" % [p.id, p.origem]).is_not_null()
		if m == null:
			continue
		if p.exclusiva:
			assert_bool(m.cartas_exclusivas.has(p)).override_failure_message(
				"%s: exclusiva fora de cartas_exclusivas de %s" % [p.id, p.origem]).is_true()
		else:
			assert_bool(m.poderes_assinatura.has(p)).override_failure_message(
				"%s nao e assinatura de %s" % [p.id, p.origem]).is_true()


## Toda carta exclusiva declarada pela espécie é dela, tem o selo e está no catálogo.
func test_cartas_exclusivas_sao_da_propria_especie_e_estao_no_catalogo() -> void:
	for m in Dados.catalogo.monstros:
		for p in m.cartas_exclusivas:
			assert_bool(p.exclusiva and p.origem == m.id).override_failure_message(
				"%s: exclusiva %s com origem %s" % [m.id, p.id, p.origem]).is_true()
			assert_object(Dados.poder(StringName(p.id))).override_failure_message(
				"%s fora do catalogo" % p.id).is_same(p)


func test_pendentes_so_encolhem_e_existem_no_catalogo() -> void:
	assert_int(ESPECIES_PENDENTES.size()).is_less_equal(TAMANHO_INICIAL_PENDENTES)
	for id in ESPECIES_PENDENTES:
		var m := Dados.monstro(StringName(id))
		assert_object(m).override_failure_message("pendente fora do catálogo: " + id).is_not_null()
		# Espécie já completa tem de sair da lista.
		assert_array(_problemas_especie(m)).override_failure_message(
			"%s já está completa: remova de ESPECIES_PENDENTES" % id).is_not_empty()


func test_validador_rejeita_especie_incompleta() -> void:
	var m := MonstroDados.new()
	assert_int(_problemas_especie(m).size()).is_equal(3)
	m.poderes_assinatura = [PoderDados.new(), PoderDados.new(), PoderDados.new()] as Array[PoderDados]
	m.periodos_favoritos = [&"dia"] as Array[StringName]
	m.climas_favoritos = [&"chuva", &"seco"] as Array[StringName]
	assert_int(_problemas_especie(m).size()).is_equal(1)
	m.poderes_assinatura = [PoderDados.new()] as Array[PoderDados]
	assert_array(_problemas_especie(m)).is_empty()


func test_npc_tem_monstro_com_especie_existente() -> void:
	for n in Dados.catalogo.npcs:
		assert_object(n.monstro).override_failure_message(n.id + " sem monstro").is_not_null()
		assert_object(Dados.monstro(n.monstro.especie_id)).override_failure_message(
			n.id + ": espécie inexistente").is_not_null()


func test_arena_dos_locais_aponta_para_arquivo_existente() -> void:
	for l in Dados.catalogo.locais:
		assert_bool(not l.cena_arena.is_empty() and ResourceLoader.exists(l.cena_arena)).override_failure_message(
			"%s: cena_arena inexistente (%s)" % [l.id, l.cena_arena]).is_true()
