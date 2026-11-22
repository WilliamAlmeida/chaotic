@tool
class_name Relevo
extends MeshInstance3D
## Anel de terreno de baixo polígono em volta da arena (paisagem, sem colisão): chão além da
## borda, colinas, paredão de cratera, dunas ou fundo do mar, conforme os parâmetros.
## A altura sai de `altura_em()`, que os espalhadores de props (EspalhaProps) também consultam.
## Perto da arena o relevo fica baixo (`faixa_plana`): é por ali que a câmera da luta passa.

@export_tool_button("Regerar", "Reload") var _botao_regerar: Callable = montar
@export var semente := 1
@export_group("Malha")
@export var raio_interno := 21.6
@export var raio_externo := 240.0
@export_range(4, 48) var aneis := 22
@export_range(12, 128) var setores := 72
## > 1 concentra os anéis perto da arena.
@export_range(1.0, 3.0, 0.05) var concentracao := 1.9
@export_group("Perfil")
## Altura do relevo colado na plataforma da arena.
@export var altura_borda := -0.5
## Largura (m) da faixa baixa em volta da arena.
@export var faixa_plana := 8.0
## Altura média longe da arena (negativa = fundo de mar/lago).
@export var nivel_externo := 0.0
## Subida (m) a cada 100 m de distância.
@export var inclinacao := 0.0
@export_subgroup("Parede em anel")
@export var parede_altura := 0.0
@export var parede_raio := 60.0
@export var parede_largura := 18.0
## 0 = a parede desce de novo por fora (cordilheira); 1 = vira planalto (cratera, pedreira).
@export_range(0.0, 1.0) var parede_planalto := 0.0
## Quanto a altura da parede varia ao longo da volta (0..1).
@export_range(0.0, 1.0) var parede_variacao := 0.4
## Brecha na parede: direção (graus; 270 = fundo visto no início da luta), largura (graus; 0 = sem
## brecha) e quanto da altura sobra ali.
@export var abertura_angulo := 270.0
@export var abertura_largura := 0.0
@export_range(0.0, 1.0) var abertura_fator := 0.2
@export_subgroup("Ruído")
@export var ruido_amplitude := 3.0
@export var ruido_escala := 45.0
## 0 = morros suaves; 1 = cristas (dunas, serras).
@export_range(0.0, 1.0) var ruido_cristas := 0.0
## Estica o ruído no eixo X (dunas alongadas).
@export var ruido_alongar := 1.0
## Quanto a amplitude cresce a cada 100 m.
@export var ruido_distancia := 1.0
@export_subgroup("Canais")
## Profundidade (m) de canais/poças cavados pelo ruído (aparecem onde o Liquido passa por cima).
@export var canal_profundidade := 0.0
@export var canal_escala := 30.0
## Fração do terreno que vira canal (0..1).
@export_range(0.0, 1.0) var canal_cobertura := 0.35
@export_group("Cores")
@export var cor_baixa := Color(0.3, 0.3, 0.3)
@export var cor_alta := Color(0.5, 0.5, 0.5)
@export var cor_encosta := Color(0.25, 0.25, 0.25)
@export var altura_cor_baixa := 0.0
@export var altura_cor_alta := 20.0
@export_range(0.0, 1.0) var forca_encosta := 0.8
@export_range(0.0, 0.3) var variacao := 0.07
## Faixa junto ao líquido: abaixo de `margem_nivel` + `margem_largura` o chão puxa para `cor_margem`.
@export var cor_margem := Color(0, 0, 0, 0)
@export var margem_nivel := -1.0
@export var margem_largura := 1.0
@export_range(0.0, 1.0) var margem_emissao := 0.0
@export_group("Material")
@export var contorno := true
@export var cor_sombra := Color(0.5, 0.47, 0.66)
@export var forca_emissao := 2.0

var _ruido: FastNoiseLite
var _ruido_parede: FastNoiseLite
var _ruido_canal: FastNoiseLite


func _ready() -> void:
	montar()


## Altura do terreno no ponto (x, z) do espaço local da arena.
func altura_em(x: float, z: float) -> float:
	if _ruido == null:
		_preparar_ruido()
	var r := sqrt(x * x + z * z)
	var d := maxf(0.0, r - raio_interno)
	var rampa := smoothstep(faixa_plana * 0.25, faixa_plana, d)
	var n := _ruido.get_noise_2d(x / ruido_alongar, z)
	n = lerpf(n, (1.0 - absf(n)) * 2.0 - 1.0, ruido_cristas)
	var parede := exp(-pow((r - parede_raio) / parede_largura, 2.0))
	if r > parede_raio:
		parede = lerpf(parede, 1.0, parede_planalto)
	parede *= parede_altura * (1.0 + parede_variacao * _ruido_parede.get_noise_2d(x, z))
	if abertura_largura > 0.0:
		var desvio := absf(angle_difference(atan2(z, x), deg_to_rad(abertura_angulo)))
		var meia := deg_to_rad(abertura_largura) * 0.5
		parede *= lerpf(abertura_fator, 1.0, smoothstep(meia * 0.6, meia, desvio))
	var h := nivel_externo + inclinacao * d / 100.0 + parede + n * ruido_amplitude * (1.0 + ruido_distancia * d / 100.0)
	h = altura_borda + rampa * h
	if canal_profundidade > 0.0:
		var c := _ruido_canal.get_noise_2d(x, z) * 0.5 + 0.5
		var canal := 1.0 - smoothstep(canal_cobertura - 0.08, canal_cobertura + 0.08, c)
		h -= canal * canal_profundidade * smoothstep(1.5, 4.5, d)
	return h


## Monta a malha de novo (chamado no _ready e pelo botão do inspetor).
func montar() -> void:
	_preparar_ruido()
	var c := ConstrutorMalha.new()
	var g := RandomNumberGenerator.new()
	g.seed = semente
	var passo_ang := TAU / setores
	for k in aneis + 1:
		var raio := lerpf(raio_interno, raio_externo, pow(float(k) / aneis, concentracao))
		var raio_seguinte := lerpf(raio_interno, raio_externo, pow(float(mini(k + 1, aneis)) / aneis, concentracao))
		var folga := (raio_seguinte - raio) * 0.22
		for i in setores:
			var ang := passo_ang * (i + (0.5 if k % 2 == 1 else 0.0))
			var rr := raio
			if k > 0 and k < aneis:
				rr += g.randf_range(-folga, folga)
				ang += g.randf_range(-0.18, 0.18) * passo_ang
			var x := cos(ang) * rr
			var z := sin(ang) * rr
			var h := altura_em(x, z)
			var e := 0.4 + rr * 0.012
			var normal := Vector3(altura_em(x - e, z) - altura_em(x + e, z), 2.0 * e, altura_em(x, z - e) - altura_em(x, z + e)).normalized()
			var cor := cor_baixa.lerp(cor_alta, smoothstep(altura_cor_baixa, altura_cor_alta, h))
			cor = cor.lerp(cor_encosta, smoothstep(0.9, 0.7, normal.y) * forca_encosta)
			var emissao := 0.0
			if cor_margem.a > 0.0:
				var margem := 1.0 - smoothstep(margem_nivel, margem_nivel + margem_largura, h)
				cor = cor.lerp(cor_margem, margem)
				emissao = margem * margem_emissao
			var tom := g.randf_range(-variacao, variacao)
			cor = cor.lightened(tom) if tom > 0.0 else cor.darkened(-tom)
			c.vertice(Vector3(x, h, z), normal, cor, emissao, 1.0)
	for k in aneis:
		for i in setores:
			var j := (i + 1) % setores
			var a0 := k * setores + i
			var a1 := k * setores + j
			var b0 := (k + 1) * setores + i
			var b1 := (k + 1) * setores + j
			if k % 2 == 0:
				c.tri(a0, a1, b0, Vector3.UP)
				c.tri(a1, b1, b0, Vector3.UP)
			else:
				c.tri(a0, b1, b0, Vector3.UP)
				c.tri(a0, a1, b1, Vector3.UP)
	mesh = c.malha()
	material_override = FormasCenario.material(contorno, forca_emissao, cor_sombra)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _preparar_ruido() -> void:
	_ruido = _novo_ruido(semente, 1.0 / maxf(1.0, ruido_escala), 3)
	_ruido_parede = _novo_ruido(semente + 101, 1.0 / 38.0, 2)
	_ruido_canal = _novo_ruido(semente + 202, 1.0 / maxf(1.0, canal_escala), 2)


func _novo_ruido(s: int, frequencia: float, oitavas: int) -> FastNoiseLite:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.seed = s
	ruido.frequency = frequencia
	ruido.fractal_type = FastNoiseLite.FRACTAL_FBM
	ruido.fractal_octaves = oitavas
	return ruido
