extends GdUnitTestSuite
## Cartões de equipamento do Acervo (playtest de 2026-12-19): o bônus vira o ícone do atributo com o valor e o
## elemento vira o ícone do elemento, sem as palavras.


func test_bonus_vira_icone_do_atributo_com_o_valor() -> void:
	var e := EquipamentoDados.new()
	e.bonus_atributos = {"animo": 10}
	var r := SlotPasta.icones_equipamento(e)
	assert_int(r.size()).is_equal(1)
	assert_str(String(r[0]["tipo"])).is_equal("atributo")
	assert_str(String(r[0]["chave"])).is_equal("animo")
	assert_str(String(r[0]["texto"])).is_equal("+10")


func test_elemento_vira_icone_sem_texto_depois_dos_bonus() -> void:
	var e := EquipamentoDados.new()
	e.bonus_atributos = {"mente": 10}
	e.elemento = "mare"
	var r := SlotPasta.icones_equipamento(e)
	assert_int(r.size()).is_equal(2)
	assert_str(String(r[1]["tipo"])).is_equal("elemento")
	assert_str(String(r[1]["chave"])).is_equal("mare")
	assert_str(String(r[1]["texto"])).is_empty()


func test_sem_bonus_nem_elemento_nao_tem_icone() -> void:
	assert_array(SlotPasta.icones_equipamento(EquipamentoDados.new())).is_empty()
