class_name TransformacaoLutador
extends Node3D
## Um lado da transformação na entrada da luta (cena transformacao_lutador.tscn; plano v1, H6): a pessoa (Explorador
## ou figura do rival) é varrida por uma faixa de luz, vira grade digital, se desfaz em pixels num clarão, e a
## criatura se monta de pixels e é revelada pela faixa descendo. Anéis de dados, círculo no chão, coluna de luz e
## pixels soltos acompanham.
##
## Serve a qualquer modelo (primitivas, figura com esqueleto, GLB): o corte é pela altura no mundo e os materiais
## são trocados só durante o efeito. Quem pede cada instante é TransformacaoEntrada (`aplicar` com o estado de
## RegrasTransformacao); `finalizar` devolve tudo como estava (materiais, visibilidade) e apaga a pessoa.

const CENA := "res://cenas/efeitos/transformacao/transformacao_lutador.tscn"
const SHADER_CORPO := preload("res://shaders/transformacao_corpo.gdshader")
const SHADER_HOLO := preload("res://shaders/transformacao_holo.gdshader")

## Como um corpo está sendo desenhado.
enum Corpo {
	## Material de sempre.
	ORIGINAL,
	## Escondido (a criatura antes do clarão).
	OCULTO,
	## Material de sempre + grade por cima (`material_overlay`): a varredura passando.
	SOBREPOSTO,
	## Só a grade (`material_override`): corpo todo digital, pixels se desfazendo ou se montando.
	TROCADO,
}

## O Lutador (posição e frente do efeito).
var ancora: Node3D
## Nó do modelo da criatura (filho "Modelo" do Lutador).
var modelo: Node3D
## A pessoa (Explorador, figura do rival) ou null.
var pessoa: Node3D
## Cor viva da grade e das luzes deste lado.
var cor := Color(0.35, 0.9, 1.0)
var ajustes: AjustesTransformacao

var _mat_criatura: ShaderMaterial
var _mat_pessoa: ShaderMaterial
var _malhas_criatura: Array[MeshInstance3D] = []
var _malhas_pessoa: Array[MeshInstance3D] = []
## Material original de cada malha trocada: {MeshInstance3D: [override, overlay]}.
var _originais: Dictionary = {}
var _estado_criatura := Corpo.ORIGINAL
var _estado_pessoa := Corpo.ORIGINAL
## Altura (mín., máx.) e raio de cada corpo, relativos à âncora (m).
var _faixa_criatura := Vector2(0.0, 1.5)
var _faixa_pessoa := Vector2(0.0, 1.7)
var _raio_criatura := 1.0
var _raio_pessoa := 0.6
var _intensidade := 1.0
var _disparou := false
var _finalizado := false

@onready var _chao: MeshInstance3D = $Chao
@onready var _coluna: MeshInstance3D = $Coluna
@onready var _aneis: Array[MeshInstance3D] = [$Aneis/Anel1, $Aneis/Anel2, $Aneis/Anel3]
@onready var _clarao: MeshInstance3D = $Clarao
@onready var _pixels: CPUParticles3D = $Pixels
@onready var _luz: OmniLight3D = $Luz


## Um lado pronto para entrar na árvore. `pessoa` pode ser null (só a criatura se monta).
static func criar(ancora_: Node3D, modelo_: Node3D, pessoa_: Node3D, cor_: Color,
		aj: AjustesTransformacao) -> TransformacaoLutador:
	var t := (load(CENA) as PackedScene).instantiate() as TransformacaoLutador
	t.ancora = ancora_
	t.modelo = modelo_
	t.pessoa = pessoa_
	t.cor = cor_
	t.ajustes = aj
	return t


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if ajustes == null:
		ajustes = AjustesTransformacao.padrao()
	_intensidade = lerpf(0.35, 1.0, Preferencias.intensidade_efeitos())
	_seguir_ancora()
	_mat_criatura = _material_corpo()
	_mat_pessoa = _material_corpo()
	if pessoa != null:
		add_child(pessoa)
		if pessoa is FiguraDuelista:
			(pessoa as FiguraDuelista).gesto_escolhido()
		_malhas_pessoa = _malhas(pessoa)
		var m := _medir(_malhas_pessoa)
		_faixa_pessoa = Vector2(m.x, m.y)
		_raio_pessoa = clampf(m.z, 0.4, 0.75)
	if modelo != null:
		_malhas_criatura = _malhas(modelo)
		var m := _medir(_malhas_criatura)
		_faixa_criatura = Vector2(m.x, m.y)
		_raio_criatura = m.z
	for no: GeometryInstance3D in [_chao, _coluna, _clarao] + _aneis:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_HOLO
		mat.set_shader_parameter(&"cor", cor)
		no.material_override = mat
	_holo(_chao).set_shader_parameter(&"forma", 1)
	_holo(_coluna).set_shader_parameter(&"forma", 2)
	_holo(_clarao).set_shader_parameter(&"forma", 3)
	for i in _aneis.size():
		_holo(_aneis[i]).set_shader_parameter(&"giro", 0.35 * (1.0 if i % 2 == 0 else -1.3))
		_holo(_aneis[i]).set_shader_parameter(&"densidade", 36.0 + 10.0 * i)
		_aneis[i].rotation = Vector3(deg_to_rad(6.0 - 6.0 * i), 0.0, deg_to_rad(-4.0 + 5.0 * i))
	_luz.light_color = cor.lerp(Color.WHITE, 0.35)
	_pixels.color = cor.lerp(Color.WHITE, 0.3)
	_pixels.emitting = false


func _process(delta: float) -> void:
	# Explorador: braço do scanner erguido enquanto se transforma (o boneco não tem corpo físico aqui).
	if pessoa is ModeloExplorador and pessoa.visible:
		(pessoa as ModeloExplorador).animar(delta, Vector3.ZERO, true, true)


## Mostra o instante descrito por `e` (RegrasTransformacao.estado). Pode ser chamado em qualquer ordem.
func aplicar(e: Dictionary) -> void:
	if _finalizado:
		return
	_seguir_ancora()
	var larg := ajustes.largura_faixa
	var clarao := float(e["clarao"])

	# Pessoa: varredura subindo (grade por cima), depois só grade se desfazendo em pixels.
	if pessoa != null:
		var varre := float(e["varredura_pessoa"])
		var pixels := float(e["pixels_pessoa"])
		var novo := Corpo.ORIGINAL
		if not bool(e["pessoa_visivel"]):
			novo = Corpo.OCULTO
		elif pixels > 0.0 or varre >= 1.0:
			novo = Corpo.TROCADO
		elif varre > 0.0:
			novo = Corpo.SOBREPOSTO
		if novo == Corpo.SOBREPOSTO and not _disparou and pessoa is ModeloExplorador:
			_disparou = true
			(pessoa as ModeloExplorador).gesto_disparo()
		_estado_pessoa = _definir_corpo(pessoa, _malhas_pessoa, _mat_pessoa, _estado_pessoa, novo)
		var base := global_position.y
		var linha := lerpf(base + _faixa_pessoa.x - larg, base + _faixa_pessoa.y + larg, varre)
		if novo == Corpo.TROCADO:
			linha = base + _faixa_pessoa.y + 10.0
		_mat_pessoa.set_shader_parameter(&"linha", linha)
		_mat_pessoa.set_shader_parameter(&"dissolver", pixels)
		_mat_pessoa.set_shader_parameter(&"branco", clarao * 0.85)

	# Criatura: escondida até o clarão; monta de pixels (só grade), depois a faixa desce e revela o corpo.
	var montagem := float(e["montagem"])
	var revela := float(e["revelacao"])
	var novo_c := Corpo.ORIGINAL
	if not bool(e["criatura_visivel"]):
		novo_c = Corpo.OCULTO
	elif revela >= 1.0 or bool(e["concluida"]):
		novo_c = Corpo.ORIGINAL
	elif revela > 0.0:
		novo_c = Corpo.SOBREPOSTO
	else:
		novo_c = Corpo.TROCADO
	if modelo != null:
		_estado_criatura = _definir_corpo(modelo, _malhas_criatura, _mat_criatura, _estado_criatura, novo_c)
		var base_c := global_position.y
		var linha_c := lerpf(base_c + _faixa_criatura.y + larg, base_c + _faixa_criatura.x - larg, revela)
		if novo_c == Corpo.TROCADO:
			linha_c = base_c + _faixa_criatura.y + 10.0
		_mat_criatura.set_shader_parameter(&"linha", linha_c)
		_mat_criatura.set_shader_parameter(&"dissolver", 1.0 - montagem)
		_mat_criatura.set_shader_parameter(&"branco", clarao * 0.6)

	# Luzes: anéis na altura da linha, círculo no chão, coluna, clarão.
	var na_criatura := bool(e["criatura_visivel"])
	var faixa := _faixa_criatura if na_criatura else _faixa_pessoa
	var raio := maxf(_raio_criatura if na_criatura else _raio_pessoa, 0.45)
	var aneis := float(e["aneis"])
	var y_linha := lerpf(faixa.x, faixa.y, float(e["altura_aneis"]))
	for i in _aneis.size():
		var anel := _aneis[i]
		anel.visible = aneis > 0.01
		anel.position = Vector3(0.0, y_linha + (i - 1) * 0.16, 0.0)
		var r := raio * (1.05 + 0.22 * i)
		anel.scale = Vector3(r, 1.0, r)
		_holo(anel).set_shader_parameter(&"alfa", aneis * (1.0 - 0.25 * i))
	_chao.visible = aneis > 0.01
	_chao.position = Vector3(0.0, faixa.x + 0.03, 0.0)
	_chao.scale = Vector3.ONE * raio * 3.4
	_holo(_chao).set_shader_parameter(&"alfa", aneis * 0.9)
	var coluna := clampf(aneis * 0.7 + clarao * 0.5, 0.0, 1.0)
	_coluna.visible = coluna > 0.01
	var altura_coluna := faixa.y - faixa.x + 1.2
	_coluna.position = Vector3(0.0, faixa.x + altura_coluna * 0.5, 0.0)
	_coluna.scale = Vector3(raio * 1.1, altura_coluna, raio * 1.1)
	_holo(_coluna).set_shader_parameter(&"alfa", coluna)
	var brilho := clarao * _intensidade
	_clarao.visible = brilho > 0.01
	_clarao.position = Vector3(0.0, lerpf(faixa.x, faixa.y, 0.55), 0.0)
	_clarao.scale = Vector3.ONE * (raio * 2.0 + 2.0 * clarao)
	_holo(_clarao).set_shader_parameter(&"alfa", brilho)
	_luz.visible = brilho > 0.01
	_luz.light_energy = brilho * ajustes.energia_luz_clarao
	_luz.position = _clarao.position
	# Pixels soltos enquanto a grade se forma ou se desfaz.
	var mexendo := (pessoa != null and bool(e["pessoa_visivel"]) and float(e["varredura_pessoa"]) > 0.0) \
			or (na_criatura and revela < 1.0 and not bool(e["concluida"]))
	_pixels.position = Vector3(0.0, lerpf(faixa.x, faixa.y, 0.5), 0.0)
	_pixels.emission_box_extents = Vector3(raio * 0.8, (faixa.y - faixa.x) * 0.5, raio * 0.8)
	if _pixels.emitting != mexendo:
		_pixels.emitting = mexendo


## Devolve a criatura como estava (materiais e visibilidade), apaga a pessoa e as luzes. Pode ser chamado mais de
## uma vez.
func finalizar() -> void:
	if _finalizado:
		return
	if modelo != null and is_instance_valid(modelo):
		_estado_criatura = _definir_corpo(modelo, _malhas_criatura, _mat_criatura, _estado_criatura, Corpo.ORIGINAL)
	if pessoa != null and is_instance_valid(pessoa):
		_estado_pessoa = _definir_corpo(pessoa, _malhas_pessoa, _mat_pessoa, _estado_pessoa, Corpo.OCULTO)
		pessoa.queue_free()
	_finalizado = true
	visible = false
	set_process(false)


## Como o corpo da criatura está sendo desenhado agora (testes e capturas).
func estado_criatura() -> Corpo:
	return _estado_criatura


func estado_pessoa() -> Corpo:
	return _estado_pessoa


func _exit_tree() -> void:
	finalizar()


func _definir_corpo(raiz: Node3D, malhas: Array[MeshInstance3D], mat: ShaderMaterial, atual: Corpo,
		novo: Corpo) -> Corpo:
	if novo == atual:
		return atual
	# Desfaz o estado atual (devolve o que foi guardado) antes de aplicar o novo.
	for mi in malhas:
		if not is_instance_valid(mi) or not _originais.has(mi):
			continue
		var orig: Array = _originais[mi]
		mi.material_override = orig[0]
		mi.material_overlay = orig[1]
		_originais.erase(mi)
	raiz.visible = novo != Corpo.OCULTO
	if novo == Corpo.SOBREPOSTO or novo == Corpo.TROCADO:
		for mi in malhas:
			if not is_instance_valid(mi):
				continue
			_originais[mi] = [mi.material_override, mi.material_overlay]
			if novo == Corpo.SOBREPOSTO:
				mi.material_overlay = mat
			else:
				mi.material_override = mat
	return novo


func _seguir_ancora() -> void:
	if ancora != null and is_instance_valid(ancora) and ancora.is_inside_tree():
		global_transform = Transform3D(ancora.global_basis.orthonormalized(), ancora.global_position)


func _material_corpo() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_CORPO
	mat.set_shader_parameter(&"cor", cor)
	mat.set_shader_parameter(&"cor_fundo", Color(cor.r * 0.08, cor.g * 0.08, cor.b * 0.12 + 0.05))
	mat.set_shader_parameter(&"pixel", ajustes.tamanho_pixel)
	mat.set_shader_parameter(&"largura", ajustes.largura_faixa)
	return mat


func _holo(no: GeometryInstance3D) -> ShaderMaterial:
	return no.material_override as ShaderMaterial


static func _malhas(raiz: Node) -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	if raiz is MeshInstance3D:
		lista.append(raiz as MeshInstance3D)
	for no in raiz.find_children("*", "MeshInstance3D", true, false):
		lista.append(no as MeshInstance3D)
	return lista


## Altura mínima, máxima e raio horizontal das malhas, no espaço deste nó (Vector3(min_y, max_y, raio)).
func _medir(malhas: Array[MeshInstance3D]) -> Vector3:
	var inv := global_transform.affine_inverse()
	var min_y := INF
	var max_y := -INF
	var raio := 0.0
	for mi in malhas:
		if mi.mesh == null:
			continue
		var caixa: AABB = inv * mi.global_transform * mi.get_aabb()
		min_y = minf(min_y, caixa.position.y)
		max_y = maxf(max_y, caixa.end.y)
		for x in [caixa.position.x, caixa.end.x]:
			for z in [caixa.position.z, caixa.end.z]:
				raio = maxf(raio, Vector2(x, z).length() * 0.75)
	if min_y == INF:
		return Vector3(0.0, 1.5, 0.8)
	return Vector3(min_y, max_y, raio)
