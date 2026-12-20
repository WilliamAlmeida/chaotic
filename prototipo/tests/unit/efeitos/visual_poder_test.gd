extends GdUnitTestSuite
## Visual próprio das skills (rodada mundo-skills-audio, frente 2): todo poder resolve um VisualPoder, as 30
## assinaturas e as 30 cartas exclusivas têm arquivo próprio e não se repetem, o kit inicial é bem diferente entre si, o aviso mantém área e
## tempo do golpe e todo efeito se libera sozinho dentro do orçamento de partículas.

const ARQUIVOS_EFEITO: Array[String] = [
	"res://scripts/efeitos/efeito_poder.gd",
	"res://scripts/efeitos/assinatura_elemento.gd",
	"res://scripts/efeitos/pecas_efeito.gd",
	"res://scripts/efeitos/rastro_fita.gd",
	"res://scripts/efeitos/seguidor_efeito.gd",
	"res://scripts/efeitos/corpo_projetil.gd",
	"res://scripts/efeitos/projetil_visual.gd",
	"res://scripts/efeitos/telegrafo.gd",
	"res://scripts/efeitos/telegrafo_linha.gd",
	"res://scripts/recursos/visual_poder.gd",
]
const KIT_INICIAL: Array[StringName] = [&"cinza_agulha", &"gota_ressonante", &"seixo_retorno"]


func _poderes() -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for p in Dados.catalogo.poderes:
		lista.append(p as PoderDados)
	return lista


func _assinaturas() -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for p in _poderes():
		if p.origem != &"rede":
			lista.append(p)
	return lista


func test_todo_poder_do_catalogo_resolve_um_visual() -> void:
	assert_int(_poderes().size()).is_greater(0)
	for p in _poderes():
		var v := VisualPoder.de(p)
		assert_object(v).override_failure_message("sem visual: " + p.id).is_not_null()
		assert_bool(v.particulas <= VisualPoder.MAX_PARTICULAS).is_true()


func test_poder_sem_arquivo_usa_o_padrao_do_arquetipo() -> void:
	var p := PoderDados.new()
	p.arquetipo = "area"
	p.bonus_elemento = {"mare": 3}
	var v := VisualPoder.de(p)
	assert_object(v).is_not_null()
	assert_bool(VisualPoder.tem_proprio(p)).is_false()
	assert_str(String(v.aviso)).is_equal("ondas")
	assert_object(VisualPoder.de(null)).is_not_null()


func test_toda_assinatura_tem_arquivo_proprio() -> void:
	# 30 habilidades inatas + 30 cartas exclusivas de espécie (poderes-assinatura.md, regra 11a; 2 por criatura).
	var exclusivas := 0
	for p in _assinaturas():
		if p.exclusiva:
			exclusivas += 1
	assert_int(_assinaturas().size() - exclusivas).is_equal(30)
	assert_int(exclusivas).is_equal(30)
	var faltam: Array[String] = []
	for p in _assinaturas():
		if not VisualPoder.tem_proprio(p):
			faltam.append(p.id)
	assert_array(faltam).is_empty()


func test_toda_carta_comum_tem_arquivo_proprio() -> void:
	var faltam: Array[String] = []
	for p in _poderes():
		if p.origem == &"rede" and not VisualPoder.tem_proprio(p):
			faltam.append(p.id)
	assert_array(faltam).is_empty()


func test_duas_assinaturas_nunca_tem_o_mesmo_visual() -> void:
	var vistos: Dictionary = {}
	var repetidos: Array[String] = []
	var impactos: Dictionary = {}
	for p in _assinaturas():
		var v := VisualPoder.de(p)
		var chave := v.identidade()
		if vistos.has(chave):
			repetidos.append("%s = %s" % [p.id, vistos[chave]])
		vistos[chave] = p.id
		# Além da combinação, nenhuma peça de impacto se repete entre as habilidades inatas. As cartas exclusivas
		# (60 assinaturas para 56 impactos) só precisam da combinação própria.
		if p.exclusiva:
			continue
		if impactos.has(v.impacto):
			repetidos.append("impacto %s: %s e %s" % [v.impacto, p.id, impactos[v.impacto]])
		impactos[v.impacto] = p.id
	assert_array(repetidos).is_empty()


func test_kit_inicial_tem_corpo_rastro_impacto_e_cor_diferentes() -> void:
	var vis: Array[VisualPoder] = []
	for id in KIT_INICIAL:
		vis.append(VisualPoder.de(Dados.poder(id)))
	for i in vis.size():
		for j in range(i + 1, vis.size()):
			assert_str(String(vis[i].impacto)).is_not_equal(String(vis[j].impacto))
			assert_str(String(vis[i].aviso)).is_not_equal(String(vis[j].aviso))
			assert_bool(vis[i].cor_primaria.is_equal_approx(vis[j].cor_primaria)).is_false()


func test_aviso_circular_tem_o_raio_e_o_tempo_do_golpe() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var p: PoderDados = Dados.poder(&"ancora_viva")
	EfeitoPoder.aviso_area(raiz, Vector3(2, 0, 1), p.raio(), 0.5, VisualPoder.de(p), Color.RED)
	var t := raiz.get_child(0) as Telegrafo
	assert_object(t).is_not_null()
	var disco := t.get_node("Disco") as MeshInstance3D
	assert_float((disco.mesh as PlaneMesh).size.x * 0.5 * disco.scale.x).is_equal_approx(p.raio(), 0.001)
	assert_float(disco.scale.z).is_equal_approx(p.raio(), 0.001)
	await get_tree().create_timer(0.35).timeout
	assert_bool(is_instance_valid(t)).is_true()
	await get_tree().create_timer(0.3).timeout
	assert_bool(is_instance_valid(t)).is_false()


func test_aviso_em_faixa_tem_largura_e_comprimento_do_golpe() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var p: PoderDados = Dados.poder(&"rasante")
	EfeitoPoder.aviso_linha(raiz, Vector3.ZERO, Vector3.RIGHT, 9.0, 1.7, 0.3, VisualPoder.de(p), Color.CYAN)
	var t := raiz.get_child(0) as TelegrafoLinha
	var faixa := t.get_node("Faixa") as MeshInstance3D
	var tam: Vector2 = (faixa.mesh as PlaneMesh).size
	assert_float(tam.x * faixa.scale.x).is_equal_approx(1.7, 0.001)
	assert_float(tam.y * faixa.scale.z).is_equal_approx(9.0, 0.001)
	await get_tree().create_timer(0.45).timeout
	assert_bool(is_instance_valid(t)).is_false()


func test_realce_da_faixa_nao_muda_a_area_do_aviso() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	EfeitoPoder.aviso_linha(raiz, Vector3.ZERO, Vector3.RIGHT, 9.0, 0.6, 0.4, VisualPoder.de(Dados.poder(&"perola_guia")),
		Color.BLUE, 9.0)
	var t := raiz.get_child(0) as TelegrafoLinha
	var faixa := t.get_node("Faixa") as MeshInstance3D
	assert_float((faixa.mesh as PlaneMesh).size.x * faixa.scale.x).is_equal_approx(0.6, 0.001)
	assert_float((faixa.mesh as PlaneMesh).size.y * faixa.scale.z).is_equal_approx(9.0, 0.001)
	assert_object(t.get_node_or_null("SetaVisual")).is_not_null()
	await get_tree().create_timer(0.55).timeout
	assert_bool(is_instance_valid(t)).is_false()


func test_carga_dura_o_tempo_de_preparo_e_some() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var lutador := Node3D.new()
	raiz.add_child(lutador)
	var p: PoderDados = Dados.poder(&"rajada_de_fagulhas")
	EfeitoPoder.carga(lutador, null, VisualPoder.de(p), Color.ORANGE, p.arquetipo, 0.4, 1.0, false)
	var carga := raiz.get_node_or_null("Carga")
	assert_object(carga).is_not_null()
	await get_tree().create_timer(0.3).timeout
	assert_bool(is_instance_valid(carga)).is_true()
	await get_tree().create_timer(0.5).timeout
	assert_bool(is_instance_valid(carga)).is_false()


func test_impacto_fica_no_orcamento_de_particulas() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var acima: Array[String] = []
	for p in _poderes():
		var v := VisualPoder.de(p)
		var antes := raiz.get_child_count()
		match p.arquetipo:
			"projetil":
				EfeitoPoder.impacto_projetil(raiz, Vector3(0, 1, 0), v, Color.WHITE, Vector3.FORWARD)
			"investida":
				EfeitoPoder.impacto_investida(raiz, Vector3(0, 1, 0), Vector3.FORWARD, v, Color.WHITE, 1.0)
			_:
				EfeitoPoder.impacto(raiz, Vector3.ZERO, p.raio(), v, Color.WHITE, Vector3.FORWARD)
		var total := 0
		for i in range(antes, raiz.get_child_count()):
			total += _contar_particulas(raiz.get_child(i))
		if total > VisualPoder.MAX_PARTICULAS:
			acima.append("%s: %d" % [p.id, total])
	assert_array(acima).is_empty()
	for c in raiz.get_children():
		c.free()


func _contar_particulas(no: Node) -> int:
	var n := 0
	if no is CPUParticles3D:
		n += (no as CPUParticles3D).amount
	for c in no.get_children():
		n += _contar_particulas(c)
	return n


func test_todo_efeito_de_todo_poder_se_libera_sozinho() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var corredor := Node3D.new()
	raiz.add_child(corredor)
	for p in _poderes():
		var v := VisualPoder.de(p)
		EfeitoPoder.aviso_area(raiz, Vector3.ZERO, p.raio(), 0.3, v, Color.WHITE, true)
		EfeitoPoder.aviso_linha(raiz, Vector3.ZERO, Vector3.FORWARD, 8.0, 1.5, 0.3, v, Color.WHITE, 6.0)
		EfeitoPoder.carga(corredor, null, v, Color.WHITE, p.arquetipo, 0.3, 1.0, false)
		EfeitoPoder.carga(corredor, null, v, Color.WHITE, p.arquetipo, 0.3, 1.0, true)
		EfeitoPoder.impacto(raiz, Vector3.ZERO, p.raio(), v, Color.WHITE, Vector3.FORWARD)
		EfeitoPoder.impacto_projetil(raiz, Vector3(0, 1, 0), v, Color.WHITE, Vector3.FORWARD)
		EfeitoPoder.impacto_investida(raiz, Vector3(0, 1, 0), Vector3.FORWARD, v, Color.WHITE, 1.0)
		EfeitoPoder.arrancada(corredor, v, Color.WHITE, Vector3.FORWARD, 0.3, 1.0)
		EfeitoPoder.rastro_corpo(raiz, Vector3.ZERO, v, Color.WHITE, 1.8, Vector3.FORWARD)
		var pv := ProjetilVisual.new()
		raiz.add_child(pv)
		pv.iniciar(v, Color.WHITE, 0.3, Vector3.FORWARD, 30.0, 6.0)
	# O corredor some no meio: rastros e peças presas a ele têm de terminar sozinhos.
	await get_tree().create_timer(0.15).timeout
	corredor.queue_free()
	var escala := Engine.time_scale
	Engine.time_scale = 4.0
	await get_tree().create_timer(10.0).timeout
	Engine.time_scale = escala
	await get_tree().process_frame
	var restantes: Array[String] = []
	for c in raiz.get_children():
		restantes.append("%s (%s)" % [c.name, c.get_class()])
	assert_array(restantes).is_empty()


func test_efeitos_do_mundo_nascem_e_se_liberam() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var ator := Node3D.new()
	raiz.add_child(ator)
	for p in _assinaturas():
		EfeitoPoder.mundo_anuncio(raiz, ator, p, 0.3)
		EfeitoPoder.mundo_executar(raiz, ator, p, Vector3(0, 0, -6))
	assert_int(raiz.get_child_count()).is_greater(1)
	var escala := Engine.time_scale
	Engine.time_scale = 4.0
	await get_tree().create_timer(10.0).timeout
	Engine.time_scale = escala
	await get_tree().process_frame
	assert_int(raiz.get_child_count()).is_equal(1)


func test_efeitos_nao_usam_aleatoriedade_global() -> void:
	var achados: Array[String] = []
	for arq in ARQUIVOS_EFEITO:
		var texto := FileAccess.get_file_as_string(arq)
		for nome: String in ["randf", "randi", "randf_range", "randi_range", "randfn", "randomize"]:
			var re := RegEx.new()
			re.compile("(?<![\\w.])" + nome + "\\s*\\(")
			if re.search(texto) != null:
				achados.append("%s: %s()" % [arq, nome])
		if texto.contains("Sorteio."):
			achados.append("%s: Sorteio" % arq)
	assert_array(achados).is_empty()
