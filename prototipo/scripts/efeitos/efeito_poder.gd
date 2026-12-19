class_name EfeitoPoder
extends RefCounted
## Desenha um poder a partir do seu VisualPoder: aviso no chão (mesma área e mesmo tempo do golpe), corpo do
## projétil e rastro, peça e rastro no corpo do lutador durante investida e salto, e o impacto (peça especial,
## partículas, onda de choque, marca no chão). Também a versão do mundo (criaturas, pelo ExecutorPoder).
## Só apresentação: a aleatoriedade é de um gerador visual próprio, nada aqui toca em física, dano ou tempo.

const P := preload("res://scripts/efeitos/pecas_efeito.gd")
const CENA_TELEGRAFO := preload("res://cenas/efeitos/telegrafo.tscn")
const CENA_TELEGRAFO_LINHA := preload("res://cenas/efeitos/telegrafo_linha.tscn")
## Cores do arco-íris do prisma e do feixe refratado.
const ARCO_IRIS: Array[Color] = [Color("#ff4d6d"), Color("#ffa53a"), Color("#ffe14a"), Color("#59e36b"),
	Color("#3fb8ff"), Color("#9a6bff")]
## Estilos de aviso que fazem sentido numa faixa (os outros caem em "setas").
const ESTILOS_FAIXA: Array[StringName] = [&"setas", &"pauta", &"fumaca", &"placas", &"ondas", &"espiral",
	&"chamas", &"molhado"]

static var _rng: RandomNumberGenerator


## Gerador só dos efeitos (semente fixa): nunca o Sorteio da luta.
static func rng() -> RandomNumberGenerator:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = 7741
	return _rng


## Cores do aviso no chão: o preenchimento usa a cor mais saturada das duas (branco e creme somem no chão
## claro) e a borda, a outra clareada.
static func cores_aviso(c1: Color, c2: Color) -> Array[Color]:
	if c1.s >= 0.3 or c1.s >= c2.s:
		return [c1, c2.lightened(0.2)]
	return [c2, c1.lightened(0.2)]


static var _aquecido := false


## Carrega uma vez os scripts, shaders e malhas básicas dos efeitos (chamado fora de laços medidos, como o tick
## da IA de criatura), para o primeiro golpe não pagar o carregamento.
static func aquecer() -> void:
	if _aquecido:
		return
	_aquecido = true
	P.mat_chao(Color.WHITE, Color.WHITE, &"padrao")
	P.mat_energia(Color.WHITE, Color.WHITE)
	P.mat_particula()
	for nome: StringName in [&"esfera", &"plano", &"anel", &"anel_fino", &"cone", &"coluna", &"onda"]:
		P.malha(nome)
	rng()


static func _pronto(pai: Node) -> bool:
	return pai != null and pai.is_inside_tree()


# =====================================================================
# Aviso (telégrafo): tamanho e tempo vêm do chamador, intocados
# =====================================================================

## Aviso circular. `queda` = área lançada: o corpo do VisualPoder cai do alto e chega junto com o fim do aviso.
static func aviso_area(pai: Node, pos: Vector3, raio: float, duracao: float, vis: VisualPoder, cor: Color,
		queda := false) -> void:
	if not _pronto(pai):
		return
	var t := CENA_TELEGRAFO.instantiate() as Telegrafo
	pai.add_child(t)
	t.global_position = Vector3(pos.x, 0.05, pos.z)
	t.iniciar(cor, raio, duracao, false, vis)
	if queda:
		_queda(pai, pos, raio, duracao, vis, vis.cor1(cor), vis.cor2(cor))


## Aviso em faixa (investida e projétil). `ponta` >= 0: distância até o alvo, onde nasce o realce só visual
## (seta e anel pulsando) que o alvo enxerga de frente; não muda a área de acerto.
static func aviso_linha(pai: Node, pos: Vector3, direcao: Vector3, comprimento: float, largura: float,
		duracao: float, vis: VisualPoder, cor: Color, ponta := -1.0) -> void:
	if not _pronto(pai):
		return
	var t := CENA_TELEGRAFO_LINHA.instantiate() as TelegrafoLinha
	pai.add_child(t)
	t.global_position = Vector3(pos.x, 0.06, pos.z)
	t.iniciar(direcao, comprimento, largura, cor, duracao, vis, ponta)


## Carga do golpe no corpo de quem ataca, durante o preparo (`duracao` = Lutador.tempo_preparo, o tempo exato
## até o golpe sair): um disco de frente para o alvo com o desenho do aviso do VisualPoder enchendo, um anel que
## fecha sobre o lançador, o símbolo do arquétipo (mira = projétil, divisas = investida, anel = área, seta para
## cima = salto) e brilhos convergindo. `discreta` (o próprio jogador, visto de trás): só anel e símbolo, pequenos e
## acima da cabeça, para não tapar o monstro. Só aparência: não mexe em tempo nem em regra.
static func carga(lutador: Node3D, alvo: Node3D, vis: VisualPoder, cor: Color, arquetipo: String, duracao: float,
		escala: float, discreta: bool) -> void:
	var pai: Node = lutador.get_parent()
	if not _pronto(pai) or duracao <= 0.0:
		return
	var cores: Array[Color] = cores_aviso(vis.cor1(cor), vis.cor2(cor))
	var c1: Color = cores[0]
	var c2: Color = cores[1]
	var rumo: Vector3 = -lutador.global_basis.z
	if alvo != null and is_instance_valid(alvo):
		rumo = alvo.global_position - lutador.global_position
	rumo.y = 0.0
	if rumo.length() < 0.01:
		rumo = Vector3.FORWARD
	var alt: float = 1.05 * escala
	var desloc := Vector3(0, alt, -0.95 * escala)
	var tam: float = 1.15 * escala
	var alfa := 0.95
	if discreta:
		desloc = Vector3(0, 2.3 * escala + 0.35, 0)
		tam = 0.45 * escala
		alfa = 0.5
	var s := SeguidorEfeito.criar(pai, lutador, duracao + 0.06, desloc, rumo)
	s.name = "Carga"
	# Plano de frente para o alvo: o eixo +Y das malhas planas (XZ) vira o eixo do rumo.
	var de_frente := Basis(Vector3.RIGHT, PI / 2.0)
	if not discreta:
		var disco_mat := P.mat_chao(c1, c2, vis.aviso, 0)
		disco_mat.set_shader_parameter("preenchimento", 0.02)
		disco_mat.set_shader_parameter("largura_borda", 0.12)
		disco_mat.set_shader_parameter("alfa", 0.9)
		var disco := P.malha_em(s, P.malha(&"plano"), disco_mat, Vector3.ZERO, Vector3.ONE * tam * 0.5, de_frente)
		disco.create_tween().tween_property(disco, "scale", Vector3.ONE * tam, duracao).set_trans(Tween.TRANS_QUAD) 			.set_ease(Tween.EASE_OUT)
		disco.create_tween().tween_method(func(f: float) -> void: disco_mat.set_shader_parameter("preenchimento", f),
			0.02, 1.0, duracao)
		P.particulas(s, s.global_position, {"quantidade": 18, "cor": c2, "cor_fim": c1,
			"malha": AssinaturaElemento.particula_carga(vis.elemento, &"esfera"), "tamanho": 0.12, "vida": maxf(duracao, 0.15), "vel_min": 0.2, "vel_max": 0.5, "radial": -9.0,
			"gravidade": Vector3.ZERO, "forma": "esfera", "raio_forma": tam * 1.6, "explosividade": 0.5})
	# Anel que fecha: começa largo e termina justo no instante em que o golpe sai.
	var anel_mat := P.mat_energia(c1, c2, alfa, 1.5)
	if not discreta:
		anel_mat.next_pass = Efeitos.material_contorno(2.0)
	var anel := P.malha_em(s, P.malha(&"anel"), anel_mat, Vector3(0, 0, -0.03), Vector3.ONE * tam * 2.4, de_frente)
	anel.create_tween().tween_property(anel, "scale", Vector3.ONE * tam * 1.05, duracao).set_trans(Tween.TRANS_QUAD) 		.set_ease(Tween.EASE_IN)
	var simbolo: StringName = {"projetil": &"mira", "investida": &"divisa", "salto": &"seta_cima"}.get(arquetipo, &"anel")
	var sim_mat := P.mat_energia(Color.WHITE if not discreta else c2, c1, alfa, 1.6)
	if not discreta:
		sim_mat.next_pass = Efeitos.material_contorno(2.2)
	var base_sim := Basis.IDENTITY if simbolo != &"anel" else de_frente
	var sim := P.malha_em(s, P.malha(simbolo), sim_mat, Vector3(0, 0, -0.06), Vector3.ONE * tam * 0.2, base_sim)
	var tw := sim.create_tween()
	tw.tween_property(sim, "scale", Vector3.ONE * tam * 0.62, minf(0.12, duracao * 0.5)).set_trans(Tween.TRANS_BACK) 		.set_ease(Tween.EASE_OUT)


## O que cai do alto na área lançada: some no instante em que o aviso termina (o impacto assume dali).
static func _queda(pai: Node, pos: Vector3, raio: float, duracao: float, vis: VisualPoder, c1: Color, c2: Color) -> void:
	var corpo: StringName = vis.corpo
	if corpo == &"nenhum":
		return
	var r := P.raiz(pai, Vector3(pos.x, 0.0, pos.z), duracao, "Queda")
	var g := rng()
	var itens: Array[Dictionary] = []
	match corpo:
		&"seixos":
			for i in 9:
				var a: float = g.randf() * TAU
				var d: float = sqrt(g.randf()) * raio * 0.85
				itens.append({"malha": &"seixo", "mat": P.mat_solido(c1 if i % 2 == 0 else c2, 0.1),
					"pos": Vector3(cos(a) * d, 0.0, sin(a) * d), "esc": Vector3.ONE * g.randf_range(0.45, 0.8),
					"atraso": g.randf_range(0.0, 0.45)})
		&"brasas":
			for i in 3:
				var a: float = TAU * i / 3.0 + 0.4
				itens.append({"malha": &"cometa", "mat": P.mat_energia(c1, c1.lightened(0.4), 1.0, 1.3, 0.0, 0.05),
					"pos": Vector3(cos(a), 0.0, sin(a)) * raio * 0.5, "esc": Vector3(0.9, 1.4, 0.9),
					"atraso": i * 0.08, "girar": true})
		&"gota":
			itens.append({"malha": &"gota", "mat": P.mat_energia(c1, c2, 0.95, 1.4, 0.0, 0.35), "pos": Vector3.ZERO,
				"esc": Vector3.ONE * 1.4, "atraso": 0.0})
		&"concha":
			itens.append({"malha": &"concha", "mat": P.mat_solido(c1, 0.35), "pos": Vector3.ZERO,
				"esc": Vector3.ONE * 1.3, "atraso": 0.0, "rodar": true})
		_:
			itens.append({"malha": &"esfera", "mat": P.mat_energia(c1, c2, 1.0, 1.7, 0.0, 0.6), "pos": Vector3.ZERO,
				"esc": Vector3.ONE * 0.45, "atraso": 0.0})
	for it: Dictionary in itens:
		var base := Basis.IDENTITY
		if it.get("girar", false):
			base = Basis(Vector3.RIGHT, PI)
		var m := P.malha_em(r, P.malha(it["malha"]), it["mat"], (it["pos"] as Vector3) + Vector3(0, 11.0, 0),
			(it["esc"] as Vector3) * vis.escala, base)
		var atraso: float = minf(float(it["atraso"]), duracao * 0.5)
		var tw := m.create_tween()
		tw.tween_property(m, "position:y", 0.3, maxf(duracao - atraso, 0.05)).set_delay(atraso) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if it.get("rodar", false):
			m.create_tween().tween_property(m, "rotation:y", TAU * 1.5, duracao)


# =====================================================================
# Projétil
# =====================================================================

## Monta o corpo e o rastro do projétil `no` (Projetil ou ProjetilVisual). Devolve o corpo.
static func montar_projetil(no: Node3D, vis: VisualPoder, cor: Color, raio: float) -> CorpoProjetil:
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var corpo := CorpoProjetil.new()
	corpo.name = "Corpo"
	no.add_child(corpo)
	corpo.montar(vis, c1, c2, raio)
	var pai: Node = no.get_parent()
	if not _pronto(pai):
		return corpo
	# Clarão do disparo: adiado para o fim do quadro, quando quem dispara já pôs o projétil na boca e no rumo.
	var esc_boca: float = clampf(raio / 0.35, 0.75, 1.6) * vis.escala
	(func() -> void:
		if is_instance_valid(no) and no.is_inside_tree():
			var rumo_: Vector3 = no.get(&"direcao") if &"direcao" in no else -no.global_basis.z
			AssinaturaElemento.disparo(no.get_parent(), no.global_position, rumo_, vis, c1, c2, esc_boca)).call_deferred()
	var k: float = maxf(raio, 0.22) * vis.escala
	var larg: float = vis.largura_rastro
	var dur: float = vis.duracao_rastro
	_sombra_rastro(vis, pai, no, c1, maxf(larg, 0.5) * 1.6, dur * 1.5)
	match vis.rastro:
		&"nenhum":
			pass
		&"particulas":
			Efeitos.rastro(no, c1, raio * 0.75)
		&"fita":
			_fita(vis, pai, no, c1, c2, larg, dur)
		&"espiral":
			for i in 2:
				var f := _fita(vis, pai, no, c1 if i == 0 else c2, c2 if i == 0 else Color.WHITE, larg, dur)
				f.helice_raio = k * 1.6
				f.helice_freq = 3.0
				f.fase = PI * i
		&"vento":
			for i in 2:
				var f := _fita(vis, pai, no, Color(1, 1, 1, 0.9), c1, larg * 0.5, dur)
				f.helice_raio = k * 1.1
				f.helice_freq = 1.5
				f.fase = PI * i
		&"penas":
			for i in 2:
				var f := _fita(vis, pai, no, c2, Color(1, 1, 1, 0.9), larg * 0.5, dur)
				f.helice_raio = k * 1.2
				f.helice_freq = 1.2
				f.fase = PI * i
			_fluxo(no, c1, &"pena", 0.14, 24, 1.0, Vector3(0, -1.2, 0))
		&"redemoinho":
			var f := _fita(vis, pai, no, c1, c2, larg, dur)
			f.helice_raio = k * 1.2
			f.helice_freq = 6.0
			_fluxo(no, c2, &"areia", 0.06, 40, dur)
		&"prisma":
			for i in 3:
				var f := _fita(vis, pai, no, ARCO_IRIS[i * 2], ARCO_IRIS[i * 2 + 1], larg, dur)
				f.helice_raio = k * 0.9
				f.fase = TAU * i / 3.0 + PI / 2.0
		&"pauta":
			for i in 3:
				var f := _fita(vis, pai, no, c1, c2, larg * 0.35, dur)
				f.helice_raio = 0.0 if i == 1 else k * 1.3
				f.fase = PI / 2.0 if i == 0 else -PI / 2.0
				f.plano = RastroFita.Plano.CAMERA
			_fluxo(no, c1, &"brasa", 0.08, 20, 0.6, Vector3(0, 1.5, 0))
		&"fumaca":
			_fita(vis, pai, no, Color(c2.r, c2.g, c2.b, 0.85), c2.darkened(0.3), larg, dur)
			_fluxo(no, c2.lightened(0.1), &"fumaca", 0.16, 30, 0.7, Vector3(0, 0.6, 0))
		&"fagulhas":
			_fita(vis, pai, no, c2, c1, larg * 0.6, dur * 0.6)
			_fluxo(no, c1, &"fagulha", 0.06, 50, 0.4, Vector3(0, -4.0, 0), 2.0)
		&"chamas":
			_fita(vis, pai, no, c2, c1, larg, dur)
			_fluxo(no, c1, &"brasa", 0.09, 40, 0.5, Vector3(0, 2.5, 0))
		&"gotas", &"bolhas":
			_fita(vis, pai, no, c2, c1, larg, dur)
			_fluxo(no, c1, &"gota" if vis.rastro == &"gotas" else &"bolha", 0.08, 30, 0.5,
				Vector3(0, -6.0, 0) if vis.rastro == &"gotas" else Vector3(0, 2.0, 0))
		&"poeira":
			_fita(vis, pai, no, c1, c2, larg * 0.6, dur * 0.7)
			_fluxo(no, c2, &"fumaca", 0.12, 24, 0.5, Vector3(0, 0.4, 0))
		&"brilhos":
			_fita(vis, pai, no, c1, c2, larg, dur)
			_fluxo(no, c2.lightened(0.4), &"cristal", 0.07, 30, 0.55, Vector3.ZERO, 0.6)
		_:
			_fita(vis, pai, no, c1, c2, larg, dur)
	return corpo


## Fita do rastro com a borda escura do VisualPoder (quando há).
static func _fita(vis: VisualPoder, pai: Node, alvo: Node3D, a: Color, b: Color, larg: float, dur: float) -> RastroFita:
	var f := RastroFita.criar(pai, alvo, a, b, larg, dur)
	f.cor_borda = vis.cor_contorno
	return f


## Sombra do rastro: fita escura e translúcida no chão, sob o caminho do golpe.
static func _sombra_rastro(vis: VisualPoder, pai: Node, alvo: Node3D, cor: Color, larg: float, dur: float,
		seguir := -1.0) -> void:
	if not vis.sombra_rastro:
		return
	var escuro: Color = vis.cor_contorno if vis.cor_contorno.a > 0.0 else P.escurecer(cor, 0.75)
	var f := RastroFita.criar(pai, alvo, Color(escuro.r, escuro.g, escuro.b, 0.45), escuro, larg, dur)
	f.plano = RastroFita.Plano.CHAO
	f.chao_y = 0.04
	f.seguir_por = seguir


## Emissor contínuo preso ao nó (rastro de partículas que ficam no mundo).
static func _fluxo(no: Node3D, cor: Color, malha_: StringName, tam: float, qtd: int, vida: float,
		gravidade := Vector3.ZERO, vel := 0.5) -> void:
	var p := P.particulas(no, no.global_position, {"quantidade": qtd, "cor": cor, "malha": malha_, "tamanho": tam,
		"vida": vida, "continuo": true, "vel_min": vel * 0.2, "vel_max": vel, "gravidade": gravidade,
		"forma": "esfera", "raio_forma": 0.12})
	p.position = Vector3.ZERO


# =====================================================================
# Impactos
# =====================================================================

## Impacto de área ou salto em `pos` (no chão), com o raio do golpe. `direcao`: de quem lançou para o ponto.
## `chao_y`: altura do chão do impacto (0 na arena; no mundo, a do terreno, senão o efeito sai debaixo da terra).
static func impacto(pai: Node, pos: Vector3, raio: float, vis: VisualPoder, cor: Color, direcao := Vector3.ZERO,
		chao_y := 0.0) -> void:
	if not _pronto(pai):
		return
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var chao := Vector3(pos.x, chao_y, pos.z)
	var r := P.raiz(pai, chao, 3.2, "Impacto")
	_sombra(r, raio, c1)
	var orc: int = VisualPoder.MAX_PARTICULAS
	orc -= _peca(r, vis.impacto, raio, c1, c2, direcao, vis, true, 0.0)
	orc -= _camadas(r, raio, c1, c2, vis, orc)
	AssinaturaElemento.impacto(r, raio, vis, c1, c2, orc, 0.0, 1.0)
	_marca(pai, chao, raio * 0.95, raio * 0.95, vis, c1, c2, chao_y)
	if vis.tremor_impacto > 0.0:
		sacudir(pai, vis.tremor_impacto)


## Impacto do projétil (no ar, pequeno).
static func impacto_projetil(pai: Node, pos: Vector3, vis: VisualPoder, cor: Color, direcao: Vector3) -> void:
	if not _pronto(pai):
		return
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var r := P.raiz(pai, pos, 2.0, "ImpactoProjetil")
	var raio: float = 1.9 * vis.escala
	if pos.y < 3.0:
		var sombra := P.raiz(pai, Vector3(pos.x, 0.0, pos.z), 1.0, "Sombra")
		_sombra(sombra, raio * 0.7, vis.cor1(cor))
	var orc: int = VisualPoder.MAX_PARTICULAS
	orc -= _peca(r, vis.impacto, raio, c1, c2, direcao, vis, false, -pos.y)
	orc -= _camadas(r, raio * 0.7, c1, c2, vis, mini(orc, vis.particulas))
	AssinaturaElemento.impacto(r, raio * 0.6, vis, c1, c2, orc, -pos.y, 0.6)
	if pos.y < AssinaturaElemento.ALTURA_CHAO:
		_marca(pai, Vector3(pos.x, 0.0, pos.z), raio * 0.8, 0.85 * vis.escala, vis, c1, c2)


## Acerto da investida no alvo (centro do alvo).
static func impacto_investida(pai: Node, pos: Vector3, direcao: Vector3, vis: VisualPoder, cor: Color,
		escala: float) -> void:
	if not _pronto(pai):
		return
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var r := P.raiz(pai, pos, 2.5, "ImpactoInvestida")
	var raio: float = 2.0 * escala * vis.escala
	var sombra := P.raiz(pai, Vector3(pos.x, 0.0, pos.z), 1.0, "Sombra")
	_sombra(sombra, raio, vis.cor1(cor))
	var orc: int = VisualPoder.MAX_PARTICULAS
	orc -= _peca(r, vis.impacto, raio, c1, c2, direcao, vis, false, -pos.y)
	orc -= _camadas(r, raio * 0.8, c1, c2, vis, orc)
	AssinaturaElemento.impacto(r, raio * 0.7, vis, c1, c2, orc, -pos.y, 0.8)
	_marca(pai, Vector3(pos.x, 0.0, pos.z), raio, raio * 0.6, vis, c1, c2)
	if vis.tremor_impacto > 0.0:
		sacudir(pai, vis.tremor_impacto)


## Marca no chão: a própria do VisualPoder (raio `raio`) ou, sem ela, a curta do elemento (raio `raio_elemento`).
static func _marca(pai: Node, pos: Vector3, raio: float, raio_elemento: float, vis: VisualPoder, c1: Color, c2: Color,
		chao_y := 0.0) -> void:
	if vis.marca_chao != &"nenhuma":
		P.marca(pai, pos, raio, vis.marca_chao, c1, c2, vis.duracao_marca, chao_y)
	elif vis.marca_elemento and vis.assinatura > 0.0 and AssinaturaElemento.tem(vis.elemento):
		var cores: Array[Color] = AssinaturaElemento.cores_marca(vis.elemento, c1, c2)
		P.marca(pai, pos, raio_elemento, AssinaturaElemento.estilo_marca(vis.elemento), cores[0], cores[1],
			AssinaturaElemento.duracao_marca(vis.elemento), chao_y, AssinaturaElemento.ALFA_MARCA)


## Camadas comuns: clarão, onda de choque e as partículas do VisualPoder. Devolve quantas partículas gastou.
static func _camadas(r: Node3D, raio: float, c1: Color, c2: Color, vis: VisualPoder, orcamento: int) -> int:
	if vis.onda_choque:
		_anel(r, raio * 1.1, c2, c1, 0.4, 0.12)
	var n: int = mini(vis.particulas, maxi(orcamento, 0))
	if n > 0:
		var tipo: StringName = vis.tipo_particula
		var grav := Vector3(0, -14.0, 0)
		var vmax: float = 5.0 + raio * 1.5
		match tipo:
			&"fumaca":
				grav = Vector3(0, 1.0, 0)
				vmax = 2.5
			&"pena", &"nota", &"bolha":
				grav = Vector3(0, 1.2 if tipo != &"pena" else -1.2, 0)
				vmax = 4.0
			&"areia":
				grav = Vector3(0, -6.0, 0)
		P.particulas(r, r.global_position + Vector3(0, 0.4, 0), {"quantidade": n, "cor": c1, "cor_fim": c2,
			"malha": tipo, "tamanho": 0.13 * vis.escala, "vida": 0.6 if tipo != &"pena" else 1.4,
			"vel_min": vmax * 0.35, "vel_max": vmax, "gravidade": grav, "amortecer": 1.5 if tipo == &"pena" else 0.0,
			"girar": 200.0 if tipo in [&"lasca", &"seixo", &"pena", &"cristal"] else 0.0})
	return maxi(n, 0)


# ---------------------------------------------------------------------
# Peças básicas animadas
# ---------------------------------------------------------------------

## Sombra de contato: disco escuro e translúcido sob o impacto, para o golpe não sumir em chão claro (areia).
static func _sombra(r: Node3D, raio: float, c1: Color) -> void:
	var mat := P.mat_energia(P.escurecer(c1, 0.8), P.escurecer(c1, 0.6), 0.32, 1.0)
	var m := P.malha_em(r, P.malha(&"disco"), mat, Vector3(0, 0.04, 0), Vector3(raio * 0.5, 1, raio * 0.5))
	m.create_tween().tween_property(m, "scale", Vector3(raio * 0.95, 1, raio * 0.95), 0.2)
	P.esmaecer(m, mat, 0.45, 0.4, 0.32)


## Clarão: esfera de energia que cresce e some.
static func _clarao(r: Node3D, raio: float, c1: Color, c2: Color, dur := 0.3, alt := 0.4) -> MeshInstance3D:
	# Miolo vazado: o clarão marca o golpe sem esconder quem está dentro dele.
	var mat := P.mat_energia(c1, c2, 0.75, 1.3, 0.0, 0.0, 0.85)
	var m := P.malha_em(r, P.malha(&"esfera"), mat, Vector3(0, alt, 0), Vector3.ONE * raio * 0.2)
	m.create_tween().tween_property(m, "scale", Vector3.ONE * raio, dur).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)
	P.esmaecer(m, mat, dur)
	return m


## Anel plano que corre pelo chão até `raio`.
static func _anel(r: Node3D, raio: float, c1: Color, c2: Color, dur := 0.4, alt := 0.1, malha_ := &"anel",
		atraso := 0.0) -> MeshInstance3D:
	var mat := P.mat_energia(c1, c2, 0.95, 1.6)
	var m := P.malha_em(r, P.malha(malha_), mat, Vector3(0, alt, 0), Vector3(raio * 0.15, 1.0, raio * 0.15))
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(raio, 1.0, raio), dur).set_delay(atraso).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_OUT)
	P.esmaecer(m, mat, dur * 0.7, atraso + dur * 0.3)
	if atraso > 0.0:
		m.visible = false
		m.create_tween().tween_callback(func() -> void: m.visible = true).set_delay(atraso)
	return m


## Parede de onda (anel vertical) que abre de `de` até `ate` metros.
static func _parede(r: Node3D, de: float, ate: float, altura: float, c1: Color, c2: Color, dur: float,
		atraso := 0.0, faixas := 0.0) -> MeshInstance3D:
	# Miolo vazado: a parede lê pela borda e não vira um muro entre a câmera e os lutadores.
	var mat := P.mat_energia(c1, c2, 0.8, 1.35, faixas, 0.0, 0.6)
	var m := P.malha_em(r, P.malha(&"onda"), mat, Vector3.ZERO, Vector3(de, altura, de))
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(ate, altura * 0.35, ate), dur).set_delay(atraso) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	P.esmaecer(m, mat, dur * 0.6, atraso + dur * 0.4, 0.8)
	if atraso > 0.0:
		m.visible = false
		m.create_tween().tween_callback(func() -> void: m.visible = true).set_delay(atraso)
	return m


## Peça que brota do chão (pilar, prisma, placa), fica e afunda.
static func _brotar(r: Node3D, malha_: Mesh, mat: Material, pos: Vector3, escala: Vector3, base: Basis,
		subir: float, ficar: float, descer: float, atraso := 0.0) -> MeshInstance3D:
	var m := P.malha_em(r, malha_, mat, pos - Vector3(0, escala.y * 1.1, 0), escala, base)
	var tw := m.create_tween()
	tw.tween_property(m, "position:y", pos.y, subir).set_delay(atraso).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	tw.tween_interval(ficar)
	tw.tween_property(m, "position:y", pos.y - escala.y * 1.2, descer).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)
	return m


## Corte em meia-lua (deitada e girada por `rolar`), na direção `dir`.
static func _corte(r: Node3D, raio: float, dir: Vector3, c1: Color, c2: Color, rolar: float, dur := 0.25,
		malha_ := &"meia_lua", solido := false, alt := 0.0) -> MeshInstance3D:
	var giro: float = atan2(-dir.x, -dir.z) if Vector2(dir.x, dir.z).length() > 0.01 else 0.0
	var mat: Material = P.mat_solido(c1, 0.6) if solido else P.mat_energia(c1, c2, 0.95, 1.7)
	var base := Basis(Vector3.UP, giro + 0.5) * Basis(Vector3.BACK, rolar)
	var m := P.malha_em(r, P.malha(malha_), mat, Vector3(0, alt, 0), Vector3.ONE * raio * 0.5, base)
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * raio, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "rotation:y", giro - 0.5, dur)
	if mat is ShaderMaterial and not solido:
		P.esmaecer(m, mat as ShaderMaterial, dur * 0.6, dur * 0.5)
	else:
		tw.chain().tween_property(m, "scale", Vector3.ONE * 0.01, 0.12)
	return m


## Raios em zigue-zague saindo do centro (horizontais ou para cima).
static func _raios(r: Node3D, n: int, comprimento: float, c1: Color, c2: Color, dur := 0.22, para_cima := false) -> void:
	var g := rng()
	for i in n:
		var a: float = TAU * i / n + g.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), g.randf_range(0.1, 0.5), sin(a)).normalized()
		if para_cima:
			dir = Vector3(cos(a) * 0.35, 1.0, sin(a) * 0.35).normalized()
		var mat := P.mat_energia(c2, c1, 1.0, 2.0)
		var base := Basis(Quaternion(Vector3.UP, dir))
		var m := P.malha_em(r, P.raio(g), mat, Vector3(0, 0.5, 0), Vector3.ONE * comprimento * g.randf_range(0.7, 1.1),
			base)
		P.esmaecer(m, mat, dur, 0.05)


## Feixes retos coloridos (refração) saindo do centro numa altura.
static func _feixes(r: Node3D, n: int, comprimento: float, alt: float, cores: Array[Color], dur := 0.45,
		atraso := 0.0, giro := 0.0) -> void:
	for i in n:
		var a: float = TAU * i / n + giro
		var dir := Vector3(cos(a), -0.08, sin(a)).normalized()
		var cor: Color = cores[i % cores.size()]
		var mat := P.mat_energia(cor, Color.WHITE, 0.95, 1.7, 4.0)
		var base := Basis(Quaternion(Vector3.UP, dir))
		var m := P.malha_em(r, P.malha(&"cilindro"), mat, Vector3(0, alt, 0) + dir * 0.05,
			Vector3(0.09, 0.05, 0.09), base)
		var tw := m.create_tween()
		tw.set_parallel(true)
		tw.tween_property(m, "scale:y", comprimento, dur * 0.35).set_delay(atraso)
		tw.tween_property(m, "position", Vector3(0, alt, 0) + dir * comprimento * 0.5, dur * 0.35).set_delay(atraso)
		P.esmaecer(m, mat, dur * 0.5, atraso + dur * 0.5, 0.95)


## Peças que voam do centro para fora (pérolas, cristais, pedras) e encolhem.
static func _espalhar(r: Node3D, malha_: StringName, mat: Material, n: int, raio: float, tam: float, dur: float,
		alt := 0.5, subir := 0.0) -> void:
	for i in n:
		var a: float = TAU * i / n
		var m := P.malha_em(r, P.malha(malha_), mat, Vector3(0, alt, 0), Vector3.ONE * tam,
			Basis(Vector3.UP, a))
		var tw := m.create_tween()
		tw.set_parallel(true)
		tw.tween_property(m, "position", Vector3(cos(a) * raio, alt + subir, sin(a) * raio), dur) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "scale", Vector3.ONE * tam * 0.1, dur).set_delay(dur * 0.4)


# ---------------------------------------------------------------------
# Peças especiais do impacto (o "nome" do VisualPoder.impacto)
# ---------------------------------------------------------------------

## Monta a peça especial; devolve quantas partículas gastou (o resto vai para as camadas comuns).
## `chao`: altura do chão em relação a `r` (0 no chão; -y nos acertos no ar), para as peças que brotam da terra.
static func _peca(r: Node3D, nome: StringName, raio: float, c1: Color, c2: Color, dir: Vector3, vis: VisualPoder,
		no_chao: bool, chao := 0.0) -> int:
	var g := rng()
	var esc: float = vis.escala
	var escuro: Color = P.escurecer(c1, 0.55)
	# Borda das peças de vento: a cor de contorno do VisualPoder, quando há (vento branco em areia clara).
	var rim: Color = vis.cor_contorno if vis.cor_contorno.a > 0.0 else c1
	var gasto := 0
	match nome:
		&"estouro":
			_clarao(r, raio * 0.8, c1, c2, 0.35)
		&"corte":
			_clarao(r, raio * 0.45, c1, c2, 0.22, 0.0)
			_corte(r, raio * 1.3, dir, c1, c2, -0.6, 0.26)
			_corte(r, raio * 1.05, dir, c2, c1, 0.7, 0.2)
		# ----- Cinzas -----
		&"punho":
			_clarao(r, raio * 0.9, c1, c2, 0.3, 0.0)
			_anel(r, raio * 2.2, c2, c1, 0.45, -0.9)
			_parede(r, 0.4, raio * 1.4, 0.9, c1, c2, 0.4)
			P.particulas(r, r.global_position, {"quantidade": 40, "cor": c2, "cor_fim": c1, "malha": &"brasa",
				"tamanho": 0.16, "vida": 0.7, "vel_min": 4.0, "vel_max": 11.0, "direcao": (dir + Vector3.UP * 0.6).normalized(),
				"abertura": 55.0, "gravidade": Vector3(0, -16, 0), "girar": 300.0})
			gasto = 40
		&"erupcao":
			# Coluna vazada e estreita: nasce em volta do lançador e a câmera da luta olha através dela.
			var mat := P.mat_energia(c1, c2, 0.55, 1.2, 3.0, 0.0, 0.8)
			var col := P.malha_em(r, P.malha(&"coluna"), mat, Vector3.ZERO, Vector3(raio * 0.16, 0.2, raio * 0.16))
			var tw := col.create_tween()
			tw.tween_property(col, "scale", Vector3(raio * 0.19, 5.5 * esc, raio * 0.19), 0.18).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
			tw.tween_property(col, "scale", Vector3(raio * 0.05, 6.5 * esc, raio * 0.05), 0.45)
			P.esmaecer(col, mat, 0.3, 0.35)
			for i in 8:
				var a: float = TAU * i / 8.0
				_brotar(r, P.malha(&"cone"), P.mat_energia(c1, c2, 0.95, 1.6, 0.0, 0.3),
					Vector3(cos(a), 0, sin(a)) * raio * 0.75, Vector3(0.45, 1.6, 0.45) * esc, Basis.IDENTITY,
					0.12, 0.2, 0.25, 0.04 * (i % 2))
			P.particulas(r, r.global_position + Vector3(0, 0.6, 0), {"quantidade": 45, "cor": c2, "cor_fim": c1,
				"malha": &"brasa", "tamanho": 0.22, "vida": 1.0, "vel_min": 7.0, "vel_max": 13.0,
				"direcao": Vector3.UP, "abertura": 35.0, "gravidade": Vector3(0, -18, 0), "girar": 200.0})
			gasto = 45
		&"leque_fagulhas":
			_clarao(r, raio * 0.5, c2, c1, 0.18, 0.0)
			var d: Vector3 = dir if dir.length() > 0.01 else Vector3.FORWARD
			P.particulas(r, r.global_position, {"quantidade": 60, "cor": Color(1, 0.95, 0.6), "cor_fim": c1,
				"malha": &"fagulha", "tamanho": 0.13, "vida": 0.45, "vel_min": 9.0, "vel_max": 17.0,
				"direcao": d.normalized(), "abertura": 50.0, "gravidade": Vector3(0, -12, 0)})
			var l := _corte(r, raio * 1.6, d, c1, Color(1, 0.95, 0.6), PI / 2.0, 0.2, &"leque")
			l.rotation.z = 0.0
			gasto = 60
		&"risco":
			_clarao(r, raio * 0.7, Color(1, 1, 0.9), c2, 0.18, 0.0)
			_raios(r, 6, raio * 1.6, c1, c2, 0.25)
			_corte(r, raio * 1.4, dir, Color(1, 1, 0.85), c2, 0.9, 0.18, &"lamina")
			_corte(r, raio * 1.4, dir, Color(1, 1, 0.85), c2, -0.9, 0.18, &"lamina")
		&"cratera_brasa":
			_clarao(r, raio * 0.7, c1, c2, 0.3)
			for i in 10:
				var a: float = TAU * i / 10.0
				var cone := P.malha_em(r, P.malha(&"cone"), P.mat_energia(c1, c2, 0.95, 1.7, 0.0, 0.3),
					Vector3(cos(a), 0, sin(a)) * raio * 0.3, Vector3(0.4, 0.1, 0.4) * esc)
				var tw := cone.create_tween()
				tw.set_parallel(true)
				tw.tween_property(cone, "position", Vector3(cos(a), 0, sin(a)) * raio * 0.95, 0.35)
				tw.tween_property(cone, "scale", Vector3(0.5, 1.8, 0.5) * esc, 0.15)
				tw.chain().tween_property(cone, "scale", Vector3(0.05, 0.05, 0.05), 0.3)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 35, "cor": c2, "cor_fim": c1,
				"malha": &"brasa", "tamanho": 0.14, "vida": 0.8, "vel_min": 4.0, "vel_max": 9.0,
				"direcao": Vector3.UP, "abertura": 70.0, "gravidade": Vector3(0, -8, 0), "girar": 300.0})
			gasto = 35
		&"penas":
			_clarao(r, raio * 0.35, Color.WHITE, c1, 0.18, 0.0)
			var giro := _anel(r, raio * 1.2, Color(1, 1, 1, 0.95), c2, 0.4, 0.0, &"anel_fino")
			giro.rotation.x = PI / 2.0
			_anel(r, raio * 1.3, c2, c1, 0.45, 0.1, &"anel_fino")
			P.particulas(r, r.global_position, {"quantidade": 22, "cor": c2, "cor_fim": c1, "malha": &"pena",
				"tamanho": 0.4, "vida": 1.6, "vel_min": 3.0, "vel_max": 6.0, "gravidade": Vector3(0, -1.5, 0),
				"amortecer": 3.5, "girar": 180.0})
			gasto = 18
		&"arco_cinereo":
			for i in 2:
				var mat := P.mat_energia(c1 if i == 0 else c2, Color(1, 0.85, 0.5), 0.95, 1.6)
				var arco := P.malha_em(r, P.malha(&"meia_lua"), mat, Vector3(0, 0.5 + i * 0.35, 0),
					Vector3(raio * 0.4, 1, raio * 0.4), Basis(Vector3.UP, PI * i))
				var tw := arco.create_tween()
				tw.set_parallel(true)
				tw.tween_property(arco, "scale", Vector3(raio, 1, raio), 0.25).set_trans(Tween.TRANS_CUBIC) \
					.set_ease(Tween.EASE_OUT)
				tw.tween_property(arco, "rotation:y", PI * i + TAU * 1.2, 0.5)
				P.esmaecer(arco, mat, 0.25, 0.3)
			P.particulas(r, r.global_position + Vector3(0, 0.5, 0), {"quantidade": 18, "cor": Color(c2.r, c2.g, c2.b, 0.85),
				"cor_fim": c2.lightened(0.3), "malha": &"fumaca", "tamanho": 0.35, "vida": 0.9, "vel_min": 1.0,
				"vel_max": 2.5, "tangencial": 6.0, "gravidade": Vector3(0, 1.0, 0), "forma": "anel", "raio_forma": raio * 0.8})
			P.particulas(r, r.global_position + Vector3(0, 0.5, 0), {"quantidade": 24, "cor": Color(1, 0.85, 0.5),
				"cor_fim": c1, "malha": &"brasa", "tamanho": 0.1, "vida": 0.6, "vel_min": 3.0, "vel_max": 6.0,
				"gravidade": Vector3(0, -4, 0), "forma": "anel", "raio_forma": raio * 0.8})
			gasto = 42
		&"garra":
			# Três rasgos de garra em pé, de frente para quem ataca, com a borda em brasa; cinza sai dos cortes.
			var d: Vector3 = _plano(dir)
			var lado: Vector3 = d.cross(Vector3.UP).normalized()
			var giro: float = atan2(-d.x, -d.z)
			for i in 3:
				var mat := P.mat_energia(c2, Color(1, 0.85, 0.5), 0.95, 1.7)
				mat.next_pass = Efeitos.material_contorno(1.8)
				var base := Basis(Vector3.UP, giro) * Basis(Vector3.BACK, 1.0) * Basis(Vector3.RIGHT, PI / 2.0)
				var cm := P.malha_em(r, P.malha(&"lamina"), mat, -d * 0.45 + lado * (i - 1) * 0.34 * raio * 0.4,
					Vector3.ONE * raio * 0.12, base)
				var tw := cm.create_tween()
				tw.tween_property(cm, "scale", Vector3.ONE * raio * 0.42, 0.07).set_delay(i * 0.035) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				P.esmaecer(cm, mat, 0.25, 0.2 + i * 0.035, 0.95)
				# O contorno não esmaece com o material: some junto com o fim do corte.
				cm.create_tween().tween_callback(cm.hide).set_delay(0.46 + i * 0.035)
			P.particulas(r, r.global_position, {"quantidade": 14, "cor": Color(c1.r, c1.g, c1.b, 0.85),
				"cor_fim": escuro, "malha": &"fumaca", "tamanho": 0.45, "vida": 0.9, "vel_min": 0.8, "vel_max": 2.2,
				"gravidade": Vector3(0, 0.8, 0), "forma": "esfera", "raio_forma": 0.5})
			P.particulas(r, r.global_position, {"quantidade": 12, "cor": Color(1, 0.85, 0.5), "cor_fim": c2,
				"malha": &"fagulha", "tamanho": 0.08, "vida": 0.35, "vel_min": 5.0, "vel_max": 9.0, "direcao": d,
				"abertura": 60.0, "gravidade": Vector3(0, -10, 0)})
			gasto = 26
		&"nuvem_fumaca":
			var mat := P.mat_energia(c1, c1.lightened(0.25), 0.85, 1.0, 0.0, 0.0, 0.2)
			var cup := P.malha_em(r, P.malha(&"cupula"), mat, Vector3.ZERO, Vector3(raio * 0.3, raio * 0.2, raio * 0.3))
			cup.create_tween().tween_property(cup, "scale", Vector3(raio * 1.05, raio * 0.55, raio * 1.05), 0.4) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			P.esmaecer(cup, mat, 0.6, 0.35, 0.85)
			P.particulas(r, r.global_position + Vector3(0, 0.4, 0), {"quantidade": 24, "cor": Color(c1.r, c1.g, c1.b, 0.9),
				"cor_fim": c1.lightened(0.3), "malha": &"fumaca", "tamanho": 0.55, "vida": 1.1, "vel_min": 2.0,
				"vel_max": 5.0, "direcao": Vector3.UP, "abertura": 85.0, "gravidade": Vector3(0, 0.3, 0),
				"amortecer": 3.0, "forma": "disco", "raio_forma": raio * 0.5})
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 16, "cor": c2, "cor_fim": c2.darkened(0.4),
				"malha": &"lasca", "tamanho": 0.16, "vida": 0.8, "vel_min": 5.0, "vel_max": 10.0, "direcao": Vector3.UP,
				"abertura": 60.0, "gravidade": Vector3(0, -20, 0), "girar": 400.0})
			gasto = 40
		&"acorde":
			_clarao(r, raio * 0.45, c1, c2, 0.25, 0.0)
			var d: Vector3 = dir if dir.length() > 0.01 else Vector3.FORWARD
			for i in 3:
				var mat := P.mat_energia(c2, c1, 0.95, 1.7)
				var base := Basis(Quaternion(Vector3.UP, d.normalized()))
				var t := P.malha_em(r, P.malha(&"anel_fino"), mat, d.normalized() * i * 0.35, Vector3.ONE * 0.2, base)
				var tw := t.create_tween()
				tw.tween_property(t, "scale", Vector3.ONE * raio * (0.8 + i * 0.35), 0.35).set_delay(i * 0.08) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				P.esmaecer(t, mat, 0.2, 0.2 + i * 0.08)
			P.particulas(r, r.global_position, {"quantidade": 8, "cor": c1, "cor_fim": c2, "malha": &"nota",
				"tamanho": 0.3, "vida": 1.1, "vel_min": 1.5, "vel_max": 3.0, "direcao": Vector3.UP, "abertura": 60.0,
				"gravidade": Vector3(0, 1.5, 0), "amortecer": 1.0})
			gasto = 8
		&"coro":
			for i in 3:
				var a: float = TAU * i / 3.0 + 0.4
				var pos := Vector3(cos(a), 0, sin(a)) * raio * 0.5
				var mat := P.mat_energia(c1, c1.lightened(0.35), 0.9, 1.2, 3.0, 0.0, 0.3)
				var col := P.malha_em(r, P.malha(&"coluna"), mat, pos, Vector3(0.5, 0.1, 0.5) * esc)
				var tw := col.create_tween()
				tw.tween_property(col, "scale", Vector3(0.55, 3.2, 0.55) * esc, 0.15).set_delay(i * 0.08) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(col, "scale", Vector3(0.05, 3.6, 0.05) * esc, 0.35)
				_anel(r, raio * (0.7 + i * 0.25), c2, c1, 0.45, 0.15 + i * 0.05, &"anel_fino", i * 0.1)
			P.particulas(r, r.global_position + Vector3(0, 0.5, 0), {"quantidade": 30, "cor": c1, "cor_fim": c2,
				"malha": &"brasa", "tamanho": 0.14, "vida": 0.8, "vel_min": 3.0, "vel_max": 7.0, "direcao": Vector3.UP,
				"abertura": 60.0, "gravidade": Vector3(0, -6, 0), "forma": "disco", "raio_forma": raio * 0.5})
			gasto = 30
		# ----- Marés -----
		&"ancora":
			var ancora := P.malha_em(r, P.malha(&"ancora"), P.mat_solido(P.escurecer(c1, 0.35), 0.35),
				Vector3(0, 4.5, 0), Vector3.ONE * 2.0 * esc, Basis(Vector3.UP, 0.6))
			var tw := ancora.create_tween()
			tw.tween_property(ancora, "position:y", -0.8, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_interval(0.9)
			tw.tween_property(ancora, "position:y", -3.5, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_parede(r, 0.5, raio * 1.05, 1.6, c1, c2, 0.55, 0.08, 2.0)
			_parede(r, 0.3, raio * 0.65, 1.0, c2, c1, 0.5, 0.18)
			var coroa_mat := P.mat_energia(c2, Color.WHITE, 0.9, 1.5)
			var coroa := P.malha_em(r, P.malha(&"coroa"), coroa_mat, Vector3.ZERO, Vector3(0.6, 0.3, 0.6))
			coroa.create_tween().tween_property(coroa, "scale", Vector3(1.4, 2.2, 1.4) * esc, 0.25) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.1)
			P.esmaecer(coroa, coroa_mat, 0.3, 0.3)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 45, "cor": c2, "cor_fim": c1,
				"malha": &"gota", "tamanho": 0.15, "vida": 0.9, "vel_min": 5.0, "vel_max": 11.0, "direcao": Vector3.UP,
				"abertura": 40.0, "gravidade": Vector3(0, -18, 0), "forma": "anel", "raio_forma": 0.8})
			gasto = 45
		&"mare":
			_parede(r, 0.4, raio * 1.05, 2.0, c1, c2, 0.6, 0.0, 3.0)
			_parede(r, 0.2, raio * 0.8, 1.2, c2, c1, 0.6, 0.12)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 40, "cor": c1.lightened(0.3),
				"cor_fim": c1, "malha": &"gota", "tamanho": 0.14, "vida": 0.8, "vel_min": 5.0, "vel_max": 9.0,
				"direcao": Vector3.UP, "abertura": 70.0, "gravidade": Vector3(0, -16, 0), "forma": "anel",
				"raio_forma": raio * 0.5})
			P.particulas(r, r.global_position + Vector3(0, 0.2, 0), {"quantidade": 10, "cor": c2, "cor_fim": c2.darkened(0.3),
				"malha": &"seixo", "tamanho": 0.18, "vida": 0.7, "vel_min": 4.0, "vel_max": 7.0, "direcao": Vector3.UP,
				"abertura": 80.0, "gravidade": Vector3(0, -20, 0), "girar": 300.0})
			gasto = 50
		&"perola":
			_clarao(r, raio * 0.9, c2, Color.WHITE, 0.32, 0.0)
			_clarao(r, raio * 0.5, Color(1, 1, 1), c2, 0.22, 0.0)
			_espalhar(r, &"esfera", P.mat_energia(c1, c2, 1.0, 1.6, 0.0, 0.8), 10, raio * 1.7, 0.26 * esc, 0.5, 0.0)
			var halo := _anel(r, raio * 1.6, c2, Color.WHITE, 0.45, 0.0, &"anel")
			halo.rotation.x = PI / 2.0
			P.particulas(r, r.global_position, {"quantidade": 24, "cor": Color(1, 1, 1, 0.95), "cor_fim": c2,
				"malha": &"bolha", "tamanho": 0.16, "vida": 1.0, "vel_min": 1.5, "vel_max": 4.0,
				"gravidade": Vector3(0, 2.0, 0), "amortecer": 1.5})
			gasto = 24
		&"eco":
			var concha := P.malha_em(r, P.malha(&"concha"), P.mat_solido(c1, 0.35), Vector3(0, 0.05, 0),
				Vector3.ONE * 1.4 * esc, Basis(Vector3.UP, 0.4))
			var tw := concha.create_tween()
			tw.tween_interval(0.8)
			tw.tween_property(concha, "scale", Vector3.ONE * 0.05, 0.25)
			for i in 3:
				_parede(r, 0.5, raio * (0.75 + i * 0.18), 1.1, c2, Color.WHITE, 0.5, i * 0.16)
			gasto = 0
		&"leque":
			var d: Vector3 = dir if dir.length() > 0.01 else Vector3.FORWARD
			d.y = 0.0
			var giro: float = atan2(-d.x, -d.z)
			var mat := P.mat_energia(c1, c2, 0.9, 1.4, 4.0, 0.0, 0.2)
			var leque := P.malha_em(r, P.malha(&"leque"), mat, d.normalized() * -raio * 0.6 + Vector3(0, 0.3, 0),
				Vector3(raio * 0.4, 1.0, raio * 0.4), Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, 0.35))
			leque.create_tween().tween_property(leque, "scale", Vector3(raio * 1.6, 1.0, raio * 1.6), 0.35) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			P.esmaecer(leque, mat, 0.3, 0.25, 0.9)
			P.particulas(r, r.global_position - d.normalized() * raio * 0.6 + Vector3(0, 0.4, 0), {"quantidade": 55,
				"cor": Color(1, 1, 1, 0.95), "cor_fim": c1, "malha": &"gota", "tamanho": 0.14, "vida": 0.6,
				"vel_min": 8.0, "vel_max": 15.0, "direcao": (d.normalized() + Vector3.UP * 0.3).normalized(),
				"abertura": 38.0, "gravidade": Vector3(0, -14, 0)})
			gasto = 55
		&"corte_agua":
			_corte(r, raio * 1.5, dir, c1, c2, 0.0, 0.3)
			_corte(r, raio * 1.2, dir, c2, Color.WHITE, 0.25, 0.25)
			P.particulas(r, r.global_position, {"quantidade": 40, "cor": c2, "cor_fim": c1, "malha": &"gota",
				"tamanho": 0.13, "vida": 0.6, "vel_min": 5.0, "vel_max": 10.0,
				"direcao": (dir + Vector3.UP * 0.5).normalized() if dir.length() > 0.01 else Vector3.UP,
				"abertura": 60.0, "gravidade": Vector3(0, -16, 0)})
			gasto = 40
		&"gota":
			var coroa_mat := P.mat_energia(c1, c2, 0.9, 1.5)
			var coroa := P.malha_em(r, P.malha(&"coroa"), coroa_mat, Vector3.ZERO, Vector3(0.4, 0.2, 0.4))
			coroa.create_tween().tween_property(coroa, "scale", Vector3(1.2, 1.5, 1.2) * esc, 0.25) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			P.esmaecer(coroa, coroa_mat, 0.25, 0.2)
			for i in 3:
				_anel(r, raio * (0.55 + i * 0.25), c2, c1, 0.5, 0.06, &"anel_fino", i * 0.12)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 26, "cor": c2, "cor_fim": c1,
				"malha": &"gota", "tamanho": 0.13, "vida": 0.7, "vel_min": 4.0, "vel_max": 8.0, "direcao": Vector3.UP,
				"abertura": 35.0, "gravidade": Vector3(0, -18, 0)})
			gasto = 26
		&"espuma":
			# Onda de espuma que quebra no alvo: coroa branca que abre para trás, lençol de água e bolhas.
			var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
			var mat_c := P.mat_energia(Color(1, 1, 1, 0.95), c1, 0.9, 1.4, 0.0, 0.0, 0.25)
			var coroa := P.malha_em(r, P.malha(&"coroa"), mat_c, -d * 0.4, Vector3(0.4, 0.3, 0.4),
				Basis(Quaternion(Vector3.UP, -d)))
			coroa.create_tween().tween_property(coroa, "scale", Vector3(1.5, 1.4, 1.5) * esc, 0.2) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			P.esmaecer(coroa, mat_c, 0.25, 0.18, 0.9)
			var onda := _parede(r, 0.3, raio * 0.8, 0.8, Color(1, 1, 1, 0.9), c1, 0.45, 0.05)
			onda.position.y = chao
			P.particulas(r, r.global_position, {"quantidade": 30, "cor": Color(1, 1, 1, 0.95), "cor_fim": c1,
				"malha": &"bolha", "tamanho": 0.2, "vida": 0.9, "vel_min": 2.0, "vel_max": 6.0,
				"gravidade": Vector3(0, 2.0, 0), "amortecer": 2.0})
			gasto = 30
		&"abissal":
			var mat := P.mat_energia(c1, c2, 0.9, 1.5, 4.0, 0.0, 0.3)
			var col := P.malha_em(r, P.malha(&"coluna"), mat, Vector3.ZERO, Vector3(raio * 0.4, 0.2, raio * 0.4))
			var tw := col.create_tween()
			tw.tween_property(col, "scale", Vector3(raio * 0.45, 4.5 * esc, raio * 0.45), 0.16).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
			tw.tween_property(col, "scale", Vector3(raio * 0.1, 0.2, raio * 0.1), 0.4).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_IN)
			var coroa := P.malha_em(r, P.malha(&"coroa"), P.mat_energia(c2, Color.WHITE, 0.9, 1.4), Vector3.ZERO,
				Vector3(raio * 0.4, 0.4, raio * 0.4))
			coroa.create_tween().tween_property(coroa, "scale", Vector3(raio * 0.9, 1.4, raio * 0.9), 0.3)
			P.particulas(r, r.global_position + Vector3(0, 1.0, 0), {"quantidade": 40, "cor": c2, "cor_fim": c1,
				"malha": &"gota", "tamanho": 0.15, "vida": 0.9, "vel_min": 6.0, "vel_max": 11.0, "direcao": Vector3.UP,
				"abertura": 30.0, "gravidade": Vector3(0, -20, 0)})
			gasto = 40
		&"nacar":
			for i in 2:
				var mat := P.mat_energia(c1 if i == 0 else c2, ARCO_IRIS[4 - i * 2], 0.95, 1.5, 6.0)
				var anel := P.malha_em(r, P.malha(&"anel"), mat, Vector3(0, 0.12 + i * 0.5, 0), Vector3(raio * 0.2, 1, raio * 0.2))
				anel.create_tween().tween_property(anel, "scale", Vector3(raio, 1, raio), 0.4).set_delay(i * 0.1) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				anel.create_tween().tween_property(anel, "rotation:y", PI, 0.9)
				P.esmaecer(anel, mat, 0.35, 0.5)
			P.particulas(r, r.global_position, {"quantidade": 40, "cor": Color(1, 1, 1, 0.9), "cor_fim": c2,
				"malha": &"bolha", "tamanho": 0.15, "vida": 1.2, "vel_min": 0.5, "vel_max": 1.5, "direcao": Vector3.UP,
				"gravidade": Vector3(0, 2.5, 0), "forma": "disco", "raio_forma": raio * 0.9})
			gasto = 40
		&"onda_reversa":
			var mat := P.mat_energia(c1, c2, 0.8, 1.35, 3.0, 0.0, 0.25)
			var m := P.malha_em(r, P.malha(&"onda"), mat, Vector3.ZERO, Vector3(raio * 1.05, 0.4, raio * 1.05))
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3(raio * 0.85, 1.8, raio * 0.85), 0.15)
			tw.tween_property(m, "scale", Vector3(0.3, 2.6, 0.3), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			P.esmaecer(m, mat, 0.2, 0.45, 0.8)
			P.particulas(r, r.global_position + Vector3(0, 0.6, 0), {"quantidade": 40, "cor": c2, "cor_fim": c1,
				"malha": &"gota", "tamanho": 0.14, "vida": 0.8, "vel_min": 8.0, "vel_max": 12.0, "direcao": Vector3.UP,
				"abertura": 15.0, "gravidade": Vector3(0, -18, 0)})
			gasto = 40
		# ----- Rocha -----
		&"estilhacos":
			# Basalto que racha: blocos escuros com brilho de lava voando, lascas e poeira.
			_clarao(r, raio * 0.45, c2, c1, 0.18, 0.0)
			_espalhar(r, &"seixo", P.mat_solido(c1, 0.15), 5, raio * 0.8, 0.45 * esc, 0.5, 0.0, -0.6)
			P.particulas(r, r.global_position, {"quantidade": 22, "cor": c1, "cor_fim": c1.darkened(0.3), "malha": &"lasca",
				"tamanho": 0.18 * esc, "vida": 0.8, "vel_min": 4.0, "vel_max": 10.0,
				"gravidade": Vector3(0, -20, 0), "girar": 500.0})
			P.particulas(r, r.global_position, {"quantidade": 12, "cor": Color(1, 0.7, 0.3), "cor_fim": c2,
				"malha": &"brasa", "tamanho": 0.07, "vida": 0.6, "vel_min": 3.0, "vel_max": 7.0,
				"gravidade": Vector3(0, -8, 0)})
			P.particulas(r, r.global_position, {"quantidade": 8, "cor": Color(c2.r, c2.g, c2.b, 0.8), "cor_fim": c2,
				"malha": &"fumaca", "tamanho": 0.35, "vida": 0.7, "vel_min": 0.5, "vel_max": 2.0,
				"gravidade": Vector3(0, 0.5, 0)})
			gasto = 42
		&"placas":
			var n := 7
			for i in n:
				var a: float = TAU * i / n + 0.2
				var pos := Vector3(cos(a), 0, sin(a)) * raio * 0.62
				var base := Basis(Vector3.UP, -a + PI / 2.0) * Basis(Vector3.RIGHT, -0.35)
				_brotar(r, P.malha(&"placa"), P.mat_solido(c1 if i % 2 == 0 else c1.darkened(0.15), 0.1), pos,
					Vector3(1.3, 1.8, 1.0) * esc, base, 0.14, 0.55, 0.3, (i % 3) * 0.03)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 22, "cor": Color(c2.r, c2.g, c2.b, 0.85),
				"cor_fim": c2.lightened(0.3), "malha": &"fumaca", "tamanho": 0.45, "vida": 0.9, "vel_min": 1.0,
				"vel_max": 3.0, "gravidade": Vector3(0, 0.5, 0), "forma": "anel", "raio_forma": raio * 0.62})
			gasto = 22
		&"refracao":
			_clarao(r, raio * 0.45, Color.WHITE, c2, 0.22, 0.0)
			_feixes(r, 6, raio * 2.2, 0.0, ARCO_IRIS, 0.4, 0.0, rng().randf() * TAU)
		&"prisma":
			# Cristal translúcido com contorno: marca o ponto sem esconder quem está dentro.
			var mat_pr := P.mat_energia(c1, c2, 0.62, 1.35, 0.0, 0.0, 0.55)
			mat_pr.next_pass = Efeitos.material_contorno(2.4)
			var pr := _brotar(r, P.malha(&"prisma"), mat_pr, Vector3.ZERO,
				Vector3(raio * 0.3, 3.0 * esc, raio * 0.3), Basis(Vector3.UP, 0.3), 0.16, 0.9, 0.3)
			pr.name = "Prisma"
			_feixes(r, 6, raio * 1.15, 1.4 * esc, ARCO_IRIS, 0.9, 0.12, 0.3)
			P.particulas(r, r.global_position + Vector3(0, 1.0, 0), {"quantidade": 20, "cor": Color(1, 1, 1),
				"cor_fim": c2, "malha": &"cristal", "tamanho": 0.12, "vida": 0.7, "vel_min": 3.0, "vel_max": 7.0,
				"gravidade": Vector3(0, -10, 0), "girar": 400.0})
			gasto = 20
		&"pilar":
			# Pedra translúcida com contorno: o pilar brota em cima do alvo e não pode escondê-lo.
			var mat_pilar := P.mat_energia(c1, c1.lightened(0.35), 0.6, 1.05, 0.0, 0.0, 0.55)
			mat_pilar.next_pass = Efeitos.material_contorno(2.4)
			_brotar(r, P.malha(&"pilar"), mat_pilar, Vector3.ZERO,
				Vector3(raio * 0.3, 4.0 * esc, raio * 0.3), Basis(Vector3.UP, 0.25), 0.13, 0.4, 0.3)
			for i in 5:
				var a: float = TAU * i / 5.0
				_brotar(r, P.malha(&"seixo"), P.mat_solido(c2, 0.05), Vector3(cos(a), 0.2, sin(a)) * raio * 0.62,
					Vector3.ONE * 0.6 * esc, Basis(Vector3.UP, a), 0.1, 0.5, 0.3, 0.05)
			P.particulas(r, r.global_position + Vector3(0, 0.5, 0), {"quantidade": 26, "cor": c1, "cor_fim": c2,
				"malha": &"seixo", "tamanho": 0.17, "vida": 0.9, "vel_min": 6.0, "vel_max": 11.0, "direcao": Vector3.UP,
				"abertura": 40.0, "gravidade": Vector3(0, -22, 0), "girar": 300.0})
			gasto = 26
		&"monolito":
			_clarao(r, raio * 0.6, c2, c1, 0.25, 0.0)
			_anel(r, raio * 2.0, c2, c1, 0.4, -0.9)
			_anel(r, raio * 1.4, c1, c2, 0.5, -0.9, &"anel", 0.12)
			P.particulas(r, r.global_position, {"quantidade": 30, "cor": c1, "cor_fim": c1.darkened(0.3), "malha": &"seixo",
				"tamanho": 0.22, "vida": 0.9, "vel_min": 5.0, "vel_max": 11.0, "direcao": (dir + Vector3.UP).normalized(),
				"abertura": 60.0, "gravidade": Vector3(0, -22, 0), "girar": 300.0})
			P.particulas(r, r.global_position + Vector3(0, -0.6, 0), {"quantidade": 14, "cor": Color(c2.r, c2.g, c2.b, 0.8),
				"cor_fim": c2.lightened(0.3), "malha": &"fumaca", "tamanho": 0.5, "vida": 1.0, "vel_min": 1.0,
				"vel_max": 3.0, "gravidade": Vector3(0, 0.4, 0), "forma": "anel", "raio_forma": 1.0})
			gasto = 44
		&"talho":
			_corte(r, raio * 1.35, dir, c1, c2, -0.45, 0.25, &"meia_lua", true)
			P.particulas(r, r.global_position, {"quantidade": 18, "cor": c1, "cor_fim": c2, "malha": &"seixo",
				"tamanho": 0.15, "vida": 0.7, "vel_min": 4.0, "vel_max": 8.0, "gravidade": Vector3(0, -20, 0),
				"girar": 300.0})
			gasto = 18
		&"muralha":
			# A muralha bate: as placas dos lados tombam em volta do alvo (o meio fica livre, ele continua à vista)
			# e racham, com onda de poeira e pedras.
			var d: Vector3 = _plano(dir)
			var lado: Vector3 = d.cross(Vector3.UP).normalized()
			var giro: float = atan2(-d.x, -d.z)
			_clarao(r, raio * 0.4, c2, c1, 0.2, 0.0)
			for i in [0, 2]:
				var ini: Vector3 = Vector3(0, chao + 0.8 * esc, 0) - d * 0.7 + lado * (i - 1) * 1.05 * esc
				var pl := P.malha_em(r, P.malha(&"placa"), P.mat_solido(c1.darkened(0.08 * i), 0.05), ini,
					Vector3(0.9, 1.5, 0.5) * esc, Basis(Vector3.UP, giro + (i - 1) * 0.3))
				var tw := pl.create_tween()
				tw.set_parallel(true)
				tw.tween_property(pl, "position", ini + d * 0.9 + Vector3(0, -0.5 * esc, 0), 0.22) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(pl, "rotation:x", -1.25, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.chain().tween_interval(0.15)
				tw.chain().tween_property(pl, "scale", Vector3.ONE * 0.05, 0.15)
			var onda := _parede(r, 0.4, raio * 0.9, 0.7, c2, c1, 0.45, 0.12)
			onda.position.y = chao
			P.particulas(r, r.global_position + Vector3(0, chao + 0.3, 0), {"quantidade": 18,
				"cor": Color(c2.r, c2.g, c2.b, 0.85), "cor_fim": c2, "malha": &"fumaca", "tamanho": 0.45, "vida": 0.9,
				"vel_min": 1.0, "vel_max": 3.0, "direcao": (d + Vector3.UP * 0.4).normalized(), "abertura": 70.0,
				"gravidade": Vector3(0, 0.5, 0)})
			P.particulas(r, r.global_position, {"quantidade": 14, "cor": c1, "cor_fim": c1.darkened(0.3), "malha": &"seixo",
				"tamanho": 0.2, "vida": 0.8, "vel_min": 4.0, "vel_max": 8.0, "direcao": (d + Vector3.UP).normalized(),
				"abertura": 50.0, "gravidade": Vector3(0, -20, 0), "girar": 300.0})
			gasto = 32
		&"anel_cristais":
			for i in 8:
				var a: float = TAU * i / 8.0
				_brotar(r, P.malha(&"cristal"), P.mat_solido(c1 if i % 2 == 0 else c2, 0.6),
					Vector3(cos(a), 0.6, sin(a)) * Vector3(raio * 0.8, 1, raio * 0.8), Vector3(1.0, 2.2, 1.0) * esc,
					Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.25), 0.12, 0.4, 0.25, i * 0.02)
			_anel(r, raio, c2, c1, 0.45, 0.1, &"anel_fino")
			gasto = 0
		&"colapso":
			_anel(r, raio, c1, c2, 0.3, 0.05)
			for i in 6:
				var a: float = TAU * i / 6.0 + 0.5
				var pos := Vector3(cos(a), 0.3, sin(a)) * Vector3(raio * 0.55, 1, raio * 0.55)
				var s := P.malha_em(r, P.malha(&"seixo"), P.mat_solido(c1.darkened(0.1 * (i % 3)), 0.05), pos,
					Vector3.ONE * 1.1 * esc, Basis(Vector3.UP, a))
				var tw := s.create_tween()
				tw.tween_property(s, "position:y", 0.9, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(s, "position:y", -1.4, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 24, "cor": Color(c2.r, c2.g, c2.b, 0.85),
				"cor_fim": c2, "malha": &"fumaca", "tamanho": 0.5, "vida": 1.0, "vel_min": 0.5, "vel_max": 2.0,
				"radial": -2.0, "gravidade": Vector3(0, -0.5, 0), "forma": "anel", "raio_forma": raio * 0.8})
			gasto = 24
		&"poco":
			# Poço que se abre: disco escuro, pedras da borda que escorregam para dentro e areia em espiral.
			var mat := P.mat_energia(escuro, c1, 0.9, 1.0, 0.0, 0.0, 0.0)
			var d := P.malha_em(r, P.malha(&"disco"), mat, Vector3(0, 0.07, 0), Vector3(0.2, 1, 0.2))
			var tw := d.create_tween()
			tw.tween_property(d, "scale", Vector3(raio * 0.75, 1, raio * 0.75), 0.25).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.4)
			tw.tween_property(d, "scale", Vector3(0.05, 1, 0.05), 0.3)
			for i in 6:
				var a: float = TAU * i / 6.0 + 0.3
				var ini := Vector3(cos(a), 0.25, sin(a)) * Vector3(raio * 0.85, 1, raio * 0.85)
				var sx := P.malha_em(r, P.malha(&"seixo"), P.mat_solido(c2.darkened(0.15 * (i % 2)), 0.0), ini,
					Vector3.ONE * 0.75 * esc, Basis(Vector3.UP, a))
				var tws := sx.create_tween()
				tws.tween_property(sx, "position", Vector3(cos(a + 1.2), -0.5, sin(a + 1.2)) * Vector3(raio * 0.2, 1,
					raio * 0.2), 0.6).set_delay(0.1 + 0.03 * i).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 36, "cor": c2, "cor_fim": escuro,
				"malha": &"areia", "tamanho": 0.18, "vida": 0.8, "vel_min": 0.2, "vel_max": 0.8, "radial": -9.0,
				"tangencial": 6.0, "gravidade": Vector3(0, -2.0, 0), "forma": "anel", "raio_forma": raio * 0.95})
			gasto = 36
		&"pulso_carvao":
			# Pulso de calor: cúpula vazada (não esconde quem está dentro), carvões em brasa rolando para fora.
			var mat := P.mat_energia(escuro, c1, 0.8, 1.2, 2.0, 0.0, 0.88)
			var s := P.malha_em(r, P.malha(&"cupula"), mat, Vector3.ZERO, Vector3(0.3, 0.2, 0.3))
			s.create_tween().tween_property(s, "scale", Vector3(raio, raio * 0.42, raio), 0.3).set_trans(Tween.TRANS_CUBIC) \
				.set_ease(Tween.EASE_OUT)
			P.esmaecer(s, mat, 0.3, 0.2, 0.8)
			_anel(r, raio * 1.02, c2, c1, 0.4, 0.08)
			_espalhar(r, &"seixo", P.mat_solido(P.escurecer(c1, 0.7), 0.0), 8, raio * 0.85, 0.42 * esc, 0.5, 0.2, 0.0)
			P.particulas(r, r.global_position + Vector3(0, 0.4, 0), {"quantidade": 36, "cor": c2, "cor_fim": c1,
				"malha": &"brasa", "tamanho": 0.12, "vida": 0.7, "vel_min": 5.0, "vel_max": 9.0,
				"gravidade": Vector3(0, -6, 0), "girar": 300.0})
			gasto = 36
		&"martelo":
			_clarao(r, raio * 0.6, c2, c1, 0.25, 0.0)
			_anel(r, raio * 1.15, c1, c2, 0.35, 0.1)
			for i in 6:
				var a: float = TAU * i / 6.0
				_brotar(r, P.malha(&"lasca"), P.mat_solido(c1, 0.1), Vector3(cos(a), 0.3, sin(a)) * Vector3(raio * 0.5, 1, raio * 0.5),
					Vector3.ONE * 1.4 * esc, Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.5), 0.1, 0.35, 0.25)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 22, "cor": c1, "cor_fim": c2,
				"malha": &"seixo", "tamanho": 0.18, "vida": 0.8, "vel_min": 5.0, "vel_max": 10.0, "direcao": Vector3.UP,
				"abertura": 50.0, "gravidade": Vector3(0, -22, 0), "girar": 300.0})
			gasto = 22
		&"meteoro":
			# Meteoro: clarão curto (não cobre o alvo), cratera escura de borda acesa, blocos de rocha em brasa voando
			# e o anel de choque que corre até a borda da área.
			_clarao(r, raio * 0.45, c2, c1, 0.18, 0.2)
			_anel(r, raio * 1.1, c1, c2, 0.45, 0.1)
			var mat_cr := P.mat_energia(escuro, c1, 0.9, 1.1, 0.0, 0.0, 0.0)
			var cratera := P.malha_em(r, P.malha(&"disco"), mat_cr, Vector3(0, 0.06, 0), Vector3(0.2, 1, 0.2))
			cratera.create_tween().tween_property(cratera, "scale", Vector3(raio * 0.55, 1, raio * 0.55), 0.12) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			P.esmaecer(cratera, mat_cr, 0.5, 0.6, 0.9)
			_anel(r, raio * 0.6, Color(1, 0.85, 0.4), c1, 0.25, 0.08, &"anel_fino")
			_espalhar(r, &"seixo", P.mat_solido(P.escurecer(c1, 0.6), 0.3), 6, raio * 0.95, 0.5 * esc, 0.55, 0.4, 0.6)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 18, "cor": escuro, "cor_fim": escuro,
				"malha": &"seixo", "tamanho": 0.22, "vida": 0.9, "vel_min": 6.0, "vel_max": 11.0, "direcao": Vector3.UP,
				"abertura": 55.0, "gravidade": Vector3(0, -22, 0), "girar": 300.0})
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 30, "cor": c2, "cor_fim": c1,
				"malha": &"brasa", "tamanho": 0.13, "vida": 0.8, "vel_min": 4.0, "vel_max": 10.0, "direcao": Vector3.UP,
				"abertura": 75.0, "gravidade": Vector3(0, -10, 0)})
			gasto = 48
		# ----- Areia e Tempestade -----
		&"chuva_seixos":
			var gg := rng()
			for i in 7:
				var a: float = gg.randf() * TAU
				var d: float = sqrt(gg.randf()) * raio * 0.8
				P.particulas(r, r.global_position + Vector3(cos(a) * d, 0.2, sin(a) * d), {"quantidade": 6,
					"cor": Color(c2.r, c2.g, c2.b, 0.85), "cor_fim": c2.lightened(0.3), "malha": &"fumaca",
					"tamanho": 0.5, "vida": 0.9, "vel_min": 0.5, "vel_max": 1.8, "gravidade": Vector3(0, 0.5, 0)})
				var cratera := _anel(r, 1.2, c1, c2, 0.3, 0.06, &"anel_fino")
				cratera.position = Vector3(cos(a) * d, 0.06, sin(a) * d)
			P.particulas(r, r.global_position + Vector3(0, 0.2, 0), {"quantidade": 26, "cor": c1, "cor_fim": c2,
				"malha": &"seixo", "tamanho": 0.28, "vida": 0.7, "vel_min": 3.0, "vel_max": 6.0, "direcao": Vector3.UP,
				"abertura": 70.0, "gravidade": Vector3(0, -20, 0), "forma": "disco", "raio_forma": raio * 0.8,
				"girar": 300.0})
			gasto = 68
		&"redemoinho":
			var mat := P.mat_energia(c1, c2, 0.9, 1.3, 5.0)
			var esp := P.malha_em(r, P.malha(&"espiral"), mat, Vector3(0, 0.12, 0), Vector3(raio, 1, raio))
			var tw := esp.create_tween()
			tw.set_parallel(true)
			tw.tween_property(esp, "rotation:y", -TAU * 2.0, 1.3)
			tw.tween_property(esp, "scale", Vector3(raio * 0.3, 1, raio * 0.3), 1.3).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_IN)
			P.esmaecer(esp, mat, 0.35, 0.95, 0.9)
			var fmat := P.mat_energia(c2, c1, 0.55, 1.2, 4.0, 0.0, 0.3)
			var funil := P.malha_em(r, P.malha(&"funil"), fmat, Vector3.ZERO, Vector3(raio * 0.35, 0.8, raio * 0.35))
			funil.create_tween().tween_property(funil, "rotation:y", -TAU * 3.0, 1.2)
			P.esmaecer(funil, fmat, 0.4, 0.8, 0.55)
			P.particulas(r, r.global_position + Vector3(0, 0.3, 0), {"quantidade": 70, "cor": c2, "cor_fim": c1,
				"malha": &"areia", "tamanho": 0.16, "vida": 1.2, "vel_min": 0.2, "vel_max": 0.5, "radial": -5.0,
				"tangencial": 12.0, "gravidade": Vector3(0, -1.0, 0), "forma": "anel", "raio_forma": raio * 0.95,
				"explosividade": 0.3})
			gasto = 70
		&"rajada":
			var mat := P.mat_energia(Color(1, 1, 1, 0.95), rim, 0.9, 1.3, 4.0)
			var esp := P.malha_em(r, P.malha(&"espiral"), mat, Vector3(0, 0.6, 0), Vector3(0.5, 1, 0.5),
				Basis(Vector3.RIGHT, 0.3))
			var tw := esp.create_tween()
			tw.set_parallel(true)
			tw.tween_property(esp, "rotation:y", TAU, 0.5)
			tw.tween_property(esp, "scale", Vector3(raio * 1.3, 1, raio * 1.3), 0.45).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_OUT)
			P.esmaecer(esp, mat, 0.25, 0.25)
			P.particulas(r, r.global_position, {"quantidade": 26, "cor": Color(1, 1, 1), "cor_fim": c1, "malha": &"fagulha",
				"tamanho": 0.12, "vida": 0.45, "vel_min": 8.0, "vel_max": 13.0, "abertura": 180.0,
				"gravidade": Vector3.ZERO, "tangencial": 10.0})
			# Rasante: anel de vento em pé que passa pelo alvo no rumo do voo e areia varrida do chão.
			var d: Vector3 = _plano(dir)
			var choque := _anel(r, raio * 0.9, Color(1, 1, 1, 0.9), rim, 0.3, 0.0, &"anel_fino")
			choque.quaternion = Quaternion(Vector3.UP, d)
			choque.create_tween().tween_property(choque, "position", d * 1.6, 0.3)
			P.particulas(r, r.global_position + Vector3(0, chao + 0.15, 0), {"quantidade": 14, "cor": c2,
				"cor_fim": Color(c2.r, c2.g, c2.b, 0.0), "malha": &"areia", "tamanho": 0.14, "vida": 0.6, "vel_min": 4.0,
				"vel_max": 8.0, "direcao": (d + Vector3.UP * 0.3).normalized(), "abertura": 35.0,
				"gravidade": Vector3(0, -6, 0)})
			gasto = 40
		&"duna":
			var d: Vector3 = (dir if dir.length() > 0.01 else Vector3.FORWARD).normalized()
			_parede(r, 0.4, raio * 1.0, 1.2, c1, c2, 0.5, 0.0, 2.0)
			P.particulas(r, r.global_position, {"quantidade": 50, "cor": c1, "cor_fim": c2, "malha": &"areia",
				"tamanho": 0.2, "vida": 0.8, "vel_min": 6.0, "vel_max": 12.0, "direcao": (d + Vector3.UP * 0.5).normalized(),
				"abertura": 45.0, "gravidade": Vector3(0, -14, 0)})
			P.particulas(r, r.global_position, {"quantidade": 12, "cor": Color(c2.r, c2.g, c2.b, 0.8), "cor_fim": c1,
				"malha": &"fumaca", "tamanho": 0.5, "vida": 0.9, "vel_min": 1.0, "vel_max": 3.0,
				"gravidade": Vector3(0, 0.4, 0)})
			gasto = 62
		&"poeira":
			# Pisão de areia: onda baixa de areia no chão, jato de areia para a frente e poeira que assenta.
			var d: Vector3 = _plano(dir)
			var onda := _parede(r, 0.3, raio * 0.85, 0.55, c1, c2, 0.45, 0.0, 2.0)
			onda.position.y = chao
			P.particulas(r, r.global_position + Vector3(0, chao + 0.2, 0), {"quantidade": 30, "cor": c1, "cor_fim": c2,
				"malha": &"areia", "tamanho": 0.18, "vida": 0.7, "vel_min": 5.0, "vel_max": 9.0,
				"direcao": (d + Vector3.UP * 0.7).normalized(), "abertura": 40.0, "gravidade": Vector3(0, -12, 0)})
			P.particulas(r, r.global_position + Vector3(0, chao + 0.2, 0), {"quantidade": 12,
				"cor": Color(c1.r, c1.g, c1.b, 0.8), "cor_fim": c2, "malha": &"fumaca", "tamanho": 0.4, "vida": 1.0,
				"vel_min": 0.8, "vel_max": 2.5, "radial": 2.0, "gravidade": Vector3(0, 0.4, 0), "forma": "anel",
				"raio_forma": 0.7})
			gasto = 42
		&"frente_arenosa":
			_parede(r, 0.5, raio * 1.05, 2.2, c1, c2, 0.55, 0.0, 3.0)
			P.particulas(r, r.global_position + Vector3(0, 0.4, 0), {"quantidade": 60, "cor": c1, "cor_fim": c2,
				"malha": &"areia", "tamanho": 0.18, "vida": 0.7, "vel_min": 7.0, "vel_max": 11.0, "direcao": Vector3.UP,
				"abertura": 80.0, "gravidade": Vector3(0, -12, 0), "forma": "anel", "raio_forma": 0.6})
			gasto = 60
		&"corte_cruzado":
			_corte(r, raio * 1.4, dir, c1, Color.WHITE, 0.8, 0.28, &"lamina")
			_corte(r, raio * 1.4, dir, c2, Color.WHITE, -0.8, 0.28, &"lamina")
			_anel(r, raio, c1, c2, 0.4, -0.8, &"anel_fino")
			P.particulas(r, r.global_position, {"quantidade": 24, "cor": Color(1, 1, 1), "cor_fim": c2, "malha": &"cristal",
				"tamanho": 0.13, "vida": 0.7, "vel_min": 3.0, "vel_max": 8.0, "gravidade": Vector3(0, -6, 0),
				"girar": 600.0})
			gasto = 24
		&"miragem_leve":
			# Coluna de miragem: anéis que sobem tremendo, um clarão no meio e brilhos de vidro no ar.
			_anel(r, raio * 1.1, c1, c2, 0.4, 0.1, &"anel_fino")
			for i in 3:
				var a := _anel(r, raio * (0.55 + 0.15 * i), c2 if i % 2 == 0 else c1, c1, 0.5, 0.3 + i * 0.55, &"anel_fino",
					i * 0.06)
				a.create_tween().tween_property(a, "position:y", a.position.y + 1.2, 0.55).set_delay(i * 0.06)
			_clarao(r, raio * 0.45, c1, c2, 0.25, 0.8)
			P.particulas(r, r.global_position + Vector3(0, 0.6, 0), {"quantidade": 16, "cor": Color(1, 1, 1), "cor_fim": c2,
				"malha": &"cristal", "tamanho": 0.1, "vida": 0.8, "vel_min": 0.5, "vel_max": 1.5, "direcao": Vector3.UP,
				"gravidade": Vector3(0, 1.0, 0), "forma": "disco", "raio_forma": raio * 0.7, "girar": 400.0})
			gasto = 16
		&"vendaval":
			var fmat := P.mat_energia(Color(1, 1, 1, 0.9), rim, 0.75, 1.3, 5.0, 0.0, 0.2)
			var funil := P.malha_em(r, P.malha(&"funil"), fmat, Vector3(0, -1.0, 0), Vector3(0.3, 0.5, 0.3))
			var tw := funil.create_tween()
			tw.set_parallel(true)
			tw.tween_property(funil, "scale", Vector3(raio * 0.7, 1.6, raio * 0.7), 0.3).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
			tw.tween_property(funil, "rotation:y", TAU * 3.0, 0.8)
			P.esmaecer(funil, fmat, 0.3, 0.5, 0.75)
			P.particulas(r, r.global_position + Vector3(0, -0.5, 0), {"quantidade": 30, "cor": c2, "cor_fim": c1,
				"malha": &"areia", "tamanho": 0.14, "vida": 0.8, "vel_min": 1.0, "vel_max": 3.0, "radial": 2.0,
				"tangencial": 14.0, "gravidade": Vector3(0, 6.0, 0), "forma": "anel", "raio_forma": 1.0})
			gasto = 30
		&"clarao_solar":
			var mat := P.mat_energia(c1, c2, 1.0, 1.9)
			var estrela := P.malha_em(r, P.malha(&"estrela"), mat, Vector3.ZERO, Vector3.ONE * 0.4)
			_virar_para_camera(estrela)
			var tw := estrela.create_tween()
			tw.set_parallel(true)
			tw.tween_property(estrela, "scale", Vector3.ONE * raio * 1.8, 0.25).set_trans(Tween.TRANS_CUBIC) \
				.set_ease(Tween.EASE_OUT)
			P.esmaecer(estrela, mat, 0.25, 0.15)
			_clarao(r, raio * 0.6, Color(1, 1, 0.9), c1, 0.25, 0.0)
			P.particulas(r, r.global_position, {"quantidade": 20, "cor": Color(1, 1, 0.9), "cor_fim": c1, "malha": &"cristal",
				"tamanho": 0.1, "vida": 0.6, "vel_min": 4.0, "vel_max": 8.0, "gravidade": Vector3.ZERO, "amortecer": 4.0})
			gasto = 20
		&"dardo":
			# Dardo de siroco: corte em X e um redemoinho de areia pequeno girando no alvo.
			_corte(r, raio * 0.9, dir, c1, rim, 0.9, 0.15, &"lamina")
			_corte(r, raio * 0.9, dir, c1, rim, -0.9, 0.15, &"lamina")
			var fmat := P.mat_energia(c2, rim, 0.7, 1.2, 4.0, 0.0, 0.3)
			var funil := P.malha_em(r, P.malha(&"funil"), fmat, Vector3(0, -0.8, 0), Vector3(0.25, 0.4, 0.25))
			var tw := funil.create_tween()
			tw.set_parallel(true)
			tw.tween_property(funil, "scale", Vector3(0.75, 1.0, 0.75) * esc, 0.2).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
			tw.tween_property(funil, "rotation:y", TAU * 3.0, 0.6)
			P.esmaecer(funil, fmat, 0.25, 0.35, 0.7)
			P.particulas(r, r.global_position, {"quantidade": 24, "cor": c2, "cor_fim": c1, "malha": &"areia",
				"tamanho": 0.12, "vida": 0.6, "vel_min": 1.0, "vel_max": 3.0, "tangencial": 12.0,
				"gravidade": Vector3(0, 2.0, 0), "forma": "esfera", "raio_forma": 0.3})
			gasto = 24
		&"agulha":
			# A agulha fica cravada um instante, em brasa, solta cinza e um estalo de fagulhas.
			var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
			var ag := P.malha_em(r, P.malha(&"agulha"), P.mat_solido(c2, 0.5), -d * 0.3, Vector3(0.4, 1.4, 0.4) * esc,
				Basis(Quaternion(Vector3.UP, d)))
			var tw := ag.create_tween()
			tw.tween_interval(0.35)
			tw.tween_property(ag, "scale", Vector3.ONE * 0.01, 0.2)
			_estrela(r, -d * 0.2, raio * 0.45, Color(1, 0.9, 0.5), c1, 0.16)
			P.particulas(r, r.global_position, {"quantidade": 10, "cor": Color(c2.r, c2.g, c2.b, 0.85), "cor_fim": c2,
				"malha": &"fumaca", "tamanho": 0.3, "vida": 0.9, "vel_min": 0.5, "vel_max": 1.6,
				"gravidade": Vector3(0, 1.0, 0)})
			P.particulas(r, r.global_position, {"quantidade": 16, "cor": Color(1, 0.9, 0.5), "cor_fim": c1,
				"malha": &"fagulha", "tamanho": 0.08, "vida": 0.35, "vel_min": 4.0, "vel_max": 9.0,
				"gravidade": Vector3(0, -10, 0)})
			gasto = 26
		&"centelha":
			# Estalo de faísca: estrela laranja, aro de fogo de frente para o tiro e fagulhas em leque.
			var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
			_estrela(r, Vector3.ZERO, raio * 0.6, Color(1, 0.85, 0.45), c1, 0.18)
			var aro := _anel(r, raio * 0.75, c2, c1, 0.3, 0.0, &"anel_fino")
			aro.quaternion = Quaternion(Vector3.UP, d)
			P.particulas(r, r.global_position, {"quantidade": 30, "cor": Color(1, 0.95, 0.6), "cor_fim": c1,
				"malha": &"fagulha", "tamanho": 0.1, "vida": 0.4, "vel_min": 6.0, "vel_max": 12.0, "direcao": d,
				"abertura": 75.0, "gravidade": Vector3(0, -10, 0)})
			gasto = 30
		&"respingo":
			# Jato que estoura: coroa de água para trás e um lençol de água que atravessa o alvo.
			var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
			var coroa_mat := P.mat_energia(c1, c2, 0.9, 1.4, 0.0, 0.0, 0.25)
			var coroa := P.malha_em(r, P.malha(&"coroa"), coroa_mat, Vector3(0, -0.2, 0) - d * 0.2,
				Vector3(0.3, 0.2, 0.3), Basis(Quaternion(Vector3.UP, -d)))
			coroa.create_tween().tween_property(coroa, "scale", Vector3(1.25, 1.1, 1.25) * esc, 0.18)
			P.esmaecer(coroa, coroa_mat, 0.2, 0.15, 0.9)
			var dp: Vector3 = _plano(d)
			var mat_l := P.mat_energia(c2, c1, 0.85, 1.4, 4.0, 0.0, 0.25)
			var lencol := P.malha_em(r, P.malha(&"leque"), mat_l, Vector3(0, -0.3, 0), Vector3(0.3, 1.0, 0.3),
				Basis(Vector3.UP, atan2(-dp.x, -dp.z)) * Basis(Vector3.RIGHT, 0.3))
			lencol.create_tween().tween_property(lencol, "scale", Vector3(raio * 0.9, 1.0, raio * 0.9), 0.22) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			P.esmaecer(lencol, mat_l, 0.2, 0.15, 0.85)
			P.particulas(r, r.global_position, {"quantidade": 26, "cor": c2, "cor_fim": c1, "malha": &"gota",
				"tamanho": 0.12, "vida": 0.55, "vel_min": 4.0, "vel_max": 9.0, "direcao": (d + Vector3.UP * 0.3).normalized(),
				"abertura": 45.0, "gravidade": Vector3(0, -16, 0)})
			gasto = 26
		&"vidro":
			# Vidro estilhaçado: brilho branco, cacos grandes com contorno voando para fora e pó de cristal.
			_estrela(r, Vector3.ZERO, raio * 0.6, Color.WHITE, c1, 0.16)
			_espalhar(r, &"cristal", P.mat_solido(Color(0.86, 0.97, 1.0), 0.6), 8, raio * 0.95, 0.6 * esc, 0.5, 0.0, -0.4)
			P.particulas(r, r.global_position, {"quantidade": 24, "cor": Color(1, 1, 1), "cor_fim": c1, "malha": &"cristal",
				"tamanho": 0.13, "vida": 0.7, "vel_min": 4.0, "vel_max": 9.0, "gravidade": Vector3(0, -16, 0),
				"girar": 600.0})
			gasto = 24
		&"corte_vento":
			# Lâmina de vento em X e fagulhas que giram em volta do corte.
			_corte(r, raio * 1.1, dir, Color(1, 1, 1, 0.95), c1, 0.6, 0.2, &"lamina")
			_corte(r, raio * 0.95, dir, Color(1, 1, 1, 0.95), rim, -0.6, 0.2, &"lamina")
			P.particulas(r, r.global_position, {"quantidade": 16, "cor": Color(1, 1, 1), "cor_fim": c1, "malha": &"fagulha",
				"tamanho": 0.09, "vida": 0.35, "vel_min": 6.0, "vel_max": 10.0, "gravidade": Vector3.ZERO,
				"tangencial": 8.0})
			gasto = 16
		&"fornalha":
			# Boca de fornalha: labareda que atravessa o alvo no rumo da investida e cones de fogo nos pés.
			var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
			_clarao(r, raio * 0.45, c1, c2, 0.22, 0.0)
			var mat_j := P.mat_energia(c1, c2, 0.9, 1.6, 3.0, 0.3, 0.3)
			var jato := P.malha_em(r, P.malha(&"cometa"), mat_j, d * 0.2, Vector3(0.4, 0.6, 0.4) * esc,
				Basis(Quaternion(Vector3.UP, -d)))
			jato.create_tween().tween_property(jato, "scale", Vector3(1.0, 2.4, 1.0) * esc, 0.14) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			P.esmaecer(jato, mat_j, 0.22, 0.14, 0.9)
			for i in 6:
				var a: float = TAU * i / 6.0
				var cone := P.malha_em(r, P.malha(&"cone"), P.mat_energia(c1, c2, 0.95, 1.7, 0.0, 0.3),
					Vector3(cos(a) * 0.7, chao, sin(a) * 0.7), Vector3(0.4, 0.2, 0.4))
				cone.create_tween().tween_property(cone, "scale", Vector3(0.45, 1.6, 0.45), 0.15)
				cone.create_tween().tween_property(cone, "scale", Vector3(0.05, 0.05, 0.05), 0.25).set_delay(0.25)
			P.particulas(r, r.global_position, {"quantidade": 30, "cor": c2, "cor_fim": c1, "malha": &"brasa",
				"tamanho": 0.13, "vida": 0.7, "vel_min": 4.0, "vel_max": 9.0, "direcao": (d + Vector3.UP).normalized(),
				"abertura": 70.0, "gravidade": Vector3(0, -6, 0)})
			gasto = 30
		&"lasca_cravada":
			# A lasca se crava no chão aos pés do alvo, inclinada no rumo do tiro, e solta lascas e poeira.
			var d: Vector3 = _plano(dir)
			_clarao(r, raio * 0.4, c2, c1, 0.18, 0.0)
			_brotar(r, P.malha(&"lasca"), P.mat_solido(c1, 0.3), Vector3(0, chao + 0.45, 0) + d * 0.3,
				Vector3(1.4, 2.0, 1.4) * esc, Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.RIGHT, -0.45),
				0.06, 0.45, 0.25)
			P.particulas(r, r.global_position, {"quantidade": 22, "cor": c1, "cor_fim": c1.darkened(0.3), "malha": &"lasca",
				"tamanho": 0.16 * esc, "vida": 0.8, "vel_min": 4.0, "vel_max": 9.0, "direcao": (d + Vector3.UP).normalized(),
				"abertura": 70.0, "gravidade": Vector3(0, -20, 0), "girar": 500.0})
			P.particulas(r, r.global_position + Vector3(0, chao + 0.2, 0), {"quantidade": 8,
				"cor": Color(c2.r, c2.g, c2.b, 0.75), "cor_fim": c2, "malha": &"fumaca", "tamanho": 0.4, "vida": 0.8,
				"vel_min": 0.5, "vel_max": 1.8, "gravidade": Vector3(0, 0.4, 0)})
			gasto = 30
		_:
			_clarao(r, raio * 0.8, c1, c2, 0.35)
	return gasto


## Rumo no plano do chão (normalizado; sem rumo, para a frente).
static func _plano(dir: Vector3) -> Vector3:
	var d := Vector3(dir.x, 0.0, dir.z)
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


## Estrela de clarão de frente para a câmera, curta (estalo de faísca, brilho de vidro).
static func _estrela(r: Node3D, pos: Vector3, tam: float, c1: Color, c2: Color, dur: float) -> void:
	var mat := P.mat_energia(c1, c2, 0.85, 1.7, 0.0, 0.0, 0.3)
	var e := P.malha_em(r, P.malha(&"estrela"), mat, pos, Vector3.ONE)
	_virar_para_camera(e)
	e.scale = Vector3.ONE * tam * 0.3
	e.create_tween().tween_property(e, "scale", Vector3.ONE * tam, dur * 0.45).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)
	P.esmaecer(e, mat, dur * 0.6, dur * 0.4, 0.85)


static func _virar_para_camera(m: Node3D) -> void:
	var cam: Camera3D = m.get_viewport().get_camera_3d() if m.get_viewport() else null
	if cam == null:
		return
	var para: Vector3 = cam.global_position - m.global_position
	if para.length() > 0.01:
		m.global_basis = Basis.looking_at(-para.normalized(), Vector3.UP)


# =====================================================================
# Corpo do lutador em investida e salto
# =====================================================================

## Uma vez, quando o lutador começa a se mover (investida ou voo do salto): rastros em fita e a peça presa ao
## corpo (punho, monólito, âncora...). `duracao`: quanto tempo o movimento dura.
static func arrancada(lutador: Node3D, vis: VisualPoder, cor: Color, rumo: Vector3, duracao: float, escala: float) -> void:
	var pai: Node = lutador.get_parent()
	if not _pronto(pai):
		return
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var alt: float = 1.0 * escala
	var larg: float = vis.largura_rastro * escala
	var dur: float = vis.duracao_rastro
	var seguir: float = duracao + 0.05
	AssinaturaElemento.disparo(pai, lutador.global_position, rumo, vis, c1, c2, escala, true)
	_sombra_rastro(vis, pai, lutador, c1, 1.6 * escala, dur * 1.8, seguir)
	match vis.rastro:
		&"nenhum":
			pass
		&"vento":
			for i in 3:
				var f := _fita(vis, pai, lutador, Color(1, 1, 1, 0.95), c1, larg * 0.4, dur)
				f.deslocamento = Vector3(0, alt * (0.5 + i * 0.45), 0)
				f.helice_raio = 0.55 * escala
				f.fase = TAU * i / 3.0
				f.seguir_por = seguir
		&"vendaval":
			for i in 3:
				var f := _fita(vis, pai, lutador, Color(1, 1, 1, 0.95), c2, larg * 0.45, dur)
				f.deslocamento = Vector3(0, alt * (0.3 + i * 0.5), 0)
				f.helice_raio = 1.1 * escala
				f.helice_freq = 4.0
				f.fase = TAU * i / 3.0
				f.seguir_por = seguir
		&"espiral":
			for i in 2:
				var f := _fita(vis, pai, lutador, c1 if i == 0 else c2, Color.WHITE, larg * 0.6, dur)
				f.deslocamento = Vector3(0, alt, 0)
				f.helice_raio = 0.8 * escala
				f.helice_freq = 2.5
				f.fase = PI * i
				f.seguir_por = seguir
		&"chao":
			var f := _fita(vis, pai, lutador, c1, c2, larg, dur)
			f.deslocamento = Vector3(0, 0.08, 0)
			f.plano = RastroFita.Plano.CHAO
			f.seguir_por = seguir
		&"raio":
			var f := _fita(vis, pai, lutador, Color(1, 1, 0.9), c2, larg * 0.35, dur)
			f.deslocamento = Vector3(0, alt, 0)
			f.seguir_por = seguir
			var chao := _fita(vis, pai, lutador, c1, P.escurecer(c1, 0.5), larg * 0.5, dur * 3.0)
			chao.deslocamento = Vector3(0, 0.07, 0)
			chao.plano = RastroFita.Plano.CHAO
			chao.seguir_por = seguir
		_:
			var f := _fita(vis, pai, lutador, c1, c2, larg, dur)
			f.deslocamento = Vector3(0, alt, 0)
			f.seguir_por = seguir
	var s: SeguidorEfeito = null
	match vis.corpo:
		&"punho":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt, -1.1 * escala), rumo)
			P.malha_em(s, P.malha(&"punho"), P.mat_solido(P.escurecer(c1, 0.45), 0.2), Vector3.ZERO, Vector3.ONE * 1.4 * escala)
			P.malha_em(s, P.malha(&"punho"), P.mat_energia(c1, c2, 0.55, 1.8, 3.0), Vector3.ZERO, Vector3.ONE * 1.6 * escala)
		&"monolito":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt * 0.9, -1.2 * escala), rumo)
			P.malha_em(s, P.malha(&"pilar"), P.mat_solido(c1, 0.05), Vector3(0, -alt * 0.9, 0),
				Vector3(0.8, 2.4, 0.8) * escala, Basis(Vector3.UP, 0.5))
		&"muralha":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt * 0.7, -1.0 * escala), rumo)
			for i in 3:
				P.malha_em(s, P.malha(&"placa"), P.mat_solido(c1.darkened(0.08 * i), 0.05),
					Vector3((i - 1) * 0.75 * escala, (1 - absf(i - 1)) * 0.2, 0), Vector3(0.7, 1.5, 0.35) * escala)
		&"ancora":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, -0.4 * escala, 0), rumo)
			P.malha_em(s, P.malha(&"ancora"), P.mat_solido(P.escurecer(c1, 0.35), 0.35), Vector3(0, -1.2, 0) * escala,
				Vector3.ONE * 1.3 * escala, Basis(Vector3.RIGHT, PI))
		&"espuma":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt, -0.7 * escala), rumo)
			P.malha_em(s, P.malha(&"cupula"), P.mat_energia(Color(1, 1, 1, 0.9), c1, 0.75, 1.3, 0.0, 0.0, 0.5),
				Vector3.ZERO, Vector3(1.0, 1.0, 1.0) * escala, Basis(Vector3.RIGHT, -PI / 2.0))
		&"duna":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt * 0.9, 0), rumo)
			P.malha_em(s, P.malha(&"esfera"), P.mat_energia(c1, c2, 0.6, 1.2, 4.0, 0.0, 0.5), Vector3.ZERO,
				Vector3.ONE * 1.5 * escala)
		&"rocha_orbital":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt, 0), Vector3.ZERO)
			s.giro = 12.0
			for i in 3:
				var a: float = TAU * i / 3.0
				P.malha_em(s, P.malha(&"seixo"), P.mat_solido(c1, 0.15), Vector3(cos(a), 0.2 * i, sin(a)) * 1.2 * escala,
					Vector3.ONE * 0.6 * escala)
		&"cometa":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt, 0), rumo)
			P.malha_em(s, P.malha(&"cometa"), P.mat_energia(c1, c2, 0.6, 1.7, 4.0, 0.4, 0.3), Vector3(0, 0, 0.6 * escala),
				Vector3(1.6, 3.2, 1.6) * escala, P.DEITAR)
		&"lamina_agua":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt, -0.6 * escala), rumo)
			P.malha_em(s, P.malha(&"lamina"), P.mat_energia(c2, c1, 0.9, 1.5, 3.0), Vector3.ZERO, Vector3.ONE * 1.6 * escala)
		&"garra":
			s = SeguidorEfeito.criar(pai, lutador, seguir, Vector3(0, alt * 1.1, -0.9 * escala), rumo)
			P.malha_em(s, P.malha(&"garra"), P.mat_energia(c2, c1, 0.9, 1.7), Vector3.ZERO, Vector3.ONE * 1.3 * escala,
				Basis(Vector3.BACK, 1.1))
		&"miragem":
			pass
	if s != null:
		s.scale = Vector3.ONE


## Rastro periódico do corpo (chamado a cada ~0,05 s pelo EstadoAcao): imagens residuais e partículas.
static func rastro_corpo(pai: Node, pos: Vector3, vis: VisualPoder, cor: Color, altura: float, rumo: Vector3) -> void:
	if not _pronto(pai):
		return
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var meio := pos + Vector3(0, altura * 0.5, 0)
	match vis.efeito_corpo:
		&"nenhum":
			pass
		&"chamas", &"brasas":
			Efeitos.fantasma(pai, pos, c1, altura, 0.22)
			P.particulas(pai, meio, {"quantidade": 5, "cor": c2, "cor_fim": c1, "malha": &"brasa", "tamanho": 0.16,
				"vida": 0.45, "vel_min": 1.0, "vel_max": 3.0, "direcao": Vector3.UP, "abertura": 40.0,
				"gravidade": Vector3(0, 3.0, 0), "forma": "esfera", "raio_forma": altura * 0.3})
		&"fumaca":
			P.particulas(pai, meio, {"quantidade": 3, "cor": Color(c1.r, c1.g, c1.b, 0.85), "cor_fim": c1.lightened(0.3),
				"malha": &"fumaca", "tamanho": 0.5 * altura / 1.8, "vida": 0.8, "vel_min": 0.2, "vel_max": 0.8,
				"gravidade": Vector3(0, 0.6, 0), "forma": "esfera", "raio_forma": altura * 0.25})
			P.particulas(pai, meio, {"quantidade": 2, "cor": c2, "cor_fim": c2, "malha": &"brasa", "tamanho": 0.1,
				"vida": 0.4, "vel_min": 0.5, "vel_max": 1.5, "gravidade": Vector3(0, 1.0, 0)})
		&"agua":
			Efeitos.fantasma(pai, pos, c1, altura, 0.2)
			P.particulas(pai, meio, {"quantidade": 4, "cor": c2, "cor_fim": c1, "malha": &"gota", "tamanho": 0.13,
				"vida": 0.5, "vel_min": 1.0, "vel_max": 3.0, "gravidade": Vector3(0, -12, 0), "forma": "esfera",
				"raio_forma": altura * 0.3})
		&"espuma":
			P.particulas(pai, meio, {"quantidade": 4, "cor": Color(1, 1, 1, 0.9), "cor_fim": c1, "malha": &"bolha",
				"tamanho": 0.16, "vida": 0.6, "vel_min": 0.3, "vel_max": 1.0, "gravidade": Vector3(0, 1.5, 0),
				"forma": "esfera", "raio_forma": altura * 0.35})
		&"vento":
			P.particulas(pai, meio, {"quantidade": 3, "cor": Color(1, 1, 1, 0.9), "cor_fim": c1, "malha": &"fagulha",
				"tamanho": 0.1, "vida": 0.3, "vel_min": 2.0, "vel_max": 4.0, "direcao": -rumo if rumo.length() > 0.01 else Vector3.BACK,
				"abertura": 15.0, "gravidade": Vector3.ZERO, "forma": "esfera", "raio_forma": altura * 0.4})
		&"vendaval":
			P.particulas(pai, pos + Vector3(0, 0.2, 0), {"quantidade": 4, "cor": c2, "cor_fim": c1, "malha": &"areia",
				"tamanho": 0.13, "vida": 0.6, "vel_min": 1.0, "vel_max": 2.0, "tangencial": 10.0,
				"gravidade": Vector3(0, 4.0, 0), "forma": "anel", "raio_forma": 0.8})
		&"pedra":
			P.particulas(pai, pos + Vector3(0, 0.2, 0), {"quantidade": 3, "cor": c1, "cor_fim": c2, "malha": &"seixo",
				"tamanho": 0.14, "vida": 0.5, "vel_min": 1.5, "vel_max": 3.0, "direcao": Vector3.UP, "abertura": 50.0,
				"gravidade": Vector3(0, -16, 0), "girar": 300.0})
			P.particulas(pai, pos + Vector3(0, 0.2, 0), {"quantidade": 2, "cor": Color(c2.r, c2.g, c2.b, 0.8),
				"cor_fim": c2, "malha": &"fumaca", "tamanho": 0.35, "vida": 0.6, "vel_min": 0.2, "vel_max": 0.6,
				"gravidade": Vector3(0, 0.5, 0)})
		&"areia":
			P.particulas(pai, pos + Vector3(0, 0.3, 0), {"quantidade": 6, "cor": c1, "cor_fim": c2, "malha": &"areia",
				"tamanho": 0.15, "vida": 0.6, "vel_min": 1.0, "vel_max": 3.0, "direcao": Vector3.UP, "abertura": 70.0,
				"gravidade": Vector3(0, -6.0, 0), "forma": "esfera", "raio_forma": altura * 0.35})
			P.particulas(pai, pos + Vector3(0, 0.3, 0), {"quantidade": 1, "cor": Color(c2.r, c2.g, c2.b, 0.7),
				"cor_fim": c1, "malha": &"fumaca", "tamanho": 0.6, "vida": 0.8, "vel_min": 0.1, "vel_max": 0.4,
				"gravidade": Vector3(0, 0.3, 0)})
		&"raio":
			var mat := P.mat_energia(Color(1, 1, 0.9), c2, 1.0, 2.0)
			var r := P.raiz(pai, meio, 0.15, "Faisca")
			var g := rng()
			var dir := Vector3(g.randf_range(-1, 1), g.randf_range(-0.6, 1), g.randf_range(-1, 1)).normalized()
			P.malha_em(r, P.raio(g, 5, 0.05), mat, Vector3.ZERO, Vector3.ONE * altura * 0.8, Basis(Quaternion(Vector3.UP, dir)))
			P.esmaecer(r, mat, 0.12)
			Efeitos.fantasma(pai, pos, c1, altura, 0.15)
		&"miragem":
			var lado: Vector3 = rumo.cross(Vector3.UP).normalized() if rumo.length() > 0.01 else Vector3.RIGHT
			Efeitos.fantasma(pai, pos + lado * 0.7, c1, altura, 0.3)
			Efeitos.fantasma(pai, pos - lado * 0.7, c2, altura, 0.3)
		&"cristal":
			Efeitos.fantasma(pai, pos, c1, altura, 0.22)
			P.particulas(pai, meio, {"quantidade": 3, "cor": Color(1, 1, 1), "cor_fim": c2, "malha": &"cristal",
				"tamanho": 0.1, "vida": 0.5, "vel_min": 0.5, "vel_max": 1.5, "gravidade": Vector3.ZERO, "girar": 400.0})
		_:
			Efeitos.fantasma(pai, pos, c1, altura, 0.28)


# =====================================================================
# Câmera (só apresentação: Batalha.tremer e Batalha.pausar_impacto)
# =====================================================================

## Batalha acima de `no`, se houver (no mundo não há).
static func batalha_de(no: Node) -> Node:
	var n: Node = no
	while n != null:
		if n.has_method(&"tremer") and n.has_method(&"pausar_impacto"):
			return n
		n = n.get_parent()
	return null


## Soma tremor de câmera na luta (não faz nada fora dela).
static func sacudir(no: Node, intensidade: float) -> void:
	var b := batalha_de(no)
	if b != null and intensidade != 0.0:
		b.call(&"tremer", intensidade)


## Depois de um acerto: aplica os multiplicadores de tremor e de pausa do VisualPoder sobre o que a Batalha já
## fez no sinal `atingido`. `dano` = Energia que o alvo perdeu (0 = não acertou: nada a fazer).
static func apos_acerto(no: Node, vis: VisualPoder, dano: float, ajustes: AjustesCombate) -> void:
	if dano <= 0.0 or ajustes == null:
		return
	var b := batalha_de(no)
	if b == null:
		return
	if vis.mult_tremor != 1.0:
		b.call(&"tremer", dano * ajustes.tremor_por_dano * (vis.mult_tremor - 1.0))
	if vis.mult_pausa > 1.0:
		b.call(&"pausar_impacto", ajustes.hitstop_normal * vis.mult_pausa, ajustes.hitstop_escala)


# =====================================================================
# Mundo (criaturas, ExecutorPoder)
# =====================================================================

## Anúncio da criatura: o poder se forma em volta dela (o telégrafo de chão é o da Criatura).
static func mundo_anuncio(pai: Node, ator: Node3D, poder: PoderDados, duracao: float) -> void:
	if not _pronto(pai) or ator == null or poder == null:
		return
	var vis := VisualPoder.de(poder)
	var cor := _cor_poder(poder)
	var c1: Color = vis.cor1(cor)
	var c2: Color = vis.cor2(cor)
	var r := P.raiz(pai, ator.global_position, maxf(duracao, 0.1), "Anuncio")
	P.particulas(r, ator.global_position + Vector3(0, 1.0, 0), {"quantidade": 24, "cor": c2, "cor_fim": c1,
		"malha": vis.tipo_particula, "tamanho": 0.12, "vida": maxf(duracao, 0.2), "vel_min": 0.5, "vel_max": 1.0,
		"radial": -4.0, "gravidade": Vector3.ZERO, "forma": "esfera", "raio_forma": 1.6, "explosividade": 0.6})
	_anel(r, 1.6, c1, c2, maxf(duracao, 0.1), 0.08, &"anel_fino")


## O poder da criatura acontece: mesmo desenho da luta, sem dano (o executor nunca calcula dano no Marco A).
static func mundo_executar(pai: Node, ator: Node3D, poder: PoderDados, mira: Vector3) -> void:
	if not _pronto(pai) or ator == null or poder == null:
		return
	var vis := VisualPoder.de(poder)
	var cor := _cor_poder(poder)
	var origem: Vector3 = ator.global_position
	var rumo: Vector3 = mira - origem
	rumo.y = 0.0
	if rumo.length() < 0.01:
		rumo = -ator.global_basis.z
	rumo = rumo.normalized()
	match poder.arquetipo:
		"projetil":
			var pv := ProjetilVisual.new()
			pai.add_child(pv)
			pv.global_position = origem + Vector3(0, 1.0, 0) + rumo * 0.8
			var vel: float = poder.velocidade if poder.velocidade > 0.0 else 22.0
			pv.iniciar(vis, cor, poder.tamanho if poder.tamanho > 0.0 else 0.35, rumo, vel,
				maxf(origem.distance_to(mira), 4.0))
		"area":
			var centro: Vector3 = mira if poder.area_lancada() else origem
			impacto(pai, centro, poder.raio(), vis, cor, rumo, centro.y)
		"investida":
			var pv := ProjetilVisual.new()
			pai.add_child(pv)
			pv.global_position = origem + Vector3(0, 0.1, 0)
			pv.iniciar_investida(vis, cor, rumo, maxf(origem.distance_to(mira), 3.0))
		"salto":
			impacto(pai, mira, poder.raio(), vis, cor, rumo, mira.y)
		_:
			impacto(pai, origem, 1.5, vis, cor, rumo, origem.y)


static func _cor_poder(poder: PoderDados) -> Color:
	var el: String = poder.elemento_principal()
	return Regras.cor_elemento(el) if el != "" else Color(1.0, 0.78, 0.2)
