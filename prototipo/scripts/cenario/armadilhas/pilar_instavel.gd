class_name PilarInstavel
extends Armadilha
## Pilar instável (arenas-e-locais-vivos.md, regra 9): cobertura alta que, depois de apanhar bastante, tomba para longe do
## último golpe. Quem estiver na faixa da queda leva dano e fica atordoado; a esquiva protege. Sobra um toco baixo até o
## fim do round; no round seguinte ele volta de pé.
## `raio` é o espaço que o sorteio reserva em volta (a passagem dos lutadores), não o tamanho do pilar.

const RAIO_CORPO := 0.8
const ALTURA := 5.2
const ALTURA_TOCO := 1.0
## Inclinação (rad) de quando está rachado (EstadoRodada.mult_resistencia menor que 1).
const INCLINACAO_RACHADO := 0.13
## Meia largura (m) da faixa atingida.
const MEIA_FAIXA := 0.95
## Acima desta altura (m) a queda não pega ninguém.
const ALTURA_PEGA := 2.6

## Direção (plana) da queda em curso.
var direcao := Vector3.ZERO

var _arena: Arena
var _pilar: PilarSolto
var _toco: Obstaculo
var _cor_rocha := Color(0.5, 0.47, 0.42)
var _cor_sombra := Color(0.5, 0.47, 0.66)
## Onde passou o último golpe perto do pilar (INF = nenhum).
var _ultimo_golpe := Vector3.INF
var _cedeu := false
var _alcance := 6.0
var _aviso := 0.5


func entrar_na_arena(arena: Arena) -> void:
	_arena = arena
	if not arena.obstaculos().is_empty():
		_cor_rocha = arena.obstaculos()[0].cor_rocha
		_cor_sombra = arena.obstaculos()[0].cor_sombra
	_erguer()


func golpe(pos: Vector3, raio_golpe: float, ajustes: AjustesCombate) -> void:
	_alcance = ajustes.pilar_alcance
	_aviso = ajustes.pilar_aviso
	if fase_de_pe() and distancia(pos) <= RAIO_CORPO + raio_golpe + 0.8:
		_ultimo_golpe = pos


func processar(delta: float, lutadores: Array[Lutador], ajustes: AjustesCombate) -> void:
	_alcance = ajustes.pilar_alcance
	if estado == Fase.PRONTA:
		if _cedeu:
			direcao = _direcao_da_queda()
			_aviso = ajustes.pilar_aviso
			_pilar.pender(direcao, ajustes.pilar_aviso)
			_ir(Fase.AVISO, ajustes.pilar_aviso)
		return
	if estado == Fase.RECARGA:
		return
	restante -= delta
	if restante > 0.0:
		return
	if estado == Fase.AVISO:
		_pilar.tombar(direcao, ajustes.pilar_queda)
		_pilar = null
		_ir(Fase.ATIVA, ajustes.pilar_queda)
		return
	for l: Lutador in lutadores:
		if l.vivo() and l.global_position.y <= ALTURA_PEGA and na_faixa(l.global_position):
			if l.invulneravel():
				l.registrar_desvio()
				continue
			l.receber_dano_armadilha(ajustes.pilar_dano, Color(0.85, 0.75, 0.6))
			l.atordoar(ajustes.pilar_atordoar)
	_deixar_toco()
	_ir(Fase.RECARGA)


## Sozinho, cai para o meio da arena.
func disparar(_ajustes: AjustesCombate) -> void:
	if fase_de_pe() and is_instance_valid(_pilar):
		_ultimo_golpe = Vector3.INF
		_pilar.danificar(INF)


func ameaca(pos: Vector3) -> bool:
	return estado in [Fase.AVISO, Fase.ATIVA] and na_faixa(pos)


## Sai de lado, pelo caminho mais curto.
func fuga(pos: Vector3) -> Vector3:
	var lado := Vector3(-direcao.z, 0.0, direcao.x)
	return lado if lado.dot(pos - global_position) >= 0.0 else -lado


## O ponto está na faixa da queda (com `direcao` já decidida).
func na_faixa(pos: Vector3) -> bool:
	var ate := pos - global_position
	ate.y = 0.0
	var ao_longo := ate.dot(direcao)
	return ao_longo >= 0.0 and ao_longo <= _alcance and (ate - direcao * ao_longo).length() <= MEIA_FAIXA


## Derrubado por quem atira de `de`, cairia em `para`.
func vale_atirar(de: Vector3, para: Vector3) -> bool:
	return fase_de_pe() and _no_caminho(de, para, RAIO_CORPO) and distancia(para) <= _alcance


func fase_de_pe() -> bool:
	return estado == Fase.PRONTA


func reiniciar() -> void:
	if _arena != null:
		# Um de cada vez: o toco pode ter sido quebrado (já liberado), e não entra numa lista tipada.
		if is_instance_valid(_pilar):
			_arena.remover_obstaculo(_pilar)
		if is_instance_valid(_toco):
			_arena.remover_obstaculo(_toco)
		_erguer()
	super()


func _erguer() -> void:
	_cedeu = false
	_ultimo_golpe = Vector3.INF
	direcao = Vector3.ZERO
	_toco = null
	_pilar = PilarSolto.new()
	_configurar(_pilar, "pilar_rachado", ALTURA)
	_pilar.cedeu.connect(func() -> void: _cedeu = true)
	_pilar.vida = _arena.ajustes_armadilhas.pilar_resistencia * _arena.mult_resistencia()
	if _arena.mult_resistencia() < 1.0:
		# Cada um para o seu lado, pela posição.
		_pilar.entortar(INCLINACAO_RACHADO * (1.0 if global_position.x >= 0.0 else -1.0))


func _deixar_toco() -> void:
	_toco = Obstaculo.new()
	_configurar(_toco, "coluna_quebrada", ALTURA_TOCO)


func _configurar(o: Obstaculo, estilo: String, altura: float) -> void:
	o.raio = RAIO_CORPO
	o.altura = altura
	o.estilo = estilo
	o.cor_rocha = _cor_rocha
	o.cor_detalhe = _cor_rocha.lightened(0.25)
	o.cor_sombra = _cor_sombra
	_arena.adicionar_obstaculo(o, global_position)


## Para longe do último golpe; sem golpe conhecido, para o meio da arena.
func _direcao_da_queda() -> Vector3:
	var d := global_position - _ultimo_golpe if _ultimo_golpe != Vector3.INF else -global_position
	d.y = 0.0
	if d.length() < 0.15:
		d = -global_position
		d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


func _raio_marca() -> float:
	return RAIO_CORPO + 0.4


func _mostrar(novo: Fase) -> void:
	if novo == Fase.AVISO:
		Efeitos.telegrafo_linha(get_parent(), global_position, direcao, _alcance, MEIA_FAIXA * 2.0, Color(1.0, 0.7, 0.25), _aviso + 0.3)
	elif novo == Fase.RECARGA:
		# Poeira e lascas ao longo da faixa.
		for i: int in 4:
			var pos := global_position + direcao * (_alcance * (i + 0.7) / 4.0) + Vector3(0, 0.3, 0)
			Efeitos.explosao(get_parent(), pos, _cor_rocha.lightened(0.3), 1.3, 0.45)
			PecasEfeito.particulas(get_parent(), pos, {"quantidade": 9, "cor": _cor_rocha.lightened(0.15), "cor_fim": _cor_rocha,
				"malha": &"seixo", "tamanho": 0.16, "vida": 0.8, "vel_min": 2.5, "vel_max": 6.0, "direcao": Vector3.UP, "abertura": 60.0,
				"gravidade": Vector3(0, -14, 0)})
