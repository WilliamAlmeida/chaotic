extends GdUnitTestSuite
## GeografiaRegiao (plano de regiões, E1, 2026-12-13): o chão de cada cena de região vem da geografia dela. A de
## Teralume tem de gerar exatamente o mesmo chão de antes (os arquivos pré-gerados continuam valendo).


func test_teralume_gera_a_mesma_grade_salva() -> void:
	# Arrange
	var geo := GeografiaRegiao.de(&"teralume")
	var salva := load(geo.caminho_grade()) as GradeAltura
	# Act
	var nova := TerrenoTeralume.gerar_grade(geo)
	# Assert
	assert_int(nova.n).is_equal(salva.n)
	assert_float(nova.lado).is_equal(salva.lado)
	var diferentes := 0
	for k: int in nova.alturas.size():
		if absf(nova.alturas[k] - salva.alturas[k]) > 0.0005:
			diferentes += 1
	assert_int(diferentes).is_equal(0)


func test_teralume_pinta_o_chao_como_a_malha_salva() -> void:
	# Arrange: a cor de vértice de algumas amostras, recalculada pela geografia, bate com a malha salva.
	var geo := GeografiaRegiao.de(&"teralume")
	var g := TerrenoTeralume.carregar_grade(geo)
	var malha := load(geo.caminho_malha()) as ArrayMesh
	var arr := malha.surface_get_arrays(0)
	var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var regioes := geo.biomas()
	var meio := g.lado * 0.5
	# Act / Assert
	for amostra: int in 40:
		var i := (amostra * 37 + 11) % (g.n - 2) + 1
		var j := (amostra * 53 + 7) % (g.n - 2) + 1
		var k := j * g.n + i
		var x := -meio + i * g.passo
		var z := -meio + j * g.passo
		var nm := Vector3(g.amostra(i - 1, j) - g.amostra(i + 1, j), 2.0 * g.passo,
				g.amostra(i, j - 1) - g.amostra(i, j + 1)).normalized()
		var c := geo.cor_do_chao(x, z, g.alturas[k], nm, geo.pesos(x, z), regioes, i * 92821 + j * 68917)
		# A malha salva guarda a cor em 8 bits por canal (compressão): tolerância de 2/255.
		var d := maxf(maxf(absf(c.r - cores[k].r), absf(c.g - cores[k].g)), absf(c.b - cores[k].b))
		assert_float(d).override_failure_message("cor diferente em (%d, %d): %.4f" % [i, j, d]).is_less(2.0 / 255.0)


func test_arquivos_saem_com_o_prefixo_da_geografia() -> void:
	var geo := GeografiaRegiao.de(&"teralume")
	assert_str(geo.caminho_grade()).is_equal(TerrenoTeralume.CAMINHO_GRADE)
	assert_str(geo.caminho_malha()).is_equal(TerrenoTeralume.CAMINHO_MALHA)
	assert_str(geo.caminho_navegacao()).is_equal(MundoTeralume.CAMINHO_NAVEGACAO)
