extends GdUnitTestSuite
## DicaFoco (melhorias P3, 2026-12-13): no controle, a ajuda do elemento com foco aparece numa caixinha ao lado dele;
## no teclado e mouse, fica com o tooltip nativo.

var _dica: DicaFoco
var _antes: StringName


func before_test() -> void:
	_antes = Entrada.dispositivo
	_dica = auto_free(DicaFoco.new())
	add_child(_dica)


func after_test() -> void:
	Entrada.dispositivo = _antes


func _botao(texto_dica: String) -> Button:
	var b: Button = auto_free(Button.new())
	b.text = "Agilidade"
	b.tooltip_text = texto_dica
	b.position = Vector2(200, 200)
	b.size = Vector2(160, 40)
	add_child(b)
	return b


func test_no_controle_o_foco_mostra_a_ajuda_ao_lado() -> void:
	Entrada.dispositivo = Entrada.CONTROLE
	var b := _botao("Velocidade e esquiva.")
	b.grab_focus()
	await await_idle_frame()
	assert_bool(_dica.visivel()).is_true()
	assert_str(_dica.texto()).is_equal("Velocidade e esquiva.")


func test_no_teclado_nao_mostra() -> void:
	Entrada.dispositivo = Entrada.TECLADO_MOUSE
	_botao("Velocidade e esquiva.").grab_focus()
	await await_idle_frame()
	assert_bool(_dica.visivel()).is_false()


func test_sem_dica_ou_sem_foco_esconde() -> void:
	Entrada.dispositivo = Entrada.CONTROLE
	var com := _botao("Velocidade e esquiva.")
	var sem := _botao("")
	com.grab_focus()
	await await_idle_frame()
	sem.grab_focus()
	await await_idle_frame()
	assert_bool(_dica.visivel()).is_false()
