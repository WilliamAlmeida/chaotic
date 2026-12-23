class_name HistoriaPirocanto
extends HistoriaRegional
## Pirocanto, nas Encostas de Cinza. Perdido, começa um rito diante de lugares vazios, para no meio e olha em volta. Lido, espera
## alguém ocupar o lugar sem pano; com o jogador na roda, termina o rito, e a fumaça da Fenda se abre. Dali em diante, a cada
## entardecer canta em outro lugar, as criaturas vêm se aquecer e a Fenda fica aberta enquanto dura o período.

const ESPERANDO := 20
## Onde ele canta, na roda (local), e até onde (m) o jogador conta como sentado nela.
const NA_RODA := Vector3(-0.9, 0, 0.6)
const MEIO_DA_RODA := Vector3(0.6, 0, 1.6)
const RAIO_RODA := 3.3
## Outros lugares (x, z) do mundo em que ele canta depois.
const FOGUEIRAS: Array[Vector2] = [Vector2(-52, 40), Vector2(-46, 62), Vector2(-72, 40)]
const CONVIDADOS := 2
const LONGE_CONVIDADO := 60.0

var _fogo: Node3D


func _vagar() -> void:
	encenar([["ir", lugar.no_chao(5.4, 3.4)], ["reto", lugar.to_global(NA_RODA)], ["olhar", lugar.to_global(MEIO_DA_RODA)],
		["gesto", &"cantar", 1.6], ["gesto", &"espera_olhar", 1.8], ["faz", _comentar.bind(&"pirocanto_rito")], ["espera", 1.2],
		["reto", lugar.no_chao(5.4, 3.4)]])


func _virar() -> void:
	encenar([["ir", lugar.no_chao(5.4, 3.4), VELOCIDADE], ["reto", lugar.to_global(NA_RODA)], ["olhar", lugar.to_global(MEIO_DA_RODA)]], func() -> void:
		falas.dizer(&"pirocanto_vai", true)
		_conduzir(ESPERANDO))


## Espera o jogador entrar na roda; de vez em quando olha para o lugar vazio.
func _no_passo(_delta: float) -> void:
	if na_roda(mundo.explorador.global_position):
		encenar([["olhar", lugar.to_global(MEIO_DA_RODA)], ["gesto", &"cantar", 1.6], ["faz", (lugar as ForjaCla).acender_rito],
			["gesto", &"cantar", 2.2], ["faz", _abrir_fenda], ["espera", 0.8], ["gesto", &"espera_sacudir", 1.4]], _concluir_virada)
	elif _t > 5.0:
		_t = 0.0
		criatura.gesto(&"espera_olhar", 1.6)


func na_roda(p: Vector3) -> bool:
	return p.distance_to(lugar.to_global(MEIO_DA_RODA)) <= RAIO_RODA


## A fumaça da Fenda se abre e fica assim até o período virar.
func _abrir_fenda() -> void:
	var b := fenda()
	if b == null:
		return
	b.abrir(true)
	b.tempo_aberto = INF
	falas.dizer(&"forja_fenda", true)


func fenda() -> Bloqueio:
	return mundo.travessia.find_child("NevoaFenda", true, false) as Bloqueio


func _arrumar_rotina(de_uma_vez: bool) -> void:
	if fase() != RegrasPosto.Fase.VIDA_NOVA or criatura.perdida:
		return
	if _fogo != null:
		_fogo.queue_free()
		_fogo = null
	var b := fenda()
	var canta := mundo.relogio != null and mundo.relogio.periodo() == RegrasTempo.ENTARDECER
	if not canta:
		if b != null and is_inf(b.tempo_aberto):
			b.fechar()
		criatura.cerebro.trocar_pontos(_pontos)
		return
	var p := FOGUEIRAS[Jogo.estado.viradas % FOGUEIRAS.size()]
	var onde := _chao(p)
	criatura.origem = onde
	if de_uma_vez:
		_por_em(onde + Vector3(1.6, 0, 0))
	criatura.cerebro.trocar_pontos(PackedVector3Array([_chao(p + Vector2(1.6, 0))]))
	_fogo = (lugar as ForjaCla).novo_fogo()
	mundo.add_child(_fogo)
	_fogo.global_position = onde
	_convidar(p)
	if b != null:
		b.abrir(not de_uma_vez)
		b.tempo_aberto = INF


## Quem está acordado por perto vem se aquecer.
func _convidar(p: Vector2) -> void:
	var n := 0
	for c in mundo.lista_criaturas():
		if n >= CONVIDADOS or c == criatura or c.ancia or c.cerebro.periodo_de_sono or c.global_position.distance_to(_chao(p)) > LONGE_CONVIDADO:
			continue
		n += 1
		var lado := p + Vector2.from_angle(TAU * n / (CONVIDADOS + 1.0)) * 2.8
		c.cerebro.trocar_pontos(PackedVector3Array([_chao(lado)]))


func _viver() -> void:
	if _fogo != null:
		encenar([["olhar", _fogo.global_position], ["gesto", &"cantar", 2.4], ["espera", 1.0]])
