extends GdUnitTestSuite
## Validação de conteúdo do catálogo (AC 5; ADR-0003 §5). Campo novo com faixa entra aqui.

## Espécies que ainda não têm assinaturas e afinidades (story de conteúdo). Esta lista só pode ENCOLHER:
## a espécie que ficar completa sai daqui, e espécie nova não pode entrar aqui.
const ESPECIES_PENDENTES: Array[String] = [
	"abissarca", "aerisca", "braseonte", "cindravil", "cinzalar", "craguil", "dunamonte", "miralume",
	"nacarim", "pirocanto", "prismolito", "sirocal", "talhuno", "tigrana", "velamar",
]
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
