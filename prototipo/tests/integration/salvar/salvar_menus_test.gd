extends GdUnitTestSuite
## Tela inicial e Pausa (salvar-e-carregar.md, AC 14–18): Continuar só com save legível; Novo jogo pede
## confirmação quando há save; save corrompido avisa e é guardado; "Salvar e sair" grava e encerra.
## Usa um caminho de teste em user:// e apaga tudo ao terminar.

const Fabrica := preload("res://tests/unit/salvar/fabrica_estado.gd")
const CAMINHO := "user://teste_salvar_menus.json"
const BLOQUEIO := "user://teste_salvar_bloqueio"

var _main: Node
var _raiz: Node
var _guardados: Array[String] = []
var _encerrou := 0


func before_test() -> void:
	Jogo.novo_jogo(42)
	Salvamento.new(CAMINHO).apagar()
	_guardados.clear()
	_encerrou = 0
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	if is_instance_valid(_main):
		_main.free()
	if is_instance_valid(_raiz):
		_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Salvamento.new(CAMINHO).apagar()
	for c in _guardados + [BLOQUEIO]:
		if c != "" and FileAccess.file_exists(c):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	Jogo.salvamento = null
	Jogo.novo_jogo(0)


func _esperar_ocioso() -> void:
	for i in 900:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO and Fluxo.tipo_atual != &"":
			break
	await get_tree().process_frame


func _abrir_main() -> TelaInicial:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.set(&"forcar_tela_inicial", true)
	_main.set(&"caminho_save", CAMINHO)
	add_child(_main)
	await get_tree().process_frame
	return _main.call(&"tela_inicial")


func _moldura_solta() -> void:
	_raiz = Node.new()
	var cena_atual := Node.new()
	cena_atual.process_mode = Node.PROCESS_MODE_PAUSABLE
	var interface := CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [cena_atual, interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(cena_atual, interface, pausa, transicao)


func _apertar(tela: Control, nome: String) -> void:
	(tela.get_node("%" + nome) as Button).pressed.emit()


func test_main_como_filha_vai_direto_ao_salao_sem_ligar_a_gravacao() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(_main)
	await _esperar_ocioso()
	assert_object(_main.call(&"tela_inicial")).is_null()
	assert_object(Fluxo.cena() as Salao).is_not_null()
	assert_object(Jogo.salvamento).is_null()


func test_sem_save_a_tela_inicial_nao_mostra_continuar() -> void:
	var tela := await _abrir_main()
	assert_object(tela).is_not_null()
	assert_bool(tela.continuar_visivel()).is_false()
	assert_str(Jogo.salvamento.caminho).is_equal(CAMINHO)
	assert_str(tela.botao_focado().name).is_equal("NovoJogo")


func test_continuar_carrega_o_save_e_vai_ao_salao() -> void:
	Salvamento.new(CAMINHO).salvar(Fabrica.completo())
	var tela := await _abrir_main()
	assert_bool(tela.continuar_visivel()).is_true()
	assert_str(tela.botao_focado().name).is_equal("Continuar")
	_apertar(tela, "Continuar")
	await _esperar_ocioso()
	assert_object(Fluxo.cena() as Salao).is_not_null()
	assert_object(_main.call(&"tela_inicial")).is_null()
	assert_int(Jogo.estado.semente_mundo).is_equal(Fabrica.SEMENTE_GRANDE)
	assert_str(String(Jogo.estado.ultimo_no)).is_equal("rocha")
	assert_str(String(Jogo.relogio.periodo())).is_equal("noite")


func test_novo_jogo_com_save_pede_confirmacao_e_substitui_o_save() -> void:
	Salvamento.new(CAMINHO).salvar(Fabrica.completo())
	var tela := await _abrir_main()
	_apertar(tela, "NovoJogo")
	assert_bool(tela.confirmacao_aberta()).is_true()
	# O foco abre no Começar jogo novo (a tag do A fica nele e a do B no Voltar).
	assert_str(tela.botao_focado().name).is_equal("Confirmar")
	_apertar(tela, "Voltar")
	assert_bool(tela.confirmacao_aberta()).is_false()
	_apertar(tela, "NovoJogo")
	_apertar(tela, "Confirmar")
	await _esperar_ocioso()
	assert_object(Fluxo.cena() as Salao).is_not_null()
	assert_int(Jogo.estado.semente_mundo).is_not_equal(Fabrica.SEMENTE_GRANDE)
	# A chegada ao Salão gravou o jogo novo por cima.
	var lido := Salvamento.new(CAMINHO).carregar()
	assert_int(lido.semente_mundo).is_equal(Jogo.estado.semente_mundo)


func test_save_corrompido_avisa_guarda_o_arquivo_e_deixa_so_novo_jogo() -> void:
	var f := FileAccess.open(CAMINHO, FileAccess.WRITE)
	f.store_string("não é json")
	f.close()
	var tela := await _abrir_main()
	_guardados.append(Jogo.salvamento.arquivo_guardado)
	assert_bool(tela.continuar_visivel()).is_false()
	assert_bool((tela.get_node("%Aviso") as Label).visible).is_true()
	assert_bool(FileAccess.file_exists(CAMINHO)).is_false()
	assert_bool(FileAccess.file_exists(Jogo.salvamento.arquivo_guardado)).is_true()
	# Novo jogo sem confirmação (o slot ficou livre).
	_apertar(tela, "NovoJogo")
	assert_bool(tela.confirmacao_aberta()).is_false()
	await _esperar_ocioso()
	assert_object(Fluxo.cena() as Salao).is_not_null()


func test_pausa_salvar_e_sair_grava_e_encerra() -> void:
	_moldura_solta()
	Fluxo.fades_zero = true
	Jogo.ativar_salvamento(CAMINHO)
	Fluxo.encerrar = func() -> void: _encerrou += 1
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	Jogo.salvamento.apagar()
	Jogo.registrar_no(&"bosque")
	Fluxo.pausar()
	var menu := Fluxo.menu_pausa()
	assert_bool((menu.get_node("%SalvarSair") as Button).visible).is_true()
	assert_str((menu.get_node("%Sair") as Button).text).is_equal("Sair sem salvar")
	_apertar(menu, "SalvarSair")
	assert_int(_encerrou).is_equal(1)
	assert_str(String(Salvamento.new(CAMINHO).carregar().ultimo_no)).is_equal("bosque")


func test_pausa_sem_gravacao_nao_mostra_salvar_e_sair() -> void:
	_moldura_solta()
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	Fluxo.pausar()
	var menu := Fluxo.menu_pausa()
	assert_bool((menu.get_node("%SalvarSair") as Button).visible).is_false()
	assert_str((menu.get_node("%Sair") as Button).text).is_equal("Sair do jogo")


func test_falha_ao_salvar_na_pausa_avisa_e_nao_encerra() -> void:
	_moldura_solta()
	# Um arquivo no lugar da pasta do save: a gravação falha.
	var f := FileAccess.open(BLOQUEIO, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	Jogo.ativar_salvamento(BLOQUEIO + "/slot.json")
	Fluxo.encerrar = func() -> void: _encerrou += 1
	Fluxo.pausar()
	var menu := Fluxo.menu_pausa()
	_apertar(menu, "SalvarSair")
	assert_int(_encerrou).is_equal(0)
	assert_bool((menu.get_node("%AvisoSalvar") as Label).visible).is_true()
	assert_bool(Fluxo.pausa_aberta()).is_true()

