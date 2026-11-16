extends GdUnitTestSuite
## Conteúdo do Marco A (story dados-de-cartas/002): espécie escaneável, Novato, Locais e Ajustes.

const ESPECIE_MARCO_A := &"fumarel"


func test_fumarel_tem_assinaturas_e_afinidades() -> void:
	var m := Dados.monstro(ESPECIE_MARCO_A)
	assert_object(m).is_not_null()
	assert_int(m.poderes_assinatura.size()).is_equal(2)
	for p in m.poderes_assinatura:
		assert_str(String(p.origem)).is_equal("fumarel")
		assert_object(Dados.poder(StringName(p.id))).is_same(p)
	assert_int(m.periodos_favoritos.size()).is_between(1, 2)
	assert_int(m.climas_favoritos.size()).is_between(1, 2)


func test_novato_e_o_primeiro_da_escada_no_estado_normal() -> void:
	var n := Dados.npcs_em_ordem()[0]
	assert_str(n.id).is_equal("novato")
	assert_str(String(n.nivel)).is_equal("novato")
	assert_int(n.posicao_escada).is_equal(1)
	assert_str(String(n.monstro.estado)).is_equal("normal")
	assert_object(n.monstro.especie()).is_not_null()
	assert_object(n.equipamento).is_not_null()
	assert_object(n.local).is_not_null()


func test_deck_do_novato_e_valido() -> void:
	var n := Dados.npc(&"novato")
	var mao := Dados.ajustes(&"mao") as AjustesMao
	assert_int(n.deck.size()).is_between(mao.deck_min, mao.deck_max)
	var custo := 0
	var vistos: Dictionary = {}
	for p in n.deck:
		custo += p.custo
		assert_bool(vistos.has(p.id)).override_failure_message("cópia: " + p.id).is_false()
		vistos[p.id] = true
		assert_bool(n.monstro.especie().poderes_assinatura.has(p)).is_false()
	assert_int(custo).is_less_equal(mao.orcamento_deck)


func test_atributos_do_scan_do_novato_dentro_da_faixa() -> void:
	var s := Dados.npc(&"novato").monstro
	var a := Dados.ajustes(&"scan") as AjustesScan
	for k in Regras.ATRIBUTOS:
		assert_int(int(s.atributo(k))).is_between(a.atributo_min, a.atributo_max)


func test_central_da_rede_e_local_do_novato_tem_arena_valida() -> void:
	for id in [&"central_da_rede", &"caldeira_rubra"]:
		var l := Dados.local(id)
		assert_object(l).override_failure_message("sem local " + id).is_not_null()
		assert_bool(ResourceLoader.exists(l.cena_arena)).is_true()
		assert_array(l.tracos).is_empty()
	assert_str(Dados.npc(&"novato").local.id).is_equal("caldeira_rubra")


func test_ajustes_do_marco_a() -> void:
	var s := Dados.ajustes(&"scan") as AjustesScan
	assert_float(s.alcance_marcar).is_equal(30.0)
	assert_float(s.tempo_marcar).is_equal(1.2)
	assert_float(s.distancia_perda_marca).is_equal(35.0)
	assert_float(s.tempo_perda_marca).is_equal(5.0)
	assert_float(s.queda_barra_sem_alvo).is_equal(0.25)
	assert_float((Dados.ajustes(&"poderes") as AjustesPoderes).anuncio_duracao).is_equal(0.6)
	var c := Dados.ajustes(&"criatura") as AjustesCriatura
	assert_float(c.poder_espontaneo_min).is_equal(20.0)
	assert_float(c.poder_espontaneo_max).is_equal(35.0)
	assert_float(c.primeiro_uso_min).is_equal(12.0)
	assert_float(c.primeiro_uso_max).is_equal(20.0)
	assert_float(c.distancia_lod).is_equal(60.0)
	var e := Dados.ajustes(&"entrada") as AjustesEntrada
	assert_float(e.zona_morta).is_equal(0.35)
	assert_float(e.zona_morta_dispositivo).is_equal(0.3)
	assert_float(e.limiar_correr).is_equal(0.9)
	var f := Dados.ajustes(&"fluxo") as AjustesFluxo
	assert_float(f.duracao_fade).is_greater(0.0)
	assert_str(f.cena_salao).is_not_empty()
	assert_str(f.cena_regiao).is_not_empty()
	var cb := Dados.ajustes(&"combate") as AjustesCombate
	assert_float(cb.fator_vantagem).is_equal(1.1)
	assert_float(cb.fator_desvantagem).is_equal(0.7)
