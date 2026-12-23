class_name HistoriaDunamonte
extends HistoriaRegional
## Dunamonte, no Mar de Dunas. Perdido, ainda com a carga da caravana nas costas, anda até onde o rastro acaba e volta. Lido,
## ajoelha diante das tendas, e o jogador tira a carga. Dali em diante rola na areia, leve, e nunca mais anda em linha reta.

const AJOELHADO := 20
const CARGA := preload("res://cenas/mundo/lugares/carga_caravana.tscn")
## Onde ele ajoelha (local) e a carga sobre as costas (espaço da criatura).
const DIANTE := Vector3(2.4, 0, 5.2)
const NAS_COSTAS := Vector3(0, 1.75, 0.2)
const RAIO_VOLTA := 11.0

var carga: Node3D


func _comecar() -> void:
	if fase() == RegrasPosto.Fase.VIDA_NOVA:
		return
	carga = CARGA.instantiate() as Node3D
	carga.name = "Carga"
	criatura.modelo.add_child(carga)
	carga.global_position = criatura.global_transform * NAS_COSTAS
	carga.global_rotation = criatura.global_rotation


func _vagar() -> void:
	encenar([["gesto", &"espera_olhar", 1.6], ["espera", 0.8]])
	_comentar(&"dunamonte_anda")


func _virar() -> void:
	encenar([["ir", lugar.no_chao(DIANTE.x, DIANTE.z)], ["olhar", mundo.explorador.global_position], ["faz", _ajoelhar.bind(1.0)], ["espera", 0.8]],
		func() -> void:
			falas.dizer(&"dunamonte_vai", true)
			_conduzir(AJOELHADO))


## Baixa (1) ou levanta (0) o corpo.
func _ajoelhar(quanto: float) -> void:
	var t := criatura.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(criatura.modelo, ^"position:y", -0.45 * quanto, 0.7)
	t.tween_property(criatura.modelo, ^"rotation:x", -0.16 * quanto, 0.7)


## A carga pode ser tirada agora?
func ajoelhado() -> bool:
	return passo == AJOELHADO


func tirar_carga() -> void:
	if not ajoelhado():
		return
	var destino := (lugar.get_node(^"CargaNoChao") as Node3D).global_transform
	carga.reparent(mundo)
	var de := carga.global_transform
	var t := carga.create_tween()
	t.tween_method(func(u: float) -> void:
		carga.global_transform = de.interpolate_with(destino, u)
		carga.global_position.y += sin(PI * u) * 0.5, 0.0, 1.0, 0.7)
	t.tween_callback(func() -> void:
		Som.tocar(&"impacto_area_pedra", carga.global_position, 0.0, -8.0)
		carga.queue_free()
		carga = null
		falas.dizer(&"caravana_vidro", true))
	encenar([["espera", 0.9], ["faz", _ajoelhar.bind(0.0)], ["espera", 0.8], ["gesto", &"espera_sacudir", 1.6], ["faz", _rolar], ["espera", 2.2]],
		_concluir_virada)


## Rola de lado na areia, com as patas para cima.
func _rolar() -> void:
	var m := criatura.modelo
	var t := m.create_tween()
	t.tween_method(func(u: float) -> void:
		m.rotation.z = TAU * RegrasCena.suave(u)
		m.position.y = sin(PI * u) * 0.95, 0.0, 1.0, 1.9)
	t.tween_callback(func() -> void:
		m.rotation.z = 0.0
		m.position.y = 0.0)


## Pontos em zigue-zague em volta das tendas, outros a cada período.
func _arrumar_rotina(de_uma_vez: bool) -> void:
	if fase() != RegrasPosto.Fase.VIDA_NOVA or criatura.perdida:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = Jogo.estado.viradas * 7 + 3
	var pontos := PackedVector3Array()
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.4, 0.4)
		var p := LugarHistoria.LUGARES[&"dunas"][1] + Vector2(15, 6) + Vector2.from_angle(a) * RAIO_VOLTA * (0.45 if i % 2 else 1.0)
		pontos.append(_chao(p))
	criatura.origem = pontos[0]
	if de_uma_vez:
		_por_em(pontos[0])
	criatura.cerebro.trocar_pontos(pontos)


func _viver() -> void:
	encenar([["gesto", &"espera_sacudir", 0.8], ["faz", _rolar], ["espera", 2.2]])
