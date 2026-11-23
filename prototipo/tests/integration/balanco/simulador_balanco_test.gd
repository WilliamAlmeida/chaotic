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
