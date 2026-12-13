extends GdUnitTestSuite
## Geografia do mundo de Teralume (MapaTeralume) e dados das regiões (BiomaDados): região por ponto nos centros e
## nas faixas de transição, pesos somando 1, relevo suave até os Nós e a tabela de pesos de clima do
## documento (design/conteudo/mundo-de-teralume.md).

const CENTROS := {&"bosque": Vector2(0, 0), &"cinzas": Vector2(0, -110), &"mares": Vector2(0, 110),
	&"rocha": Vector2(-110, 0), &"dunas": Vector2(110, 0)}
## Pesos do documento: região -> {periodo: [limpo, chuva, nevoa, vento, calor]}.
const PESOS_DOC := {
	&"bosque": {&"amanhecer": [35, 30, 35, 0, 0], &"noite": [35, 30, 35, 0, 0]},
	&"cinzas": {&"dia": [30, 0, 0, 20, 50], &"noite": [50, 0, 20, 30, 0]},
	&"mares": {&"dia": [25, 45, 30, 0, 0], &"noite": [25, 45, 30, 0, 0]},
	&"rocha": {&"entardecer": [55, 0, 20, 25, 0], &"noite": [55, 0, 20, 25, 0]},
	&"dunas": {&"amanhecer": [15, 0, 0, 45, 40], &"noite": [60, 0, 0, 40, 0]},
}


func test_centro_de_cada_regiao_e_puro() -> void:
	for id: StringName in CENTROS:
		var p: Vector2 = CENTROS[id]
		var info := MapaTeralume.regiao_em(p.x, p.y)
		assert_str(String(info["id"])).is_equal(String(id))
		assert_float(float(info["mistura"])).is_less(0.01)


func test_faixa_radial_entre_bosque_e_faccao() -> void:
	# A borda ondula até ONDULACAO_RAIO: fora disso (mais meia faixa) a região é pura.
	var folga := MapaTeralume.FAIXA * 0.5 + MapaTeralume.ONDULACAO_RAIO + 0.5
	assert_float(MapaTeralume.pesos(0, -(MapaTeralume.RAIO_BOSQUE - folga))[0]).is_equal_approx(1.0, 0.001)
	assert_float(MapaTeralume.pesos(0, -(MapaTeralume.RAIO_BOSQUE + folga))[1]).is_equal_approx(1.0, 0.001)
	# No caminho entre as duas há um ponto de mistura meio a meio entre Bosque e Cinzas.
	var maior_mistura := 0.0
	for k: int in 61:
		var r := MapaTeralume.RAIO_BOSQUE - folga + k * (2.0 * folga / 60.0)
		var info := MapaTeralume.regiao_em(0, -r)
		var w := MapaTeralume.pesos(0, -r)
		assert_float(w[0] + w[1]).is_equal_approx(1.0, 0.001)
		maior_mistura = maxf(maior_mistura, float(info["mistura"]))
	assert_float(maior_mistura).is_greater(0.45)


func test_faixa_entre_duas_faccoes_na_diagonal() -> void:
	# Nordeste (-45°): entre Cinzas (Norte) e Dunas (Leste). Atravessando a diagonal a 110 m do centro, os pesos
	# passam de uma região à outra com um ponto meio a meio; longe da linha (meia faixa + ondulação) é uma só.
	var r := 110.0
	var centro := Vector2(cos(-PI / 4.0), sin(-PI / 4.0)) * r
	var lado := Vector2(-centro.y, centro.x).normalized()
	var alcance := MapaTeralume.FAIXA * 0.5 + r * MapaTeralume.ONDULACAO_ANGULO + 1.0
	var melhor := 0.0
	for k: int in 81:
		var p := centro + lado * lerpf(-alcance, alcance, k / 80.0)
		var w := MapaTeralume.pesos(p.x, p.y)
		assert_float(w[1] + w[4]).is_equal_approx(1.0, 0.001)
		melhor = maxf(melhor, minf(w[1], w[4]))
	assert_float(melhor).is_greater(0.45)
	var a := centro + lado * alcance
	var b := centro - lado * alcance
	assert_float(maxf(MapaTeralume.pesos(a.x, a.y)[1], MapaTeralume.pesos(a.x, a.y)[4])).is_equal_approx(1.0, 0.001)
	assert_float(maxf(MapaTeralume.pesos(b.x, b.y)[1], MapaTeralume.pesos(b.x, b.y)[4])).is_equal_approx(1.0, 0.001)


func test_pesos_somam_um() -> void:
	var pontos: Array[Vector2] = [Vector2(3, 5), Vector2(-50, 20), Vector2(57, -57), Vector2(-120, 130), Vector2(150, 2),
		Vector2(-1, -160), Vector2(40, 52), Vector2(0, 0)]
	for p: Vector2 in pontos:
		var soma := 0.0
		for v: float in MapaTeralume.pesos(p.x, p.y):
			soma += v
		assert_float(soma).is_equal_approx(1.0, 0.0001)


func test_nos_ficam_cada_um_na_sua_regiao() -> void:
	var esperado := {&"central": &"bosque", &"cinzas": &"cinzas", &"mares": &"mares", &"rocha": &"rocha", &"dunas": &"dunas"}
	for id: StringName in MapaTeralume.NOS:
		var p: Vector3 = MapaTeralume.NOS[id]
		assert_str(String(MapaTeralume.regiao_em(p.x, p.z)["id"])).is_equal(String(esperado[id]))


func test_relevo_jogavel_e_suave_entre_a_clareira_e_os_nos() -> void:
	# Os Nós e as passagens para as regiões com cena própria (o fundo do desfiladeiro e da enseada).
	var alvos: Array[Vector3] = []
	for id: StringName in MapaTeralume.NOS:
		alvos.append(MapaTeralume.NOS[id])
	for p: Vector2 in [MapaTeralume.PASSAGEM_CINZAS, MapaTeralume.PASSAGEM_MARES]:
		alvos.append(Vector3(p.x, 0.0, p.y))
	for alvo: Vector3 in alvos:
		var antes := MapaTeralume.altura(0, 0)
		for k: int in range(1, 61):
			var p := Vector2(alvo.x, alvo.z) * (k / 60.0)
			var h := MapaTeralume.altura(p.x, p.y)
			var passo := Vector2(alvo.x, alvo.z).length() / 60.0
			if passo > 0.0:
				# Inclinação menor que a rampa máxima do Explorador (40°).
				assert_float(absf(h - antes) / passo).is_less(tan(deg_to_rad(38.0)))
			antes = h


func test_regioes_registradas_com_faccao_e_clima() -> void:
	for id: StringName in MapaTeralume.IDS:
		var b := Dados.regiao(id)
		assert_object(b).is_not_null()
		assert_str(b.nome).is_not_empty()
		assert_bool(BiomaDados.CLIMAS.has(b.clima_fixo)).is_true()
		assert_bool(b.particulas.size() + b.particulas_clima.size() > 0).is_true()
		if id == &"bosque":
			assert_object(b.faccao).is_null()
		else:
			assert_object(b.faccao).is_not_null()
	assert_str(String(Dados.regiao(&"cinzas").clima_fixo)).is_equal("calor")
	assert_str(String(Dados.regiao(&"mares").clima_fixo)).is_equal("chuva")
	assert_str(String(Dados.regiao(&"dunas").clima_fixo)).is_equal("vento")


func test_pesos_de_clima_do_documento() -> void:
	for id: StringName in MapaTeralume.IDS:
		var b := Dados.regiao(id)
		for periodo: StringName in BiomaDados.PERIODOS:
			var soma := 0
			for v: int in b.pesos_do_periodo(periodo).values():
				soma += v
			assert_int(soma).is_equal(100)
	for id: StringName in PESOS_DOC:
		var b := Dados.regiao(id)
		var linhas: Dictionary = PESOS_DOC[id]
		for periodo: StringName in linhas:
			var pesos := b.pesos_do_periodo(periodo)
			var esperado: Array = linhas[periodo]
			for i: int in BiomaDados.CLIMAS.size():
				assert_int(int(pesos[BiomaDados.CLIMAS[i]])).is_equal(int(esperado[i]))
