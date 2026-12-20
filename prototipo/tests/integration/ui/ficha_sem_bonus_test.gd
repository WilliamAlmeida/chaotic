extends GdUnitTestSuite
## Ficha de poder do Acervo com o aviso "sem bônus de elemento" (frente H5): a ficha não muda de tamanho e a linha de
## números (dano, aviso e recarga) cabe, mesmo com dois elementos no poder.

var _nos: Array[Node] = []


func after_test() -> void:
	for n in _nos:
		if is_instance_valid(n):
			n.free()
	_nos.clear()


func _poder(elementos: Array[String]) -> PoderDados:
	var p := PoderDados.new()
	p.id = "teste_h5"
	p.nome = "Nome de habilidade bem longo"
	p.dano_base = 12.0
	p.custo = 3
	for el in elementos:
		p.bonus_elemento[el] = 6
	return p


func _ficha(p: PoderDados, time: Array) -> FichaDeck:
	var coluna := VBoxContainer.new()
	coluna.custom_minimum_size.x = 640
	add_child(coluna)
	_nos.append(coluna)
	var ficha := (load("res://cenas/ui/pasta/ficha_deck.tscn") as PackedScene).instantiate() as FichaDeck
	coluna.add_child(ficha)
	ficha.definir(p, false, time, 7.2, false)
	return ficha


func test_ficha_com_aviso_tem_o_mesmo_tamanho_da_ficha_com_bonus() -> void:
	var com_bonus := _ficha(_poder(["brasa"]), ["brasa"])
	var sem_bonus := _ficha(_poder(["mare"]), ["brasa"])
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(com_bonus.sem_bonus()).is_false()
	assert_bool(sem_bonus.sem_bonus()).is_true()
	assert_vector(sem_bonus.size).is_equal_approx(com_bonus.size, Vector2(0.5, 0.5))


func test_linha_de_numeros_com_aviso_cabe_ate_com_dois_elementos() -> void:
	var casos: Array[Array] = [["mare"], ["mare", "tempestade"]]
	for caso in casos:
		var elementos: Array[String] = []
		elementos.assign(caso)
		var ficha := _ficha(_poder(elementos), ["brasa"])
		await get_tree().process_frame
		await get_tree().process_frame
		var numeros := ficha.get_node("%Numeros") as Control
		assert_bool(ficha.sem_bonus()).is_true()
		assert_float(ficha.largura_numeros_sem_bonus()).is_less_equal(numeros.size.x)


func test_poder_bloqueado_e_neutro_nao_levam_aviso() -> void:
	var inata := _ficha(_poder(["mare"]), ["brasa"])
	inata.bloqueada = true
	assert_bool(inata.sem_bonus()).is_false()
	var neutro := _ficha(_poder([]), ["brasa"])
	assert_bool(neutro.sem_bonus()).is_false()
