class_name ImpactosMare
extends RefCounted
## Impactos próprios dos poderes de água (frente H3), com corpo de água de verdade (PecasAgua): cada um com forma
## própria, para não virarem o mesmo respingo.
## - respingo (Jato Laminar): o jato estoura em bolha, abre em coroa contra o rumo e em dois lençóis para os lados.
## - perola (Pérola Guia): a bolha d'água em volta da pérola estoura; pérolas e gotas voam num aro de frente.
## - gota (Gota Ressonante): coroa alta onde a gota cai e três ondas que ressoam pelo chão.
## - espuma (Aríete de Espuma): vagalhão que quebra por cima do alvo, coroa de espuma e espuma no chão.
## - corte_agua (Corte de Corrente): duas lâminas d'água em X e lençóis arrastados pela correnteza.
## - ancora (Âncora Viva): a âncora crava e levanta duas ondas grandes e uma coroa d'água.
## - abissal (Mergulho Abissal): anel de trombas d'água escuras em volta da queda (o meio fica livre).
## - onda_reversa: a onda corre da borda para dentro e estoura numa coroa no meio.
## - nacar (Círculo de Nácar): ondas cor de nácar, aro furta-cor e bolhas subindo.
## - mare (Maré Baixa): onda larga e baixa que corre para fora, refluxo e seixos.
## - leque (Borrifo em Leque): lençol d'água em leque e borrifo para a frente.
## Devolve as partículas gastas (-1 = nome que não é daqui). Só apresentação; sem aleatoriedade.

const P := preload("res://scripts/efeitos/pecas_efeito.gd")
const A := preload("res://scripts/efeitos/pecas_agua.gd")
const NOMES: Array[StringName] = [&"respingo", &"perola", &"gota", &"espuma", &"corte_agua", &"ancora", &"abissal",
	&"onda_reversa", &"nacar", &"mare", &"leque"]
## Cores do brilho furta-cor do nácar.
const NACAR: Array[Color] = [Color("#ffd6f0"), Color("#bfe9ff"), Color("#fff3c4")]


## true se `nome` é um impacto de água desta peça.
static func tem(nome: StringName) -> bool:
	return NOMES.has(nome)


## Monta o impacto `nome` na raiz `r`. `chao` = altura do chão em relação a `r` (0 no chão, negativa no ar).
static func peca(r: Node3D, nome: StringName, raio: float, c1: Color, c2: Color, dir: Vector3, vis: VisualPoder,
		chao := 0.0) -> int:
	var esc: float = vis.escala
	var cores: Dictionary = A.paleta(c1, c2)
	var d := _plano(dir)
	var lado: Vector3 = d.cross(Vector3.UP).normalized()
	var solo := Vector3(0, chao, 0)
	var perto: bool = chao > -AssinaturaElemento.ALTURA_CHAO
	var gasto := 0
	match nome:
		&"respingo":
			A.bolha(r, Vector3.ZERO, 0.5 * esc, cores, 0.1, 0.6)
			A.coroa(r, -d * 0.15, 0.95 * esc, 0.9 * esc, cores, 0.2, Basis(Quaternion(Vector3.UP, -d)), 0.9, 0.55)
			for s in [-1.0, 1.0]:
				A.lencol(r, Vector3(0, -0.1, 0), lado * s, raio * 0.75, cores, 0.22, 0.55)
			gasto += A.borrifo(r, Vector3.ZERO, 26, cores, 4.0, 9.0, (-d + Vector3.UP * 0.6).normalized(), 70.0, 0.13)
			gasto += A.espuma(r, Vector3.ZERO, 0, 0.5, cores)
			if perto:
				A.onda(r, solo, 1.9 * esc, 0.5, cores, 0.45)
		&"perola":
			var nacar: Dictionary = A.paleta(c2, c1)
			A.bolha(r, Vector3.ZERO, 0.8 * esc, nacar, 0.15, 0.6)
			var cam := LadoCamera.rumo(r, r.global_position)
			var de_frente: Basis = Basis(Quaternion(Vector3.UP, cam)) if cam != Vector3.ZERO \
				else Basis(Vector3.RIGHT, PI / 2.0)
			var aro := A.coroa(r, Vector3.ZERO, 1.9 * esc, 0.6 * esc, nacar, 0.28, de_frente, 0.9, 0.4)
			aro.name = "AroPerola"
			# Pérolas que saem num aro de frente para a câmera e caem.
			var mat_p := P.mat_energia(c1, c2, 1.0, 1.5, 0.0, 0.8)
			for i in 8:
				var a: float = TAU * i / 8.0
				var fora: Vector3 = (de_frente * Vector3(cos(a), 0, sin(a))) * raio * 1.1
				var pe := P.malha_em(r, P.malha(&"esfera"), mat_p, Vector3.ZERO, Vector3.ONE * 0.26 * esc)
				var tw := pe.create_tween()
				tw.set_parallel(true)
				tw.tween_property(pe, "position", fora, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(pe, "scale", Vector3.ONE * 0.02, 0.3).set_delay(0.3)
			gasto += A.borrifo(r, Vector3.ZERO, 22, nacar, 3.0, 6.0, Vector3.UP, 180.0, 0.12)
			gasto += A.espuma(r, Vector3.ZERO, 14, 0.6, nacar, false)
		&"gota":
			A.coroa(r, solo, 1.7 * esc, 1.9 * esc, cores, 0.24, Basis.IDENTITY, 0.92, 0.3)
			for i in 3:
				A.onda(r, solo, raio * (0.55 + i * 0.25), 0.5 - i * 0.1, cores, 0.5, i * 0.16)
			gasto += A.borrifo(r, solo + Vector3(0, 0.3, 0), 28, cores, 5.0, 9.0, Vector3.UP, 30.0, 0.14, "anel", 0.7)
			gasto += A.espuma(r, solo + Vector3(0, 0.1, 0), 10, raio * 0.4, cores)
		&"espuma":
			var branca := {"fundo": cores["fundo"], "raso": cores["raso"].lerp(Color.WHITE, 0.35), "espuma": A.ESPUMA}
			# Vagalhão: crista de água que vem de quem ataca e quebra por cima do alvo, de frente para a câmera.
			A.lencol(r, Vector3(0, 0.2, 0) - d * 0.6, d, raio * 0.95, cores, 0.24, 0.75, 0.9)
			A.coroa(r, solo, 1.6 * esc, 1.6 * esc, branca, 0.24, Basis.IDENTITY, 0.85, 0.55)
			if perto:
				A.onda(r, solo, raio * 0.9, 0.8, branca, 0.5, 0.05)
			gasto += A.espuma(r, Vector3(0, 0.2, 0), 28, 0.9, branca)
			gasto += A.borrifo(r, Vector3(0, 0.4, 0), 20, branca, 3.0, 7.0, (d + Vector3.UP).normalized(), 70.0, 0.12)
		&"corte_agua":
			_lamina(r, raio * 1.5, d, cores, 0.35, 0.3)
			_lamina(r, raio * 1.25, d, cores, -0.45, 0.26)
			for s in [-1.0, 1.0]:
				A.lencol(r, Vector3(0, 0.1, 0), (lado * s + d * 0.4).normalized(), raio * 0.6, cores, 0.25, 0.4)
			gasto += A.borrifo(r, Vector3.ZERO, 34, cores, 5.0, 10.0, (d + Vector3.UP * 0.5).normalized(), 60.0, 0.13)
			if perto:
				A.onda(r, solo, raio * 0.8, 0.45, cores, 0.4)
		&"ancora":
			var ancora := P.malha_em(r, P.malha(&"ancora"), P.mat_solido(P.escurecer(c1, 0.35), 0.35),
				Vector3(0, 4.5, 0), Vector3.ONE * 2.0 * esc, Basis(Vector3.UP, 0.6))
			var tw := ancora.create_tween()
			tw.tween_property(ancora, "position:y", -0.8, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_interval(0.9)
			tw.tween_property(ancora, "position:y", -3.5, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			A.onda(r, solo, raio * 1.05, 1.7, cores, 0.6, 0.08)
			A.onda(r, solo, raio * 0.62, 1.1, cores, 0.5, 0.2)
			A.coroa(r, solo, 1.5 * esc, 2.2 * esc, cores, 0.26, Basis.IDENTITY, 0.92, 0.3)
			gasto += A.borrifo(r, solo + Vector3(0, 0.3, 0), 38, cores, 6.0, 11.0, Vector3.UP, 35.0, 0.15, "anel", 0.9)
			gasto += A.espuma(r, solo + Vector3(0, 0.1, 0), 12, raio * 0.35, cores)
		&"abissal":
			var abismo := {"fundo": P.escurecer(c1, 0.55), "raso": c1.lerp(c2, 0.4), "espuma": cores["espuma"]}
			# Trombas d'água em anel em volta da queda: o meio (onde estão os lutadores) fica livre.
			for i in 6:
				var a: float = TAU * i / 6.0 + 0.3
				A.coluna(r, solo + Vector3(cos(a), 0, sin(a)) * raio * 0.62, 0.42 * esc, 2.8 * esc, abismo, 0.12, 0.12,
					0.32, (i % 3) * 0.04)
			A.coroa(r, solo, 1.2 * esc, 1.1 * esc, abismo, 0.22, Basis.IDENTITY, 0.9, 0.3)
			A.onda(r, solo, raio * 1.0, 0.9, abismo, 0.5, 0.1)
			gasto += A.borrifo(r, solo + Vector3(0, 0.4, 0), 30, abismo, 7.0, 11.0, Vector3.UP, 18.0, 0.15, "anel",
				raio * 0.62)
		&"onda_reversa":
			# A onda nasce na borda e corre para dentro, subindo; no meio estoura numa coroa.
			var mat := A.mat_agua(cores, 0.88, 0.15, 2.2, 0.06, 0.25, raio)
			var m := P.malha_em(r, A.malha(&"crista"), mat, solo, Vector3(raio * 1.05, 0.5, raio * 1.05))
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3(raio * 0.8, 1.6, raio * 0.8), 0.15)
			tw.tween_property(m, "scale", Vector3(0.4, 2.2, 0.4), 0.33).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			P.esmaecer(m, mat, 0.18, 0.42, 0.85)
			gasto += A.borrifo(r, solo + Vector3(0, 0.3, 0), 22, cores, 1.5, 3.0, Vector3.UP, 30.0, 0.13, "anel", raio * 0.9)
			r.create_tween().tween_callback(func() -> void:
				A.coroa(r, solo, 1.3, 1.6, cores, 0.2, Basis.IDENTITY, 0.85, 0.3)
				A.borrifo(r, solo + Vector3(0, 0.5, 0), 22, cores, 8.0, 12.0, Vector3.UP, 15.0, 0.14)).set_delay(0.45)
			gasto += 22
		&"nacar":
			# Nácar: fundo azul e borda rosada (a cor das duas cores do poder, saturadas: o branco fica na espuma).
			var nacar := {"fundo": cores["fundo"], "raso": Color.from_hsv(c1.h, 0.5, 0.8), "espuma": A.ESPUMA}
			A.onda(r, solo, raio, 1.1, nacar, 0.6)
			A.onda(r, solo, raio * 0.7, 0.7, nacar, 0.55, 0.15)
			for i in 2:
				var mat := P.mat_energia(NACAR[i], NACAR[i + 1], 0.9, 1.5, 6.0)
				var anel := P.malha_em(r, P.malha(&"anel_fino"), mat, solo + Vector3(0, 0.15 + i * 0.5, 0),
					Vector3(raio * 0.2, 1, raio * 0.2))
				anel.create_tween().tween_property(anel, "scale", Vector3(raio, 1, raio), 0.4).set_delay(i * 0.1) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				anel.create_tween().tween_property(anel, "rotation:y", PI, 0.9)
				P.esmaecer(anel, mat, 0.35, 0.5)
			gasto += A.espuma(r, solo + Vector3(0, 0.1, 0), 34, raio * 0.85, nacar)
		&"mare":
			A.onda(r, solo, raio * 1.05, 1.5, cores, 0.65)
			A.onda(r, solo, raio * 0.78, 0.8, cores, 0.6, 0.14)
			gasto += A.borrifo(r, solo + Vector3(0, 0.3, 0), 30, cores, 5.0, 8.0, Vector3.UP, 60.0, 0.14, "anel", raio * 0.5)
			P.particulas(r, r.global_position + solo + Vector3(0, 0.2, 0), {"quantidade": 10, "cor": c2,
				"cor_fim": c2.darkened(0.3), "malha": &"seixo", "tamanho": 0.18, "vida": 0.7, "vel_min": 4.0, "vel_max": 7.0,
				"direcao": Vector3.UP, "abertura": 80.0, "gravidade": Vector3(0, -20, 0), "girar": 300.0})
			gasto += 10
			gasto += A.espuma(r, solo + Vector3(0, 0.1, 0), 12, raio * 0.6, cores)
		&"leque":
			var boca: Vector3 = -d * raio * 0.6 + Vector3(0, 0.3, 0)
			A.lencol(r, boca, d, raio * 1.6, cores, 0.35, 0.3, 0.95)
			A.lencol(r, boca + Vector3(0, 0.3, 0), d, raio * 1.2, cores, 0.3, 0.75, 0.8)
			# Onde o leque cai: onda baixa no chão e coroa d'água do lado de quem lança (a ponta do leque fica
			# atrás do alvo e a câmera da luta não a vê).
			A.onda(r, solo, raio * 0.75, 0.6, cores, 0.45, 0.12)
			A.coroa(r, solo - d * raio * 0.25, 1.2, 1.2, cores, 0.24, Basis.IDENTITY, 0.9, 0.3)
			gasto += A.borrifo(r, boca, 45, cores, 8.0, 15.0, (d + Vector3.UP * 0.3).normalized(), 38.0, 0.14)
			gasto += A.espuma(r, solo + Vector3(0, 0.1, 0), 10, raio * 0.5, cores)
		_:
			return -1
	return gasto


static func _plano(dir: Vector3) -> Vector3:
	var d := Vector3(dir.x, 0.0, dir.z)
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


## Lâmina d'água em meia-lua no rumo `d`, inclinada por `rolar`, que abre girando e some.
static func _lamina(r: Node3D, raio: float, d: Vector3, cores: Dictionary, rolar: float, dur: float) -> void:
	var giro: float = atan2(-d.x, -d.z)
	var mat := A.mat_agua(cores, 0.92, 0.55, 3.5, 0.03, 0.1, raio)
	var base := Basis(Vector3.UP, giro + 0.5) * Basis(Vector3.BACK, rolar)
	var m := P.malha_em(r, P.malha(&"lamina"), mat, Vector3.ZERO, Vector3.ONE * raio * 0.5, base)
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * raio, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "rotation:y", giro - 0.5, dur)
	P.esmaecer(m, mat, dur * 0.6, dur * 0.5, 0.92)
