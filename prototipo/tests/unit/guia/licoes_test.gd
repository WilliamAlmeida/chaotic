extends GdUnitTestSuite
## Lições "faça para aprender" (playtest de 2026-12-12): aparecem quando a situação pede, somem quando o jogador faz
## a ação, não aparecem se ele já fez e nunca voltam. Os textos vêm do Input Map.

const ARQ := "user://preferencias_teste_licoes.cfg"


class FonteFalsa:
	extends Node
	var estado := {}

	func estado_licoes() -> Dictionary:
		return estado


func _licao(id: StringName, acoes: Array[StringName], condicoes: Array[StringName] = [],
		requer: Array[StringName] = [], prioridade := 10) -> LicaoDados:
	var l := LicaoDados.new()
	l.id = id
	l.texto = "Agache com {expl_agachar}."
	l.acoes = acoes
	l.condicoes = condicoes
	l.requer = requer
	l.prioridade = prioridade
	l.atraso = 0.5
	return l


func before_test() -> void:
	Preferencias.caminho = ARQ
	Preferencias.recarregar()
	Preferencias.esquecer_licoes()


func after_test() -> void:
	Preferencias.esquecer_licoes()
	Preferencias.caminho = ""
	Preferencias.recarregar()


func test_proxima_respeita_condicoes_requisitos_e_prioridade() -> void:
	var a := _licao(&"a", [&"expl_agachar"] as Array[StringName], [&"perto"] as Array[StringName], [], 20)
	var b := _licao(&"b", [&"expl_pular"] as Array[StringName], [], [&"c"] as Array[StringName], 5)
	var c := _licao(&"c", [&"expl_correr"] as Array[StringName], [], [], 30)
	var todas: Array[LicaoDados] = [a, b, c]
	var nenhuma: Array[StringName] = []
	assert_str(String(RegrasLicoes.proxima(todas, &"regiao", nenhuma, {}).id)).is_equal("c")
	assert_str(String(RegrasLicoes.proxima(todas, &"regiao", nenhuma, {"perto": true}).id)).is_equal("a")
	var com_c: Array[StringName] = [&"c"]
	assert_str(String(RegrasLicoes.proxima(todas, &"regiao", com_c, {"perto": true}).id)).is_equal("b")


func test_licao_de_outra_cena_nao_aparece() -> void:
	var l := _licao(&"a", [&"expl_agachar"] as Array[StringName])
	l.cena = &"salao"
	assert_bool(RegrasLicoes.pode_aparecer(l, &"regiao", [] as Array[StringName], {})).is_false()


func test_tutor_mostra_depois_do_atraso_e_some_ao_fazer() -> void:
	# Arrange
	var fonte: FonteFalsa = auto_free(FonteFalsa.new())
	fonte.estado = {"perto": true}
	var cat := CatalogoLicoes.new()
	cat.licoes = [_licao(&"agachar", [&"expl_agachar"] as Array[StringName], [&"perto"] as Array[StringName])]
	var t := TutorLicoes.criar(&"regiao", fonte, cat)
	t.usar_entrada = false
	add_child(t)
	auto_free(t)
	# Act + Assert: antes do atraso não aparece; depois aparece com o botão do Input Map.
	t.passo(0.3)
	assert_object(t.atual).is_null()
	t.passo(0.3)
	assert_str(String(t.atual.id)).is_equal("agachar")
	assert_str(t.texto_atual()).contains("Agache com %s." % NomesBotoes.nome(&"expl_agachar", Entrada.dispositivo))
	t.acao_feita(&"expl_agachar")
	for i: int in 10:
		t.passo(0.2)
	assert_object(t.atual).is_null()
	assert_array(Preferencias.licoes_aprendidas()).contains([&"agachar"])


func test_quem_ja_fez_a_acao_nao_ve_a_licao_e_ela_nao_volta() -> void:
	var fonte: FonteFalsa = auto_free(FonteFalsa.new())
	var cat := CatalogoLicoes.new()
	cat.licoes = [_licao(&"agachar", [&"expl_agachar"] as Array[StringName])]
	var t := TutorLicoes.criar(&"regiao", fonte, cat)
	t.usar_entrada = false
	add_child(t)
	auto_free(t)
	t.acao_feita(&"expl_agachar")
	t.passo(1.0)
	assert_object(t.atual).is_null()
	# Um tutor novo (outra cena) lê as aprendidas e também não mostra.
	var t2 := TutorLicoes.criar(&"regiao", fonte, cat)
	t2.usar_entrada = false
	add_child(t2)
	auto_free(t2)
	t2.passo(1.0)
	assert_object(t2.atual).is_null()


func test_licao_some_se_a_situacao_passa_e_volta_depois() -> void:
	var fonte: FonteFalsa = auto_free(FonteFalsa.new())
	fonte.estado = {"perto": true}
	var cat := CatalogoLicoes.new()
	cat.licoes = [_licao(&"agachar", [&"expl_agachar"] as Array[StringName], [&"perto"] as Array[StringName])]
	var t := TutorLicoes.criar(&"regiao", fonte, cat)
	t.usar_entrada = false
	add_child(t)
	auto_free(t)
	t.passo(0.6)
	assert_object(t.atual).is_not_null()
	fonte.estado = {}
	t.passo(0.1)
	assert_object(t.atual).is_null()
	fonte.estado = {"perto": true}
	t.passo(0.6)
	assert_object(t.atual).is_not_null()


func test_catalogo_do_jogo_carrega_e_cita_so_acoes_que_existem() -> void:
	var cat := CatalogoLicoes.padrao()
	assert_int(cat.licoes.size()).is_greater(5)
	var ids: Array[StringName] = []
	for l: LicaoDados in cat.licoes:
		assert_bool(ids.has(l.id)).is_false()
		ids.append(l.id)
		for a: StringName in l.acoes:
			assert_bool(InputMap.has_action(a)).override_failure_message("lição %s: ação %s" % [l.id, a]).is_true()
		for a: StringName in NomesBotoes.acoes_citadas(l.texto):
			assert_str(NomesBotoes.nome(a, Entrada.CONTROLE)).override_failure_message(
					"lição %s: {%s} sem botão no controle" % [l.id, a]).is_not_empty()
			assert_str(NomesBotoes.nome(a, Entrada.TECLADO_MOUSE)).override_failure_message(
					"lição %s: {%s} sem tecla" % [l.id, a]).is_not_empty()
	for l: LicaoDados in cat.licoes:
		for r: StringName in l.requer:
			assert_bool(ids.has(r)).override_failure_message("lição %s requer %s" % [l.id, r]).is_true()


## A lição e a dica de interação aparecem juntas (ex.: "Use WASD para andar" na frente de um rival): nunca encostam,
## em qualquer formato de janela, com a lição de uma ou de duas linhas.
func test_licao_nao_encosta_na_dica_de_interacao() -> void:
	for tela: Vector2 in [Vector2(1920, 1080), Vector2(1920, 1374), Vector2(2560, 1080)]:
		for texto: String in ["Use {expl_agachar} para andar.", "Agache com {expl_agachar} e chegue perto da criatura. ".repeat(2)]:
			var hud := Control.new()
			hud.size = tela
			add_child(hud)
			auto_free(hud)
			var l := _licao(&"a", [&"expl_agachar"] as Array[StringName])
			l.texto = texto
			var cat := CatalogoLicoes.new()
			cat.licoes = [l]
			var fonte := FonteFalsa.new()
			auto_free(fonte)
			var t := TutorLicoes.criar(&"regiao", fonte, cat)
			t.usar_entrada = false
			hud.add_child(t)
			t.set_process(false)
			var dica := DicaInteracao.criar(hud)
			dica.mostrar("Desafiar Novato da Rede")
			t.passo(0.6)
			await get_tree().process_frame
			await get_tree().process_frame
			assert_object(t.atual).is_same(l)
			var folga := dica.get_global_rect().position.y - t._painel.get_global_rect().end.y
			assert_float(folga).override_failure_message("%s: folga de %.1f px" % [tela, folga]).is_greater_equal(16.0)
