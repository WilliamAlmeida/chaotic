class_name HistoriaNacarim
extends HistoriaRegional
## Nacarim, na Costa das Marés. Perdido, foge de qualquer som, até do mar. Lido, ouve numa concha uma voz que o chama e leva
## o jogador até ela. Dali em diante muda de casa conforme a maré e dorme dentro do barco.

## Portas das três casas (locais) e o barco.
const PORTAS: Array[Vector3] = [Vector3(-3.7, 0, -0.4), Vector3(3.7, 0, -0.4), Vector3(0.0, 0, -2.4)]
const BARCO := Vector3(-9.4, -0.55, -0.4)
const JUNTO_DA_CONCHA := Vector3(4.3, 0, 1.9)


func _vagar() -> void:
	var fuga := _pontos[criatura.cerebro.rng.randi() % _pontos.size()]
	encenar([["gesto", &"espera_olhar", 0.9], ["gesto", &"recuo", 0.7], ["ir", fuga, VELOCIDADE * 1.3], ["gesto", &"espera_sacudir", 1.2]])
	_comentar(&"nacarim_medo")


## Perdido, foge do jogador como de todo o resto.
func _nao_estranha() -> bool:
	return fase() == RegrasPosto.Fase.VIDA_NOVA


func _virar() -> void:
	falas.dizer(&"nacarim_vai", true)
	encenar([["gesto", &"espera_olhar", 1.4], ["ir", lugar.no_chao(0, 8.6), VELOCIDADE], ["reto", lugar.em(0, 0, 2.3), VELOCIDADE * 0.8],
		["reto", lugar.to_global(JUNTO_DA_CONCHA), VELOCIDADE * 0.7], ["olhar", lugar.em(5.6, 1, 1.7)],
		["faz", (lugar as CasasCosta).acordar_concha], ["gesto", &"cantar", 1.8], ["espera", 1.0]], _concluir_virada)


## Sobe e desce do tablado pela rampa; de dia dorme no barco.
func _arrumar_rotina(de_uma_vez: bool) -> void:
	if fase() != RegrasPosto.Fase.VIDA_NOVA or criatura.perdida:
		return
	var onde := lugar.to_global(BARCO) if dormindo() else lugar.to_global(PORTAS[Jogo.estado.viradas % PORTAS.size()])
	criatura.origem = onde
	criatura.cerebro.trocar_pontos(PackedVector3Array([onde]))
	if de_uma_vez:
		_por_em(onde)
		return
	var volta: Array = [["reto", lugar.em(0, 0, 2.4)]]
	if lugar.to_local(criatura.global_position).z > 3.2 or dormindo():
		volta = [["ir", lugar.no_chao(0, 8.6)], ["reto", lugar.em(0, 0, 2.4)]]
	if dormindo():
		encenar([["reto", lugar.em(0, 0, 2.4)], ["reto", lugar.em(-6.4, 0, 1.0)], ["faz", _pular_no_barco], ["espera", 0.7]])
	else:
		encenar(volta + [["reto", onde]])


func _pular_no_barco() -> void:
	var de := criatura.global_position
	var ate := lugar.to_global(BARCO)
	criatura.create_tween().tween_method(func(u: float) -> void:
		criatura.global_position = de.lerp(ate, u) + Vector3.UP * sin(PI * u) * 0.9, 0.0, 1.0, 0.6)
