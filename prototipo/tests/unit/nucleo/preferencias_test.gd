extends GdUnitTestSuite
## Preferencias (playtest de 2026-12-12): lado da câmera ao mirar e guia de controles visto, gravados à parte do jogo.

const CAMINHO := "user://teste_preferencias.cfg"


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = ""
	Preferencias.forcar_guia_automatico = false
	Preferencias.recarregar()


func test_lado_mira_comeca_no_ombro_direito() -> void:
	assert_float(Preferencias.lado_mira()).is_equal(Preferencias.LADO_DIREITO)


func test_lado_mira_grava_e_volta_depois_de_recarregar() -> void:
	Preferencias.definir_lado_mira(Preferencias.LADO_ESQUERDO)
	Preferencias.recarregar()
	assert_float(Preferencias.lado_mira()).is_equal(Preferencias.LADO_ESQUERDO)
	Preferencias.definir_lado_mira(5.0)
	assert_float(Preferencias.lado_mira()).is_equal(Preferencias.LADO_DIREITO)


func test_guia_visto_por_cena() -> void:
	assert_bool(Preferencias.guia_visto(&"salao")).is_false()
	Preferencias.marcar_guia_visto(&"salao")
	Preferencias.recarregar()
	assert_bool(Preferencias.guia_visto(&"salao")).is_true()
	assert_bool(Preferencias.guia_visto(&"regiao")).is_false()


func test_guia_automatico_so_na_primeira_vez_e_nunca_sem_tela_sem_forcar() -> void:
	# Os testes rodam sem tela: sem forçar, o guia não abre sozinho (não trava outras suítes).
	assert_bool(Preferencias.mostrar_guia_automatico(&"regiao")).is_false()
	Preferencias.forcar_guia_automatico = true
	assert_bool(Preferencias.mostrar_guia_automatico(&"regiao")).is_true()
	Preferencias.marcar_guia_visto(&"regiao")
	assert_bool(Preferencias.mostrar_guia_automatico(&"regiao")).is_false()
