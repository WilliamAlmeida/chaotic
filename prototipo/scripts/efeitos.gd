@tool
class_name Efeitos
extends RefCounted
## Materiais de cel shading (usados também pelas cenas @tool do cenário) e atalhos que
## instanciam as cenas de efeito (res://cenas/efeitos) na posição pedida.

const SHADER_TOON := preload("res://shaders/toon.gdshader")
const SHADER_CONTORNO := preload("res://shaders/contorno.gdshader")
const CAMINHO_EFEITOS := "res://cenas/efeitos/"

static var _contornos: Dictionary = {}
static var _cenas: Dictionary = {}


## Material "desenho animado": luz em faixas + contorno escuro opcional.
static func material_toon(cor: Color, emissao := 0.0, contorno := true, espessura_px := 2.2, cor_vertice := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_TOON
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("cor_sombra", _tom_sombra(cor))
	mat.set_shader_parameter("usar_cor_vertice", cor_vertice)
	if emissao > 0.0:
		mat.set_shader_parameter("emissao", cor)
		mat.set_shader_parameter("forca_emissao", emissao)
	if contorno:
		mat.next_pass = material_contorno(espessura_px)
	return mat


static func material_contorno(espessura_px := 2.2) -> ShaderMaterial:
	var chave := snappedf(espessura_px, 0.1)
	if not _contornos.has(chave):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_CONTORNO
		mat.set_shader_parameter("espessura_px", chave)
		_contornos[chave] = mat
	return _contornos[chave]


## Sombra "de anime": puxada para o roxo/azul em vez de simplesmente escurecer.
static func _tom_sombra(cor: Color) -> Color:
	var frio := Color(0.42, 0.4, 0.68)
	return Color(lerpf(0.55, frio.r, 0.5), lerpf(0.55, frio.g, 0.5), lerpf(0.6, frio.b, 0.5)).lerp(cor, 0.15)


static func material(cor: Color, emissao := 0.0, alfa := 1.0, sem_luz := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(cor.r, cor.g, cor.b, alfa)
	if alfa < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		mat.emission_enabled = true
		mat.emission = cor
		mat.emission_energy_multiplier = emissao
	if sem_luz:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


static func explosao(pai: Node, pos: Vector3, cor: Color, raio: float, duracao := 0.35) -> void:
	var e := _instanciar(pai, "explosao", pos) as Explosao
	if e:
		e.iniciar(cor, raio, duracao)


## Aviso circular no chão. Com `queda`, uma esfera desce do alto até o centro (área lançada).
static func telegrafo(pai: Node, pos: Vector3, raio: float, cor: Color, duracao: float, queda := false) -> void:
	var t := _instanciar(pai, "telegrafo", Vector3(pos.x, 0.05, pos.z)) as Telegrafo
	if t:
		t.iniciar(cor, raio, duracao, queda)


## Aviso em faixa no chão: por onde a investida ou o projétil vai passar.
static func telegrafo_linha(pai: Node, pos: Vector3, direcao: Vector3, comprimento: float, largura: float,
		cor: Color, duracao: float) -> void:
	var t := _instanciar(pai, "telegrafo_linha", Vector3(pos.x, 0.06, pos.z)) as TelegrafoLinha
	if t:
		t.iniciar(direcao, comprimento, largura, cor, duracao)


## Estouro de faíscas (CPUParticles3D) na cor do elemento.
static func faiscas(pai: Node, pos: Vector3, cor: Color, quantidade := 14, forca := 7.0, duracao := 0.45) -> void:
	var f := _instanciar(pai, "faiscas", pos) as Faiscas
	if f:
		f.estourar(cor, quantidade, forca, duracao)


## Rastro contínuo de partículas preso a `no` (projétil); some junto com ele.
static func rastro(no: Node3D, cor: Color, tamanho: float) -> void:
	if no == null or not no.is_inside_tree():
		return
	var f := _instanciar(no, "faiscas", no.global_position) as Faiscas
	if f:
		f.rastrear(cor, tamanho)


## Arco de corte (meia-lua) na direção do golpe. inclinacao: giro em torno da direção (rad).
static func arco_corte(pai: Node, pos: Vector3, direcao: Vector3, cor: Color, raio: float, inclinacao := 0.0,
		duracao := 0.2) -> void:
	var a := _instanciar(pai, "arco_corte", pos) as ArcoCorte
	if a:
		a.iniciar(cor, raio, direcao, inclinacao, duracao)


static func fantasma(pai: Node, pos: Vector3, cor: Color, altura: float, duracao := 0.8) -> void:
	var f := _instanciar(pai, "fantasma", pos) as Fantasma
	if f:
		f.iniciar(cor, altura, duracao)


## Fantasma com a forma do lutador (a silhueta do modelo na pose atual); cápsula se não houver modelo.
static func fantasma_do_lutador(lutador: Lutador, cor: Color, duracao := 0.8, deslocamento := Vector3.ZERO) -> void:
	var f := _instanciar(lutador.get_parent(), "fantasma", lutador.global_position + deslocamento) as Fantasma
	if f == null:
		return
	var modelo := lutador.modelo()
	if modelo == null or not f.copiar(modelo, cor, duracao):
		f.iniciar(cor, 1.8 * lutador.escala, duracao)
		return
	# As cópias ficam onde o modelo está; o deslocamento move o fantasma inteiro (Duplo Horizonte, ecos ao lado).
	for copia: Node in f.get_children():
		(copia as Node3D).global_position += deslocamento


static func texto(pai: Node, pos: Vector3, texto_: String, cor: Color, tamanho: int) -> void:
	var t := _instanciar(pai, "texto_flutuante", pos) as TextoFlutuante
	if t:
		t.iniciar(texto_, cor, tamanho)


static func _instanciar(pai: Node, nome: String, pos: Vector3) -> Node3D:
	if pai == null or not pai.is_inside_tree():
		return null
	if not _cenas.has(nome):
		_cenas[nome] = load(CAMINHO_EFEITOS + nome + ".tscn")
	var no: Node3D = (_cenas[nome] as PackedScene).instantiate()
	pai.add_child(no)
	no.global_position = pos
	return no
