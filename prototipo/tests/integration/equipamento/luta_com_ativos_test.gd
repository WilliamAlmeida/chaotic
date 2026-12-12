extends GdUnitTestSuite
## Lutas IA x IA com o equipamento multiuso (design/gdd/equipamento-multiuso.md, AC 13): com os ativos de ambiente
## saindo, a luta termina com vencedor, sem erro de script, e a mesma semente dá as mesmas lutas (ADR-0005).
## Roda o simulador de balanço em subprocesso com --fixed-fps, como simulador_balanco_test.gd.

const ESPECIES := "fumarel,craguil"
const LUTAS := 2


## Linhas "Luta:" e "Ativos:" e as de erro de uma execução.
func _rodar() -> Dictionary:
	var saida: Array = []
	var args: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path",
		ProjectSettings.globalize_path("res://"), "res://ferramentas/simular_balanco.tscn", "--",
		"--especies=" + ESPECIES, "--sementes=1", "--semente=3", "--sem-arquivo", "--equipamento=rodizio"]
	OS.execute(OS.get_executable_path(), args, saida, true)
	var lutas: Array[String] = []
	var ativos: Array[String] = []
	var erros: Array[String] = []
	for bloco: Variant in saida:
		for linha: String in String(bloco).split("\n"):
			if linha.begins_with("Luta:"):
				lutas.append(linha.strip_edges())
			elif linha.begins_with("Ativos:"):
				ativos.append(linha.strip_edges())
			elif linha.contains("SCRIPT ERROR"):
				erros.append(linha.strip_edges())
	return {"lutas": lutas, "ativos": ativos, "erros": erros}


## Soma os usos de ativo de uma linha "Ativos: a (eq) N, b (eq) M".
func _usos(linha: String) -> int:
	var total := 0
	for parte in linha.trim_prefix("Ativos:").split(","):
		total += int(parte.strip_edges().get_slice(" ", 2))
	return total


func test_luta_com_ativos_termina_sem_erro_e_deterministica() -> void:
	var r := _rodar()
	var lutas: Array[String] = r["lutas"]
	var ativos: Array[String] = r["ativos"]
	assert_array(r["erros"] as Array).is_empty()
	assert_int(lutas.size()).is_equal(LUTAS)
	assert_int(ativos.size()).is_equal(LUTAS)
	var usos := 0
	for i in LUTAS:
		assert_bool(lutas[i].contains("vencedor fumarel") or lutas[i].contains("vencedor craguil")) \
			.override_failure_message("luta sem vencedor: " + lutas[i]).is_true()
		usos += _usos(ativos[i])
	# Os ativos de fato saíram durante as lutas.
	assert_int(usos).is_greater(0)
	var de_novo := _rodar()
	assert_array(de_novo["lutas"] as Array).is_equal(lutas)
	assert_array(de_novo["ativos"] as Array).is_equal(ativos)


## A luta do Marco A (Fumarel com o kit da Rede, que leva o Broquel de Cinza, contra o Novato): a parede é erguida e
## quebrada durante a luta. Regressão do bloco quebrado que travava UsoEquipamento.processar com erro de script.
func test_luta_contra_o_novato_com_parede_sem_erro_de_script() -> void:
	var saida: Array = []
	var args: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path",
		ProjectSettings.globalize_path("res://"), "--", "--simular-novato=3", "--semente=11"]
	OS.execute(OS.get_executable_path(), args, saida, true)
	var texto := "\n".join(saida.map(func(b: Variant) -> String: return String(b)))
	assert_bool(texto.contains("Contra o Novato:")).override_failure_message(texto.right(2000)).is_true()
	assert_bool(texto.contains("SCRIPT ERROR")).override_failure_message(texto.right(2000)).is_false()
