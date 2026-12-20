extends RefCounted
## Fábrica do EstadoJogo completo usado nos testes de salvar (sem números mágicos espalhados nos testes).

const SEMENTE_GRANDE := 9007199254740993  # 2^53 + 1: não cabe exato num double do JSON
const TEMPO_NO_PERIODO := 37.123456789012345


static func scan(especie: StringName, estado: StringName, base: int, data: int) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = estado
	s.agilidade = base
	s.forca = base + 1
	s.mente = base + 2
	s.animo = base + 3
	s.energia = base * 10
	s.tracos = [&"noite", &"chuva"]
	s.data_scan = data
	s.nova = false
	return s


## Estado com todos os campos preenchidos com valores diferentes do padrão.
static func completo() -> EstadoJogo:
	var e := EstadoJogo.new()
	e.semente_mundo = SEMENTE_GRANDE
	var a := scan(&"fumarel", &"auge", 40, 1765500000)
	var b := scan(&"aerisca", &"ferida", 12, 1765500100)
	b.nova = true
	e.colecao.scans.append(a)
	e.colecao.scans.append(b)
	e.colecao.poderes_registrados.assign([&"investida", &"sopro"])
	e.colecao.equipamentos.assign([&"luva"])
	e.colecao.chaves.assign([&"brasa"])
	e.colecao.locais.assign([&"central_da_rede", &"dunas_vidro"])
	var m := Montagem.new()
	m.nome = "Formação A"
	m.scan = a.duplicate_deep()
	m.equipamento_id = &"luva"
	m.local_id = &"dunas_vidro"
	m.poderes.assign([&"sopro"])
	e.montagens.append(m)
	var r := EstadoRegiao.new()
	r.caminhos_abertos.assign([&"ponte"])
	r.destruidos.assign([&"rocha_3"])
	r.itens.assign([&"cristal"])
	e.regioes[&"dunas"] = r
	e.npcs_vencidos.assign([&"novato"])
	e.npcs_conhecidos.assign([&"novato", &"duelista"])
	e.ultimo_no = &"rocha"
	# A carta nova pendente é o mesmo objeto da coleção (como Jogo.registrar_scan faz).
	e.cartas_novas_pendentes.append(b)
	e.periodo = &"noite"
	e.tempo_no_periodo = TEMPO_NO_PERIODO
	e.viradas = 7
	e.climas[&"dunas"] = &"tempestade"
	e.climas[&"bosque"] = &"limpo"
	e.historico_climas[&"dunas"] = [&"limpo", &"tempestade"]
	e.historico_climas[&"bosque"] = [&"neblina", &"limpo"]
	return e


## Diferenças entre dois valores (vazio = iguais), comparando também o tipo (StringName não pode virar String).
static func diferencas(a: Variant, b: Variant, caminho: String = "estado") -> Array[String]:
	var d: Array[String] = []
	if typeof(a) != typeof(b):
		d.append("%s: tipo %s != %s" % [caminho, type_string(typeof(a)), type_string(typeof(b))])
		return d
	# Floats que passam pelo relógio ao carregar podem voltar com diferença na última casa (ex.: tempo_no_periodo);
	# isso não é perda de dado. Comparar com tolerância evita falha intermitente quando o valor cai num caso desses.
	if typeof(a) == TYPE_FLOAT:
		if not is_equal_approx(float(a), float(b)):
			d.append("%s: %s != %s" % [caminho, a, b])
		return d
	if a is Object:
		if a == null or b == null:
			if a != b:
				d.append("%s: null de um lado" % caminho)
			return d
		if a.get_script() != b.get_script():
			d.append("%s: classe diferente" % caminho)
			return d
		for p in (a as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and p["usage"] & PROPERTY_USAGE_STORAGE:
				d.append_array(diferencas(a.get(p["name"]), b.get(p["name"]), "%s.%s" % [caminho, p["name"]]))
	elif a is Array:
		if (a as Array).get_typed_builtin() != (b as Array).get_typed_builtin():
			d.append("%s: tipo do Array diferente" % caminho)
		if a.size() != b.size():
			d.append("%s: tamanho %d != %d" % [caminho, a.size(), b.size()])
			return d
		for i in a.size():
			d.append_array(diferencas(a[i], b[i], "%s[%d]" % [caminho, i]))
	elif a is Dictionary:
		if a.size() != b.size():
			d.append("%s: tamanho %d != %d" % [caminho, a.size(), b.size()])
			return d
		for k in a:
			if not (b as Dictionary).has(k):
				d.append("%s: falta a chave %s" % [caminho, k])
				continue
			var kb: Variant = (b as Dictionary).keys()[(b as Dictionary).keys().find(k)]
			if typeof(kb) != typeof(k):
				d.append("%s: tipo da chave %s mudou" % [caminho, k])
			d.append_array(diferencas(a[k], b[k], "%s[%s]" % [caminho, k]))
	elif a != b:
		d.append("%s: %s != %s" % [caminho, str(a), str(b)])
	return d
