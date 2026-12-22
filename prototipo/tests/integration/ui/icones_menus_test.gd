extends GdUnitTestSuite
## Ícones nos menus (plano G2): todo botão de menu tem ícone (id da biblioteca), o mesmo ícone vale a mesma função em
## toda tela, as linhas e seções das Opções têm ícone, e a tag do controle continua colada ao texto com o ícone
## presente, sem nada cortado.

const CAMINHO := "user://teste_preferencias_icones.cfg"

var _telas: Array[Node] = []
var _anterior: StringName


func before_test() -> void:
	_anterior = Entrada.dispositivo
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()


func after_test() -> void:
	for t in _telas:
		if is_instance_valid(t):
			t.free()
	_telas.clear()
	Entrada.dispositivo = _anterior
	Entrada.dispositivo_mudou.emit(_anterior)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = ""
	Preferencias.recarregar()


func _abrir(caminho: String) -> Node:
	var no := (load(caminho) as PackedScene).instantiate()
	add_child(no)
	_telas.append(no)
	return no


func _quadros(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _disp(d: StringName) -> void:
	Entrada.dispositivo = d
	Entrada.dispositivo_mudou.emit(d)


## Botões de voltar e o Continuar não têm ícone (sem a seta e sem o play; pedido de 2026-12-20).
const SEM_ICONE := [&"VoltarTreino", &"Voltar", &"FecharTudo", &"Continuar"]


## Todo Button debaixo de `raiz` (menos os de `excluir` e os de voltar) tem o nó Icone com id da biblioteca.
func _conferir_icones(raiz: Node, excluir: Node = null) -> int:
	var n := 0
	for b: Node in raiz.find_children("*", "Button", true, false):
		if excluir != null and excluir.is_ancestor_of(b):
			continue
		if b.name in SEM_ICONE:
			assert_object(b.get_node_or_null(^"Icone")).override_failure_message("'%s' é de voltar: sem ícone" % b.name) \
					.is_null()
			continue
		var ic := b.get_node_or_null(^"Icone") as Icone
		assert_object(ic).override_failure_message("o botão '%s' (%s) não tem ícone" % [b.name, (b as Button).text]).is_not_null()
		if ic != null:
			assert_bool(DesenhosIcone.existe(ic.id)).override_failure_message(
					"o botão '%s' usa o ícone inexistente '%s'" % [b.name, ic.id]).is_true()
			n += 1
	return n


func _inicio_do_texto(b: Button) -> float:
	var fonte := b.get_theme_font(&"font")
	var texto := fonte.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x
	return (b.size.x - texto) * 0.5


## O que está dentro do botão não se sobrepõe: ícone | tag | texto, da esquerda para a direita, tudo dentro dele.
func _conferir_ordem(b: Button) -> void:
	var ic := b.get_node_or_null(^"Icone") as Icone
	if ic == null or not b.is_visible_in_tree():
		return
	assert_float(ic.position.x).is_greater_equal(0.0)
	var inicio := _inicio_do_texto(b)
	assert_float(inicio).override_failure_message("'%s': o texto encosta no ícone" % b.name).is_greater_equal(
			ic.position.x + ic.size.x + 2.0)
	for nome in [&"Glifo", &"GlifoFoco"]:
		var g := b.get_node_or_null(NodePath(nome)) as GlifoBotao
		if g != null and g.visible:
			assert_float(g.position.x).override_failure_message("'%s': a tag está por cima do ícone" % b.name).is_greater_equal(
					ic.position.x + ic.size.x)
			assert_float(g.position.x + g.size.x).is_less_equal(inicio + 1.0)
	assert_float(b.size.x).is_greater_equal(b.custom_minimum_size.x - 0.5)


func test_tela_inicial_todo_botao_do_menu_tem_icone_e_a_confirmacao_nao() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(true, "Save de teste")
	await _quadros()
	assert_int(_conferir_icones(tela.get_node("%Continuar").get_parent(), tela.painel_opcoes())).is_equal(3)
	# A confirmação de Novo jogo só tem as tags (janela pequena; pedido de 2026-12-20).
	assert_object(tela.get_node("%Confirmar").get_node_or_null(^"Icone")).is_null()
	assert_object(tela.get_node("%Voltar").get_node_or_null(^"Icone")).is_null()
	assert_str(tela.get_node("%Opcoes/Icone").id).is_equal("opcoes")
	assert_str(tela.get_node("%Sair/Icone").id).is_equal("sair")


func test_pausa_no_salao_e_na_luta_de_treino_todo_botao_tem_icone() -> void:
	var menu := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	menu.mostrar_salvar(true)
	menu.abrir(&"luta", true)
	await _quadros()
	assert_int(_conferir_icones(menu, menu.painel_opcoes())).is_equal(9)
	menu.abrir(&"salao", false)
	await _quadros()
	_conferir_icones(menu, menu.painel_opcoes())


func test_mesmo_icone_mesma_funcao_nas_telas() -> void:
	var inicial := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	var pausa := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	await _quadros()
	for par in [[&"%Opcoes", &"opcoes"], [&"%Sair", &"sair"]]:
		assert_str(inicial.get_node(NodePath(par[0])).get_node("Icone").id).is_equal(String(par[1]))
		assert_str(pausa.get_node(NodePath(par[0])).get_node("Icone").id).is_equal(String(par[1]))
	# "Voltar ao Salão" e "Sair para o Salão" são a mesma função: o mesmo ícone.
	pausa.abrir(&"luta", true)
	assert_str(pausa.get_node("%VoltarSalao/Icone").id).is_equal("salao")


func test_opcoes_secoes_e_linhas_tem_icone_e_o_voltar_nao() -> void:
	var painel := _abrir("res://cenas/ui/opcoes/painel_opcoes.tscn") as PainelOpcoes
	painel.abrir()
	await _quadros()
	# Os botões das linhas mostram o estado ("Normal"): o ícone da linha fica ao lado do rótulo. O Voltar só tem a tag.
	assert_object(painel.botao_voltar().get_node_or_null(^"Icone")).is_null()
	for id in [&"geral", &"musica", &"efeitos", &"interface", &"sens_analogico", &"sens_mouse"]:
		var ic := painel.linha(id).icone_no()
		assert_object(ic).is_not_null()
		assert_bool(DesenhosIcone.existe(ic.id)).override_failure_message("linha %s: '%s'" % [id, ic.id]).is_true()
	for cab: Node in painel.find_children("*", "CabecalhoSecao", true, false):
		assert_bool(DesenhosIcone.existe((cab as CabecalhoSecao).icone_no().id)).is_true()
	assert_int(painel.find_children("*", "CabecalhoSecao", true, false).size()).is_equal(3)
	for b in [painel.botao_inverter_y(), painel.botao_lado_mira(), painel.botao_tela_cheia(), painel.botao_efeitos_tela()]:
		var linha := b.get_parent() as LinhaBotao
		assert_bool(DesenhosIcone.existe(linha.icone_no().id)).is_true()


func test_icone_da_linha_tela_acompanha_o_estado() -> void:
	var painel := _abrir("res://cenas/ui/opcoes/painel_opcoes.tscn") as PainelOpcoes
	painel.abrir()
	var linha := painel.botao_tela_cheia().get_parent() as LinhaBotao
	var antes := String(linha.icone_no().id)
	Preferencias.definir_tela_cheia(false)
	painel.atualizar()
	assert_str(linha.icone_no().id).is_equal("janela")
	assert_str(antes).is_not_empty()


func test_bestiario_tem_icones_no_cabecalho_e_nas_regioes_e_o_voltar_nao() -> void:
	var tela := _abrir("res://cenas/ui/bestiario/bestiario.tscn") as TelaBestiario
	tela.usar_mouse = false
	tela.abrir(Colecao.new(), [] as Array[StringName])
	await _quadros(5)
	assert_object(tela.get_node("%Voltar").get_node_or_null(^"Icone")).is_null()
	assert_str(tela.get_node("%IconeAncia").id).is_equal("ancia")
	assert_bool((tela.get_node("%IconeAncia") as Icone).desativado).is_true()
	for id: StringName in RegrasViagem.REGIOES:
		assert_bool(DesenhosIcone.existe(ProgressoRegioes.ICONES_REGIAO[id])).is_true()
	# Sem scan nenhum a faixa de regiões segue com os textos de sempre.
	assert_int(tela.regioes().textos().size()).is_equal(5)


func test_guia_de_controles_tem_icone_no_titulo_e_nas_acoes_e_o_botao_so_a_tag() -> void:
	var pausa := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	pausa.abrir(&"salao")
	var guia := pausa.abrir_guia()
	await _quadros(4)
	var icones := guia.find_children("*", "Icone", true, false)
	# título + uma por ação; o botão (Voltar/Entendi) só tem a tag do Enter/A.
	assert_int(icones.size()).is_equal(1 + guia.acoes_mostradas().size())


func test_tag_e_icone_convivem_no_teclado_e_no_controle_nos_menus() -> void:
	var pausa := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	pausa.mostrar_salvar(true)
	pausa.abrir(&"luta", true)
	for d in [Entrada.TECLADO_MOUSE, Entrada.CONTROLE, Entrada.TECLADO_MOUSE]:
		_disp(d)
		await _quadros(4)
		for b: Node in pausa.find_children("*", "Button", true, false):
			if not pausa.painel_opcoes().is_ancestor_of(b):
				_conferir_ordem(b as Button)
		# O botão com o foco mostra a tag do A: continua depois do ícone e antes do texto.
		(pausa.get_node("%Sair") as Button).grab_focus()
		await _quadros(3)
		_conferir_ordem(pausa.get_node("%Sair"))
		_conferir_ordem(pausa.get_node("%Continuar"))


func test_largura_dos_paineis_nao_muda_entre_teclado_e_controle() -> void:
	# "Enter" e "Esc" são tags largas: com o ícone ao lado, o painel já tem folga para elas (layout estável).
	var inicial := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	inicial.configurar(true, "Save de teste")
	var pausa := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	pausa.mostrar_salvar(true)
	pausa.abrir(&"luta", true)
	var larguras := {}
	for d in [Entrada.CONTROLE, Entrada.TECLADO_MOUSE]:
		_disp(d)
		(inicial.get_node("%Continuar") as Button).grab_focus()
		await _quadros(4)
		larguras[d] = [(inicial.get_node("%Moldura") as Control).size.x, (inicial.get_node("%Continuar") as Control).size.x,
				(pausa.get_node("%Continuar") as Control).size.x]
	assert_array(larguras[Entrada.TECLADO_MOUSE]).is_equal(larguras[Entrada.CONTROLE])
