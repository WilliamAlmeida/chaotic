extends GdUnitTestSuite
## OuvinteCompanheiro e BalaoCompanheiro: o gatilho certo para cada evento, e o balão mostrando a fala.


func _ouvinte() -> OuvinteCompanheiro:
	var o: OuvinteCompanheiro = auto_free(OuvinteCompanheiro.new())
	o.ritmo = RitmoFalas.new(load(OuvinteCompanheiro.CATALOGO) as CatalogoFalas)
	return o


func test_carta_no_auge_usa_a_fala_de_auge() -> void:
	var o := _ouvinte()
	var ditos: Array[StringName] = []
	o.falou.connect(func(g: StringName, _t: String) -> void: ditos.append(g))
	var scan := ScanDados.new()
	scan.especie_id = StringName(Dados.catalogo.monstros[0].id)
	scan.estado = RegrasCriatura.AUGE
	o._ao_concluir(scan)
	assert_array(ditos).contains_exactly([&"carta_auge"])


func test_carta_diz_o_nome_da_especie() -> void:
	var o := _ouvinte()
	var m: MonstroDados = Dados.catalogo.monstros[0]
	var scan := ScanDados.new()
	scan.especie_id = StringName(m.id)
	var textos: Array[String] = []
	o.falou.connect(func(_g: StringName, t: String) -> void: textos.append(t))
	o._ao_concluir(scan)
	assert_str(textos[0]).contains(m.nome)


func test_so_alerta_fala_na_percepcao() -> void:
	var o := _ouvinte()
	var ditos: Array[StringName] = []
	o.falou.connect(func(g: StringName, _t: String) -> void: ditos.append(g))
	o._ao_perceber(null, RegrasPercepcao.DESCONFIADA)
	assert_array(ditos).is_empty()
	o._ao_perceber(null, RegrasPercepcao.ALERTA)
	assert_array(ditos).contains_exactly([&"alerta"])


func test_balao_mostra_a_fala_e_fica_o_tempo_de_ler() -> void:
	var balao: BalaoCompanheiro = auto_free(
		(load("res://cenas/ui/balao_companheiro.tscn") as PackedScene).instantiate())
	add_child(balao)
	assert_bool(balao.visible).is_false()
	balao.mostrar("Ela te viu! Abaixe e se afaste.")
	assert_bool(balao.visible).is_true()
	assert_str(balao.texto()).is_equal("Ela te viu! Abaixe e se afaste.")
	assert_float(BalaoCompanheiro.tempo_na_tela("curta")).is_less(BalaoCompanheiro.tempo_na_tela(
		"uma fala bem mais comprida, que precisa de mais tempo"))


func test_explica_as_estrelas_uma_vez_depois_da_carta() -> void:
	var o := _ouvinte()
	var ditos: Array[StringName] = []
	o.falou.connect(func(g: StringName, _t: String) -> void: ditos.append(g))
	var scan := ScanDados.new()
	scan.especie_id = StringName(Dados.catalogo.monstros[0].id)
	o._ao_concluir(scan)
	o._process(OuvinteCompanheiro.ATRASO_ESTRELAS + 0.1)
	o._ao_concluir(scan)
	o._process(OuvinteCompanheiro.ATRASO_ESTRELAS + 0.1)
	assert_int(ditos.count(&"estrelas")).is_equal(1)


func test_registro_de_habilidade_e_fala_com_o_nome_e_passa_pelo_intervalo() -> void:
	var o := _ouvinte()
	var ditos: Array[String] = []
	o.falou.connect(func(_g: StringName, t: String) -> void: ditos.append(t))
	o.dizer(&"chegada")
	# Logo depois de outra fala: o registro é urgente e sai mesmo assim.
	var poder := PoderDados.new()
	poder.nome = "Lasca Veloz"
	o._ao_registrar(poder, 1, 2)
	assert_int(ditos.size()).is_equal(2)
	assert_str(ditos[1]).contains("Lasca Veloz")


func test_criatura_que_vai_seguir_usa_a_fala_de_seguir() -> void:
	var o := _ouvinte()
	var ditos: Array[StringName] = []
	o.falou.connect(func(g: StringName, _t: String) -> void: ditos.append(g))
	var c: Criatura = auto_free(Criatura.new())
	c.especie = MonstroDados.new()
	c.especie.temperamento = RegrasCriatura.CURIOSA
	o._ao_perceber(c, RegrasPercepcao.ALERTA)
	assert_array(ditos).contains_exactly([&"seguir"])


func test_criatura_arisca_e_territorial_usam_fugir_e_atacar() -> void:
	for par: Array in [[RegrasCriatura.ARISCA, &"fugir"], [RegrasCriatura.TERRITORIAL, &"atacar"]]:
		var c: Criatura = auto_free(Criatura.new())
		c.especie = MonstroDados.new()
		c.especie.temperamento = par[0]
		assert_str(String(OuvinteCompanheiro.gatilho_intencao(c))).is_equal(String(par[1]))
	assert_str(String(OuvinteCompanheiro.gatilho_intencao(null))).is_equal("alerta")


func test_intencao_nao_repete_toda_vez() -> void:
	var o := _ouvinte()
	var ditos: Array[StringName] = []
	o.falou.connect(func(g: StringName, _t: String) -> void: ditos.append(g))
	var c: Criatura = auto_free(Criatura.new())
	c.especie = MonstroDados.new()
	c.especie.temperamento = RegrasCriatura.ARISCA
	o._ao_perceber(c, RegrasPercepcao.ALERTA)
	o._ao_perceber(c, RegrasPercepcao.ALERTA)
	assert_array(ditos).contains_exactly([&"fugir"])
