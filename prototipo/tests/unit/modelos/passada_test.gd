extends GdUnitTestSuite
## Passada das criaturas: nenhuma pode parecer arrastada (as patas em apoio recuam na velocidade informada pela cena) e toda criatura troca o andar pela corrida, na luta e no mundo.

## Amostras por clipe e altura (m) acima do ponto mais baixo em que a pata conta como apoiada.
const AMOSTRAS := 200
const FOLGA_APOIO := 0.004
## Diferença aceita entre a velocidade medida na pata e a informada pela cena.
const TOLERANCIA := 0.15


func _modelo(id: StringName) -> ModeloGlb:
	var modelo := auto_free(Dados.monstro(id).cena.instantiate()) as ModeloGlb
	add_child(modelo)
	return modelo


## Velocidade média (m/s) com que o osso recua enquanto está apoiado, no clipe em ritmo normal.
func _velocidade_da_pata(modelo: ModeloGlb, clipe: StringName, osso: String) -> float:
	var esqueleto := modelo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var indice := esqueleto.find_bone(osso)
	var duracao := modelo.animacoes.get_animation(clipe).length
	var pontos: Array[Vector3] = []
	modelo.arvore.active = false
	modelo.animacoes.play(clipe)
	for i in AMOSTRAS:
		modelo.animacoes.seek(duracao * i / AMOSTRAS, true)
		pontos.append(esqueleto.global_transform * esqueleto.get_bone_global_pose(indice).origin)
	var chao := INF
	for p in pontos:
		chao = minf(chao, p.y)
	var soma := 0.0
	var apoiados := 0
	for i in AMOSTRAS - 1:
		if pontos[i].y < chao + FOLGA_APOIO and pontos[i + 1].y < chao + FOLGA_APOIO:
			soma += (pontos[i + 1].z - pontos[i].z) / (duracao / AMOSTRAS)
			apoiados += 1
	return soma / maxi(1, apoiados)


## Criaturas com pernas e os ossos que apoiam no chão; as outras voam ou flutuam.
const QUATRO: Array[String] = ["Hand.L", "Hand.R", "Toe.L", "Toe.R"]
const DUAS: Array[String] = ["Toe.L", "Toe.R"]
const PATAS := {&"fumarel": QUATRO, &"abissarca": QUATRO, &"cindravil": QUATRO, &"craguil": QUATRO, &"braseonte": QUATRO,
	&"dunamonte": DUAS, &"talhuno": DUAS, &"velamar": DUAS, &"sirocal": DUAS}


func test_patas_acompanham_o_chao() -> void:
	for id: StringName in PATAS:
		var modelo := _modelo(id)
		var esperadas := {&"andar": modelo.velocidade_andar, &"correr": modelo.velocidade_correr}
		for clipe: StringName in esperadas:
			var esperada: float = esperadas[clipe]
			for pata: String in PATAS[id]:
				var medida := _velocidade_da_pata(modelo, clipe, pata)
				assert_float(medida) \
					.override_failure_message("%s, %s, %s: %.2f m/s, esperado %.2f" % [id, clipe, pata, medida, esperada]) \
					.is_between(esperada * (1.0 - TOLERANCIA), esperada * (1.0 + TOLERANCIA))


func test_ritmo_cobre_as_velocidades_do_jogo() -> void:
	var criatura := AjustesCriatura.new()
	for id: StringName in PATAS:
		var modelo := _modelo(id)
		modelo.escala_base = Dados.monstro(id).escala
		var luta := Atributos.velocidade(Dados.monstro(id).agilidade, AjustesCombate.new())
		for v: float in [criatura.velocidade_cautela, criatura.velocidade_rotina, criatura.velocidade_alerta, luta]:
			modelo.animar_mundo(Vector3(v, 0.0, 0.0), "")
			var natural := modelo.velocidade_correr if modelo._atual == "correr" else modelo.velocidade_andar
			assert_float(float(modelo.arvore.get(ModeloGlb.PARAM_VELOCIDADE)) * natural * modelo.escala_base) \
				.override_failure_message("%s a %.1f m/s: as patas escorregam" % [id, v]).is_equal_approx(v, 0.01)


func test_toda_criatura_anda_devagar_e_corre_em_alerta_no_mundo() -> void:
	var ajustes := AjustesCriatura.new()
	for m: MonstroDados in Dados.catalogo.monstros:
		var modelo := _modelo(StringName(m.id))
		modelo.animar_mundo(Vector3(ajustes.velocidade_rotina, 0.0, 0.0), "")
		assert_str(modelo._atual).override_failure_message("%s na rotina" % m.id).is_equal("andar")
		modelo.animar_mundo(Vector3(ajustes.velocidade_alerta, 0.0, 0.0), "")
		assert_str(modelo._atual).override_failure_message("%s em alerta" % m.id).is_equal("correr")
