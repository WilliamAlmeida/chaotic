class_name JatoAgua
extends Armadilha
## Jato de água (arenas-e-locais-vivos.md, regra 9): a surpresa que ajuda. Pisou ou acertou, depois do aviso a água sobe e
## sustenta quem estiver em cima, no alto: golpes de área e corpo a corpo não alcançam, projéteis sim. Dá para atacar lá de
## cima e sair andando (aí cai). Não fere nem atordoa. Quem voa passa sem acionar, mas também sobe.

## Distância (m) do centro em que um golpe o aciona.
const RAIO_GOLPE := 1.2
## Folga (m) acima da altura do jato em que ele ainda segura quem está subindo ou pulou.
const FOLGA_ALTURA := 1.5
const AGUA := Color(0.3, 0.72, 0.98)
const AGUA_CLARA := Color(0.88, 0.98, 1.0)
const CONCHA := Color(0.96, 0.86, 0.8)

## Quem já ganhou o texto neste jato.
var _avisados: Array[Lutador] = []
var _duracao_aviso := 0.5
var _altura := 3.8
var _bolha: MeshInstance3D
var _coluna: MeshInstance3D
var _gotas: CPUParticles3D


func golpe(pos: Vector3, raio_golpe: float, ajustes: AjustesCombate) -> void:
	if estado == Fase.PRONTA and pos.y <= ajustes.jato_altura and distancia(pos) <= RAIO_GOLPE + raio_golpe:
		_avisar(ajustes)


func processar(delta: float, lutadores: Array[Lutador], ajustes: AjustesCombate) -> void:
	if estado == Fase.PRONTA:
		for l: Lutador in lutadores:
			if l.vivo() and not l.dados.voa and l.is_on_floor() and distancia(l.global_position) <= raio * 0.8:
				_avisar(ajustes)
				return
		return
	restante -= delta
	if estado == Fase.ATIVA:
		for l: Lutador in lutadores:
			if l.vivo() and l.pode_ser_lancado() and distancia(l.global_position) <= raio \
					and l.global_position.y <= ajustes.jato_altura + FOLGA_ALTURA:
				l.sustentar(ajustes.jato_altura)
				if not _avisados.has(l):
					_avisados.append(l)
					l.mostrar_texto("Splash!", Color(0.7, 0.93, 1.0), 60)
	if restante > 0.0:
		return
	match estado:
		Fase.AVISO:
			_avisados.clear()
			_ir(Fase.ATIVA, ajustes.jato_duracao)
		Fase.ATIVA:
			_ir(Fase.RECARGA, ajustes.jato_recarga)
		Fase.RECARGA:
			_ir(Fase.PRONTA)


func reiniciar() -> void:
	_avisados.clear()
	super()


func _avisar(ajustes: AjustesCombate) -> void:
	_duracao_aviso = ajustes.jato_aviso
	_altura = ajustes.jato_altura
	_ir(Fase.AVISO, ajustes.jato_aviso)


# --- Visual ---

func _raio_marca() -> float:
	return raio + 0.25


func _montar() -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 9
	# Bacia: conchas claras em volta de um espelho d'água, para não confundir com as poças de pedra cinza.
	var c := ConstrutorMalha.new()
	var conchas := 11
	for i: int in conchas:
		var a := TAU * i / conchas
		c.esfera(ConstrutorMalha.t(Vector3(cos(a) * raio * 0.9, 0.08, sin(a) * raio * 0.9), Vector3(0, -a, 0)),
			Vector3(0.2, 0.2, 0.34), CONCHA.darkened(0.2), 7, 4, 0.0, null, false, CONCHA if i % 2 == 0 else Color(1.0, 0.62, 0.55))
	_peca("Conchas", c.malha(), FormasCenario.material(true))
	var espelho := CylinderMesh.new()
	espelho.top_radius = raio * 0.88
	espelho.bottom_radius = raio * 0.88
	espelho.height = 0.05
	var agua := _peca("Agua", espelho, FormasCenario.material_liquido("agua", raio * 0.88))
	agua.position.y = 0.05
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Bolha que incha e murcha no meio: "aqui sai água".
	var b := ConstrutorMalha.new()
	b.esfera(Transform3D.IDENTITY, Vector3(0.5, 0.42, 0.5), AGUA, 12, 7, 0.0, null, false, AGUA_CLARA, 0.15)
	_bolha = _peca("Bolha", b.malha(), FormasCenario.material(true))
	_bolha.position.y = 0.06
	# Coluna de altura 1 (a escala dá a altura do jato) com a crista de espuma que carrega quem está em cima.
	var j := ConstrutorMalha.new()
	j.revolucao(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.95, 0.0), Vector2(0.62, 0.08), Vector2(0.55, 0.5), Vector2(0.7, 0.86),
		Vector2(0.0, 0.96)]), 11, PackedColorArray([AGUA_CLARA, AGUA, AGUA, AGUA_CLARA, AGUA_CLARA]), true, 0.1, g,
		PackedFloat32Array([0.3, 0.1, 0.1, 0.25, 0.3]))
	for i: int in 9:
		var a := TAU * i / 9.0
		j.esfera(ConstrutorMalha.t(Vector3(cos(a) * 0.72, g.randf_range(0.84, 0.93), sin(a) * 0.72)),
			Vector3(0.32, 0.08, 0.32) * g.randf_range(0.8, 1.25), AGUA.lightened(0.35), 7, 4, 0.08, g, false, Color.WHITE, 0.1)
	_coluna = _peca("Jato", j.malha(), FormasCenario.material(true))
	_coluna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_coluna.visible = false
	_gotas = PecasEfeito.particulas(self, global_position + Vector3(0, 3.6, 0), {"quantidade": 50, "cor": AGUA_CLARA,
		"cor_fim": AGUA, "malha": &"gota", "tamanho": 0.16, "vida": 0.9, "vel_min": 2.5, "vel_max": 5.0, "abertura": 75.0,
		"gravidade": Vector3(0, -11, 0), "forma": "anel", "raio_forma": 0.8, "continuo": true, "alinhar": true})
	_gotas.name = "Gotas"
	_gotas.emitting = false


func _mostrar(novo: Fase) -> void:
	_gotas.emitting = novo == Fase.ATIVA
	match novo:
		Fase.AVISO:
			Efeitos.telegrafo(get_parent(), global_position, raio, AGUA, _duracao_aviso)
		Fase.ATIVA:
			_gotas.position.y = _altura
			_coluna.visible = true
			_coluna.scale = Vector3(0.7, 0.1, 0.7)
			_coluna.create_tween().tween_property(_coluna, "scale", Vector3(1.0, _altura, 1.0), 0.4).set_ease(Tween.EASE_OUT) \
				.set_trans(Tween.TRANS_BACK)
			ParticulasPoca.respingo(self, global_position, 1.0)
		_:
			var desce := _coluna.create_tween()
			desce.tween_property(_coluna, "scale", Vector3(1.1, 0.05, 1.1), 0.35).set_ease(Tween.EASE_IN)
			desce.tween_callback(func() -> void: _coluna.visible = estado == Fase.ATIVA)
			if novo == Fase.RECARGA:
				ParticulasPoca.respingo(self, global_position, 1.0)


## A bolha respira (some na recarga) e a coluna ondula enquanto jorra (só visual).
func _process(_delta: float) -> void:
	if _bolha == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var cheia := 0.75 + sin(t * 3.0) * 0.25
	match estado:
		Fase.AVISO:
			cheia = 1.3 + sin(t * 40.0) * 0.15
		Fase.ATIVA, Fase.RECARGA:
			cheia = 0.05
	_bolha.scale = _bolha.scale.lerp(Vector3.ONE * cheia, 0.2)
	if estado == Fase.ATIVA:
		_coluna.rotation.y = t * 2.0
