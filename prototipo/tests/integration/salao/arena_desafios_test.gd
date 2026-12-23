extends GdUnitTestSuite
## Arena de Desafios, a extensão leste do Salão (greybox; production/planos/salao-expandido.md): o Explorador anda do
## portão do Desafiar até o miradouro pela ponte sem cair, as muretas da ponte, a borda do miradouro e o resto da
## mureta do átrio seguram quem anda para fora, e as bases dos rivais ficam no miradouro.

## Quadros de física com o comando segurado em cada caminhada (a 6 m/s, mais que o bastante para cada trecho).
const QUADROS_ANDANDO := 240
## Abaixo disto (m) o Explorador caiu do Salão. Quem cai volta à chegada, então cada teste também confere onde ele
## parou.
const ALTURA_QUEDA := -0.5
## Raio do miradouro (m), igual ao RAIO_ARENA de ferramentas/gerar_salao.py.
const RAIO_ARENA := 9.0

var _raiz: Node
var _salao: Salao


func before_test() -> void:
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	add_child(_raiz)
	_salao = (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
	_raiz.add_child(_salao)
	# O comando vem do teste: o ControleExplorador não lê a entrada nem mexe no rumo.
	(_salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(5)


func after_test() -> void:
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _centro_arena() -> Vector3:
	return (_salao.get_node(^"Extensoes/ArenaDesafios") as Node3D).global_position


## Põe o Explorador em `de` e o faz correr no rumo `rumo` (direção no plano XZ) por `quadros` quadros.
func _correr(de: Vector3, rumo: Vector3, quadros: int = QUADROS_ANDANDO) -> Explorador:
	var e := _salao.explorador
	e.teleportar(Transform3D(Basis.IDENTITY, de))
	await _fisica(3)
	e.yaw_camera = atan2(-rumo.x, -rumo.z)
	e.direcao = Vector2(0.0, -1.0)
	e.correr = true
	await _fisica(quadros)
	e.zerar_comando()
	await _fisica(3)
	return e


func test_anda_do_portao_do_desafiar_ate_o_miradouro() -> void:
	var centro := _centro_arena()
	var eixo := Vector3(centro.x, 0.0, centro.z).normalized()
	var e := await _correr(eixo * 10.2, eixo, 300)
	# Atravessou a ponte e parou dentro do miradouro (no projetor do meio), sem cair.
	assert_float(e.global_position.y).is_greater(ALTURA_QUEDA)
	assert_float(e.global_position.dot(eixo)).is_greater(centro.length() - 3.0)
	assert_float(Vector2(e.global_position.x - centro.x, e.global_position.z - centro.z).length()).is_less(RAIO_ARENA)


func test_muretas_da_ponte_seguram_quem_anda_de_lado() -> void:
	var centro := _centro_arena()
	var eixo := Vector3(centro.x, 0.0, centro.z).normalized()
	var lado := eixo.cross(Vector3.UP)
	for sinal: float in [1.0, -1.0]:
		var e := await _correr(eixo * 20.0, lado * sinal, 90)
		assert_float(e.global_position.y).is_greater(ALTURA_QUEDA)
		assert_float(absf(e.global_position.dot(lado))).is_less(2.1)


func test_borda_do_miradouro_segura_quem_anda_para_fora() -> void:
	var centro := _centro_arena()
	for rumo: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 1).normalized()]:
		var e := await _correr(centro, rumo, 150)
		assert_float(e.global_position.y).is_greater(ALTURA_QUEDA)
		assert_float(Vector2(e.global_position.x - centro.x, e.global_position.z - centro.z).length()).is_less(RAIO_ARENA)


func test_mureta_do_atrio_fecha_ao_lado_da_ponte() -> void:
	var centro := _centro_arena()
	var eixo := Vector3(centro.x, 0.0, centro.z).normalized()
	var lado := eixo.cross(Vector3.UP)
	# Ao lado da boca da ponte, andando para fora do átrio: a barreira da borda segura. (Quem cai do Salão volta à
	# chegada, então o teste exige que ele tenha parado encostado na barreira, 14,45 m do centro.)
	for sinal: float in [1.0, -1.0]:
		var e := await _correr(eixo * 13.0 + lado * sinal * 2.9, eixo, 90)
		assert_float(e.global_position.y).is_greater(ALTURA_QUEDA)
		assert_float(e.global_position.dot(eixo)).is_between(13.5, 14.45)


func test_bases_dos_rivais_ficam_no_miradouro() -> void:
	var centro := _centro_arena()
	for b in _salao.bases_rivais.bases():
		var p := b.global_position
		assert_float(Vector2(p.x - centro.x, p.z - centro.z).length()).is_less(RAIO_ARENA - 2.0)


func test_projetor_mostra_a_criatura_do_rival_de_quem_se_chega_perto() -> void:
	# Arrange: carta escaneada (projetor ligado) e os dois primeiros rivais conhecidos.
	var ordem := Dados.npcs_em_ordem()
	Jogo.estado.npcs_conhecidos.assign([StringName(ordem[0].id), StringName(ordem[1].id)])
	var bases := _salao.bases_rivais
	bases.mostrar(ordem, Jogo.estado.npcs_vencidos)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	var projetor := _salao.get_node(Salao.HOLOGRAMA) as HologramaMonstro
	for i: int in [0, 1]:
		# Act
		_salao.explorador.teleportar(Transform3D(Basis.IDENTITY, bases.base(ordem[i]).ponto_frente()))
		await _fisica(4)
		# Assert
		assert_object(bases.base_proxima).is_same(bases.base(ordem[i]))
		assert_object(_salao._npc_holograma).is_same(ordem[i])
		assert_bool(projetor.tem_monstro()).is_true()
	# Rival ainda não encontrado: a criatura dele é segredo, fica o marcador vazio.
	_salao.explorador.teleportar(Transform3D(Basis.IDENTITY, bases.base(ordem[5]).ponto_frente()))
	await _fisica(4)
	assert_bool(projetor.tem_monstro()).is_false()


func test_projetor_selos_e_semicirculo_das_bases_ficam_no_centro_do_piso() -> void:
	var centro := _centro_arena()
	var no_centro: Array[Vector3] = []
	for nome: String in ["Holograma", "Selo", "SeloFora"]:
		no_centro.append((_salao.get_node("Extensoes/ArenaDesafios/" + nome) as Node3D).global_position)
	for p in no_centro:
		assert_float(Vector2(p.x - centro.x, p.z - centro.z).length()).is_less(0.01)
	# As seis bases ficam todas à mesma distância do centro.
	var distancias: Array[float] = []
	for b in _salao.bases_rivais.bases():
		var p := (b.get_parent() as Node3D).global_position
		distancias.append(Vector2(p.x - centro.x, p.z - centro.z).length())
	assert_float(distancias.max() - distancias.min()).is_less(0.01)
