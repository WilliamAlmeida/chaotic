extends GdUnitTestSuite
## Atributos e derivados (design/gdd/atributos-e-estado.md AC 1, 2; A3; D16). Story luta-com-carta/001.
## Os números esperados são os valores de fronteira da tabela de Formulas (0, 50 e 100).


func _aj() -> AjustesCombate:
	return AjustesCombate.new()


func _scan(agi: int, forca: int, mente: int, animo: int, estado: StringName = &"normal") -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = &"teste"
	s.estado = estado
	s.agilidade = agi
	s.forca = forca
	s.mente = mente
	s.animo = animo
	s.energia = 200
	return s


func test_agilidade_0_50_100() -> void:
	var aj := _aj()
	assert_float(Atributos.velocidade(0, aj)).is_equal_approx(4.0, 0.0001)
	assert_float(Atributos.velocidade(50, aj)).is_equal_approx(6.5, 0.0001)
	assert_float(Atributos.velocidade(100, aj)).is_equal_approx(9.0, 0.0001)
	assert_float(Atributos.recarga_esquiva(0, aj)).is_equal_approx(2.2, 0.0001)
	assert_float(Atributos.recarga_esquiva(50, aj)).is_equal_approx(1.6, 0.0001)
	assert_float(Atributos.recarga_esquiva(100, aj)).is_equal_approx(1.0, 0.0001)
	assert_float(Atributos.recarga_basico(0, aj)).is_equal_approx(0.62, 0.0001)
	assert_float(Atributos.recarga_basico(50, aj)).is_equal_approx(0.445, 0.0001)
	assert_float(Atributos.recarga_basico(100, aj)).is_equal_approx(0.3, 0.0001)


func test_forca_0_50_100() -> void:
	var aj := _aj()
	assert_float(Atributos.dano_basico(0, aj)).is_equal_approx(4.0, 0.0001)
	assert_float(Atributos.dano_basico(50, aj)).is_equal_approx(6.5, 0.0001)
	assert_float(Atributos.dano_basico(100, aj)).is_equal_approx(9.0, 0.0001)
	assert_float(Atributos.fator_empurrao(0, aj)).is_equal_approx(1.0, 0.0001)
	assert_float(Atributos.fator_empurrao(50, aj)).is_equal_approx(0.75, 0.0001)
	assert_float(Atributos.fator_empurrao(100, aj)).is_equal_approx(0.5, 0.0001)


func test_mente_0_50_100() -> void:
	var aj := _aj()
	assert_float(Atributos.mult_recarga(0, aj)).is_equal_approx(1.0, 0.0001)
	assert_float(Atributos.mult_recarga(50, aj)).is_equal_approx(0.8, 0.0001)
	assert_float(Atributos.mult_recarga(100, aj)).is_equal_approx(0.6, 0.0001)
	assert_float(Atributos.forca_cantico(0, false, aj)).is_equal_approx(0.7, 0.0001)
	assert_float(Atributos.forca_cantico(50, false, aj)).is_equal_approx(0.95, 0.0001)
	assert_float(Atributos.forca_cantico(100, false, aj)).is_equal_approx(1.2, 0.0001)
	assert_float(Atributos.forca_cantico(100, true, aj)).is_equal_approx(1.38, 0.0001)
	# Exemplo do GDD: custo 3, Mente 96 -> 6,1 × 0,616 = 3,76 (≈ 3,8 s).
	assert_float(Atributos.recarga_carta(3, 96, aj)).is_equal_approx(3.7576, 0.0001)


func test_animo_0_50_100() -> void:
	var aj := _aj()
	assert_float(Atributos.chance_critico(0, aj)).is_equal_approx(0.0, 0.0001)
	assert_float(Atributos.chance_critico(50, aj)).is_equal_approx(0.1, 0.0001)
	assert_float(Atributos.chance_critico(100, aj)).is_equal_approx(0.2, 0.0001)
	assert_float(Atributos.resistencia_atordoar(0, aj)).is_equal_approx(0.0, 0.0001)
	assert_float(Atributos.resistencia_atordoar(50, aj)).is_equal_approx(0.2, 0.0001)
	assert_float(Atributos.resistencia_atordoar(100, aj)).is_equal_approx(0.4, 0.0001)


func test_limites_nos_extremos() -> void:
	var aj := _aj()
	# Acima de 100 (equipamento): clamp/max seguram; velocidade, dano básico e crítico crescem.
	assert_float(Atributos.recarga_esquiva(200, aj)).is_equal_approx(0.6, 0.0001)
	assert_float(Atributos.recarga_basico(200, aj)).is_equal_approx(0.3, 0.0001)
	assert_float(Atributos.mult_recarga(200, aj)).is_equal_approx(0.4, 0.0001)
	assert_float(Atributos.fator_empurrao(200, aj)).is_equal_approx(0.3, 0.0001)
	assert_float(Atributos.resistencia_atordoar(200, aj)).is_equal_approx(0.6, 0.0001)
	assert_float(Atributos.velocidade(200, aj)).is_equal_approx(14.0, 0.0001)
	assert_float(Atributos.chance_critico(200, aj)).is_equal_approx(0.4, 0.0001)
	# Negativo: velocidade mínima 4, sem crítico, empurrão no teto de 1.
	assert_float(Atributos.velocidade(-20, aj)).is_equal_approx(4.0, 0.0001)
	assert_float(Atributos.chance_critico(-20, aj)).is_equal_approx(0.0, 0.0001)
	assert_float(Atributos.fator_empurrao(-20, aj)).is_equal_approx(1.0, 0.0001)


func test_derivados_da_scan() -> void:
	var d: Dictionary[StringName, float] = Atributos.derivados(_scan(50, 50, 50, 50), _aj())
	assert_float(d[&"velocidade"]).is_equal_approx(6.5, 0.0001)
	assert_float(d[&"dano_basico"]).is_equal_approx(6.5, 0.0001)
	assert_float(d[&"mult_recarga"]).is_equal_approx(0.8, 0.0001)
	assert_float(d[&"chance_critico"]).is_equal_approx(0.1, 0.0001)


func test_equipamento_mais_10_forca() -> void:
	var eq := EquipamentoDados.new()
	eq.bonus_atributos = {"forca": 10}
	var a: Dictionary[String, float] = Atributos.do_lutador(_scan(40, 95, 40, 40), eq)
	assert_float(a["forca"]).is_equal_approx(105.0, 0.0001)
	assert_float(a["agilidade"]).is_equal_approx(40.0, 0.0001)


func test_fator_estado_e_sem_teto() -> void:
	var aj := _aj()
	assert_float(Atributos.fator_estado(&"ferida", aj)).is_equal_approx(0.7, 0.0001)
	assert_float(Atributos.fator_estado(&"normal", aj)).is_equal_approx(1.0, 0.0001)
	assert_float(Atributos.fator_estado(&"auge", aj)).is_equal_approx(1.1, 0.0001)
	assert_float(Atributos.com_estado(95, &"auge", aj)).is_equal_approx(104.5, 0.0001)


func test_config_lutador_le_a_scan_e_nao_a_especie() -> void:
	# Mesma espécie, cartas com Força 30 e 90: derivados e dano diferentes contra o mesmo alvo.
	var aj := _aj()
	var fraca := ConfigLutador.new()
	fraca.scan = _scan(50, 30, 50, 50)
	var forte := ConfigLutador.new()
	forte.scan = _scan(50, 90, 50, 50)
	var a_fraca: Dictionary[String, float] = fraca.atributos_luta()
	var a_forte: Dictionary[String, float] = forte.atributos_luta()
	assert_float(a_fraca["forca"]).is_equal(30.0)
	assert_float(a_forte["forca"]).is_equal(90.0)
	var ctx_fraca := ContextoDano.new()
	ctx_fraca.ajustes = aj
	ctx_fraca.dano_base = Atributos.dano_basico(a_fraca["forca"], aj)
	var ctx_forte := ContextoDano.new()
	ctx_forte.ajustes = aj
	ctx_forte.dano_base = Atributos.dano_basico(a_forte["forca"], aj)
	var d_fraca: float = Combate.calcular_dano(ctx_fraca, null).na_energia
	var d_forte: float = Combate.calcular_dano(ctx_forte, null).na_energia
	assert_float(d_fraca).is_equal_approx(5.5, 0.0001)
	assert_float(d_forte).is_equal_approx(8.5, 0.0001)


func test_scan_da_especie_copia_atributos() -> void:
	var m: MonstroDados = Dados.catalogo.monstros[0]
	var s: ScanDados = ConfigLutador.scan_da_especie(m)
	assert_float(s.atributo("forca")).is_equal(m.atributo("forca"))
	assert_int(s.energia).is_equal(m.energia)
	assert_str(String(s.estado)).is_equal("normal")
