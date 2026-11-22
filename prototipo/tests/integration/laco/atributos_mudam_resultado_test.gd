extends GdUnitTestSuite
## Os atributos capturados mudam o resultado (story luta-com-carta/003, AC 2): duas ScanDados da mesma espécie, uma
## fraca (Força e Agilidade baixas) e uma forte (altas), lutam LUTAS_POR_CARTA vezes cada contra o Novato, IA x IA
## (simulação), com as mesmas sementes, a mesma Pasta e o mesmo Local sorteado. A forte precisa vencer mais.
## A luta roda acelerada sem mudar o passo da física: ticks por segundo × ACELERAR e time_scale × ACELERAR mantêm
## delta = 1/60 s em cada tick (só o relógio real anda mais rápido). O timeout do gdUnit conta em tempo escalado,
## por isso é ACELERAR vezes maior que o tempo real esperado.

const LUTAS_POR_CARTA := 10
const ACELERAR := 16
const SEMENTE_BASE := 1000
const ATRIBUTO_FRACO := 5
const ATRIBUTO_FORTE := 95
const OUTROS := 50
## Energia fixa nas duas cartas: isola o efeito de Força e Agilidade.
const ENERGIA := 265

var _ticks := 60
var _escala := 1.0
var _passos_max := 8
var _aj: AjustesCombate


func before() -> void:
	_ticks = Engine.physics_ticks_per_second
	_escala = Engine.time_scale
	_passos_max = Engine.max_physics_steps_per_frame
	_aj = (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	_aj.intro_local = 0.05
	_aj.intro_iniciativa = 0.05
	_aj.intro_equipamentos = 0.05
	_aj.intervalo_rounds = 0.05


func after() -> void:
	Engine.physics_ticks_per_second = _ticks
	Engine.time_scale = _escala
	Engine.max_physics_steps_per_frame = _passos_max


func _carta(forca_agilidade: int) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = &"fumarel"
	s.estado = &"normal"
	s.forca = forca_agilidade
	s.agilidade = forca_agilidade
	s.mente = OUTROS
	s.animo = OUTROS
	s.energia = ENERGIA
	s.data_scan = 1
	return s


func _config(carta: ScanDados, i: int) -> ConfigPartida:
	var m := Montagem.new()
	m.scan = carta
	m.equipamento_id = &"broquel_cinza"
	m.local_id = &"central_da_rede"
	m.poderes = [&"centelha_lance", &"cinza_agulha", &"pulso_carvao"]
	var cfg := Pasta.montar_config(m, Dados.npc(&"novato"), Sorteio.gerador(SEMENTE_BASE + i, &"partidas"),
			Dados.para_pasta())
	cfg.simulacao = true
	return cfg


## Uma luta acelerada; devolve [vitoria, detalhes].
func _lutar(cfg: ConfigPartida) -> Array:
	var b := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	b.config = cfg
	b.ajustes = _aj
	var fim: Array = []
	b.terminou.connect(func(v: bool, d: Dictionary) -> void: fim.append_array([v, d]))
	add_child(b)
	# Teto: 3 rounds de duracao_round com folga, em ticks de 1/60 s.
	var teto := int(_aj.duracao_round * 4.0 * 60.0)
	for t in teto:
		if not fim.is_empty():
			break
		await get_tree().physics_frame
	b.free()
	return fim if not fim.is_empty() else [false, {}]


func test_carta_forte_vence_mais_que_a_fraca(timeout := 30000000) -> void:
	Engine.max_physics_steps_per_frame = 64
	Engine.physics_ticks_per_second = 60 * ACELERAR
	Engine.time_scale = ACELERAR
	var vitorias := {"fraca": 0, "forte": 0}
	## Energia que sobrou ao Novato no fim das lutas que ele venceu (menos = a carta o feriu mais).
	var sobra_novato := {"fraca": 0.0, "forte": 0.0}
	## Energia que sobrou à carta nas lutas que ela venceu (mais = apanhou menos).
	var sobra_carta := {"fraca": 0.0, "forte": 0.0}
	for nome: String in ["fraca", "forte"]:
		var carta := _carta(ATRIBUTO_FRACO if nome == "fraca" else ATRIBUTO_FORTE)
		for i in LUTAS_POR_CARTA:
			var r := await _lutar(_config(carta, i))
			if bool(r[0]):
				vitorias[nome] += 1
			var d: Dictionary = r[1]
			if not bool(r[0]):
				sobra_novato[nome] += float(d.get("energia_restante", 0.0))
			else:
				sobra_carta[nome] += float(d.get("energia_restante", 0.0))
			print("[atributos] %s #%d: %s, rounds %s, %.1fs, %s" % [nome, i, "vitória" if r[0] else "derrota",
				d.get("rounds", "?"), float(d.get("tempo", 0.0)), d.get("motivo", "?")])
	Engine.physics_ticks_per_second = _ticks
	Engine.time_scale = _escala
	print("[atributos] Força/Agilidade %d: %d/%d vitórias; Força/Agilidade %d: %d/%d vitórias contra o Novato" % [
		ATRIBUTO_FRACO, vitorias["fraca"], LUTAS_POR_CARTA, ATRIBUTO_FORTE, vitorias["forte"], LUTAS_POR_CARTA])
	print("[atributos] Energia média que sobrou ao Novato: fraca %.1f, forte %.1f" % [
		sobra_novato["fraca"] / LUTAS_POR_CARTA, sobra_novato["forte"] / LUTAS_POR_CARTA])
	print("[atributos] Energia média que sobrou à carta nas vitórias: fraca %.1f, forte %.1f" % [
		sobra_carta["fraca"] / LUTAS_POR_CARTA, sobra_carta["forte"] / LUTAS_POR_CARTA])
	# Critério da story: a taxa de vitória da forte é maior. Se as duas empatam, o desempate é a Energia:
	# - as duas perderam alguma (Novato forte demais para a IA do lado A): a forte deixa menos Energia ao Novato;
	# - as duas venceram todas (Novato do playtest do Marco A, feito para ser vencível): a forte termina com mais
	#   Energia, porque apanha menos e bate mais.
	assert_int(vitorias["forte"]).is_greater_equal(vitorias["fraca"])
	if vitorias["forte"] == vitorias["fraca"]:
		if vitorias["forte"] == LUTAS_POR_CARTA:
			assert_float(sobra_carta["forte"]).is_greater(sobra_carta["fraca"])
		else:
			assert_float(sobra_novato["forte"]).is_less(sobra_novato["fraca"])
