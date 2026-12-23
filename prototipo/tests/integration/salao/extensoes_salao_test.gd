extends GdUnitTestSuite
## Extensões do Salão além da Arena (greybox; production/planos/salao-expandido.md): o Observatório do Portal (terraço
## 3 m acima, com escada), o Anexo de Treino e o Claustro do Acervo. Para cada uma: o Explorador anda do átrio até a
## plataforma sem cair, as muretas da ponte (e da escada) e a borda seguram quem anda para fora, e a estação dela
## acende de perto e abre a tela certa (Saida → "Para onde?", Treino → conversa com a treinadora, Pasta → Acervo e, no canto,
## Consulta → Bestiário). O átrio só tem portões, e as setas de luz passam por eles.

## Abaixo disto (m) o Explorador caiu do Salão. Quem cai volta à chegada, então cada teste também confere onde ele
## parou.
const ALTURA_QUEDA := -0.5
## [nó em Extensoes, raio da plataforma (m), altura do piso (m), id da estação] (iguais a EXTENSOES e às estações de
## ferramentas/gerar_salao.py).
const EXTENSOES: Array[Array] = [
	["Observatorio", 7.5, 3.0, &"saida"],
	["AnexoTreino", 8.5, 0.0, &"treino"],
	["ClaustroAcervo", 9.0, 0.0, &"pasta"],
]
## Extensões de piso quadrado: nelas o raio é a metade do lado (QUADRADAS em gerar_salao.py).
const QUADRADAS: Array[String] = ["AnexoTreino"]

var _raiz: Node


func before_test() -> void:
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	var cena_atual := Node.new()
	var interface := CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [cena_atual, interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(cena_atual, interface, pausa, transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


## Salão pelo Fluxo, com o comando do Explorador vindo do teste. `com_scan`: uma carta escaneada (destrava as estações).
func _ir_ao_salao(com_scan: bool = true) -> Salao:
	if com_scan:
		var s := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
		s.data_scan = 10
		s.nova = false
		Jogo.registrar_scan(s)
		Jogo.consumir_cartas_novas()
	Fluxo.ir_para_salao()
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(5)
	return salao


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _extensao(salao: Salao, nome: String) -> Node3D:
	return salao.get_node("Extensoes/" + nome) as Node3D


## Rumo do átrio para a extensão, no plano.
func _eixo(ext: Node3D) -> Vector3:
	return Vector3(ext.global_position.x, 0.0, ext.global_position.z).normalized()


## Distância (m, no plano) de `p` ao centro da extensão.
func _no_plano(p: Vector3, ext: Node3D) -> float:
	return Vector2(p.x - ext.global_position.x, p.z - ext.global_position.z).length()


## Quanto (m) `p` está do centro da extensão rumo à borda: no piso quadrado vale o eixo mais distante (o canto fica
## além do raio e ainda é piso); no redondo, a distância.
func _rumo_a_borda(p: Vector3, ext: Node3D) -> float:
	if not QUADRADAS.has(String(ext.name)):
		return _no_plano(p, ext)
	var l := ext.global_transform.affine_inverse() * p
	return maxf(absf(l.x), absf(l.z))


## Põe o Explorador em `de` e o faz correr no rumo `rumo` (no plano XZ) por `quadros` quadros.
func _correr(salao: Salao, de: Vector3, rumo: Vector3, quadros: int) -> Explorador:
	var e := salao.explorador
	e.teleportar(Transform3D(Basis.IDENTITY, de))
	await _fisica(10)
	e.yaw_camera = atan2(-rumo.x, -rumo.z)
	e.direcao = Vector2(0.0, -1.0)
	e.correr = true
	await _fisica(quadros)
	e.zerar_comando()
	await _fisica(5)
	return e


func test_anda_do_atrio_ate_cada_extensao_sem_cair() -> void:
	var salao := await _ir_ao_salao()
	for dados: Array in EXTENSOES:
		var ext := _extensao(salao, dados[0])
		var raio: float = dados[1]
		var altura: float = dados[2]
		var e := await _correr(salao, _eixo(ext) * 12.5, _eixo(ext), 360)
		assert_float(_no_plano(e.global_position, ext)).override_failure_message(
				"%s: parou fora da plataforma em %s" % [dados[0], e.global_position]).is_less(raio)
		assert_float(e.global_position.y).override_failure_message(
				"%s: não subiu até o piso (y = %.2f)" % [dados[0], e.global_position.y]).is_greater(altura - 0.3)


func test_muretas_da_ponte_e_da_escada_seguram_quem_anda_de_lado() -> void:
	var salao := await _ir_ao_salao()
	for dados: Array in EXTENSOES:
		var ext := _extensao(salao, dados[0])
		var eixo := _eixo(ext)
		var lado := eixo.cross(Vector3.UP)
		var centro := ext.global_position.length()
		var raio: float = dados[1]
		var altura: float = dados[2]
		# Meio da ponte; na extensão alta, também o meio da escada (o Explorador cai sobre a rampa).
		var pontos: Array[Vector3] = [eixo * (centro - raio - 3.0)]
		if altura > 0.0:
			pontos = [eixo * 15.5, eixo * (centro - raio - 1.6) + Vector3.UP * (altura * 0.5 + 0.6)]
		for p: Vector3 in pontos:
			for sinal: float in [1.0, -1.0]:
				var e := await _correr(salao, p, lado * sinal, 90)
				assert_float(e.global_position.y).is_greater(ALTURA_QUEDA)
				assert_float(absf(e.global_position.dot(lado))).override_failure_message(
						"%s: escapou pela lateral em %s" % [dados[0], e.global_position]).is_less(2.1)


func test_borda_de_cada_extensao_segura_quem_anda_para_fora() -> void:
	var salao := await _ir_ao_salao()
	for dados: Array in EXTENSOES:
		var ext := _extensao(salao, dados[0])
		var raio: float = dados[1]
		var altura: float = dados[2]
		var eixo := _eixo(ext)
		var lado := eixo.cross(Vector3.UP)
		# Do meio da plataforma (um pouco para a ponte, fora das peças do centro) para o fundo e para os lados.
		var de := ext.global_position - eixo * 4.5 + Vector3.UP * (altura + 0.2)
		for rumo: Vector3 in [lado, -lado, (lado + eixo).normalized(), (-lado + eixo).normalized()]:
			var e := await _correr(salao, de, rumo, 150)
			assert_float(e.global_position.y).is_greater(altura - 0.3)
			assert_float(_rumo_a_borda(e.global_position, ext)).override_failure_message(
					"%s: passou da borda em %s" % [dados[0], e.global_position]).is_less(raio)


func test_estacao_de_cada_extensao_acende_e_abre_a_tela_certa() -> void:
	var salao := await _ir_ao_salao()
	var esperado := {&"saida": MapaDestinos, &"treino": ConversaRival, &"pasta": TelaPasta}
	# Com 2+ destinos liberados a Saída abre o mapa (com um só, viaja direto).
	Jogo.estado.destinos_liberados.assign([&"bosque", &"cinzas"])
	for dados: Array in EXTENSOES:
		var id: StringName = dados[3]
		var ext := _extensao(salao, dados[0])
		var estacao := ext.get_node(NodePath(String(id).capitalize())) as Node3D
		# Na frente da estação (do lado da ponte).
		salao.explorador.teleportar(Transform3D(Basis.IDENTITY, estacao.global_position - _eixo(ext) * 2.2
				+ Vector3.UP * 0.2))
		await _fisica(10)
		assert_str(String(salao.estacao_proxima)).is_equal(String(id))
		var tela := salao.interagir(id)
		assert_object(tela).override_failure_message("%s: não abriu nada" % id).is_not_null()
		assert_bool(is_instance_of(tela, esperado[id])).override_failure_message(
				"%s: abriu %s" % [id, tela]).is_true()
		salao.fechar_camada()
		await _fisica(3)


func test_livro_do_bestiario_no_canto_do_claustro_abre_sem_scan() -> void:
	var salao := await _ir_ao_salao(false)
	var livro := salao.estacao(Salao.ESTACAO_CONSULTA)
	salao.explorador.teleportar(Transform3D(Basis.IDENTITY, livro.global_position + livro.global_basis.z * 1.2))
	await _fisica(10)
	assert_str(String(salao.estacao_proxima)).is_equal("consulta")
	assert_object(salao.interagir(Salao.ESTACAO_CONSULTA)).is_instanceof(TelaBestiario)


func test_atrio_so_tem_portoes_e_nenhuma_estacao() -> void:
	var salao := await _ir_ao_salao()
	assert_object(salao.get_node_or_null(^"Estacoes")).is_null()
	for portao: Node3D in salao.get_node(^"Portoes").get_children():
		salao.explorador.teleportar(Transform3D(Basis.IDENTITY, portao.global_position))
		await _fisica(4)
		assert_str(String(salao.estacao_proxima)).is_empty()
		assert_bool((portao as EstacaoSalao).ativa).is_true()


func test_setas_de_luz_passam_pelo_portao_ate_cada_estacao() -> void:
	var salao := await _ir_ao_salao()
	for dados: Array in EXTENSOES:
		var ext := _extensao(salao, dados[0])
		var destino := salao.estacao(dados[3])
		salao.explorador.teleportar((salao.get_node(^"Spawns/Inicio") as Node3D).global_transform)
		await _fisica(3)
		salao.rastro.recalcular(destino.global_position)
		# Fora do átrio, toda seta está sobre a ponte ou a plataforma, e no chão delas.
		var na_ponte := 0
		for i in salao.rastro.n_pegadas():
			var p := salao.rastro.pegada(i)
			if Vector2(p.x, p.z).length() < CaminhoExtensoes.RAIO_ATRIO:
				continue
			na_ponte += 1
			assert_float(absf(p.dot(_eixo(ext).cross(Vector3.UP)))).override_failure_message(
					"%s: seta fora da ponte em %s" % [dados[0], p]).is_less(2.0)
			assert_float(p.y).is_between(-0.1, float(dados[2]) + 0.3)
		assert_int(na_ponte).is_greater(5)


func test_volta_da_luta_chega_no_rival_ou_no_painel_de_treino() -> void:
	var salao := await _ir_ao_salao()
	var inicio := (salao.get_node(^"Spawns/Inicio") as Node3D).global_position
	assert_float(salao.explorador.global_position.distance_to(inicio)).is_less(0.5)
	for npc: NpcDados in Dados.npcs_em_ordem():
		salao.configurar({"rival": StringName(npc.id)})
		await _fisica(10)
		var base := salao.bases_rivais.base(npc)
		assert_float(_no_plano(salao.explorador.global_position, base)).is_between(1.0, 1.7)
		# De frente para o rival (o Explorador olha para -Z).
		var olhar := -salao.explorador.global_basis.z
		assert_float(olhar.dot((base.global_position - salao.explorador.global_position).normalized())).is_greater(0.7)
		# Nenhum rival em cima da câmera (o Vigia tapava o canto da tela na volta para o Novato).
		for outra in salao.bases_rivais.bases():
			var perto := _no_plano(salao.get_viewport().get_camera_3d().global_position, outra)
			assert_float(perto).override_failure_message("volta para %s: %s a %.1f m da câmera" % [npc.nome, outra.npc.nome,
					perto]).is_greater(2.5)
	salao.configurar({"abrir_treino": true})
	await _fisica(10)
	assert_str(String(salao.estacao_proxima)).is_equal("treino")
