extends GdUnitTestSuite
## Aviso "sem bônus de elemento" do Acervo (frente H5): o poder cujo elemento a criatura não tem perde o bônus
## (Combate.elemental = 0) e causa só o dano base. A regra mora na Pasta; a leitura do dano real, na LeituraCarta.

const DANO_BASE := 8.0
const BONUS := 5


func _poder(elementos: Array[String]) -> PoderDados:
	var p := PoderDados.new()
	p.nome = "Poder de teste"
	p.dano_base = DANO_BASE
	for el in elementos:
		p.bonus_elemento[el] = BONUS
	return p


func test_poder_de_elemento_que_o_time_nao_tem_fica_sem_bonus() -> void:
	var p := _poder(["mare"])
	var time: Array[String] = ["brasa", "pedra"]
	assert_bool(Pasta.sem_bonus_de_elemento(p, time)).is_true()


func test_poder_de_elemento_que_o_time_tem_nao_leva_aviso() -> void:
	var p := _poder(["brasa"])
	var time: Array[String] = ["brasa", "pedra"]
	assert_bool(Pasta.sem_bonus_de_elemento(p, time)).is_false()


func test_poder_neutro_nunca_leva_aviso() -> void:
	var p := _poder([])
	var com_elementos: Array[String] = ["brasa"]
	var sem_elementos: Array[String] = []
	assert_bool(Pasta.sem_bonus_de_elemento(p, com_elementos)).is_false()
	assert_bool(Pasta.sem_bonus_de_elemento(p, sem_elementos)).is_false()


func test_poder_de_dois_elementos_com_um_aceso_ainda_tem_bonus() -> void:
	var p := _poder(["brasa", "mare"])
	var time: Array[String] = ["mare"]
	assert_bool(Pasta.sem_bonus_de_elemento(p, time)).is_false()
	var outro: Array[String] = ["tempestade"]
	assert_bool(Pasta.sem_bonus_de_elemento(p, outro)).is_true()


func test_sem_bonus_acompanha_o_calculo_do_combate() -> void:
	# A marca vale exatamente quando Combate.elemental não soma nada: dano real = dano base.
	var p := _poder(["mare"])
	var time: Array[String] = ["brasa"]
	assert_float(Combate.elemental(p, time, null)).is_equal(0.0)
	assert_bool(Pasta.sem_bonus_de_elemento(p, time)).is_true()
	assert_int(LeituraCarta.dano_total(p, time)).is_equal(int(DANO_BASE))
	var com_mare: Array[String] = ["mare"]
	assert_bool(Pasta.sem_bonus_de_elemento(p, com_mare)).is_false()
	assert_int(LeituraCarta.dano_total(p, com_mare)).is_equal(int(DANO_BASE) + BONUS)


func test_ficha_diz_sem_bonus_so_quando_a_regra_diz() -> void:
	var p := _poder(["mare"])
	assert_str(FichaDeck.aviso_sem_bonus(p, ["brasa"])).is_equal("sem bônus de elemento")
	assert_str(FichaDeck.aviso_sem_bonus(p, ["mare"])).is_equal("")
	assert_str(FichaDeck.aviso_sem_bonus(_poder([]), ["brasa"])).is_equal("")


func test_equipamento_com_o_elemento_do_poder_acende_o_bonus() -> void:
	# O time do Acervo é a criatura mais o equipamento (EstadoTelaPasta.elementos_time).
	var cat := Dados.para_pasta()
	var col := Colecao.new()
	Pasta.aplicar_kit_inicial(col, cat)
	var s := ScanDados.new()
	s.especie_id = &"craguil"
	s.estado = &"normal"
	col.scans.append(s)
	var estado := EstadoTelaPasta.new(col, cat)
	var p := _poder(["mare"])
	var sem_equipamento := estado.elementos_time()
	assert_bool(Pasta.sem_bonus_de_elemento(p, sem_equipamento)).is_true()
	var extra := EquipamentoDados.new()
	extra.elemento = "mare"
	estado.cat.equipamentos["teste_mare"] = extra
	estado.montagem.equipamento_id = &"teste_mare"
	assert_bool(Pasta.sem_bonus_de_elemento(p, estado.elementos_time())).is_false()
