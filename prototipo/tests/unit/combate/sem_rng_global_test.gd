extends GdUnitTestSuite
## Varredura: a lógica da luta não chama aleatoriedade global (ADR-0005; story luta-com-carta/001).
## Chamada em instância (rng.randf()) é permitida; a global, não.

const ARQUIVOS: Array[String] = [
	"res://scripts/batalha.gd",
	"res://scripts/lutador.gd",
	"res://scripts/controle_ia.gd",
	"res://scripts/controle_jogador.gd",
	"res://scripts/cenario/perigo.gd",
	"res://scripts/dados.gd",
	"res://scripts/projetil.gd",
	"res://scripts/componentes/mao_cartas.gd",
	"res://scripts/componentes/cantico.gd",
	"res://scripts/componentes/passivas.gd",
	"res://scripts/nucleo/combate.gd",
	"res://scripts/nucleo/atributos.gd",
]
const GLOBAIS: Array[String] = ["randf", "randi", "randf_range", "randi_range", "randfn", "randomize", "seed"]
const METODOS: Array[String] = ["shuffle", "pick_random"]


func _achados(texto: String, arquivo: String) -> Array[String]:
	var r: Array[String] = []
	for nome: String in GLOBAIS:
		var re := RegEx.new()
		re.compile("(?<![\\w.])" + nome + "\\s*\\(")
		if re.search(texto) != null:
			r.append("%s: %s()" % [arquivo, nome])
	for nome: String in METODOS:
		var re := RegEx.new()
		re.compile("\\." + nome + "\\s*\\(")
		if re.search(texto) != null:
			r.append("%s: .%s()" % [arquivo, nome])
	return r


func test_arquivos_da_luta_sem_rng_global() -> void:
	var achados: Array[String] = []
	for arq: String in ARQUIVOS:
		assert_bool(FileAccess.file_exists(arq)).override_failure_message("falta " + arq).is_true()
		achados.append_array(_achados(FileAccess.get_file_as_string(arq), arq))
	assert_array(achados).is_empty()


func test_lutador_nao_cria_gerador_proprio() -> void:
	var texto := FileAccess.get_file_as_string("res://scripts/lutador.gd")
	assert_bool(texto.contains("RandomNumberGenerator.new(")).is_false()


func test_a_varredura_detecta_chamada_global() -> void:
	assert_array(_achados("var x := randf()", "x")).has_size(1)
	assert_array(_achados("lista.shuffle()", "x")).has_size(1)
	assert_array(_achados("var x := rng.randf()", "x")).is_empty()
