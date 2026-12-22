class_name Geiser
extends Armadilha
## Gêiser de lava (arenas-e-locais-vivos.md, regra 9): um golpe de área ou projétil perto da boca o aciona; o chão avisa e o jato
## arremessa e atordoa quem estiver no raio, uma vez por jato. A esquiva protege.

## Distância (m) da boca em que um golpe o aciona.
const BOCA := 1.2
## Acima desta altura (m) projéteis e lutadores já não são pegos.
const ALTURA_JATO := 3.2
const ROCHA := Color(0.3, 0.2, 0.19)
const LAVA := Color(1.0, 0.45, 0.06)
const LAVA_CLARA := Color(1.0, 0.86, 0.35)

var _pegos: Array[Lutador] = []
var _boca: MeshInstance3D
var _coluna: MeshInstance3D
var _gotas: CPUParticles3D
var _luz: OmniLight3D
var _duracao_aviso := 0.5


func golpe(pos: Vector3, raio_golpe: float, ajustes: AjustesCombate) -> void:
	if estado != Fase.PRONTA or pos.y > ALTURA_JATO or distancia(pos) > BOCA + raio_golpe:
		return
	_duracao_aviso = ajustes.geiser_aviso
	_ir(Fase.AVISO, ajustes.geiser_aviso)


func processar(delta: float, lutadores: Array[Lutador], ajustes: AjustesCombate) -> void:
	if estado == Fase.PRONTA:
		return
	restante -= delta
	if estado == Fase.ATIVA:
		for l: Lutador in lutadores:
			if _pega(l):
				_pegos.append(l)
				l.lancar(ajustes.geiser_lancamento)
				l.atordoar(ajustes.geiser_atordoar)
	if restante > 0.0:
		return
	match estado:
		Fase.AVISO:
			_pegos.clear()
			_ir(Fase.ATIVA, ajustes.geiser_duracao)
		Fase.ATIVA:
			_ir(Fase.RECARGA, ajustes.geiser_recarga)
		Fase.RECARGA:
			_ir(Fase.PRONTA)


func ameaca(pos: Vector3) -> bool:
	return estado in [Fase.AVISO, Fase.ATIVA] and distancia(pos) <= raio


func distancia_de_golpe() -> float:
	return BOCA


func reiniciar() -> void:
	_pegos.clear()
	super()


func _pega(l: Lutador) -> bool:
	return l.vivo() and not _pegos.has(l) and not l.invulneravel() and l.pode_ser_lancado() \
			and l.global_position.y <= ALTURA_JATO and distancia(l.global_position) <= raio


func _montar() -> void:
	var c := ConstrutorMalha.new()
	var g := RandomNumberGenerator.new()
	g.seed = 5
	c.revolucao(Transform3D.IDENTITY, PackedVector2Array([Vector2(1.05, -0.05), Vector2(0.8, 0.22), Vector2(0.58, 0.5), Vector2(0.42, 0.52),
		Vector2(0.36, 0.34), Vector2(0.0, 0.3)]), 9,
		PackedColorArray([ROCHA.darkened(0.3), ROCHA, ROCHA.lightened(0.12), LAVA, LAVA, LAVA_CLARA]), true, 0.1, g,
		PackedFloat32Array([0.0, 0.0, 0.0, 0.5, 0.8, 0.8]))
	_boca = _peca("Boca", c.malha(), FormasCenario.material(true))
	# Jato: coluna fina com uma coroa de bolhas de lava no topo, escondida até jorrar.
	var j := ConstrutorMalha.new()
	j.revolucao(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.36, 0.0), Vector2(0.27, 0.25), Vector2(0.25, 0.6), Vector2(0.34, 0.85),
		Vector2(0.0, 1.0)]), 9, PackedColorArray([LAVA_CLARA, LAVA_CLARA, LAVA, LAVA, LAVA]), true, 0.16, g,
		PackedFloat32Array([0.6, 0.5, 0.35, 0.25, 0.25]))
	for i: int in 7:
		var a := TAU * i / 7.0
		var alto := g.randf_range(0.78, 1.0)
		j.esfera(ConstrutorMalha.t(Vector3(cos(a) * 0.4, alto, sin(a) * 0.4)), Vector3(0.24, 0.085, 0.24) * g.randf_range(0.8, 1.35),
			LAVA.darkened(0.25), 7, 4, 0.12, g, true, LAVA_CLARA, 0.25)
	j.esfera(ConstrutorMalha.t(Vector3(0, 1.0, 0)), Vector3(0.36, 0.13, 0.36), LAVA, 8, 4, 0.12, g, true, LAVA_CLARA, 0.35)
	_coluna = _peca("Jato", j.malha(), FormasCenario.material(true))
	_coluna.position.y = 0.3
	_coluna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_coluna.visible = false
	_gotas = PecasEfeito.particulas(self, global_position + Vector3(0, 3.8, 0), {"quantidade": 46, "cor": LAVA_CLARA,
		"cor_fim": Color(1.0, 0.25, 0.03), "malha": &"gota", "tamanho": 0.2, "vida": 1.1, "vel_min": 3.5, "vel_max": 8.0,
		"abertura": 60.0, "gravidade": Vector3(0, -12, 0), "forma": "esfera", "raio_forma": 0.5, "continuo": true, "alinhar": true})
	_gotas.name = "Gotas"
	_gotas.emitting = false
	_luz = OmniLight3D.new()
	_luz.light_color = LAVA
	_luz.omni_range = raio * 3.0
	_luz.light_energy = 0.0
	_luz.position.y = 2.0
	add_child(_luz)


func _mostrar(novo: Fase) -> void:
	_gotas.emitting = novo == Fase.ATIVA
	match novo:
		Fase.AVISO:
			Efeitos.telegrafo(get_parent(), global_position, raio, LAVA, _duracao_aviso)
			# A boca treme até estourar.
			var treme := _boca.create_tween().set_loops(maxi(1, roundi(_duracao_aviso / 0.1)))
			treme.tween_property(_boca, "scale", Vector3(1.14, 0.86, 1.14), 0.05)
			treme.tween_property(_boca, "scale", Vector3.ONE, 0.05)
		Fase.ATIVA:
			_coluna.visible = true
			_coluna.scale = Vector3(0.6, 0.1, 0.6)
			var sobe := _coluna.create_tween()
			sobe.tween_property(_coluna, "scale", Vector3(1.5, 4.2, 1.5), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			sobe.parallel().tween_property(_luz, "light_energy", 2.4, 0.1)
			Efeitos.explosao(get_parent(), global_position + Vector3(0, 0.6, 0), LAVA, raio, 0.4)
		_:
			var desce := _coluna.create_tween()
			desce.tween_property(_coluna, "scale", Vector3(0.5, 0.05, 0.5), 0.3).set_ease(Tween.EASE_IN)
			desce.parallel().tween_property(_luz, "light_energy", 0.0, 0.3)
			desce.tween_callback(func() -> void: _coluna.visible = estado == Fase.ATIVA)


## O jato ondula enquanto jorra (só visual).
func _process(_delta: float) -> void:
	if _coluna != null and estado == Fase.ATIVA and _coluna.scale.y > 3.5:
		var t := Time.get_ticks_msec() * 0.001
		_coluna.scale = Vector3(1.5 + sin(t * 23.0) * 0.1, 4.2 + sin(t * 17.0) * 0.3, 1.5 + cos(t * 19.0) * 0.1)
		_coluna.rotation.y = t * 2.5
