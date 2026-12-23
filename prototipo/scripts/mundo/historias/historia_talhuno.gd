class_name HistoriaTalhuno
extends HistoriaRegional
## Talhuno, na Colmeia de Rocha. Perdido, fica de frente para uma parede, tão parado que parece rocha. Lido, anda pela primeira
## vez em anos, e a parede que ele escondia aparece. Dali em diante passeia pelo cânion e dorme cada noite num canto.

## Onde ele fica (local), de cara para a parede, e os cantos (x, z) do cânion.
const DIANTE := Vector3(0, 0, 2.1)
const CANTOS: Array[Vector2] = [Vector2(-98, -5), Vector2(-104, -3), Vector2(-117, -8), Vector2(-122, -3), Vector2(-126, -6)]
## Couro de pedra: quanto da cor falta.
const PEDRA := 0.4


func _comecar() -> void:
	_pontos = PackedVector3Array(CANTOS.map(_chao))
	if fase() == RegrasPosto.Fase.VIDA_NOVA:
		return
	var p := lugar.no_chao(DIANTE.x, DIANTE.z)
	criatura.origem = p
	_por_em(p)
	criatura.cerebro.trocar_pontos(PackedVector3Array([p]))
	criatura.olhar_para(lugar.global_position)
	if fase() == RegrasPosto.Fase.PERDIDA:
		criatura.desbotar(PEDRA)


func _contar(delta: float) -> void:
	super(delta)
	# Parado de costas para o mundo: nem vira para o lado.
	if fase() == RegrasPosto.Fase.PERDIDA and passo == LIVRE and _calma() and criatura.cerebro.esperando():
		criatura.olhar_para(lugar.global_position)


func _vagar() -> void:
	_comentar(&"talhuno_parado")


func _virar() -> void:
	falas.dizer(&"talhuno_vai", true)
	encenar([["gesto", &"espera_sacudir", 1.8], ["faz", _poeira], ["gesto", &"espera_olhar", 1.4], ["ir", _chao(CANTOS[1]), VELOCIDADE * 0.45],
		["olhar", lugar.global_position], ["espera", 1.0]], _concluir_virada)


func _arrumar_rotina(de_uma_vez: bool) -> void:
	if fase() != RegrasPosto.Fase.VIDA_NOVA or criatura.perdida:
		return
	var canto := _chao(CANTOS[Jogo.estado.viradas % CANTOS.size()])
	criatura.origem = _chao(CANTOS[2])
	if de_uma_vez:
		_por_em(canto)
	criatura.cerebro.trocar_pontos(PackedVector3Array([canto]) if dormindo() else _pontos)


## A poeira de anos cai do corpo.
func _poeira() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 40
	p.lifetime = 1.6
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.1
	p.direction = Vector3.DOWN
	p.spread = 70.0
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, -2.2, 0)
	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.18
	m.radial_segments = 6
	m.rings = 3
	p.mesh = m
	p.material_override = VeioMinerio.material_liso(Color(0.75, 0.62, 0.46, 0.8))
	criatura.add_child(p)
	p.position.y = 1.6
	p.emitting = true
	p.finished.connect(p.queue_free)
	Som.tocar(&"impacto_area_pedra", criatura.global_position, 0.0, -6.0)
