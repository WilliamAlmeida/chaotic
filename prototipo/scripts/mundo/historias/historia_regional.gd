class_name HistoriaRegional
extends HistoriaCriatura
## A história da criatura principal de uma região (design/conteudo/historia-completa.md, seção 6): perdida, virada e vida nova,
## como as do Bosque, mas a virada vem logo depois da leitura. Os gestos são roteiros curtos (`encenar`).

## Região -> [espécie, nome do nó, pontos (x, z) de passeio].
const CRIATURAS := {
	&"mares": [&"nacarim", "Mares_Nacarim_Historia", [Vector2(8, -14), Vector2(24, -18), Vector2(38, -8), Vector2(4, -2)]],
	&"cinzas": [&"pirocanto", "Cinzas_Pirocanto_Historia", [Vector2(-56, 56), Vector2(-54, 46), Vector2(-60, 62)]],
	&"dunas": [&"dunamonte", "Dunas_Dunamonte_Historia", [Vector2(-79, -29), Vector2(-50, -22)]],
	&"rocha": [&"talhuno", "Rocha_Talhuno", []],
}

var lugar: LugarHistoria

var _virando := false


static func marca_da(regiao: StringName) -> StringName:
	return StringName("virada_%s" % CRIATURAS[regiao][0])


## null = a criatura não existe nesta cena.
static func criar(p_mundo: MundoTeralume, p_lugar: LugarHistoria, p_falas: FalasHistoria) -> HistoriaRegional:
	var h: HistoriaRegional
	match p_lugar.regiao:
		&"mares":
			h = HistoriaNacarim.new()
		&"cinzas":
			h = HistoriaPirocanto.new()
		&"dunas":
			h = HistoriaDunamonte.new()
		_:
			h = HistoriaTalhuno.new()
	h.lugar = p_lugar
	h.name = "HistoriaRegional"
	if not h._ligar(p_mundo, null, p_falas, NodePath(String(CRIATURAS[p_lugar.regiao][1]))):
		h.free()
		return null
	h._comecar()
	h._arrumar_rotina(true)
	return h


# --- O que cada história diz ----------------------------------------------------------------------------------------

func _comecar() -> void:
	pass


## Perdida e livre: um gesto de quem não lembra (chamado de tempos em tempos).
func _vagar() -> void:
	pass


## Vida nova e livre: um gesto da rotina.
func _viver() -> void:
	pass


## A virada: encenar e, no fim, chamar `_concluir_virada`.
func _virar() -> void:
	_concluir_virada()


## Um passo próprio, que não é roteiro.
func _no_passo(_delta: float) -> void:
	pass


## Absorta no que procura (ou já amiga), ela não persegue nem ataca o jogador: só reage a quem a provoca. Sem isto, as
## territoriais não deixariam ninguém chegar perto do lugar da própria história.
func _nao_estranha() -> bool:
	return true


# --- Comum ------------------------------------------------------------------------------------------------------------

func especie() -> StringName:
	return CRIATURAS[lugar.regiao][0]


func marca() -> StringName:
	return marca_da(lugar.regiao)


func em_virada() -> bool:
	return _virando


func _espera_o_periodo() -> bool:
	return false


func _vez_livre() -> bool:
	return true


func _gastar_a_vez() -> void:
	pass


func _contar(delta: float) -> void:
	if passo != LIVRE:
		_no_passo(delta)
		return
	if _cuidar_da_virada() or dormindo():
		return
	_pausa -= delta
	if _pausa > 0.0 or not criatura.cerebro.esperando() or not _calma():
		return
	_pausa = PAUSA
	if fase() == RegrasPosto.Fase.VIDA_NOVA:
		_viver()
	else:
		_vagar()


func _ao_ler(s: ScanDados) -> void:
	super(s)
	# Tempo de ela olhar para o Leitor antes de partir.
	_t = 0.0


func _partir() -> void:
	_virando = true
	_virar()


func _concluir_virada() -> void:
	_virando = false
	super()
	lugar.atualizar()


## A fita do Posto é só das três do Bosque.
func _process(delta: float) -> void:
	if not is_instance_valid(criatura) or criatura.fora_de_cena or not criatura.ativa or criatura.perdida:
		return
	_t += delta
	if mundo.cenas == null or not is_instance_valid(mundo.cenas.diretor):
		criatura.percepcao.suspensa = _nao_estranha()
	if passo == ROTEIRO:
		_seguir_roteiro()
	elif passo != LIVRE or not criatura.conduzida:
		_contar(delta)


## Comenta `fala` se o jogador está perto para ver.
func _comentar(fala: StringName) -> void:
	if _longe_do_jogador() <= VER:
		falas.dizer(fala)
