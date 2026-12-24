class_name RelacoesCriaturas
extends Node
## Como as outras espécies de uma região se dão entre si (design/conteudo/historia-completa.md, seção 6): quem persegue quem,
## quem anda atrás de quem, quem espera os outros irem embora e quem dorme perto de quem. De tempos em tempos, com o jogador perto para ver, o caçador corre atrás da presa, ela foge, e os
## dois voltam ao que faziam. Ninguém se machuca: o mundo não tem dano entre criaturas.

## Região -> [caçador, presa, clima exigido (&"" = qualquer)].
const PERSEGUE := {
	&"cinzas": [&"fumarel", &"cindravil", &""],
	&"dunas": [&"aerisca", &"sirocal", &""],
	&"mares": [&"velamar", &"nacarim", &"chuva"],
}
## Entre uma perseguição e outra (s), quanto dura (s), a que distância (m) começa e o jogador a vê.
const INTERVALO := 55.0
const DURACAO := 8.0
const ALCANCE := 45.0
const VISTA := 42.0
const VEL_CACADOR := 4.0
const VEL_PRESA := 4.7
const FUGA := 16.0
## O caçador longe da presa aparece a esta distância (m) dela, se o jogador não o vê sair nem chegar.
const SURGE := 20.0
const LONGE_DOS_OLHOS := 48.0
## Cinzalar: fica no alto (m a mais) com o Fumarel ou o Cindravil acordado a menos de MEDO; sozinho, pousa.
const MEDO := 40.0
const NO_ALTO := 2.4
const POUSADO := -1.45
const SUBIDA := 1.6
const CONVITE := 90.0
## Quantos dormem perto da anciã da Costa e onde (x, z), no recife ao lado do píer.
const PERTO_DA_ANCIA: Array[Vector2] = [Vector2(-50, 61), Vector2(-48, 68), Vector2(-69, 66)]
const VER_SONO := 16.0
## O Craguil que segue o Talhuno pelo cânion: de quanto em quanto tempo (s) ajusta e a que distância (m) fica.
const SEGUIDOR := ^"Rocha_Craguil1"
const AJUSTE := 4.0
const ATRAS := 3.6

var mundo: MundoTeralume
var regiao: StringName
## Em perseguição agora (null = não).
var cacador: Criatura
var presa: Criatura

var falas: FalasHistoria
## Quem dorme perto da anciã neste mundo.
var dormem: Array[Criatura] = []

var _inicio := Vector3.ZERO
var _comida: Array[Node3D] = []
var _t := INTERVALO * 0.6
var _seguir := 0.0


static func criar(p_mundo: MundoTeralume, p_regiao: StringName, p_falas: FalasHistoria) -> RelacoesCriaturas:
	var r := RelacoesCriaturas.new()
	r.name = "RelacoesCriaturas"
	r.mundo = p_mundo
	r.regiao = p_regiao
	r.falas = p_falas
	p_mundo.add_child(r)
	if p_regiao == &"mares":
		r._dormir_perto_da_ancia()
	elif p_regiao == &"rocha":
		for no: NodePath in [^"Rocha_Prismolito1", ^"Rocha_Prismolito2"]:
			SolPrismolito.criar(p_mundo, p_falas, no)
	return r


func _process(delta: float) -> void:
	_t += delta
	if cacador != null:
		_perseguir()
	elif _t >= INTERVALO and tentar():
		pass
	if regiao == &"cinzas":
		_cuidar_do_cinzalar(delta)
	elif regiao == &"mares":
		_comentar_o_sono()
	if regiao == &"rocha":
		_seguir -= delta
		if _seguir <= 0.0:
			_seguir = AJUSTE
			seguir_talhuno()


## Procura um par para começar uma perseguição. true = começou.
func tentar() -> bool:
	var par: Array = PERSEGUE.get(regiao, [])
	if par.is_empty() or (par[2] != &"" and mundo.relogio.clima(regiao) != par[2]):
		return false
	var lista := mundo.lista_criaturas()
	for b in lista:
		if b.especie.id != String(par[1]) or not b.ativa or not _livre(b) \
				or mundo.explorador.global_position.distance_to(b.global_position) > VISTA:
			continue
		# O caçador mais perto dela.
		var a: Criatura = null
		for c in lista:
			if c.especie.id == String(par[0]) and _livre(c) and (a == null
					or c.global_position.distance_to(b.global_position) < a.global_position.distance_to(b.global_position)):
				a = c
		if a != null and (a.global_position.distance_to(b.global_position) <= ALCANCE or _trazer(a, b)):
			_comecar(a, b)
			return true
	return false


## Põe o caçador perto da presa, do lado de lá dela. Só se o jogador está longe dos dois lugares ou não olha para nenhum.
func _trazer(a: Criatura, b: Criatura) -> bool:
	var e := mundo.explorador.global_position
	var d := e.direction_to(b.global_position)
	var p := b.global_position + Vector3(d.x, 0, d.z).normalized() * SURGE
	p = NavigationServer3D.map_get_closest_point(mundo.get_world_3d().navigation_map, p)
	if p.distance_to(b.global_position) > SURGE * 1.6 or mundo.terreno.geografia.em_liquido(p.x, p.z, 1.0) or _visto(a.global_position) or _visto(p):
		return false
	a.global_position = p + Vector3.UP * (a.ajustes.altura_voo if a.especie.voa else 0.05)
	a.reset_physics_interpolation()
	a.definir_ativa(true)
	return true


func _visto(p: Vector3) -> bool:
	return mundo.explorador.global_position.distance_to(p) < LONGE_DOS_OLHOS and mundo.camera.camera.is_position_in_frustum(p + Vector3.UP)


## Pode ser conduzida agora? (Vale também para quem está longe, onde o agendador não a deixa pensar.)
func _livre(c: Criatura) -> bool:
	if c.ancia or c.fora_de_cena or c.conduzida or c.perdida or c.cerebro.periodo_de_sono or c.executor.ocupado() \
			or c.estado_percepcao() != RegrasPercepcao.CALMA or mundo.scan.marcada == c:
		return false
	# A criatura da história só entra na brincadeira depois da virada dela.
	var h := mundo.historia_regiao
	return h == null or h.criatura != c or h.disponivel()


func _comecar(a: Criatura, b: Criatura) -> void:
	cacador = a
	presa = b
	_inicio = b.global_position
	_t = 0.0
	for c: Criatura in [a, b]:
		c.conduzir(true)
	a.velocidade = VEL_CACADOR
	b.velocidade = VEL_PRESA
	b.ir_para(_fuga())


## Longe do caçador, de volta para o meio da região quando a borda está perto.
func _fuga() -> Vector3:
	var d := cacador.global_position.direction_to(presa.global_position)
	var p := presa.global_position + Vector3(d.x, 0, d.z).normalized() * FUGA
	var limite := mundo.terreno.geografia.meio_util() * 0.85
	if absf(p.x) > limite or absf(p.z) > limite:
		p = presa.global_position + Vector3(-d.z, 0, d.x) * FUGA
	p.y = mundo.altura_chao(p.x, p.z)
	return p


func _perseguir() -> void:
	if not is_instance_valid(cacador) or not is_instance_valid(presa):
		cacador = null
		presa = null
		return
	if _t >= DURACAO:
		cacador.conduzir(false)
		presa.conduzir(false)
		cacador = null
		presa = null
		_t = 0.0
		if regiao == &"cinzas":
			_descer_cinzalar(_inicio)
		return
	cacador.ir_para(presa.global_position)
	if presa.chegou():
		presa.ir_para(_fuga())


## O Craguil anda atrás do Talhuno, só depois que o Talhuno voltou a andar.
func seguir_talhuno() -> void:
	var h := mundo.historia_regiao
	var c := mundo.criaturas.get_node_or_null(SEGUIDOR) as Criatura
	if c == null or h == null or h.fase() != RegrasPosto.Fase.VIDA_NOVA or c.cerebro.periodo_de_sono or c.conduzida \
			or c.estado_percepcao() != RegrasPercepcao.CALMA:
		return
	var t := h.criatura
	var p := t.global_position + t.global_basis.z * ATRAS
	p.y = mundo.altura_chao(p.x, p.z)
	if c.global_position.distance_to(p) > ATRAS:
		c.origem = p
		c.cerebro.trocar_pontos(PackedVector3Array([p]))


## O Talhuno quebrou uma pedra em `p`: o minério fica no chão, e o Craguil vem comer.
func quebrou(p: Vector3) -> void:
	Som.tocar(&"impacto_area_pedra", p)
	for i in 3:
		var pedra := VeioMinerio.pedrinha(true)
		mundo.add_child(pedra)
		pedra.global_position = p + Vector3(0.45 * (i - 1), 0.1, 0.2 * (i % 2))
		pedra.rotation.y = i * 1.7
		_comida.append(pedra)
	var c := mundo.criaturas.get_node_or_null(SEGUIDOR) as Criatura
	if c == null or not _livre(c) or c.global_position.distance_to(p) > ALCANCE:
		_limpar_comida()
		return
	var cabeca := c.modelo.find_child("CabecaNoChao", true, false) as CabecaNoChao
	if cabeca == null:
		cabeca = CabecaNoChao.em(c.modelo)
	var baixar := func(quanto: float) -> void:
		if cabeca != null:
			create_tween().tween_property(cabeca, ^"forca", quanto, 0.45).set_trans(Tween.TRANS_SINE)
	var morder := func() -> void:
		if not _comida.is_empty():
			(_comida.pop_back() as Node3D).queue_free()
			Som.tocar(&"impacto_area_pedra", p, 0.0, -12.0)
	var d := p.direction_to(c.global_position)
	var perto := p + Vector3(d.x, 0, d.z).normalized() * 1.3
	perto.y = mundo.altura_chao(perto.x, perto.z)
	RoteiroCriatura.encenar(c, [["ir", perto, 3.0], ["olhar", p], ["faz", baixar.bind(1.0)], ["espera", 1.3], ["faz", morder], ["espera", 1.3],
		["faz", morder], ["espera", 1.3], ["faz", morder], ["faz", baixar.bind(0.0)], ["gesto", &"espera_sacudir", 1.2]], _limpar_comida)
	if mundo.explorador.global_position.distance_to(p) <= VER_SONO:
		falas.dizer(&"craguil_segue")


func _limpar_comida() -> void:
	for n in _comida:
		if is_instance_valid(n):
			n.queue_free()
	_comida.clear()


# --- Encostas: o Cinzalar -------------------------------------------------------------------------------------------

func _cinzalares() -> Array[Criatura]:
	return mundo.lista_criaturas().filter(func(c: Criatura) -> bool: return c.especie.id == "cinzalar" and not c.ancia)


## Alguém de quem ele tem medo está acordado por perto?
func com_medo(c: Criatura) -> bool:
	return mundo.lista_criaturas().any(func(o: Criatura) -> bool:
		return o.especie.id in ["fumarel", "cindravil"] and not o.fora_de_cena and not o.cerebro.periodo_de_sono \
			and o.global_position.distance_to(c.global_position) <= MEDO)


## No alto com os dois por perto; no chão quando descansa sozinho; na altura de sempre no resto do tempo.
func altura_do_cinzalar(c: Criatura) -> float:
	if c.cerebro.periodo_de_sono or c.estado_percepcao() != RegrasPercepcao.CALMA:
		return 0.0
	if c.conduzida:
		return c.altura_extra
	if com_medo(c):
		return NO_ALTO
	return POUSADO if c.cerebro.esperando() else 0.0


func _cuidar_do_cinzalar(delta: float) -> void:
	for c in _cinzalares():
		if c.ativa:
			c.altura_extra = move_toward(c.altura_extra, altura_do_cinzalar(c), delta * SUBIDA)


## Os dois se foram: ele desce onde eles estavam e belisca o que sobrou.
func _descer_cinzalar(p: Vector3) -> void:
	for c in _cinzalares():
		if not _livre(c) or c.global_position.distance_to(p) > CONVITE:
			continue
		var pousar := func(quanto: float) -> void: c.create_tween().tween_property(c, ^"altura_extra", quanto, 1.0)
		RoteiroCriatura.encenar(c, [["ir", p, 4.0], ["faz", pousar.bind(POUSADO)], ["espera", 1.1], ["gesto", &"atacar", 0.8], ["espera", 0.4],
			["gesto", &"atacar", 0.8], ["gesto", &"espera_olhar", 1.4], ["gesto", &"atacar", 0.8], ["faz", pousar.bind(0.0)], ["espera", 1.0]])
		if mundo.explorador.global_position.distance_to(p) <= VISTA:
			falas.dizer(&"cinzalar")
		return


# --- Costa: a anciã ---------------------------------------------------------------------------------------------------

## Quem está dormindo na chegada dorme ao lado do píer, à vista da anciã. O jogador acorda a Costa com o resto.
func _dormir_perto_da_ancia() -> void:
	var de_quem := mundo.historia_regiao.criatura if mundo.historia_regiao != null else null
	for c in mundo.lista_criaturas():
		if dormem.size() >= PERTO_DA_ANCIA.size() - 1 or c == de_quem or c.ancia or not c.cerebro.periodo_de_sono:
			continue
		var p := PERTO_DA_ANCIA[dormem.size()]
		var em := Vector3(p.x, mundo.altura_chao(p.x, p.y) + 0.05, p.y)
		c.origem = em
		c.global_position = em + (Vector3.UP * c.ajustes.altura_voo if c.especie.voa else Vector3.ZERO)
		c.reset_physics_interpolation()
		c.cerebro.trocar_pontos(PackedVector3Array([em]))
		dormem.append(c)


func _comentar_o_sono() -> void:
	if not dormem.is_empty() and is_instance_valid(dormem[0]) and dormem[0].cerebro.periodo_de_sono \
			and mundo.explorador.global_position.distance_to(dormem[0].global_position) <= VER_SONO:
		falas.dizer(&"abissarca")
