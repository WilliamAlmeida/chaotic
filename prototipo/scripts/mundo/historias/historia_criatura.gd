class_name HistoriaCriatura
extends Node
## O que as histórias das criaturas têm em comum (design/conteudo/historia-completa.md, seção 6): a criatura começa perdida;
## lida, faz a virada dela (uma vez, com o jogador por perto) e passa a viver outra rotina. As três do Bosque esperam o
## período virar e fazem uma por período; as das outras regiões (HistoriaRegional) viram logo depois da leitura. Cada história
## herda daqui e diz o que acontece em cada passo. O passo 0 é sempre o livre: quem manda é o cérebro da criatura.

## A virada acabou.
signal virou

const LIVRE := 0
## Seguindo um roteiro curto (`encenar`): passos em ordem, cada um uma lista [tipo, ...]:
## ["ir", ponto, velocidade] pela navegação; ["reto", ponto, velocidade]; ["gesto", clipe, segundos];
## ["olhar", ponto]; ["espera", segundos]; ["faz", Callable].
const ROTEIRO := 90
## Virada: espera (s) antes de começar, distância máxima (m) do jogador e velocidade (m/s) da criatura.
const ESPERA_VIRADA := 7.0
const PERTO := 48.0
const VELOCIDADE := 3.4
## Preso no caminho por mais que isto (s), conta como chegada. Distância (m) em que ele chegou aonde ia.
const LIMITE_IDA := 40.0
const CHEGADA := 0.7
## Distância (m) em que o Lume comenta o que ela faz e a fita da perna.
const VER := 14.0
const VER_FITA := 5.0
## Pausa (s) entre um gesto da história e outro.
const PAUSA := 7.0

var mundo: MundoTeralume
var posto: PostoLeitores
var criatura: Criatura
var falas: FalasHistoria
var passo: int = LIVRE

var _t := 0.0
var _pausa := 3.0
var _lida_agora := false
## Pontos de passeio de antes da história.
var _pontos: PackedVector3Array
## Pontos que faltam num caminho em linha reta (dentro da casa, dentro do lago).
var _rota: Array[Vector3] = []
var _roteiro: Array = []
var _depois := Callable()
## O período virou no meio de algo que não podia parar: a rotina nova espera.
var _rotina_atrasada := false


## Liga a história à criatura `no` da cena. false = ela não existe aqui.
func _ligar(p_mundo: MundoTeralume, p_posto: PostoLeitores, p_falas: FalasHistoria, no: NodePath) -> bool:
	criatura = p_mundo.criaturas.get_node_or_null(no) as Criatura
	if criatura == null or Jogo.estado == null:
		return false
	mundo = p_mundo
	posto = p_posto
	falas = p_falas
	_pontos = criatura.cerebro.pontos.duplicate()
	mundo.add_child(self)
	mundo.scan.carta_concluida.connect(_ao_ler)
	if mundo.relogio != null:
		mundo.relogio.periodo_mudou.connect(_ao_virar_periodo)
	return true


# --- O que cada história diz -------------------------------------------------------------------------------------

## Id da espécie.
func especie() -> StringName:
	return &""


## Marca da virada em EstadoJogo.cenas_vistas.
func marca() -> StringName:
	return &""


## Um quadro, com a criatura ativa e lembrando quem é.
func _contar(_delta: float) -> void:
	pass


## Começa a virada.
func _partir() -> void:
	pass


## Lugar e pontos da criatura no período de agora. `de_uma_vez` = chegada ao mundo: ela já está no lugar.
func _arrumar_rotina(_de_uma_vez: bool) -> void:
	pass


## O passo de agora pode ser largado quando o período vira?
func _interrompivel() -> bool:
	return passo == LIVRE


## A virada está acontecendo?
func em_virada() -> bool:
	return false


# --- Comum -------------------------------------------------------------------------------------------------------

func fase() -> RegrasPosto.Fase:
	return RegrasPosto.fase(especie(), marca(), Jogo.estado.cenas_vistas, Jogo.estado.colecao.scans)


func dormindo() -> bool:
	return criatura.cerebro.periodo_de_sono


func _process(delta: float) -> void:
	if not is_instance_valid(criatura) or criatura.fora_de_cena or not criatura.ativa or criatura.perdida:
		return
	if not criatura.conduzida and _longe_do_jogador() <= VER_FITA:
		falas.dizer(&"fita")
	_t += delta
	# Livre e conduzida: é outra coisa que a segura (a primeira leitura, o olhar de quem acabou de lembrar).
	if passo == ROTEIRO:
		_seguir_roteiro()
	elif passo != LIVRE or not criatura.conduzida:
		_contar(delta)


## A criatura faz os `passos` em ordem e volta à rotina; no fim, chama `depois`.
func encenar(passos: Array, depois := Callable()) -> void:
	_conduzir(ROTEIRO)
	_roteiro = passos.duplicate()
	_depois = depois
	_comecar_passo()


func _comecar_passo() -> void:
	_t = 0.0
	if _roteiro.is_empty():
		var f := _depois
		_depois = Callable()
		_soltar()
		if f.is_valid():
			f.call()
		if _rotina_atrasada and passo == LIVRE:
			_rotina_atrasada = false
			_arrumar_rotina(false)
		return
	var p: Array = _roteiro[0]
	match String(p[0]):
		"ir", "reto":
			criatura.velocidade = p[2] if p.size() > 2 else VELOCIDADE * 0.6
			if p[0] == "ir":
				criatura.ir_para(p[1])
			else:
				criatura.ir_reto(p[1])
		"gesto":
			criatura.parar()
			criatura.gesto(p[1], p[2])
		"olhar":
			criatura.parar()
			criatura.olhar_para(p[1])
		"espera":
			criatura.parar()
		"faz":
			(p[1] as Callable).call()


func _seguir_roteiro() -> void:
	var p: Array = _roteiro[0]
	var acabou := true
	match String(p[0]):
		"ir", "reto":
			acabou = _chegou(p[1])
			if acabou:
				criatura.parar()
		"gesto":
			acabou = _t >= float(p[2])
		"espera":
			acabou = _t >= float(p[1])
	# O que o passo chamou pode ter largado o roteiro.
	if acabou and passo == ROTEIRO:
		_roteiro.pop_front()
		_comecar_passo()


## Livre: vê se é hora da virada. true = é (ou está esperando a hora certa), e nada mais acontece neste quadro.
func _cuidar_da_virada() -> bool:
	if not RegrasPosto.pode_virar(fase(), dormindo(), _lida_agora and _espera_o_periodo()) or not _vez_livre():
		return false
	for h in mundo.historias:
		if h != self and h.em_virada():
			return false
	if _t >= ESPERA_VIRADA and _livre_de_outros() and _longe_do_jogador() <= PERTO:
		_partir()
	return true


## Primeiro ela lembra; só no período seguinte ela faz.
func _espera_o_periodo() -> bool:
	return true


func _vez_livre() -> bool:
	return RegrasPosto.vez_livre(Jogo.estado)


func _gastar_a_vez() -> void:
	Jogo.estado.posto_virada_em = Jogo.estado.viradas


## A virada chegou ao fim: fica gravada.
func _concluir_virada() -> void:
	Jogo.marcar_cena_vista(marca())
	_gastar_a_vez()
	if Fluxo.cena() == mundo:
		Fluxo.autosalvar(&"cena")
	_soltar()
	_arrumar_rotina(false)
	virou.emit()


func _ao_ler(_s: ScanDados) -> void:
	if mundo.scan.ultima_escaneada != criatura or fase() == RegrasPosto.Fase.VIDA_NOVA:
		return
	_lida_agora = true
	if passo != LIVRE and _interrompivel():
		_soltar()
	var fala := StringName("%s_leu" % especie())
	# Na primeira carta do jogo quem fala é a PrimeiraLeitura.
	if criatura.conduzida or mundo.get_node_or_null(^"PrimeiraLeitura") != null:
		FalasHistoria.calar(fala)
		return
	criatura.reconhecer(mundo.explorador, 4.0, false)
	falas.dizer(fala, true)


func _ao_virar_periodo(_periodo: StringName) -> void:
	_lida_agora = false
	if not _interrompivel():
		_rotina_atrasada = passo == ROTEIRO
		return
	if passo != LIVRE:
		_soltar()
	_t = 0.0
	# O cérebro só sabe do período novo depois deste sinal.
	_arrumar_rotina.call_deferred(false)


func _ir(novo: int) -> void:
	passo = novo
	_t = 0.0


## A criatura passa a obedecer à história.
func _conduzir(novo: int, velocidade := VELOCIDADE) -> void:
	_ir(novo)
	criatura.conduzir(true)
	criatura.velocidade = velocidade


func _soltar() -> void:
	_ir(LIVRE)
	_pausa = PAUSA
	criatura.conduzir(false)


func _entrar_na_rota(novo: int, rota: Array[Vector3]) -> void:
	_conduzir(novo, VELOCIDADE * 0.6)
	_rota = rota


## Passa de ponto em ponto. true = chegou ao último.
func _seguir_rota() -> bool:
	if not _chegou(_rota[0]):
		return false
	if _rota.size() == 1:
		return true
	_rota.pop_front()
	_t = 0.0
	criatura.ir_reto(_rota[0])
	return false


## Chegou a `lugar`? Preso no caminho por tempo demais, conta como chegada (e vai para lá, se ninguém está olhando).
func _chegou(lugar: Vector3) -> bool:
	var d := lugar - criatura.global_position
	if Vector2(d.x, d.z).length() <= CHEGADA:
		return true
	if _t < LIMITE_IDA:
		return false
	if _longe_do_jogador() > 18.0:
		_por_em(lugar)
	return true


func _por_em(lugar: Vector3) -> void:
	criatura.global_position = lugar
	criatura.reset_physics_interpolation()


## Livre para um momento da rotina: já vive a vida nova, não está em outra coisa nem de olho no jogador.
func disponivel() -> bool:
	return fase() == RegrasPosto.Fase.VIDA_NOVA and passo == LIVRE and criatura.ativa and not criatura.fora_de_cena \
		and not criatura.perdida and not criatura.conduzida and _calma()


func _calma() -> bool:
	return criatura.estado_percepcao() == RegrasPercepcao.CALMA and _livre_de_outros()


## Não está usando um poder nem marcada pelo scanner. Ter visto o jogador não segura a virada: curiosa, ela o seguiria
## para sempre.
func _livre_de_outros() -> bool:
	return not criatura.executor.ocupado() and mundo.scan.marcada != criatura


func _longe_do_jogador() -> float:
	return criatura.global_position.distance_to(mundo.explorador.global_position)


## Ponto do chão em (x, z).
func _chao(p: Vector2) -> Vector3:
	return Vector3(p.x, mundo.altura_chao(p.x, p.y), p.y)


## Fita gasta na perna, com um número: ela já foi lida no Posto.
func _por_fita(osso: String, numero: String, escala := 1.0) -> void:
	var esqueletos := criatura.modelo.find_children("*", "Skeleton3D", true, false)
	if esqueletos.is_empty() or (esqueletos[0] as Skeleton3D).find_bone(osso) < 0:
		return
	var preso := BoneAttachment3D.new()
	preso.name = "Fita"
	preso.bone_name = osso
	esqueletos[0].add_child(preso)
	var fita := VeioMinerio.fita(numero)
	fita.scale = Vector3.ONE * escala
	preso.add_child(fita)
