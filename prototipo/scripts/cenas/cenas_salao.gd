class_name CenasSalao
extends Node
## Cenas de câmera e o Lume no Salão (design/conteudo/historia-e-cenas.md): a abertura e o prólogo do jogo novo, o despertar do
## Núcleo na volta com a primeira carta e a luz de cada rival vencido. Também diz ao Núcleo o que mostrar: enquanto uma
## cena espera, ele fica como estava antes dela.

## A cena da chegada acabou (o resto da fila do Salão pode seguir).
signal chegada_terminada

const EVENTO_ACORDAR: StringName = &"acordar"
const EVENTO_APROXIMAR: StringName = &"aproximar"
const EVENTO_DESPERTAR: StringName = &"despertar"
const EVENTO_ACENDER: StringName = &"acender"
const EVENTO_VIGIA: StringName = &"vigia_na_luneta"
const EVENTO_BRIGA: StringName = &"dar_as_costas"
## A Costa aparece no projetor da Arena e perde as letras.
const EVENTO_COSTA: StringName = &"costa_some"
## "gesto_<id>": o Guardião gesticula enquanto fala.
const EVENTO_GESTO := "gesto_"
## Onde o Lume dorme no prólogo, em relação ao Núcleo (+Z = lado de quem chega).
const CAMA_LUME := Vector3(0.0, 1.3, 1.25)
## E onde fica ao lado do Leitor (x = direita, y = altura, z = para trás).
## O Vigia ao lado da luneta (no espaço da estação).
const LUGAR_VIGIA := Vector3(0.75, 0.0, -1.55)
const AO_LADO := Vector3(0.62, 1.55, -0.15)

var salao: Salao
var lume: Companheiro
var diretor: DiretorCena
## O quarto de antes do prólogo, enquanto está na tela.
var abertura: AberturaQuarto
## A virada do Vigia, enquanto a luneta está na tela.
var luneta: CenaLuneta
## O Vigia ao lado da luneta grande, durante a cena.
var _vigia: FiguraDuelista
var _ilha: IlhaNaRede

var _cena: CenaDados


static func criar(p_salao: Salao) -> CenasSalao:
	var c := CenasSalao.new()
	c.name = "CenasSalao"
	c.salao = p_salao
	p_salao.add_child(c)
	c._criar_lume()
	c.mostrar_nucleo()
	c._mostrar_briga(Jogo.estado != null and RegrasCena.brigadas(Jogo.estado.cenas_vistas, Jogo.estado.npcs_vencidos), true)
	return c


## Vê se esta chegada tem cena e deixa o Núcleo e os portões no estado de antes dela.
func preparar_chegada() -> bool:
	_cena = null
	if Jogo.estado == null or salao.contexto.get("abrir_treino", false):
		return false
	var e := Jogo.estado
	var id := RegrasCena.cena_do_salao(e.cenas_vistas, not e.colecao.scans.is_empty(), _vencidos_em_ordem())
	var c := CenaDados.do_id(id) if id != &"" else null
	if RegrasCena.deve_tocar(c, e.cenas_vistas, OuvinteCenas.sem_tela_em(salao)):
		_cena = c
	mostrar_nucleo()
	return _cena != null


## true enquanto a chegada tem (ou está tocando) uma cena.
func com_chegada() -> bool:
	return _cena != null


## true = os portões ainda não abriram para o jogador ver (o despertar do Núcleo é que abre).
func portoes_esperando() -> bool:
	return _cena != null and _cena.id == RegrasCena.DESPERTAR


## Começa a cena no quadro seguinte (o Fluxo ainda vai definir o contexto deste).
func tocar_chegada() -> void:
	_comecar.call_deferred()


## Núcleo no estado do save, menos o que a cena que vai tocar ainda vai mostrar.
func mostrar_nucleo() -> void:
	var nucleo := salao.nucleo()
	if nucleo == null or Jogo.estado == null:
		return
	var luzes: Array[bool] = []
	for npc in Dados.npcs_em_ordem():
		luzes.append(Jogo.estado.npcs_vencidos.has(StringName(npc.id)) and not _espera(RegrasCena.luz(npc.id)))
	nucleo.definir(not Jogo.estado.colecao.scans.is_empty() and not _espera(RegrasCena.DESPERTAR), luzes)


func _espera(id: StringName) -> bool:
	return _cena != null and _cena.id == id


func _vencidos_em_ordem() -> Array[StringName]:
	var r: Array[StringName] = []
	for npc in Dados.npcs_em_ordem():
		if Jogo.estado.npcs_vencidos.has(StringName(npc.id)):
			r.append(StringName(npc.id))
	return r


func _criar_lume() -> void:
	if not OuvinteCenas.forcar and not OuvinteCompanheiro.forcar and DisplayServer.get_name() == "headless":
		return
	lume = OuvinteCompanheiro.CENA_LUME.instantiate()
	salao.add_child(lume)
	lume.seguir(salao.explorador, salao.camera.camera)


func _process(_delta: float) -> void:
	# Na luneta a câmera passa por onde o Leitor está: os dois somem juntos.
	if lume != null:
		lume.visible = salao.explorador.visible


## true enquanto o quarto da abertura cobre o Salão (sem a música de lá).
func na_abertura() -> bool:
	return _cena != null and _cena.id == RegrasCena.PROLOGO and diretor == null


func _comecar() -> void:
	if _cena == null or not salao.is_inside_tree():
		return
	var quarto := CenaDados.do_id(AberturaQuarto.ID) if _espera(RegrasCena.PROLOGO) else null
	if RegrasCena.deve_tocar(quarto, Jogo.estado.cenas_vistas, false):
		abertura = AberturaQuarto.criar(salao, quarto)
		abertura.terminada.connect(func() -> void:
			Jogo.marcar_cena_vista(AberturaQuarto.ID)
			_tocar(), CONNECT_ONE_SHOT)
		return
	_tocar()


func _tocar() -> void:
	if lume != null:
		if _cena.id == RegrasCena.PROLOGO:
			var cama := salao.nucleo().global_position + CAMA_LUME
			lume.ir_ao_palco(cama, cama + Vector3.BACK * 4.0, true)
		else:
			_por_ao_lado(true)
	# O projetor da Arena fica no caminho da lente.
	(salao.get_node(Salao.HOLOGRAMA) as Node3D).visible = false
	diretor = DiretorCena.tocar(PalcoSalao.do_salao(salao, lume), _cena, _alvos())
	diretor.evento.connect(_ao_evento)
	diretor.terminada.connect(_ao_terminar, CONNECT_ONE_SHOT)
	# O primeiro plano começou antes da ligação acima.
	if _cena.planos[0].evento != &"":
		_ao_evento(_cena.planos[0].evento)


func _por_ao_lado(de_uma_vez: bool) -> void:
	var xf := salao.explorador.global_transform
	var ponto := xf * AO_LADO
	lume.ir_ao_palco(ponto, ponto - xf.basis.z * 4.0, de_uma_vez)


func _ao_evento(nome: StringName) -> void:
	if String(nome).begins_with(EVENTO_GESTO):
		_base(String(nome).trim_prefix(EVENTO_GESTO)).reagir()
	match nome:
		EVENTO_ACORDAR:
			if lume != null:
				lume.falar()
		EVENTO_APROXIMAR:
			if lume != null:
				_por_ao_lado(false)
		EVENTO_DESPERTAR:
			salao.nucleo().acordar()
			salao.abrir_portoes()
		EVENTO_ACENDER:
			salao.nucleo().acender(_degrau())
		EVENTO_VIGIA:
			_levar_vigia()
		EVENTO_COSTA:
			_ilha = IlhaNaRede.criar(salao, RegrasEsquecimento.REGIAO)
			_ilha.global_position = _lugar_ilha()
			_ilha.esquecer()
		EVENTO_BRIGA:
			_mostrar_briga(true, false)


## Bem acima do projetor da Arena, contra o céu.
func _lugar_ilha() -> Vector3:
	return (salao.get_node(Salao.HOLOGRAMA) as Node3D).global_position + Vector3.UP * 3.2


## O Vigia aparece ao lado da luneta grande do Observatório.
func _levar_vigia() -> void:
	var npc := Dados.npc(&"vigia")
	_vigia = FiguraDuelista.do_npc(npc)
	salao.add_child(_vigia)
	var est := salao.estacao(Salao.ESTACAO_TELESCOPIO)
	_vigia.global_position = est.global_transform * LUGAR_VIGIA
	_vigia.global_rotation.y = OuvinteCenas.rumo(_vigia.global_position, est.global_position)


func _base(npc_id: String) -> BaseRival:
	return salao.bases_rivais.base(Dados.npc(npc_id))


func _mostrar_briga(brigadas: bool, de_uma_vez: bool) -> void:
	salao.bases_rivais.brigar(_base("duelista"), _base("andarilha"), brigadas, de_uma_vez)


## Posição na escada (a partir de 0) do rival da cena de luz.
func _degrau() -> int:
	var ordem := Dados.npcs_em_ordem()
	for i in ordem.size():
		if _espera(RegrasCena.luz(ordem[i].id)):
			return i
	return -1


func _ao_terminar(completa: bool) -> void:
	# A luz do Vigia continua na luneta: é a virada da história, e pular uma não pula a outra.
	var virada := CenaDados.do_id(RegrasCena.VIRADA) if _espera(RegrasCena.luz("vigia")) and luneta == null else null
	if virada != null and not Jogo.estado.cenas_vistas.has(virada.id):
		diretor = null
		luneta = CenaLuneta.criar(salao, virada)
		luneta.terminada.connect(func() -> void:
			Jogo.marcar_cena_vista(virada.id)
			_ao_terminar(completa), CONNECT_ONE_SHOT)
		return
	if _vigia != null:
		_vigia.queue_free()
		_vigia = null
	if _ilha != null:
		_ilha.queue_free()
		_ilha = null
	var id := _cena.id
	_cena = null
	diretor = null
	salao.mostrar_projetor()
	Jogo.marcar_cena_vista(id)
	# Mais de uma luz nova de uma vez (saiu do jogo entre as lutas): a cena vale por todas.
	if String(id).begins_with(RegrasCena.PREFIXO_LUZ):
		for vencido in _vencidos_em_ordem():
			Jogo.marcar_cena_vista(RegrasCena.luz(vencido))
	if Fluxo.cena() == salao:
		Fluxo.autosalvar(&"cena")
	chegada_terminada.emit()


func _alvos() -> Dictionary:
	var e := salao.explorador
	var fixo := func(no: Node3D, rumo: float) -> Callable:
		return func() -> Array: return [Vector3(no.global_position.x, 0.0, no.global_position.z), rumo]
	var r := {
		&"jogador": func() -> Array: return [e.global_position, e.global_rotation.y],
		# De frente para quem chega.
		&"marco": fixo.call(salao.nucleo(), PI),
	}
	for nome in ["Desafiar", "Portal", "Treino", "Acervo"]:
		var p := salao.get_node("Portoes/" + nome) as Node3D
		r[StringName("portao_" + nome.to_lower())] = fixo.call(p, OuvinteCenas.rumo(p.global_position, Vector3.ZERO))
	# Os Guardiões nas bases: o rumo é o da base, para a lente não girar com quem dá as costas.
	for b in salao.bases_rivais.bases():
		var base := b
		r[StringName("guardiao_" + base.npc.id)] = func() -> Array: return [base.figura.global_position, base.global_rotation.y]
	var est := salao.estacao(Salao.ESTACAO_TELESCOPIO)
	r[&"luneta"] = func() -> Array: return [est.global_position, est.global_rotation.y]
	r[&"ilha"] = func() -> Array: return [_lugar_ilha(), salao.bases_rivais.global_rotation.y + PI]
	var d := _base("duelista")
	var a := _base("andarilha")
	if d != null and a != null:
		r[&"briga"] = func() -> Array: return [(d.figura.global_position + a.figura.global_position) * 0.5,
			lerp_angle(d.global_rotation.y, a.global_rotation.y, 0.5)]
	if lume != null:
		var l := lume
		r[&"lume"] = func() -> Array: return [l.global_position, l.rumo_atual()]
	return r
