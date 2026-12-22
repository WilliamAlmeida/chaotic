class_name FiguraLume
extends Node3D
## Corpo do Lume (cena figura_lume.tscn): junta as malhas do ConstrutorLume e anima o que é dele, sem saber do mundo:
## o anel partido gira, os estilhaços flutuam em dois ritmos, ele pisca e troca de expressão. Quem o move pelo mundo é
## o Companheiro. Rosto para -Z.

enum Expressao { NEUTRO, FALANDO, FELIZ, PREOCUPADO, DORMINDO }

const SHADER_CONTORNO := preload("res://shaders/contorno.gdshader")
## Intervalo entre piscadas (s; alterna os dois) e duração de cada uma.
const PISCADAS: Array[float] = [3.1, 4.7]
const PISCAR := 0.13

## Camada visual própria: a luz que ele carrega ilumina o mundo, não ele mesmo (senão estoura em branco).
const CAMADA := 1 << 9

static var _malhas: Dictionary = {}

var expressao := Expressao.NEUTRO
## 0 a 1: força da fala (olhos maiores, brilho); o Companheiro escreve.
var energia := 0.0

var _t := 0.0
var _pisca_em := PISCADAS[0]
var _qual := 0
var _abertos: Array[MeshInstance3D] = []
var _arcos: Array[MeshInstance3D] = []
var _linhas: Array[MeshInstance3D] = []
var _anel: Node3D
var _soltos: Array[MeshInstance3D] = []
var _material: ShaderMaterial


func _ready() -> void:
	if _malhas.is_empty():
		_malhas = {"casca": ConstrutorLume.casca(), "miolo": ConstrutorLume.miolo(), "orelha": ConstrutorLume.orelha(),
			"arame": ConstrutorLume.orelha_arame(), "anel": ConstrutorLume.anel(), "solto0": ConstrutorLume.estilhacos(0),
			"solto1": ConstrutorLume.estilhacos(1), "aberto": ConstrutorLume.olho_aberto(),
			"arco": ConstrutorLume.olho_traco(1.0), "linha": ConstrutorLume.olho_traco(0.0),
			"casco": ConstrutorLume.casco_contorno(), "casco_orelha": ConstrutorLume.casco_orelha()}
	_material = ShaderMaterial.new()
	_material.shader = ConstrutorDuelista.SHADER_FIGURA
	_material.set_shader_parameter(&"cor_sombra", Color(0.62, 0.72, 0.92))
	var traco := ShaderMaterial.new()
	traco.shader = SHADER_CONTORNO
	traco.set_shader_parameter(&"cor_contorno", Color(0.05, 0.16, 0.26))
	traco.set_shader_parameter(&"espessura_px", 1.8)
	_peca("casca", self, _material)
	_peca("miolo", self, _material)
	_peca("casco", self, traco)
	for lado: float in [1.0, -1.0]:
		var base := Node3D.new()
		base.position = Vector3(0.068 * lado, 0.118, 0.012)
		base.rotation = Vector3(0.12, 0.0, -0.5 * lado)
		add_child(base)
		if lado > 0.0:
			_peca("orelha", base, _material)
			_peca("casco_orelha", base, traco)
		else:
			_peca("arame", base, _material)
	_anel = Node3D.new()
	# Baixo na frente: o anel passa sob os olhos.
	_anel.rotation = Vector3(-0.36, 0.0, -0.16)
	add_child(_anel)
	_peca("anel", _anel, _material)
	for k in 2:
		_soltos.append(_peca("solto%d" % k, self, _material))
	for lado: float in [1.0, -1.0]:
		var olho := Node3D.new()
		olho.position = Vector3(0.046 * lado + 0.006, 0.006, -sqrt(0.0196 - 0.0021))
		olho.rotation.y = 0.3 * -lado
		add_child(olho)
		_abertos.append(_peca("aberto", olho, _material))
		_arcos.append(_peca("arco", olho, _material))
		_linhas.append(_peca("linha", olho, _material))
	mostrar(expressao)


## Troca a expressão do rosto.
func mostrar(e: Expressao) -> void:
	expressao = e
	_aplicar_olhos(false)


func _process(delta: float) -> void:
	avancar(delta)


## Anda `delta` segundos de animação (as capturas e os testes chamam direto).
func avancar(delta: float) -> void:
	_t += delta
	_anel.get_child(0).rotate_y(delta * (0.7 + energia * 1.6))
	for k in 2:
		var fase := _t * (1.3 + 0.5 * k) + k * 2.0
		_soltos[k].position = Vector3(-0.012 * sin(fase) - 0.012 * energia, 0.014 * sin(fase * 0.8), 0.0)
		_soltos[k].rotation.x = sin(fase * 0.5) * 0.12
	_material.set_shader_parameter(&"forca_brilho", 0.3 + energia * 0.35)
	_pisca_em -= delta
	if _pisca_em <= -PISCAR:
		_qual = (_qual + 1) % PISCADAS.size()
		_pisca_em = PISCADAS[_qual]
	_aplicar_olhos(_pisca_em < 0.0)


func _aplicar_olhos(piscando: bool) -> void:
	var fechado := expressao == Expressao.DORMINDO or (piscando and expressao != Expressao.FELIZ)
	for k in _abertos.size():
		var lado := 1.0 if k == 0 else -1.0
		_arcos[k].visible = expressao == Expressao.FELIZ
		_linhas[k].visible = fechado
		_abertos[k].visible = not fechado and not _arcos[k].visible
		var preocupado := expressao == Expressao.PREOCUPADO
		_abertos[k].rotation.z = 0.5 * lado if preocupado else 0.0
		_abertos[k].scale = Vector3((0.8 if preocupado else 1.0) + energia * 0.1, 1.0 + energia * 0.16, 1.0)


func _peca(nome: String, pai: Node3D, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome.capitalize().replace(" ", "")
	m.mesh = _malhas[nome]
	m.material_override = material
	m.layers = CAMADA
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m
