extends GdUnitTestSuite
## Opções gravadas em Preferencias (sensibilidades, eixo Y, tela cheia) e o volume geral do Som. Usa arquivos de
## teste próprios: nunca toca o que o jogador escolheu.

const CAMINHO := "user://teste_preferencias_opcoes.cfg"
const CAMINHO_SOM := "user://teste_som_opcoes.cfg"

var _volume_geral_antes := 1.0


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()
	_volume_geral_antes = Som.volume_geral()
	Som.caminho_cfg = CAMINHO_SOM


func after_test() -> void:
	Som.definir_volume_geral(_volume_geral_antes, false)
	Som.caminho_cfg = Som.CAMINHO_CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO_SOM))
	Preferencias.caminho = ""
	Preferencias.recarregar()


func test_sensibilidades_comecam_em_1() -> void:
	assert_float(Preferencias.sensibilidade_analogico()).is_equal(1.0)
	assert_float(Preferencias.sensibilidade_mouse()).is_equal(1.0)


func test_sensibilidades_gravam_e_voltam_depois_de_recarregar() -> void:
	Preferencias.definir_sensibilidade_analogico(1.6)
	Preferencias.definir_sensibilidade_mouse(0.7)
	Preferencias.recarregar()
	assert_float(Preferencias.sensibilidade_analogico()).is_equal_approx(1.6, 0.001)
	assert_float(Preferencias.sensibilidade_mouse()).is_equal_approx(0.7, 0.001)


func test_sensibilidade_fora_dos_limites_e_limitada() -> void:
	Preferencias.definir_sensibilidade_mouse(9.0)
	assert_float(Preferencias.sensibilidade_mouse()).is_equal(Preferencias.SENSIBILIDADE_MAX)
	Preferencias.definir_sensibilidade_mouse(-3.0)
	assert_float(Preferencias.sensibilidade_mouse()).is_equal(Preferencias.SENSIBILIDADE_MIN)


func test_inverter_y_comeca_desligado_e_grava() -> void:
	assert_bool(Preferencias.inverter_y()).is_false()
	assert_float(Preferencias.sinal_eixo_y()).is_equal(1.0)
	Preferencias.definir_inverter_y(true)
	Preferencias.recarregar()
	assert_bool(Preferencias.inverter_y()).is_true()
	assert_float(Preferencias.sinal_eixo_y()).is_equal(-1.0)


func test_tela_cheia_comeca_desligada_e_grava() -> void:
	assert_bool(Preferencias.tela_cheia()).is_false()
	Preferencias.definir_tela_cheia(true)
	Preferencias.recarregar()
	assert_bool(Preferencias.tela_cheia()).is_true()


func test_aplicar_sem_janela_nao_muda_a_janela_e_nao_quebra() -> void:
	# Em headless (testes) a tela cheia só fica guardada.
	Preferencias.definir_tela_cheia(true)
	AplicarOpcoes.aplicar_ao_abrir()
	assert_bool(AplicarOpcoes.tem_janela()).is_false()


func test_volume_geral_grava_e_volta_depois_de_recarregar() -> void:
	Som.definir_volume_geral(0.4)
	Som.definir_volume_geral(1.0, false)
	assert_float(Som.volume_geral()).is_equal_approx(1.0, 0.01)
	Som._carregar_volumes()
	assert_float(Som.volume_geral()).is_equal_approx(0.4, 0.01)


func test_volume_geral_zero_muda_o_barramento_master() -> void:
	Som.definir_volume_geral(0.0, false)
	assert_float(Som.volume(Som.BUS_MASTER)).is_equal(0.0)
	assert_float(Som.volume_geral()).is_equal(0.0)
