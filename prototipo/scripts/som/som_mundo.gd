class_name SomMundo
extends Node
## Som do Salão e do mundo (criado pelo autoload Som a cada cena de exploração). Acha o Explorador pela árvore e
## ouve o que já existe: passos (superfície do MundoTeralume, ou o nome do chão como reserva), pulo, aterrissagem,
## Scan, Provocação, criaturas (investigar, alerta, preparar poder, auge), portais dos Nós (grupo no_portal, um som
## posicional em cada um), ambiente por região, clima e período, e as viradas (período, clima, descanso no Nó).
## Não altera nenhum nó da cena; só lê e toca.

## Tocou um passo (juice: o JuiceMundo levanta a poeira da superfície). superficie: grama, pedra, areia ou agua.
signal passo_tocado(posicao: Vector3, superficie: String, correndo: bool)
## O explorador pousou de uma queda de pelo menos QUEDA_MINIMA m/s (juice: poeira do pouso).
signal aterrissou(posicao: Vector3, queda: float, superficie: String)

const PASSO_ANDANDO := 1.6
const PASSO_CORRENDO := 2.3
const VELOCIDADE_CORRIDA := 4.2
const QUEDA_MINIMA := 3.0
## Auge de criatura só soa dentro desta distância (m).
const DISTANCIA_AUGE := 45.0
const TRANSICAO_AMBIENTE := 3.0

var explorador: Explorador
var tipo_cena: StringName = &""
## Raiz da cena (o MundoTeralume, o Salão ou a Região cinza).
var raiz: Node

var _scan: Scan
var _relogio: Node
var _dist := 0.0
var _no_chao := true
var _queda_max := 0.0
var _portais: Array[Node3D] = []
var _t_regiao := 0.0
var _regiao: StringName = &""
var _periodo_pendente: StringName = &""
var _clima_pendente := false
var _ignorar_ate := 0


## Liga os sinais da cena (raiz) e guarda o tipo (&"salao" ou &"regiao").
func iniciar(p_raiz: Node, tipo: StringName) -> void:
	tipo_cena = tipo
	raiz = p_raiz
	if raiz == null:
		return
	explorador = _achar_explorador(raiz)
	if explorador == null:
		return
	explorador.pulou.connect(_ao_pulo)
	_scan = explorador.get_node_or_null(^"Scan") as Scan
	if _scan != null:
		_scan.marcacao_mudou.connect(_ao_marcacao)
		_scan.progresso_zerado.connect(_parar_marcacao)
		_scan.marca_perdida.connect(_ao_marca_perdida)
		_scan.carta_concluida.connect(_ao_carta_concluida)
		_scan.poder_registrado.connect(_ao_poder_registrado)
	# Eco: o som de lançamento da própria habilidade sai do explorador; o do impacto toca na chegada (EfeitoEco).
	var ecos := explorador.get_node_or_null(^"Ecos") as Ecos
	if ecos != null:
		ecos.eco_usado.connect(_ao_usar_eco)
	var prov := explorador.get_node_or_null(^"Provocacao") as Provocacao
	if prov != null:
		prov.pedra_arremessada.connect(_ao_arremesso)
		prov.pedra_caiu.connect(_ao_pedra_caiu)
		prov.pedra_quicou.connect(_ao_pedra_quicou)
	for no in raiz.find_children("*", "Node3D", true, false):
		var c := no as Criatura
		if c != null:
			_ligar_criatura(c)
	_ligar_portais()
	if raiz.is_in_group(&"mundo_superficie"):
		_ligar_mundo()


func _exit_tree() -> void:
	if Som != null and Som.ativo:
		Som.parar_laco(&"scan_marcando", 0.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(explorador) or not explorador.is_inside_tree():
		return
	_passos(delta)
	if _periodo_pendente != &"":
		var p := _periodo_pendente
		_periodo_pendente = &""
		Som.tocar(StringName("periodo_%s" % p))
		_atualizar_ambiente()
	if _relogio != null:
		_t_regiao -= delta
		if _t_regiao <= 0.0:
			_t_regiao = 0.5
			var r: StringName = raiz.call(&"regiao_do_explorador")
			if r != _regiao:
				_regiao = r
				_atualizar_ambiente()


func _passos(delta: float) -> void:
	var no_chao := explorador.is_on_floor()
	if not no_chao:
		_queda_max = maxf(_queda_max, -explorador.velocity.y)
	elif not _no_chao:
		if _queda_max >= QUEDA_MINIMA:
			Som.tocar(&"aterrissagem", explorador.global_position, 0.0, clampf((_queda_max - 6.0) * 0.5, -3.0, 3.0))
			aterrissou.emit(explorador.global_position, _queda_max, superficie())
		_queda_max = 0.0
	_no_chao = no_chao
	if not no_chao:
		return
	var v := explorador.velocidade_plana()
	if v < 0.6:
		_dist = 0.0
		return
	_dist += v * delta
	var passo := PASSO_CORRENDO if v >= VELOCIDADE_CORRIDA else PASSO_ANDANDO
	if _dist >= passo:
		_dist = 0.0
		var sup := superficie()
		Som.tocar(StringName("passo_%s" % sup), explorador.global_position,
				0.0, 1.5 if v >= VELOCIDADE_CORRIDA else 0.0)
		passo_tocado.emit(explorador.global_position, sup, v >= VELOCIDADE_CORRIDA)


## Superfície sob o explorador: "grama", "pedra", "areia" ou "agua". No MundoTeralume vem de superficie_em;
## no Salão é pedra; nas demais cenas, pelo nome do chão e dos pais dele (reserva); sem pista, grama.
func superficie() -> String:
	if tipo_cena == Fluxo.SALAO:
		return "pedra"
	if raiz != null and raiz.is_in_group(&"mundo_superficie") and raiz.has_method(&"superficie_em"):
		return String(raiz.call(&"superficie_em", explorador.global_position))
	var espaco := explorador.get_world_3d().direct_space_state
	var consulta := PhysicsRayQueryParameters3D.create(explorador.global_position + Vector3.UP * 0.3,
			explorador.global_position + Vector3.DOWN * 1.6, Camadas.TERRENO | Camadas.OBSTACULOS)
	var r := espaco.intersect_ray(consulta)
	if r.is_empty():
		return "grama"
	return superficie_do_nome(_nomes_acima(r["collider"] as Node))


## Escolhe a superfície por palavras no nome do chão (e dos pais): reserva, testável sem física.
static func superficie_do_nome(nomes: String) -> String:
	var n := nomes.to_lower()
	for chave in ["agua", "rio", "lago", "pantano", "mare", "poca"]:
		if n.contains(chave):
			return "agua"
	for chave in ["areia", "duna", "deserto", "praia"]:
		if n.contains(chave):
			return "areia"
	for chave in ["pedra", "rocha", "caverna", "piso", "ruina", "cascalho", "calcada", "penhasco"]:
		if n.contains(chave):
			return "pedra"
	return "grama"


func _nomes_acima(no: Node) -> String:
	var s := ""
	var atual := no
	for i in 3:
		if atual == null:
			break
		s += " " + String(atual.name)
		atual = atual.get_parent()
	return s


# ---------------------------------------------------------------------
# Portais dos Nós
# ---------------------------------------------------------------------

## Um laço posicional em cada nó do grupo no_portal; sem o grupo (Salão), o nó chamado "Saida" ou "portal".
func _ligar_portais() -> void:
	var nos: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group(&"no_portal"):
		if n is Node3D and raiz.is_ancestor_of(n):
			nos.append(n)
	if nos.is_empty():
		for n in raiz.find_children("*", "Node3D", true, false):
			if String(n.name).to_lower() in ["saida", "portal"]:
				nos.append(n)
	for n in nos:
		var v := Som.novo_laco_3d(&"portal_no")
		if v == null:
			return
		add_child(v)
		v.global_position = n.global_position + Vector3.UP
		v.play()
		_portais.append(n)


# ---------------------------------------------------------------------
# Mundo: clima, período, descanso, auge
# ---------------------------------------------------------------------

func _ligar_mundo() -> void:
	_relogio = Jogo.get(&"relogio")
	if raiz.has_signal(&"descansou"):
		raiz.connect(&"descansou", _ao_descansou)
	if _relogio != null:
		_relogio.connect(&"periodo_mudou", _ao_periodo_mudou)
		_relogio.connect(&"clima_mudou", _ao_clima_mudou)
		_regiao = raiz.call(&"regiao_do_explorador")
		_atualizar_ambiente()


## Camadas de ambiente do lugar: clima da região, noite por cima, mar na Costa e lava nas Cinzas.
func camadas_ambiente(regiao: StringName, clima: StringName, periodo: StringName) -> Array[StringName]:
	var l: Array[StringName] = []
	match clima:
		&"chuva":
			l.append(&"amb_chuva")
		&"vento":
			l.append(&"amb_vento_areia")
		&"calor":
			l.append(&"amb_calor")
		&"nevoa":
			l.append(&"amb_nevoa")
		_:
			if periodo != &"noite":
				l.append(&"amb_dia")
	if periodo == &"noite":
		l.append(&"amb_noite")
	if regiao == &"mares":
		l.append(&"amb_mar")
	elif regiao == &"cinzas":
		l.append(&"amb_lava")
	return l


func _atualizar_ambiente() -> void:
	if _relogio == null or raiz == null:
		return
	var periodo: StringName = _relogio.call(&"periodo")
	var clima: StringName = _relogio.call(&"clima", _regiao)
	Som.definir_ambiente(camadas_ambiente(_regiao, clima, periodo), TRANSICAO_AMBIENTE)


func _ao_periodo_mudou(periodo: StringName) -> void:
	# Adiado um quadro: se for o descanso no Nó, o som do descanso toma o lugar da virada.
	_periodo_pendente = periodo
	Som.trocar_musica(&"musica_mundo_noite" if periodo == &"noite" else &"musica_mundo", 4.0)


func _ao_clima_mudou(regiao: StringName, _clima: StringName) -> void:
	if regiao != _regiao:
		return
	if Time.get_ticks_msec() >= _ignorar_ate:
		Som.tocar(&"clima_muda")
	_atualizar_ambiente()


func _ao_descansou(_periodo: StringName) -> void:
	_periodo_pendente = &""
	_ignorar_ate = Time.get_ticks_msec() + 1500
	Som.tocar(&"descanso_no")
	_atualizar_ambiente()


func _ao_estado_criatura(c: Criatura, estado: StringName) -> void:
	if estado == RegrasCriatura.AUGE and is_instance_valid(c) and is_instance_valid(explorador) \
			and c.global_position.distance_to(explorador.global_position) <= DISTANCIA_AUGE:
		Som.tocar(&"criatura_auge", c.global_position)


# ---------------------------------------------------------------------
# Scan, Provocação, criaturas
# ---------------------------------------------------------------------

func _achar_explorador(no: Node) -> Explorador:
	if no is Explorador:
		return no
	for filho in no.get_children():
		var r := _achar_explorador(filho)
		if r != null:
			return r
	return null


func _ligar_criatura(c: Criatura) -> void:
	c.preparando_poder.connect(_ao_criatura_prepara)
	c.estado_mudou.connect(_ao_estado_criatura)
	if c.cerebro != null:
		c.cerebro.comportamento_mudou.connect(_ao_comportamento.bind(c))


func _ao_pulo() -> void:
	Som.tocar(&"pulo", explorador.global_position)


func _ao_marcacao(progresso: float, estado: StringName, _criatura: Criatura) -> void:
	if estado == Scan.MARCANDO:
		Som.iniciar_laco(&"scan_marcando")
		Som.ajustar_laco(&"scan_marcando", 0.85 + 0.45 * progresso, 0.0)
	else:
		_parar_marcacao()


func _parar_marcacao() -> void:
	Som.parar_laco(&"scan_marcando", 0.12)


func _ao_marca_perdida(_c: Criatura) -> void:
	_parar_marcacao()
	Som.tocar(&"scan_perdida")


func _ao_carta_concluida(_scan_dados: ScanDados) -> void:
	_parar_marcacao()
	Som.tocar(&"scan_concluido")


func _ao_poder_registrado(_poder: PoderDados, _registrados: int, _total: int) -> void:
	Som.tocar(&"poder_registrado")


func _ao_usar_eco(poder: PoderDados, _ponto: Vector3, _resultado: StringName) -> void:
	Som.tocar_lancamento(poder, explorador.global_position + Vector3.UP)


func _ao_arremesso(_alvo: Vector3) -> void:
	Som.tocar(&"pedra_arremesso", explorador.global_position + Vector3.UP)


func _ao_pedra_caiu(ponto: Vector3, _atingida: Criatura) -> void:
	Som.tocar(&"pedra_impacto", ponto)


## Quique (juice): o "tic", o mesmo impacto mais agudo e mais baixo.
func _ao_pedra_quicou(ponto: Vector3) -> void:
	var aj := AjustesJuice.padrao()
	Som.tocar(&"pedra_impacto", ponto, aj.tic_tom, aj.tic_volume_db)


func _ao_comportamento(novo: StringName, c: Criatura) -> void:
	if not is_instance_valid(c):
		return
	if novo == &"investigando":
		Som.tocar(&"criatura_desconfiada", c.global_position)
	elif novo == &"alerta" or novo == &"reagindo":
		Som.tocar(&"criatura_alerta", c.global_position)


func _ao_criatura_prepara(c: Criatura, _segundos: float) -> void:
	if is_instance_valid(c):
		Som.tocar(&"aviso_golpe", c.global_position)
