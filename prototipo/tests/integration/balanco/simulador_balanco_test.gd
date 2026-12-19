extends GdUnitTestSuite
## Simulador de balanceamento (ferramentas/simular_balanco): uma amostra pequena e fixa (Fumarel x Craguil
## nos dois lados, 1 semente) termina com vencedor e dá as mesmas lutas em duas execuções (ADR-0005).
## Roda o executável do Godot em subprocesso com --fixed-fps, como o teste de --simular.

const Simulador := preload("res://ferramentas/simular_balanco.gd")
const ESPECIES := "fumarel,craguil"
const LUTAS := 2


func _rodar() -> Array[String]:
	var saida: Array = []
	var args: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path",
		ProjectSettings.globalize_path("res://"), "res://ferramentas/simular_balanco.tscn", "--",
		"--especies=" + ESPECIES, "--sementes=1", "--semente=3", "--sem-arquivo"]
	OS.execute(OS.get_executable_path(), args, saida, true)
	var linhas: Array[String] = []
	for bloco: Variant in saida:
		for linha: String in String(bloco).split("\n"):
			if linha.begins_with("Luta:"):
				linhas.append(linha.strip_edges())
	return linhas


func test_amostra_termina_com_vencedor_e_e_deterministica() -> void:
	var a := _rodar()
	assert_int(a.size()).is_equal(LUTAS)
	for linha in a:
		assert_bool(linha.contains("vencedor fumarel") or linha.contains("vencedor craguil")) \
			.override_failure_message("luta sem vencedor: " + linha).is_true()
		assert_bool(linha.ends_with("limite")).is_false()
	assert_array(_rodar()).is_equal(a)


func test_kit_escada_cresce_com_o_degrau() -> void:
	# Degrau 1 = kit da Rede puro; cada degrau seguinte escaneou mais espécies; o 6º tem as 15.
	assert_int(Simulador.especies_escaneadas_no_degrau(1).size()).is_equal(0)
	assert_array(Simulador.especies_escaneadas_no_degrau(2, &"fumarel")).contains_exactly([&"fumarel", &"craguil", &"velamar"])
	# A região da espécie do jogador vem primeiro (ele a escaneou lá).
	assert_array(Simulador.especies_escaneadas_no_degrau(2, &"talhuno")).contains_exactly([&"craguil", &"talhuno", &"prismolito"])
	var anterior := 0
	for degrau in range(1, 7):
		var n := Simulador.especies_escaneadas_no_degrau(degrau, &"sirocal").size()
		assert_int(n).override_failure_message("degrau %d" % degrau).is_greater_equal(anterior)
		anterior = n
	assert_int(anterior).is_equal(Dados.catalogo.monstros.size())


func test_kit_escada_monta_deck_valido_em_cada_degrau() -> void:
	var mao := Dados.ajustes(&"mao") as AjustesMao
	var rede := Simulador.config_contra_npc(Dados.npc(&"novato"), &"fumarel", "rede", 5)
	var primeiro := Simulador.config_contra_npc(Dados.npc(&"novato"), &"fumarel", "escada", 5)
	assert_array(primeiro.jogador.deck).is_equal(rede.jogador.deck)
	for npc in Dados.npcs_em_ordem():
		for especie: StringName in [&"fumarel", &"sirocal", &"talhuno"]:
			var cfg := Simulador.config_contra_npc(npc, especie, "escada", 5)
			assert_int(cfg.jogador.deck.size()).override_failure_message("%s/%s" % [npc.id, especie]) \
				.is_between(mao.deck_min, mao.deck_max)
			assert_int(cfg.jogador.custo_deck()).is_less_equal(mao.orcamento_deck)
			for p in cfg.jogador.deck:
				assert_bool(cfg.jogador.monstro.poderes_assinatura.has(p)).is_false()


func test_lista_de_lutas_cobre_os_dois_lados_e_e_estavel() -> void:
	var especies: Array[MonstroDados] = [Dados.monstro(&"fumarel"), Dados.monstro(&"craguil"), Dados.monstro(&"talhuno")]
	var lista: Array[Dictionary] = Simulador.lista_de_lutas(especies, 2, 1)
	# 3 espécies: 6 pares ordenados x 2 sementes.
	assert_int(lista.size()).is_equal(12)
	var de_novo: Array[Dictionary] = Simulador.lista_de_lutas(especies, 2, 1)
	for i in lista.size():
		assert_int(int(lista[i]["semente"])).is_equal(int(de_novo[i]["semente"]))
	var outra_base: Array[Dictionary] = Simulador.lista_de_lutas(especies, 2, 2)
	assert_int(int(outra_base[0]["semente"])).is_not_equal(int(lista[0]["semente"]))
