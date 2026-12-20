extends GdUnitTestSuite
## Biblioteca de ícones por código (plano G2): a lista mínima existe, toda operação é bem formada, id desconhecido
## cai no padrão sem quebrar, e a regra de posição no botão (ícone na coluna da esquerda, texto centralizado, tag
## colada ao texto sem passar por cima do ícone).

const MINIMOS: Array[StringName] = [
	&"continuar", &"novo_jogo", &"opcoes", &"sair", &"voltar", &"bestiario", &"guia", &"salvar", &"reiniciar",
	&"registro", &"salao", &"som", &"musica", &"efeitos", &"interface", &"camera", &"eixo_y", &"mira",
	&"tela_cheia", &"janela", &"tremor_flash", &"especie", &"ancia", &"regiao_bosque", &"regiao_cinzas",
	&"regiao_mares", &"regiao_rocha", &"regiao_dunas",
]
const TIPOS := ["p", "l", "c", "o", "a"]

var _anterior: StringName


func before_test() -> void:
	_anterior = Entrada.dispositivo


func after_test() -> void:
	Entrada.dispositivo = _anterior
	Entrada.dispositivo_mudou.emit(_anterior)


func _trocar(dispositivo: StringName) -> void:
	Entrada.dispositivo = dispositivo
	Entrada.dispositivo_mudou.emit(dispositivo)
	await get_tree().process_frame
	await get_tree().process_frame


func _inicio_do_texto(b: Button) -> float:
	var fonte := b.get_theme_font(&"font")
	var texto := fonte.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x
	return (b.size.x - texto) * 0.5


func test_biblioteca_tem_todos_os_icones_minimos() -> void:
	for id in MINIMOS:
		assert_bool(DesenhosIcone.existe(id)).override_failure_message("falta o ícone '%s'" % id).is_true()


func test_toda_operacao_e_bem_formada_e_cabe_no_quadrado() -> void:
	var chaves := [&"a", &"b", &"c", &"d"]
	for id in DesenhosIcone.ids():
		var ops: Array = DesenhosIcone.operacoes(id)
		assert_int(ops.size()).override_failure_message("'%s' sem operações" % id).is_greater(0)
		for op: Array in ops:
			assert_bool(TIPOS.has(String(op[0]))).override_failure_message("'%s': tipo %s" % [id, op[0]]).is_true()
			var cor: Variant = op[2] if op[0] in ["p", "l"] else op[op.size() - (2 if op[0] in ["o", "a"] else 1)]
			if not cor is Color:
				assert_bool(chaves.has(StringName(cor))).override_failure_message("'%s': cor %s" % [id, cor]).is_true()
			if op[0] in ["p", "l"]:
				var pts: Array = op[1]
				assert_int(pts.size() % 2).override_failure_message("'%s': pontos ímpares" % id).is_equal(0)
				assert_int(pts.size()).is_greater_equal(4 if op[0] == "l" else 6)
				for v in pts:
					assert_float(absf(float(v))).override_failure_message("'%s': %s fora do quadrado" % [id, v]).is_less_equal(1.05)


func test_id_desconhecido_cai_no_padrao_sem_quebrar() -> void:
	assert_bool(DesenhosIcone.existe(&"nao_existe_xyz")).is_false()
	assert_array(DesenhosIcone.operacoes(&"nao_existe_xyz")).is_equal(DesenhosIcone.operacoes(DesenhosIcone.PADRAO))
	# O nó também desenha (o padrão) sem erro.
	var ic: Icone = auto_free(Icone.criar(&"nao_existe_xyz", 32))
	add_child(ic)
	ic.size = Vector2(32, 32)
	await get_tree().process_frame
	assert_object(ic).is_not_null()
	var vazio: Icone = auto_free(Icone.criar(&"", 24))
	assert_bool(vazio.id == &"").is_true()


func test_paletas_tem_as_quatro_cores_e_o_desativado_e_apagado() -> void:
	for estado in [&"normal", &"ouro", &"perigo", &"desativado"]:
		var p := Icone.paleta_de(estado)
		for k in [&"a", &"b", &"c", &"d", &"contorno"]:
			assert_bool(p.has(k)).override_failure_message("%s sem %s" % [estado, k]).is_true()
	assert_bool(Icone.paleta_de(&"desativado").get(&"apagada", false)).is_true()
	# A tinta troca só a cor principal (e não vale no desativado).
	var cor := Color("#ff00aa")
	assert_object(Icone.paleta_de(&"normal", cor)[&"a"]).is_equal(cor)
	assert_object(Icone.paleta_de(&"desativado", cor)[&"a"]).is_equal(Icone.paleta_de(&"desativado")[&"a"])


func test_icone_no_botao_fica_na_coluna_da_esquerda_e_o_texto_continua_centralizado() -> void:
	var b: Button = auto_free(Button.new())
	b.text = "Voltar ao Salão"
	b.custom_minimum_size = Vector2(0, 46)
	add_child(b)
	var ic := Icone.no_botao(b, &"salao")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_object(b.get_node_or_null(^"Icone")).is_same(ic)
	# Depois da moldura do botão (o respiro do estilo), nunca menos que RECUO.
	assert_float(ic.position.x).is_equal_approx(Icone.recuo_para(b), 0.5)
	assert_float(ic.position.x).is_greater_equal(Icone.RECUO)
	assert_float(ic.position.y + ic.size.y * 0.5).is_equal_approx(b.size.y * 0.5, 1.0)
	# O botão ganha a largura para o ícone dos dois lados do texto (o texto fica no meio, sem encostar).
	assert_float(_inicio_do_texto(b)).is_greater_equal(ic.position.x + ic.size.x + Icone.FOLGA - 1.0)


func test_tag_fica_colada_ao_texto_e_depois_do_icone_no_teclado_e_no_controle() -> void:
	var b: Button = auto_free(Button.new())
	b.text = "Continuar"
	b.custom_minimum_size = Vector2(0, 54)
	add_child(b)
	var tag := GlifoBotao.no_botao(b, &"voltar")
	var ic := Icone.no_botao(b, &"continuar")
	for disp in [Entrada.TECLADO_MOUSE, Entrada.CONTROLE, Entrada.TECLADO_MOUSE]:
		await _trocar(disp)
		await get_tree().process_frame
		var inicio := _inicio_do_texto(b)
		# A tag termina a GAP_TEXTO do texto, e começa depois do ícone: nunca por cima dele.
		assert_float(inicio - (tag.position.x + tag.size.x)).is_equal_approx(GlifoBotao.GAP_TEXTO, 1.0)
		assert_float(tag.position.x).is_greater_equal(ic.position.x + ic.size.x)


func test_botao_sem_tag_com_icone_nao_deixa_buraco_nem_empurra_o_texto() -> void:
	var b: Button = auto_free(Button.new())
	b.text = "Salvar e sair"
	b.custom_minimum_size = Vector2(300, 46)
	add_child(b)
	Icone.no_botao(b, &"salvar")
	await get_tree().process_frame
	await get_tree().process_frame
	# Largura folgada: o botão não cresceu por causa do ícone e o texto continua no centro.
	assert_float(b.size.x).is_equal_approx(300.0, 0.5)
	assert_float(b.custom_minimum_size.x).is_less_equal(300.0)


func test_icone_esmaece_com_o_botao_desativado() -> void:
	var b: Button = auto_free(Button.new())
	b.text = "Opções"
	b.custom_minimum_size = Vector2(240, 46)
	add_child(b)
	var ic := Icone.no_botao(b, &"opcoes")
	await get_tree().process_frame
	assert_bool(ic.desativado).is_false()
	b.disabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(ic.desativado).is_true()


func test_paleta_acompanha_a_variacao_do_botao() -> void:
	var ouro: Button = auto_free(Button.new())
	ouro.theme_type_variation = &"BotaoOuro"
	var perigo: Button = auto_free(Button.new())
	perigo.theme_type_variation = &"BotaoPerigo"
	var comum: Button = auto_free(Button.new())
	for b: Button in [ouro, perigo, comum]:
		b.text = "x"
		add_child(b)
	assert_str(Icone.no_botao(ouro, &"continuar").paleta).is_equal("ouro")
	assert_str(Icone.no_botao(perigo, &"sair").paleta).is_equal("perigo")
	assert_str(Icone.no_botao(comum, &"opcoes").paleta).is_equal("normal")


func test_icones_do_guia_de_controles_existem() -> void:
	for cena: StringName in GuiaControles.LINHAS:
		for linha: Array in GuiaControles.LINHAS[cena]:
			assert_bool(DesenhosIcone.existe(StringName(linha[2]))).override_failure_message(
					"guia %s: falta o ícone '%s'" % [cena, linha[2]]).is_true()


func test_icones_de_regiao_cobrem_as_cinco_regioes() -> void:
	for id: StringName in RegrasViagem.REGIOES:
		assert_bool(ProgressoRegioes.ICONES_REGIAO.has(id)).is_true()
		assert_bool(DesenhosIcone.existe(ProgressoRegioes.ICONES_REGIAO[id])).is_true()
