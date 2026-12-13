class_name EfeitoEco
extends RefCounted
## Efeitos do eco no mundo (direção "1 + 3" escolhida no playtest de 2026-12-13; docs/gui-conceito/
## eco-disparo-conceitos.jpg): o aparelho do pulso dispara um projétil fantasma na cor do elemento do poder; no
## ponto do eco, um selo de runas acende no chão e o efeito irrompe dele com o impacto da própria habilidade (o
## mesmo desenho da luta, EfeitoPoder.impacto, no chão do mundo). Movimento (salto alto, avanço, planar): um
## impulso no pé do explorador. Uso que falha: uma faísca apagada no aparelho.
## Só apresentação: nada aqui muda física, tempo ou o resultado do eco. Renderer GL Compatibility: sem luzes,
## só materiais aditivos/emissivos (PecasEfeito).

const P := preload("res://scripts/efeitos/pecas_efeito.gd")
## Velocidade do projétil fantasma (m/s) e o tempo mínimo de voo (s).
const VELOCIDADE := 30.0
const VOO_MIN := 0.12
## Quanto o projétil sobe no meio do caminho (m por metro de distância): um arco leve, não uma reta dura.
const ARCO := 0.06
## Vida do selo no chão (s).
const VIDA_SELO := 1.4


## Tempo (s) que o projétil leva do aparelho até o ponto: quem aplica o efeito espera isso para o bloqueio abrir
## junto com o impacto (melhorias P2).
static func tempo_de_voo(origem: Vector3, ponto: Vector3) -> float:
	return maxf(VOO_MIN, origem.distance_to(ponto) / VELOCIDADE)


## Dispara o eco: projétil de `origem` (o aparelho) até `ponto` e, na chegada, o selo e o impacto. `raio` = raio do
## efeito de terreno (o selo tem esse tamanho). Devolve o tempo de voo (s).
static func disparar(pai: Node, origem: Vector3, ponto: Vector3, poder: PoderDados, raio: float) -> float:
	if pai == null or not pai.is_inside_tree() or poder == null:
		return 0.0
	var vis := VisualPoder.de(poder)
	var cor := cor_do(poder)
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var distancia := origem.distance_to(ponto)
	var voo := tempo_de_voo(origem, ponto)
	clarao(pai, origem, c2, 0.35)
	# Projétil: núcleo claro, casca na cor e um rastro de partículas que fica no ar.
	var orbe := P.raiz(pai, origem, voo + 0.05, "OrbeEco")
	P.malha_em(orbe, P.malha(&"esfera"), P.mat_energia(c2, Color.WHITE, 1.0, 1.8, 0.0, 0.6), Vector3.ZERO,
			Vector3.ONE * 0.14)
	P.malha_em(orbe, P.malha(&"esfera"), P.mat_energia(c1, c2, 0.45, 1.5), Vector3.ZERO, Vector3.ONE * 0.3)
	P.particulas(orbe, origem, {"quantidade": 28, "cor": c2, "cor_fim": Color(c1, 0.0), "malha": vis.tipo_particula,
		"tamanho": 0.09, "vida": 0.35, "vel_min": 0.2, "vel_max": 0.8, "gravidade": Vector3.ZERO, "continuo": true,
		"forma": "esfera", "raio_forma": 0.12})
	var meio := (origem + ponto) * 0.5 + Vector3.UP * distancia * ARCO
	var tw := orbe.create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(orbe):
			orbe.global_position = origem.lerp(meio, t).lerp(meio.lerp(ponto, t), t), 0.0, 1.0, voo)
	tw.tween_callback(chegar.bind(pai, ponto, poder, raio))
	return voo


## Chegada no ponto: selo de runas que cresce e some, o impacto da habilidade no chão e o som do impacto.
static func chegar(pai: Node, ponto: Vector3, poder: PoderDados, raio: float) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	var vis := VisualPoder.de(poder)
	var cor := cor_do(poder)
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	selo(pai, ponto, raio, c1, c2)
	var rumo := Vector3.FORWARD
	EfeitoPoder.impacto(pai, ponto, raio * 0.7, vis, cor, rumo, ponto.y)
	clarao(pai, ponto + Vector3.UP * 0.4, c2, 0.6)
	if Som.ativo:
		Som.tocar_impacto(poder, ponto)


## Selo de runas no chão (estilo "runa" do desenho de chão): cresce rápido, gira devagar e esmaece.
static func selo(pai: Node, ponto: Vector3, raio: float, c1: Color, c2: Color) -> Node3D:
	var r := P.raiz(pai, ponto + Vector3.UP * 0.08, VIDA_SELO, "SeloEco")
	var mat := P.mat_chao(c1, c2, &"runa", 0, true)
	var m := P.malha_em(r, P.malha(&"plano"), mat, Vector3.ZERO, Vector3(raio, 1.0, raio))
	m.scale = Vector3(raio * 0.3, 1.0, raio * 0.3)
	var tw := r.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(raio, 1.0, raio), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "rotation:y", 0.8, VIDA_SELO)
	P.esmaecer(r, mat, VIDA_SELO * 0.45, VIDA_SELO * 0.55)
	# Anel fino que se abre por fora do selo.
	var mat_anel := P.mat_energia(c2, Color.WHITE, 0.9, 1.6)
	var anel := P.malha_em(r, P.malha(&"anel_fino"), mat_anel, Vector3(0, 0.02, 0), Vector3.ONE * raio * 0.6)
	tw.tween_property(anel, "scale", Vector3.ONE * raio * 1.25, 0.45).set_ease(Tween.EASE_OUT)
	P.esmaecer(r, mat_anel, 0.45)
	return r


## Impulso do movimento no pé do explorador: anel no chão e um estouro de partículas para cima (salto alto), para
## trás (avanço) ou leve (planar).
static func impulso(pai: Node, pe: Vector3, efeito: StringName, rumo: Vector3, poder: PoderDados) -> void:
	if pai == null or not pai.is_inside_tree() or poder == null:
		return
	var vis := VisualPoder.de(poder)
	var cor := cor_do(poder)
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var r := P.raiz(pai, pe + Vector3.UP * 0.06, 0.9, "ImpulsoEco")
	var mat := P.mat_energia(c1, c2, 0.85, 1.6)
	var anel := P.malha_em(r, P.malha(&"anel"), mat, Vector3.ZERO, Vector3.ONE * 0.4)
	r.create_tween().tween_property(anel, "scale", Vector3.ONE * 1.8, 0.4).set_ease(Tween.EASE_OUT)
	P.esmaecer(r, mat, 0.45)
	var o := {"quantidade": 26, "cor": c2, "cor_fim": Color(c1, 0.0), "malha": vis.tipo_particula, "tamanho": 0.12,
		"vida": 0.55, "vel_min": 2.5, "vel_max": 6.0, "gravidade": Vector3(0, -4.0, 0), "amortecer": 2.0}
	match efeito:
		&"saltar_alto":
			o["direcao"] = Vector3.UP
			o["abertura"] = 25.0
		&"investir":
			o["direcao"] = (-rumo + Vector3.UP * 0.3).normalized()
			o["abertura"] = 35.0
		_:
			o["quantidade"] = 14
			o["vel_min"] = 0.8
			o["vel_max"] = 2.0
			o["gravidade"] = Vector3(0, 0.5, 0)
	P.particulas(r, pe + Vector3.UP * 0.2, o)


## Eco que não sai (recarga, sem chão firme): faísca curta e cinza no aparelho.
static func falha(pai: Node, aparelho: Vector3) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	var r := P.raiz(pai, aparelho, 0.5, "FalhaEco")
	P.particulas(r, aparelho, {"quantidade": 8, "cor": Color(0.85, 0.88, 0.92), "cor_fim": Color(0.4, 0.42, 0.45, 0.0),
		"malha": &"fagulha", "tamanho": 0.05, "vida": 0.3, "vel_min": 1.0, "vel_max": 2.5,
		"gravidade": Vector3(0, -6.0, 0)})


## Clarão curto (esfera aditiva que cresce e some) em `pos`.
static func clarao(pai: Node, pos: Vector3, cor: Color, tamanho: float) -> void:
	var r := P.raiz(pai, pos, 0.3, "ClaraoEco")
	var mat := P.mat_energia(cor, Color.WHITE, 0.9, 2.0, 0.0, 0.5)
	var m := P.malha_em(r, P.malha(&"esfera"), mat, Vector3.ZERO, Vector3.ONE * tamanho * 0.3)
	r.create_tween().tween_property(m, "scale", Vector3.ONE * tamanho, 0.22).set_ease(Tween.EASE_OUT)
	P.esmaecer(r, mat, 0.25)


## Cor base do poder (a do elemento principal; dourado sem elemento).
static func cor_do(poder: PoderDados) -> Color:
	var el: String = poder.elemento_principal()
	return Regras.cor_elemento(el) if el != "" else Color(1.0, 0.78, 0.2)
