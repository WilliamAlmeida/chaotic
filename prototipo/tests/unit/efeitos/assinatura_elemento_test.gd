extends GdUnitTestSuite
## Camada do elemento nos golpes (frente G3): todo poder sabe o seu elemento, a camada respeita o orçamento de
## partículas, a marca no chão fica atrás do aviso, o estalo segue o ajuste "Tremor e flash" e tudo se libera.

const ELEMENTOS: Array[StringName] = [&"brasa", &"mare", &"pedra", &"tempestade"]


func _vis(elemento: StringName, assinatura := 1.0) -> VisualPoder:
	var v := VisualPoder.padrao("area", String(elemento))
	v.assinatura = assinatura
	return v


func _contar_particulas(no: Node) -> int:
	var n := 0
	if no is CPUParticles3D:
		n += (no as CPUParticles3D).amount
	for c in no.get_children():
		n += _contar_particulas(c)
	return n


func test_todo_poder_do_catalogo_tem_um_dos_quatro_elementos() -> void:
	var sem: Array[String] = []
	for p in Dados.catalogo.poderes:
		var pd := p as PoderDados
		if pd.elemento_principal() == "":
			continue
		if not AssinaturaElemento.tem(VisualPoder.de(pd).elemento):
			sem.append(pd.id)
	assert_array(sem).is_empty()


func test_padrao_sem_arquivo_herda_o_elemento() -> void:
	assert_str(String(VisualPoder.padrao("projetil", "mare").elemento)).is_equal("mare")


func test_cada_elemento_tem_marca_propria() -> void:
	var estilos: Dictionary = {}
	for el in ELEMENTOS:
		var estilo := AssinaturaElemento.estilo_marca(el)
		assert_bool(PecasEfeito.ESTILOS_CHAO.has(estilo)).is_true()
		assert_float(AssinaturaElemento.duracao_marca(el)).is_greater(0.0)
		estilos[estilo] = true
	assert_int(estilos.size()).is_equal(ELEMENTOS.size())


func test_impacto_do_elemento_nunca_passa_do_orcamento() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	for el in ELEMENTOS:
		for orcamento in [0, 7, 200]:
			var r := Node3D.new()
			raiz.add_child(r)
			var gasto := AssinaturaElemento.impacto(r, 4.5, _vis(el), Color.RED, Color.WHITE, orcamento)
			var total := _contar_particulas(r)
			assert_int(total).override_failure_message("%s/%d: %d" % [el, orcamento, total]) \
				.is_less_equal(mini(orcamento, AssinaturaElemento.MAX_PARTICULAS))
			assert_int(gasto).is_equal(total)
			r.free()


func test_assinatura_zero_desliga_a_camada() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var gasto := AssinaturaElemento.impacto(raiz, 3.0, _vis(&"brasa", 0.0), Color.RED, Color.WHITE, 150)
	assert_int(gasto).is_equal(0)
	assert_int(raiz.get_child_count()).is_equal(0)
	AssinaturaElemento.disparo(raiz, Vector3.ZERO, Vector3.FORWARD, _vis(&"brasa", 0.0), Color.RED, Color.WHITE)
	assert_int(raiz.get_child_count()).is_equal(0)


func test_marca_no_chao_desenha_antes_do_aviso() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	PecasEfeito.marca(raiz, Vector3.ZERO, 2.0, &"eletrico", Color.CYAN, Color.WHITE, 1.0)
	var marca := raiz.get_child(0)
	var malha := marca.get_child(0) as MeshInstance3D
	var mat := malha.material_override as ShaderMaterial
	assert_int(mat.render_priority).is_less(0)
	EfeitoPoder.aviso_area(raiz, Vector3.ZERO, 2.0, 0.3, _vis(&"tempestade"), Color.CYAN)
	var aviso := raiz.get_child(1).get_node("Disco") as MeshInstance3D
	assert_int((aviso.material_override as Material).render_priority).is_greater(mat.render_priority)
	for c in raiz.get_children():
		c.free()


func test_disparo_e_impacto_de_cada_elemento_se_liberam() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	for el in ELEMENTOS:
		AssinaturaElemento.disparo(raiz, Vector3(0, 1, 0), Vector3.FORWARD, _vis(el), Color.RED, Color.WHITE)
		AssinaturaElemento.disparo(raiz, Vector3.ZERO, Vector3.FORWARD, _vis(el), Color.RED, Color.WHITE, 1.0, true)
		var r := PecasEfeito.raiz(raiz, Vector3.ZERO, 1.6, "Impacto")
		AssinaturaElemento.impacto(r, 3.0, _vis(el), Color.RED, Color.WHITE, 150)
	assert_int(raiz.get_child_count()).is_greater(0)
	var escala := Engine.time_scale
	Engine.time_scale = 4.0
	await get_tree().create_timer(8.0).timeout
	Engine.time_scale = escala
	await get_tree().process_frame
	assert_int(raiz.get_child_count()).is_equal(0)
