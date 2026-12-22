class_name Redemoinho
extends Armadilha
## Redemoinho de areia (arenas-e-locais-vivos.md, regra 9): um golpe na cova o acorda; ele puxa todo mundo em volta, mais
## forte perto do meio, e quem chega ao miolo é girado e jogado para o outro lado, atordoado, uma vez por ventania. Não
## tira Energia. A esquiva escapa do puxão.
## `raio` é o da cova (o espaço que o sorteio reserva); o puxão alcança mais longe (AjustesCombate.redemoinho_alcance).

## Distância (m) do centro da cova em que um golpe o acorda.
const RAIO_GOLPE := 2.0
## Acima desta altura (m) ninguém é puxado.
const ALTURA_PUXAO := 3.4
const AREIA := Color(0.93, 0.76, 0.48)
const AREIA_ESCURA := Color(0.66, 0.47, 0.26)
## Cova e funil: bem mais escuros que o chão das Dunas, senão somem nele.
const FUNDO := Color(0.36, 0.21, 0.1)
const VENTANIA := Color(0.5, 0.3, 0.13)
const SHADER_FUNIL := preload("res://shaders/mundo_redemoinho.gdshader")
const ALTURA_FUNIL := 5.0

var _pegos: Array[Lutador] = []
var _alcance := 5.5
var _aviso := 0.5
var _espiral: MeshInstance3D
var _funil: Node3D
var _poeira: CPUParticles3D


func golpe(pos: Vector3, raio_golpe: float, ajustes: AjustesCombate) -> void:
	if estado != Fase.PRONTA or pos.y > ALTURA_PUXAO or distancia(pos) > RAIO_GOLPE + raio_golpe:
		return
	_alcance = ajustes.redemoinho_alcance
	_aviso = ajustes.redemoinho_aviso
	_ir(Fase.AVISO, _aviso)


func processar(delta: float, lutadores: Array[Lutador], ajustes: AjustesCombate) -> void:
	_alcance = ajustes.redemoinho_alcance
	if estado == Fase.PRONTA:
		return
	restante -= delta
	if estado == Fase.ATIVA:
		for l: Lutador in lutadores:
			if _puxa(l):
				_puxar(l, ajustes)
	if restante > 0.0:
		return
	match estado:
		Fase.AVISO:
			_pegos.clear()
			_ir(Fase.ATIVA, ajustes.redemoinho_duracao)
		Fase.ATIVA:
			_ir(Fase.RECARGA, ajustes.redemoinho_recarga)
		Fase.RECARGA:
			_ir(Fase.PRONTA)


func ameaca(pos: Vector3) -> bool:
	return estado in [Fase.AVISO, Fase.ATIVA] and distancia(pos) <= _alcance


func alcance() -> float:
	return _alcance


func distancia_de_golpe() -> float:
	return RAIO_GOLPE


func reiniciar() -> void:
	_pegos.clear()
	super()


func _puxa(l: Lutador) -> bool:
	return l.vivo() and not _pegos.has(l) and not l.invulneravel() and l.pode_ser_lancado() \
			and l.global_position.y <= ALTURA_PUXAO and distancia(l.global_position) <= _alcance


func _puxar(l: Lutador, ajustes: AjustesCombate) -> void:
	var para_dentro := global_position - l.global_position
	para_dentro.y = 0.0
	var dist := para_dentro.length()
	var dir := para_dentro / dist if dist > 0.01 else Vector3.RIGHT
	if dist > ajustes.redemoinho_miolo:
		l.arrastar(dir * lerpf(ajustes.redemoinho_puxao_centro, ajustes.redemoinho_puxao_borda, dist / _alcance))
		return
	# Miolo: passa pelo centro e é cuspido do outro lado.
	_pegos.append(l)
	l.lancar(ajustes.redemoinho_lancamento)
	l.impulsionar(dir * ajustes.redemoinho_arremesso)
	l.mostrar_texto("Rodopiou!", Color(1.0, 0.88, 0.6), 56)
	l.atordoar(ajustes.redemoinho_atordoar)


# --- Visual ---

func _montar() -> void:
	# Cova: disco de areia escura com uma espiral clara girando devagar.
	var disco := CylinderMesh.new()
	disco.top_radius = raio * 0.96
	disco.bottom_radius = raio * 0.96
	disco.height = 0.03
	disco.radial_segments = 36
	var cova := _peca("Cova", disco, _material_liso(FUNDO))
	cova.position.y = 0.025
	cova.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_espiral = _peca("Espiral", PecasEfeito.malha(&"espiral"), _material_liso(AREIA))
	_espiral.scale = Vector3(raio * 0.9, 1.0, raio * 0.9)
	_espiral.position.y = 0.07
	_espiral.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Funil: dois cones translúcidos, um dentro do outro.
	_funil = Node3D.new()
	_funil.name = "Funil"
	_funil.visible = false
	add_child(_funil)
	for i: int in 2:
		var cone := MeshInstance3D.new()
		cone.mesh = _malha_funil(0.45 + i * 0.35, 1.7 + i * 0.9)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_FUNIL
		mat.set_shader_parameter("cor", VENTANIA if i == 1 else FUNDO)
		mat.set_shader_parameter("opacidade", 1.0)
		mat.set_shader_parameter("giro", 13.0 - i * 4.0)
		mat.set_shader_parameter("pulsa", 0.0)
		cone.material_override = mat
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# O shader desloca os vértices: folga para não sumir na beira da tela.
		cone.extra_cull_margin = 2.0
		_funil.add_child(cone)
	_poeira = PecasEfeito.particulas(self, global_position + Vector3(0, 0.3, 0), {"quantidade": 48, "cor": AREIA_ESCURA,
		"cor_fim": VENTANIA, "malha": &"areia", "tamanho": 0.26, "vida": 0.9, "vel_min": 0.2, "vel_max": 1.0, "abertura": 40.0,
		"gravidade": Vector3(0, 1.0, 0), "forma": "anel", "raio_forma": 4.6, "radial": -9.0, "tangencial": 7.0, "continuo": true})
	_poeira.name = "Poeira"
	_poeira.emitting = false


func _mostrar(novo: Fase) -> void:
	_poeira.emitting = novo == Fase.ATIVA
	match novo:
		Fase.AVISO:
			Efeitos.telegrafo(get_parent(), global_position, _alcance, AREIA, _aviso)
		Fase.ATIVA:
			_funil.visible = true
			_funil.scale = Vector3(0.2, 0.05, 0.2)
			_funil.create_tween().tween_property(_funil, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_:
			var some := _funil.create_tween()
			some.tween_property(_funil, "scale", Vector3(1.5, 0.05, 1.5), 0.45).set_ease(Tween.EASE_IN)
			some.tween_callback(func() -> void: _funil.visible = estado == Fase.ATIVA)


## A espiral gira devagar parada, depressa na ventania e para enquanto recarrega (só visual).
func _process(delta: float) -> void:
	if _espiral == null:
		return
	var ritmo := 0.6
	match estado:
		Fase.AVISO:
			ritmo = 5.0
		Fase.ATIVA:
			ritmo = 9.0
		Fase.RECARGA:
			ritmo = 0.0
	_espiral.rotate_y(ritmo * delta)


func _material_liso(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = cor
	return m


## Cone aberto com UV.x em volta e UV.y na altura, como o shader do redemoinho pede.
static func _malha_funil(raio_baixo: float, raio_cima: float) -> ArrayMesh:
	var lados := 18
	var aneis := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in aneis + 1:
		var t := float(k) / aneis
		var r := lerpf(raio_baixo, raio_cima, t * t)
		for i: int in lados + 1:
			var a := TAU * i / lados
			st.set_uv(Vector2(float(i) / lados, t))
			st.add_vertex(Vector3(cos(a) * r, t * ALTURA_FUNIL, sin(a) * r))
	for k: int in aneis:
		for i: int in lados:
			var b := k * (lados + 1) + i
			for v: int in [b, b + 1, b + lados + 1, b + 1, b + lados + 2, b + lados + 1]:
				st.add_index(v)
	return st.commit()
