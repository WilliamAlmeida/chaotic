extends GdUnitTestSuite
## Determinismo da luta (ADR-0005; combate-na-rede.md AC 15): duas execuções de --simular com a mesma
## semente dão as mesmas lutas. Roda o executável do próprio Godot em subprocesso, com --fixed-fps
## para não depender do relógio. Story luta-com-carta/001.

const SEMENTE := 1234
const LUTAS := 2


func _rodar() -> Array[String]:
	var saida: Array = []
	var args: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path",
		ProjectSettings.globalize_path("res://"), "--", "--simular=%d" % LUTAS, "--semente=%d" % SEMENTE]
	OS.execute(OS.get_executable_path(), args, saida, true)
	var linhas: Array[String] = []
	for bloco: Variant in saida:
		for linha: String in String(bloco).split("\n"):
			if linha.begins_with("Partida:"):
				linhas.append(linha.strip_edges())
	return linhas


func test_mesma_semente_mesmas_lutas() -> void:
	var a := _rodar()
	var b := _rodar()
	assert_int(a.size()).is_equal(LUTAS)
	assert_array(a).is_equal(b)
