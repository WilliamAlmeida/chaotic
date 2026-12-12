extends GdUnitTestSuite
## Jogo.salvar_jogo / carregar_jogo (salvar-e-carregar.md, AC 8–10): o relógio do mundo volta como estava, e o
## jogo novo (o que os testes chamam) não lê nem grava nada com a gravação desligada.

const Fabrica := preload("res://tests/unit/salvar/fabrica_estado.gd")
const CAMINHO := "user://teste_salvar_jogo.json"


func after_test() -> void:
	if Jogo.salvamento != null:
		Jogo.salvamento.apagar()
	Jogo.salvamento = null
	Jogo.novo_jogo(0)


func test_gravacao_vem_desligada_e_jogo_novo_nao_toca_no_disco() -> void:
	var jogo: Node = auto_free(preload("res://scripts/jogo.gd").new())
	jogo.novo_jogo(42)
	assert_object(jogo.get(&"salvamento")).is_null()
	assert_int(jogo.call(&"salvar_jogo")).is_equal(ERR_UNAVAILABLE)
	assert_bool(jogo.call(&"carregar_jogo")).is_false()
	assert_object(Jogo.salvamento).is_null()


func test_carregar_devolve_periodo_tempo_climas_e_historico_ao_relogio() -> void:
	Jogo.ativar_salvamento(CAMINHO)
	Jogo.novo_jogo(42)
	Jogo.relogio.avancar(Jogo.relogio.ajustes.duracao(Jogo.relogio.periodo()) + 3.5)
	Jogo.relogio.descansar()
	Jogo.relogio.avancar(2.25)
	var antes: EstadoJogo = Jogo.estado.duplicate_deep()
	assert_int(Jogo.salvar_jogo()).is_equal(OK)
	Jogo.novo_jogo(7)
	assert_bool(Jogo.carregar_jogo()).is_true()
	assert_array(Fabrica.diferencas(antes, Jogo.estado)).is_empty()
	assert_str(String(Jogo.relogio.periodo())).is_equal(String(antes.periodo))
	assert_float(Jogo.relogio.tempo_decorrido()).is_equal(antes.tempo_no_periodo)
	for id: StringName in antes.climas:
		assert_str(String(Jogo.relogio.clima(id))).is_equal(String(antes.climas[id]))
	# A próxima virada sorteia igual à do jogo que não foi salvo (mesma semente, mesmo nº de viradas e histórico).
	var referencia: EstadoJogo = antes.duplicate_deep()
	var relogio_ref := RelogioMundo.new()
	relogio_ref.ligar(referencia)
	relogio_ref.descansar()
	Jogo.relogio.descansar()
	assert_dict(Jogo.estado.climas).is_equal(referencia.climas)
	relogio_ref.free()


func test_carregar_sem_save_mantem_o_estado_atual() -> void:
	Jogo.ativar_salvamento(CAMINHO)
	Jogo.novo_jogo(42)
	var atual := Jogo.estado
	assert_bool(Jogo.carregar_jogo()).is_false()
	assert_object(Jogo.estado).is_same(atual)


func test_save_editado_com_periodo_invalido_volta_ao_dia() -> void:
	var s := Jogo.ativar_salvamento(CAMINHO)
	var e := Fabrica.completo()
	e.periodo = &"meia_noite_e_meia"
	e.ultimo_no = &""
	s.salvar(e)
	assert_bool(Jogo.carregar_jogo()).is_true()
	assert_str(String(Jogo.estado.periodo)).is_equal(String(RegrasTempo.DIA))
	assert_float(Jogo.estado.tempo_no_periodo).is_equal(0.0)
	assert_str(String(Jogo.estado.ultimo_no)).is_equal(String(Jogo.NO_INICIAL))
