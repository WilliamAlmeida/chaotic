class_name AssinaturaElemento
extends RefCounted
## Camada comum do elemento em todo golpe (frente G3): o que faz um golpe de Brasa parecer fogo, um de Maré parecer
## água, um de Pedra parecer pedra e um de Tempestade parecer tempestade, por cima da peça própria de cada poder.
## - disparo(): clarão e o primeiro sopro do elemento onde o golpe sai (boca do projétil, pés de quem avança/salta).
## - impacto(): forma do elemento no acerto (Brasa: labareda, faíscas, fumaça; Maré: respingo, anel de água, gotas;
##   Pedra: lascas, seixos, poeira; Tempestade: arco elétrico, estalo, anel de vento) e o resto curto que fica.
## - estilo_marca(): a marca do elemento no chão (queimado, molhado, rachaduras, elétrico).
## Só apresentação: barato (até 3 malhas e 3 emissores por acerto, vida < 1,6 s), sem luz dinâmica, gerador
## visual próprio (EfeitoPoder.rng), nunca toca em dano, área nem tempo. O estalo branco da Tempestade segue o
## ajuste "Tremor e flash" (Preferencias.intensidade_efeitos).

const P := preload("res://scripts/efeitos/pecas_efeito.gd")
## Paleta fixa de cada elemento (misturada à cor do poder para manter a identidade dos dois).
const PALETA: Dictionary = {
	&"brasa": {"vivo": Color("#ff7a1a"), "claro": Color("#ffe27a"), "escuro": Color("#3a2c30")},
	&"mare": {"vivo": Color("#3aa8f0"), "claro": Color("#eafcff"), "escuro": Color("#1e4f9a")},
	&"pedra": {"vivo": Color("#a8784a"), "claro": Color("#e2cba6"), "escuro": Color("#4a3422")},
	&"tempestade": {"vivo": Color("#7fe6ff"), "claro": Color("#fffbe0"), "escuro": Color("#2a3a6a")},
}
## Marca no chão de cada elemento (estilo do efeito_chao.gdshader) e quanto ela dura (s).
const MARCA: Dictionary = {&"brasa": &"queimado", &"mare": &"molhado", &"pedra": &"rachaduras", &"tempestade": &"eletrico"}
const DURACAO_MARCA: Dictionary = {&"brasa": 1.4, &"mare": 1.3, &"pedra": 1.5, &"tempestade": 0.9}
## Opacidade máxima da marca do elemento no chão (leve: marca o acerto sem cobrir o chão nem o próximo aviso).
const ALFA_MARCA := 0.6
## Partícula que converge na carga do golpe, por elemento.
const PARTICULA_CARGA: Dictionary = {&"brasa": &"brasa", &"mare": &"gota", &"pedra": &"seixo", &"tempestade": &"fagulha"}
## Teto de partículas da camada do elemento num acerto (fica dentro de VisualPoder.MAX_PARTICULAS).
const MAX_PARTICULAS := 40
## A partir deste raio (m) o fogo da Brasa sobe na borda da área em vez de no meio.
const RAIO_BORDA := 2.5
## Abaixo desta altura (m) o acerto no ar ainda põe peças no chão (anel, poeira, labareda).
const ALTURA_CHAO := 2.5

static var _malhas: Dictionary = {}


## true se `elemento` tem camada (os quatro elementos do jogo).
static func tem(elemento: StringName) -> bool:
	return PALETA.has(elemento)


## Estilo da marca no chão do elemento (&"nenhuma" se não houver).
static func estilo_marca(elemento: StringName) -> StringName:
	return MARCA.get(elemento, &"nenhuma")


## Quanto a marca do elemento dura (s).
static func duracao_marca(elemento: StringName) -> float:
	return DURACAO_MARCA.get(elemento, 0.0)


## Cores da marca do elemento: a cor do elemento (pouco puxada para a do poder) e a borda clara.
static func cores_marca(elemento: StringName, c1: Color, c2: Color) -> Array[Color]:
	if not tem(elemento):
		return [c1, c2]
	return [_cor(elemento, "vivo", c1, 0.25), _cor(elemento, "claro", c2, 0.25)]


## Partícula da carga do golpe (a do elemento; sem elemento, `reserva`).
static func particula_carga(elemento: StringName, reserva: StringName) -> StringName:
	return PARTICULA_CARGA.get(elemento, reserva)


## Intensidade do clarão (ajuste "Tremor e flash"; 1 fora do jogo, em ferramentas sem arquivo de preferências).
static func intensidade_flash() -> float:
	return Preferencias.intensidade_efeitos()


static func _cor(elemento: StringName, chave: String, cor_poder: Color, mistura: float) -> Color:
	var base: Color = (PALETA[elemento] as Dictionary)[chave]
	return base.lerp(Color(cor_poder.r, cor_poder.g, cor_poder.b, 1.0), mistura)


# =====================================================================
# Disparo
# =====================================================================

## Clarão e sopro do elemento onde o golpe sai. `no_chao` = investida ou salto (anel no chão e poeira levantada
## para trás, nos pés); senão, boca do projétil (anel de frente para o rumo e jato curto para a frente).
static func disparo(pai: Node, pos: Vector3, rumo: Vector3, vis: VisualPoder, c1: Color, c2: Color,
		escala := 1.0, no_chao := false) -> void:
	if pai == null or not pai.is_inside_tree() or vis == null or vis.assinatura <= 0.0:
		return
	var el: StringName = vis.elemento
	var dir: Vector3 = rumo.normalized() if rumo.length() > 0.01 else Vector3.FORWARD
	var r := P.raiz(pai, pos, 1.1, "Disparo")
	var k: float = vis.assinatura
	var claro: Color = _cor(el, "claro", c2, 0.3) if tem(el) else c2
	var vivo: Color = _cor(el, "vivo", c1, 0.45) if tem(el) else c1
	# Clarão: miolo claro que abre e some rápido.
	# Miolo bem vazado: o clarão nos pés de quem avança não pode apagar o próprio lutador.
	var mat_f := P.mat_energia(claro, vivo, 0.9, 1.7, 0.0, 0.3, 0.7 if no_chao else 0.35)
	var alt: float = 0.9 * escala if no_chao else 0.0
	var flash := P.malha_em(r, P.malha(&"esfera"), mat_f, Vector3(0, alt, 0), Vector3.ONE * 0.12 * escala)
	flash.create_tween().tween_property(flash, "scale", Vector3.ONE * (0.55 if no_chao else 0.5) * escala, 0.08) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	P.esmaecer(flash, mat_f, 0.12, 0.03, 0.9)
	# Anel: de frente para o rumo (boca) ou deitado nos pés (arrancada).
	var mat_a := P.mat_energia(vivo, claro, 0.9, 1.6)
	var base_a: Basis = Basis.IDENTITY if no_chao else Basis(Quaternion(Vector3.UP, dir))
	var anel := P.malha_em(r, P.malha(&"anel_fino"), mat_a, Vector3(0, 0.08, 0) if no_chao else Vector3.ZERO,
		Vector3.ONE * 0.2 * escala, base_a)
	anel.create_tween().tween_property(anel, "scale", Vector3.ONE * (1.7 if no_chao else 0.85) * escala, 0.2) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	P.esmaecer(anel, mat_a, 0.16, 0.06)
	if not tem(el):
		return
	# Sopro do elemento: para a frente na boca; para trás e para cima nos pés.
	var jato: Vector3 = dir if not no_chao else (-dir + Vector3.UP * 0.9).normalized()
	var origem: Vector3 = pos + (Vector3(0, 0.15, 0) if no_chao else Vector3.ZERO)
	var n: int = maxi(1, roundi(9 * k))
	match el:
		&"brasa":
			P.particulas(r, origem, {"quantidade": n, "cor": claro, "cor_fim": vivo, "malha": &"brasa",
				"tamanho": 0.08 * escala, "vida": 0.45, "vel_min": 3.0, "vel_max": 7.0, "direcao": jato, "abertura": 30.0,
				"gravidade": Vector3(0, 3.0, 0), "girar": 300.0})
			var fumo: Color = _cor(el, "escuro", c1, 0.15)
			P.particulas(r, origem, {"quantidade": maxi(1, roundi(3 * k)), "cor": Color(fumo.r, fumo.g, fumo.b, 0.5),
				"cor_fim": fumo.lightened(0.3), "malha": &"fumaca", "tamanho": 0.22 * escala, "vida": 0.7, "vel_min": 0.6,
				"vel_max": 1.4, "direcao": jato, "abertura": 40.0, "gravidade": Vector3(0, 1.2, 0)})
		&"mare":
			P.particulas(r, origem, {"quantidade": n, "cor": claro, "cor_fim": vivo, "malha": &"gota",
				"tamanho": 0.08 * escala, "vida": 0.5, "vel_min": 4.0, "vel_max": 8.0, "direcao": jato, "abertura": 32.0,
				"gravidade": Vector3(0, -12, 0)})
			# Água de verdade na saída: coroa d'água aberta para a frente (boca) ou onda baixa nos pés.
			var agua: Dictionary = PecasAgua.paleta(c1, c2)
			if no_chao:
				PecasAgua.onda(r, Vector3(0, 0.02, 0), 1.5 * escala, 0.45 * escala, agua, 0.35)
			else:
				PecasAgua.coroa(r, Vector3.ZERO, 0.75 * escala, 0.55 * escala, agua, 0.14, Basis(Quaternion(Vector3.UP, dir)))
		&"pedra":
			var po: Color = _cor(el, "claro", c2, 0.35)
			P.particulas(r, origem, {"quantidade": maxi(1, roundi(5 * k)), "cor": Color(po.r, po.g, po.b, 0.6),
				"cor_fim": po, "malha": &"fumaca", "tamanho": 0.28 * escala, "vida": 0.75, "vel_min": 1.0, "vel_max": 2.5,
				"direcao": jato, "abertura": 60.0, "gravidade": Vector3(0, 0.4, 0), "amortecer": 2.0})
			P.particulas(r, origem, {"quantidade": maxi(1, roundi(4 * k)), "cor": c1, "cor_fim": c1.darkened(0.3),
				"malha": &"seixo", "tamanho": 0.1 * escala, "vida": 0.5, "vel_min": 3.0, "vel_max": 6.0, "direcao": jato,
				"abertura": 40.0, "gravidade": Vector3(0, -18, 0), "girar": 400.0})
		&"tempestade":
			P.particulas(r, origem, {"quantidade": n, "cor": claro, "cor_fim": vivo, "malha": &"fagulha",
				"tamanho": 0.08 * escala, "vida": 0.25, "vel_min": 7.0, "vel_max": 13.0, "direcao": jato, "abertura": 35.0,
				"gravidade": Vector3.ZERO, "amortecer": 6.0})
			_arcos(r, Vector3(0, alt, 0), 0.7 * escala, claro, vivo, 0.14)


# =====================================================================
# Impacto
# =====================================================================

## Forma do elemento no acerto. `r` = raiz do impacto; `raio` = tamanho da peça (o raio do golpe na área);
## `chao` = altura do chão em relação a `r` (0 no chão, -y no ar); `peso` = 1 na área e no salto, menos no
## projétil. Devolve quantas partículas gastou (sempre <= `orcamento`).
static func impacto(r: Node3D, raio: float, vis: VisualPoder, c1: Color, c2: Color, orcamento: int, chao := 0.0,
		peso := 1.0) -> int:
	if r == null or vis == null or not tem(vis.elemento) or vis.assinatura <= 0.0:
		return 0
	var el: StringName = vis.elemento
	var k: float = vis.assinatura * peso
	var teto: int = mini(orcamento, MAX_PARTICULAS)
	if teto <= 0:
		return 0
	var perto: bool = chao > -ALTURA_CHAO
	var no_chao := Vector3(0, chao, 0)
	var g := EfeitoPoder.rng()
	var gasto := 0
	var claro: Color = _cor(el, "claro", c2, 0.3)
	var vivo: Color = _cor(el, "vivo", c1, 0.4)
	var escuro: Color = _cor(el, "escuro", c1, 0.15)
	match el:
		&"brasa":
			# Labareda: línguas de fogo que sobem do chão (ou do ponto, no ar), amarelas no pé e vermelhas na ponta.
			# Na área grande o fogo sobe na borda (desenha o alcance do golpe e não tapa quem está no meio).
			var base_y: Vector3 = (no_chao + Vector3(0, 0.2, 0)) if perto else Vector3(0, -0.3, 0)
			var na_borda: bool = perto and raio >= RAIO_BORDA
			gasto += _emitir(r, base_y, teto - gasto, roundi(12 * k), {"cor": Color("#ffc83a"),
				"cor_fim": Color("#ff3a0a").lerp(c1, 0.2), "malha": &"chama",
				"tamanho": clampf(raio * 0.13, 0.22, 0.55), "vida": 0.42, "vel_min": 2.5, "vel_max": 5.0,
				"direcao": Vector3.UP, "abertura": 18.0, "gravidade": Vector3(0, 4.0, 0), "alinhar": true,
				"explosividade": 0.85, "forma": "anel" if na_borda else "disco",
				"raio_forma": raio * (0.85 if na_borda else 0.45)})
			gasto += _emitir(r, Vector3.ZERO, teto - gasto, roundi(14 * k), {"cor": claro, "cor_fim": vivo,
				"malha": &"fagulha", "tamanho": 0.09, "vida": 0.45, "vel_min": 6.0, "vel_max": 12.0, "direcao": Vector3.UP,
				"abertura": 70.0, "gravidade": Vector3(0, -14, 0)})
			# Fumaça escura que sobe devagar (o resto do fogo) e brasas soltas no ar.
			gasto += _emitir(r, (no_chao if perto else Vector3.ZERO) + Vector3(0, 0.3, 0), teto - gasto, roundi(6 * k),
				{"cor": Color(escuro.r, escuro.g, escuro.b, 0.5), "cor_fim": escuro.lightened(0.35), "malha": &"fumaca",
				"tamanho": clampf(raio * 0.12, 0.22, 0.5), "vida": 1.2, "vel_min": 0.6, "vel_max": 1.6,
				"direcao": Vector3.UP, "abertura": 45.0, "gravidade": Vector3(0, 1.0, 0), "forma": "disco",
				"raio_forma": raio * 0.35})
			gasto += _emitir(r, Vector3(0, 0.3, 0), teto - gasto, roundi(8 * k), {"cor": claro, "cor_fim": vivo,
				"malha": &"brasa", "tamanho": 0.06, "vida": 1.3, "vel_min": 0.4, "vel_max": 1.2, "direcao": Vector3.UP,
				"abertura": 60.0, "gravidade": Vector3(0, 1.4, 0), "explosividade": 0.25, "forma": "disco",
				"raio_forma": raio * 0.5, "girar": 200.0})
		&"mare":
			# Respingo: coroa de água que abre (no acerto pequeno; na área grande a água sobe na borda e o meio,
			# onde estão os lutadores, fica livre).
			var na_borda: bool = perto and raio >= RAIO_BORDA
			var agua: Dictionary = PecasAgua.paleta(c1, c2)
			if not na_borda:
				# Coroa de água de verdade (fundo, borda rasa, espuma nas pontas). No acerto no ar abre no ponto do
				# golpe (no chão ficaria escondida atrás do alvo).
				var largura: float = maxf(raio * 0.6, 0.95)
				PecasAgua.coroa(r, no_chao if chao > -0.2 else Vector3(0, -0.45, 0), largura,
					clampf(raio * 0.45, 1.0, 1.6) * k, agua, 0.18)
			if perto:
				# Onda d'água que corre pelo chão e uma segunda ondinha atrás.
				PecasAgua.onda(r, no_chao, raio * 1.05, 0.45, agua, 0.45)
				_anel_chao(r, no_chao, raio * 0.7, vivo, claro, 0.4, 0.14)
			gasto += _emitir(r, (no_chao if na_borda else Vector3.ZERO) + Vector3(0, 0.2, 0), teto - gasto, roundi(16 * k),
				{"cor": claro, "cor_fim": vivo, "malha": &"gota", "tamanho": 0.14, "vida": 0.7, "vel_min": 4.5,
				"vel_max": 9.0, "direcao": Vector3.UP, "abertura": 25.0 if na_borda else 55.0,
				"gravidade": Vector3(0, -16, 0), "forma": "anel" if na_borda else "ponto", "raio_forma": raio * 0.9})
			# Resto: pingos que caem depois do respingo.
			gasto += _emitir(r, Vector3(0, 1.2, 0), teto - gasto, roundi(7 * k), {"cor": claro, "cor_fim": vivo,
				"malha": &"gota", "tamanho": 0.06, "vida": 0.8, "vel_min": 0.0, "vel_max": 0.4, "direcao": Vector3.DOWN,
				"gravidade": Vector3(0, -9, 0), "explosividade": 0.2, "forma": "disco", "raio_forma": raio * 0.45})
		&"pedra":
			var pedra: Color = c1.lerp(vivo, 0.3)
			var po: Color = _cor(el, "claro", c2, 0.35)
			gasto += _emitir(r, Vector3(0, 0.2, 0), teto - gasto, roundi(12 * k), {"cor": pedra,
				"cor_fim": pedra.darkened(0.35), "malha": &"lasca", "tamanho": 0.2, "vida": 0.8, "vel_min": 5.0,
				"vel_max": 10.0, "direcao": Vector3.UP, "abertura": 65.0, "gravidade": Vector3(0, -22, 0), "girar": 500.0})
			if perto:
				# Seixos que pulam do chão na borda e poeira que corre para fora e assenta.
				gasto += _emitir(r, no_chao + Vector3(0, 0.1, 0), teto - gasto, roundi(5 * k), {"cor": pedra.darkened(0.1),
					"cor_fim": pedra, "malha": &"seixo", "tamanho": 0.16, "vida": 0.7, "vel_min": 3.0, "vel_max": 5.5,
					"direcao": Vector3.UP, "abertura": 25.0, "gravidade": Vector3(0, -18, 0), "forma": "anel",
					"raio_forma": raio * (0.8 if raio >= RAIO_BORDA else 0.55), "girar": 300.0})
				if peso >= 1.0:
					# Golpe grande no chão: onda baixa de poeira que corre até a borda da área.
					_onda(r, no_chao, raio, 0.6, Color(po.r, po.g, po.b, 0.85), pedra, 0.5, 2.0)
				gasto += _emitir(r, no_chao + Vector3(0, 0.25, 0), teto - gasto, roundi(9 * k), {"cor": Color(po.r, po.g,
					po.b, 0.7), "cor_fim": po, "malha": &"fumaca", "tamanho": clampf(raio * 0.13, 0.3, 0.6), "vida": 1.4,
					"vel_min": 0.5, "vel_max": 1.5, "radial": 2.5, "gravidade": Vector3(0, 0.2, 0), "amortecer": 1.2,
					"forma": "anel", "raio_forma": raio * 0.5})
			if chao < -0.2:
				# Acerto no ar: nuvem de poeira no ponto do golpe.
				gasto += _emitir(r, Vector3.ZERO, teto - gasto, roundi(6 * k), {"cor": Color(po.r, po.g, po.b, 0.75),
					"cor_fim": po, "malha": &"fumaca", "tamanho": 0.42, "vida": 0.9, "vel_min": 1.0, "vel_max": 2.5,
					"gravidade": Vector3(0, 0.3, 0), "amortecer": 2.5})
		&"tempestade":
			# Arco elétrico que pisca, estalo branco e anel de vento.
			var alt_arco: Vector3 = (no_chao + Vector3(0, 0.6, 0)) if perto and chao > -0.2 else Vector3.ZERO
			_arcos(r, alt_arco, clampf(raio * 1.1, 1.8, 3.2) * sqrt(k), claro, vivo, 0.28)
			_estalo(r, alt_arco, clampf(raio * 0.4, 0.7, 1.6), claro, vivo)
			var mat_v := P.mat_energia(Color(1, 1, 1, 0.9), vivo, 0.85, 1.4, 3.0, 0.0, 0.3)
			var vento := P.malha_em(r, P.malha(&"anel_fino"), mat_v, (no_chao + Vector3(0, 0.35, 0)) if perto else Vector3.ZERO,
				Vector3(raio * 0.25, 1.0, raio * 0.25), Basis.IDENTITY if perto else Basis(Vector3.RIGHT, PI / 2.0))
			var tw := vento.create_tween()
			tw.set_parallel(true)
			tw.tween_property(vento, "scale", Vector3(raio * 1.15, 1.0, raio * 1.15), 0.3).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_OUT)
			tw.tween_property(vento, "rotation:y", vento.rotation.y + 2.5, 0.3)
			P.esmaecer(vento, mat_v, 0.22, 0.1, 0.85)
			if perto and peso >= 1.0:
				# Golpe grande no chão: parede de vento que corre até a borda da área.
				_onda(r, no_chao, raio, 0.9, Color(1, 1, 1, 0.8), vivo, 0.4, 5.0)
			gasto += _emitir(r, Vector3.ZERO, teto - gasto, roundi(12 * k), {"cor": claro, "cor_fim": vivo,
				"malha": &"fagulha", "tamanho": 0.09, "vida": 0.3, "vel_min": 9.0, "vel_max": 15.0,
				"gravidade": Vector3.ZERO, "amortecer": 10.0})
			# Resto: estática que ainda crepita um instante.
			gasto += _emitir(r, alt_arco, teto - gasto, roundi(6 * k), {"cor": claro, "cor_fim": vivo,
				"malha": &"fagulha", "tamanho": 0.06, "vida": 0.5, "vel_min": 1.0, "vel_max": 3.0,
				"gravidade": Vector3.ZERO, "explosividade": 0.0, "forma": "esfera", "raio_forma": clampf(raio * 0.35, 0.4, 1.4)})
	return gasto


## Emissor com no máximo `livre` partículas (nada se não sobrar orçamento). Devolve quantas usou.
static func _emitir(r: Node3D, desloc: Vector3, livre: int, quer: int, o: Dictionary) -> int:
	var n: int = mini(livre, quer)
	if n <= 0:
		return 0
	o["quantidade"] = n
	P.particulas(r, r.global_position + desloc, o)
	return n


## Anel plano que corre pelo chão até `raio` (água).
static func _anel_chao(r: Node3D, pos: Vector3, raio: float, cor: Color, borda: Color, dur: float, atraso: float,
		malha_ := &"anel_fino") -> void:
	var mat := P.mat_energia(cor, borda, 0.85, 1.4)
	var m := P.malha_em(r, P.malha(malha_), mat, pos + Vector3(0, 0.07, 0), Vector3(raio * 0.15, 1.0, raio * 0.15))
	m.create_tween().tween_property(m, "scale", Vector3(raio, 1.0, raio), dur).set_delay(atraso) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	P.esmaecer(m, mat, dur * 0.7, atraso + dur * 0.3, 0.85)


## Parede baixa (malha "onda", miolo vazado) que abre do centro até `raio` e some: marca o alcance da área.
static func _onda(r: Node3D, pos: Vector3, raio: float, altura: float, cor: Color, borda: Color, dur: float,
		faixas: float) -> void:
	var mat := P.mat_energia(cor, borda, 0.85, 1.2, faixas, 0.0, 0.4)
	var m := P.malha_em(r, P.malha(&"onda"), mat, pos, Vector3(raio * 0.2, altura, raio * 0.2))
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(raio, altura * 0.35, raio), dur).set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "rotation:y", 1.2, dur)
	P.esmaecer(m, mat, dur * 0.6, dur * 0.4, 0.85)


## Arcos elétricos (uma malha só com quatro raios) que piscam duas vezes e somem.
static func _arcos(r: Node3D, pos: Vector3, tamanho: float, claro: Color, vivo: Color, dur: float) -> void:
	var g := EfeitoPoder.rng()
	# Miolo branco e borda azul forte (sem contorno: o contorno não esmaece junto e ficaria um rabisco preto).
	var mat := P.mat_energia(claro.lerp(Color.WHITE, 0.4), Color("#1e7cff").lerp(vivo, 0.25), 1.0, 1.7)
	var m := P.malha_em(r, _malha_arcos(g.randi() % 3), mat, pos, Vector3.ONE * tamanho, Basis(Vector3.UP, g.randf() * TAU))
	var tw := m.create_tween()
	tw.tween_interval(0.07)
	tw.tween_callback(func() -> void: m.visible = false)
	tw.tween_interval(0.025)
	tw.tween_callback(func() -> void:
		m.visible = true
		m.rotate_y(0.8))
	P.esmaecer(m, mat, dur * 0.6, dur * 0.4)


## Estalo: estrela branca de frente para a câmera, muito curta. Some com o ajuste "Tremor e flash" em 0.
static func _estalo(r: Node3D, pos: Vector3, tamanho: float, claro: Color, vivo: Color) -> void:
	var forca: float = intensidade_flash()
	if forca <= 0.05:
		return
	var mat := P.mat_energia(claro, vivo, 0.95 * forca, 1.9)
	var m := P.malha_em(r, P.malha(&"estrela"), mat, pos, Vector3.ONE * tamanho * 0.25)
	var cam: Camera3D = m.get_viewport().get_camera_3d() if m.get_viewport() else null
	if cam != null and cam.global_position.distance_to(m.global_position) > 0.01:
		m.global_basis = Basis.looking_at((m.global_position - cam.global_position).normalized(), Vector3.UP) \
			* Basis.from_scale(Vector3.ONE * tamanho * 0.25)
	m.create_tween().tween_property(m, "scale", Vector3.ONE * tamanho, 0.07).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)
	P.esmaecer(m, mat, 0.1, 0.04, 0.95 * forca)


# =====================================================================
# Malhas próprias (tamanho 1, cache)
# =====================================================================

## Variantes fixas do feixe de quatro raios (geradas uma vez pelo gerador visual).
static func _malha_arcos(variante: int) -> Mesh:
	var chave := StringName("arcos_%d" % variante)
	if _malhas.has(chave):
		return _malhas[chave]
	var g := RandomNumberGenerator.new()
	g.seed = 9100 + variante
	var st := SurfaceTool.new()
	for i in 4:
		var a: float = TAU * i / 4.0 + g.randf_range(-0.4, 0.4)
		var dir := Vector3(cos(a), g.randf_range(-0.25, 0.55), sin(a)).normalized()
		var raio := P.raio(g, 6, 0.13)
		st.append_from(raio, 0, Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3.ONE *
			g.randf_range(0.75, 1.1)), Vector3.ZERO))
	var m := st.commit()
	_malhas[chave] = m
	return m
