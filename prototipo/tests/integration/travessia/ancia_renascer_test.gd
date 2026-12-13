extends GdUnitTestSuite
## A anciã escaneada não renasce (segredos de Teralume): com o nome dela em EstadoJogo.ancias_escaneadas, o mundo
## montado de novo não a tem; as outras criaturas continuam.

## As anciãs vivem nas cenas próprias das regiões delas (plano de regiões); a da Costa serve de exemplo.
const CENA := "res://cenas/mundo/mares.tscn"


func after() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func test_ancia_escaneada_nao_volta_ao_montar_o_mundo() -> void:
	# Arrange
	Jogo.novo_jogo(42)
	Jogo.estado.ancias_escaneadas.append(&"Mares_Abissarca_Ancia")
	# Act
	var mundo := (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(mundo)
	await get_tree().physics_frame
	# Assert
	var nomes: Array[String] = []
	for c: Criatura in mundo.lista_criaturas():
		nomes.append(String(c.name))
	assert_bool(nomes.has("Mares_Abissarca_Ancia")).is_false()
	# As outras (sorteadas pela tabela de aparições) continuam.
	assert_int(nomes.size()).is_greater(0)
	mundo.free()
