extends GdUnitTestSuite
## Catálogo do Lume (dados/falas/lume.tres): uma fala para cada gatilho do ouvinte, textos curtos e só marcas
## conhecidas.

const MARCAS := ["{especie}", "{regiao}", "{clima}", "{poder}"]
## Uma ou duas linhas no balão (narrativa-exploracao.md, "Regras do Lume").
const LIMITE_LETRAS := 110


func test_todo_gatilho_do_ouvinte_tem_fala() -> void:
	var cat := load(OuvinteCompanheiro.CATALOGO) as CatalogoFalas
	for g in OuvinteCompanheiro.GATILHOS:
		var f := cat.do_gatilho(g)
		assert_object(f).override_failure_message("falta a fala de %s" % g).is_not_null()
		assert_bool(f.textos.is_empty()).override_failure_message("fala vazia: %s" % g).is_false()


func test_textos_curtos_e_so_com_marcas_conhecidas() -> void:
	var cat := load(OuvinteCompanheiro.CATALOGO) as CatalogoFalas
	var marca := RegEx.create_from_string("\\{[a-z_]+\\}")
	for f in cat.falas:
		for t in f.textos:
			assert_int(t.length()).override_failure_message(t).is_less_equal(LIMITE_LETRAS)
			for m in marca.search_all(t):
				assert_bool(MARCAS.has(m.get_string())).override_failure_message(t).is_true()
