class_name ImpactosGolpe
extends RefCounted
## Impactos refeitos na segunda rodada da frente H3: golpes que, na câmera da luta (atrás do jogador, o alvo a uns
## 9 m no projétil, quem ataca na frente do alvo na investida), mal apareciam. Cada um com a forma do golpe, grande
## o bastante para ler de longe, contorno escuro nas peças sólidas e um resto que fica no ar um instante:
## - lasca_cravada (Lasca Veloz): a lasca crava na frente dos pés do alvo, racha e estilhaça em cacos que voam.
## - corte_vento (Agulha de Siroco): estalo branco, X de vento que fica no ar, aro de vento e espiral de frente.
## - dardo (Dardo de Siroco): o dardo fica cravado e um tornado de areia sobe girando em volta do alvo.
## - garra (Garra Cinzenta): três riscos de brasa enormes, de frente, que ficam no ar e pingam brasa e cinza.
## - muralha (Muralha em Marcha): placas de pedra brotam do chão dos lados e atrás do alvo, com onda de poeira.
## - talho (Talho de Seixo): talho de pedra em pé acima das cabeças e os seixos da órbita voando para fora.
## - poeira (Passo de Duna): dois jatos de areia sobem dos lados do alvo, nuvem e grãos que chovem.
## Devolve as partículas gastas (-1 = nome que não é daqui). Só apresentação; gerador visual próprio.

const P := preload("res://scripts/efeitos/pecas_efeito.gd")
const NOMES: Array[StringName] = [&"lasca_cravada", &"corte_vento", &"dardo", &"garra", &"muralha", &"talho",
	&"poeira"]
## Quanto tempo (s) os riscos da garra e o X do vento ficam no ar antes de sumir.
const FICAR_NO_AR := 0.4


## true se `nome` é um impacto desta peça.
static func tem(nome: StringName) -> bool:
	return NOMES.has(nome)


## Monta o impacto `nome` na raiz `r` (`chao` = altura do chão em relação a `r`).
static func peca(r: Node3D, nome: StringName, raio: float, c1: Color, c2: Color, dir: Vector3, vis: VisualPoder,
		chao := 0.0) -> int:
	var esc: float = vis.escala
	var d := _plano(dir)
	var lado: Vector3 = d.cross(Vector3.UP).normalized()
	var giro: float = atan2(-d.x, -d.z)
	var solo := Vector3(0, chao, 0)
	var escuro: Color = P.escurecer(c1, 0.55)
	var rim: Color = vis.cor_contorno if vis.cor_contorno.a > 0.0 else c1
	var gasto := 0
	match nome:
		&"lasca_cravada":
			# A lasca crava na frente dos pés do alvo (do lado de quem atira), fica, racha e estilhaça.
			var pe: Vector3 = solo + Vector3(0, 0.7 * esc, 0) - d * 0.5
			var base := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, -0.5)
			var lasca := P.malha_em(r, P.malha(&"lasca"), P.mat_solido(c1, 0.25), pe + Vector3(0, 1.2, 0) - d * 1.2,
				Vector3(1.6, 2.4, 1.6) * esc, base)
			var tw := lasca.create_tween()
			tw.tween_property(lasca, "position", pe, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(lasca, "scale", Vector3(1.75, 2.2, 1.75) * esc, 0.05)
			tw.tween_property(lasca, "scale", Vector3(1.6, 2.4, 1.6) * esc, 0.08)
			tw.tween_interval(0.22)
			tw.tween_callback(lasca.hide)
			EfeitoPoder._estrela(r, pe + Vector3(0, 0.3, 0), 1.3 * esc, Color(1, 0.85, 0.55), c1, 0.2)
			# Estilhaça: cacos com contorno saem girando da lasca e caem.
			var mat_c := P.mat_solido(c1.lightened(0.08), 0.2)
			var g := EfeitoPoder.rng()
			for i in 6:
				var a: float = TAU * i / 6.0 + 0.3
				var fora := Vector3(cos(a) * 1.4, 0.0, sin(a) * 1.4) + Vector3(0, g.randf_range(0.6, 1.6), 0)
				var caco := P.malha_em(r, P.malha(&"lasca"), mat_c, pe, Vector3.ONE * 0.7 * esc,
					Basis(Vector3(cos(a), 0.4, sin(a)).normalized(), g.randf() * TAU))
				caco.visible = false
				var tc := caco.create_tween()
				tc.tween_interval(0.36)
				tc.tween_callback(caco.show)
				tc.set_parallel(true)
				tc.tween_property(caco, "position", pe + fora, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tc.tween_property(caco, "rotation", Vector3(a * 3.0, a * 2.0, 4.0), 0.4)
				tc.chain().tween_property(caco, "position:y", chao - 0.2, 0.25).set_trans(Tween.TRANS_QUAD) \
					.set_ease(Tween.EASE_IN)
				tc.tween_property(caco, "scale", Vector3.ONE * 0.05, 0.25)
			EfeitoPoder._parede(r, 0.4, 2.4 * esc, 0.6, c2.lightened(0.3), c1, 0.45, 0.0, 2.0).position.y = chao
			gasto += _emitir(r, pe, 18, {"cor": c1, "cor_fim": c1.darkened(0.3), "malha": &"lasca", "tamanho": 0.16 * esc,
				"vida": 0.8, "vel_min": 4.0, "vel_max": 8.0, "direcao": (-d + Vector3.UP).normalized(), "abertura": 60.0,
				"gravidade": Vector3(0, -20, 0), "girar": 500.0})
			gasto += _emitir(r, solo + Vector3(0, 0.3, 0) - d * 0.5, 10, {"cor": Color(c2.r, c2.g, c2.b, 0.8),
				"cor_fim": c2.lightened(0.3), "malha": &"fumaca", "tamanho": 0.45, "vida": 1.0, "vel_min": 0.6,
				"vel_max": 2.0, "gravidade": Vector3(0, 0.4, 0), "forma": "disco", "raio_forma": 0.8})
		&"corte_vento":
			# Estalo de vento: estrela branca, X que fica no ar, aro de vento de frente e espiral que gira.
			EfeitoPoder._estrela(r, Vector3.ZERO, 1.05 * esc, Color.WHITE, c1, 0.2)
			for s in [-1.0, 1.0]:
				_risco(r, Vector3.ZERO, giro, 0.75 * s, raio * 0.75, Color(1, 1, 1, 0.98), rim, 0.08, FICAR_NO_AR * 0.8)
			var cam := LadoCamera.rumo(r, r.global_position)
			var de_frente: Basis = Basis(Quaternion(Vector3.UP, cam)) if cam != Vector3.ZERO else Basis.IDENTITY
			var aro := EfeitoPoder._anel(r, raio * 0.9, Color(1, 1, 1, 0.95), rim, 0.4, 0.0, &"anel_fino")
			aro.basis = de_frente * aro.basis
			var mat_e := P.mat_energia(Color(1, 1, 1, 0.95), c1, 0.7, 1.3, 4.0)
			mat_e.next_pass = Efeitos.material_contorno(1.6)
			# A espiral gira em volta do eixo que aponta para a câmera (pivô virado de frente).
			var pivo := Node3D.new()
			r.add_child(pivo)
			pivo.basis = de_frente
			var esp := P.malha_em(pivo, P.malha(&"espiral"), mat_e, Vector3.ZERO, Vector3(0.4, 1.0, 0.4))
			var te := esp.create_tween()
			te.set_parallel(true)
			te.tween_property(esp, "scale", Vector3(raio * 0.6, 1.0, raio * 0.6), 0.3).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_OUT)
			te.tween_property(esp, "rotation:y", -6.0, 0.55)
			te.chain().tween_callback(esp.hide)
			P.esmaecer(esp, mat_e, 0.25, 0.25, 0.7)
			gasto += _emitir(r, Vector3.ZERO, 22, {"cor": Color.WHITE, "cor_fim": c1, "malha": &"fagulha", "tamanho": 0.12,
				"vida": 0.45, "vel_min": 6.0, "vel_max": 11.0, "gravidade": Vector3.ZERO, "tangencial": 10.0,
				"amortecer": 4.0})
		&"dardo":
			# O dardo fica cravado e um tornado de areia sobe girando em volta do alvo.
			var dardo := P.malha_em(r, P.malha(&"dardo"), P.mat_solido(c1, 0.5), -d * 0.3, Vector3(0.8, 1.6, 0.8) * esc,
				Basis(Quaternion(Vector3.UP, d)))
			dardo.create_tween().tween_callback(dardo.hide).set_delay(0.55)
			for s in [-1.0, 1.0]:
				_risco(r, Vector3.ZERO, giro, 0.9 * s, raio * 0.55, c1, rim, 0.06, 0.15)
			# Sem contorno: o contorno não esmaece com o material e ficaria um funil preto parado.
			var fmat := P.mat_energia(c2.lightened(0.35), Color(1, 0.95, 0.85), 0.75, 1.15, 5.0, 0.0, 0.45)
			var funil := P.malha_em(r, P.malha(&"funil"), fmat, solo, Vector3(0.3, 0.4, 0.3))
			var tw := funil.create_tween()
			tw.set_parallel(true)
			tw.tween_property(funil, "scale", Vector3(0.95, 1.15, 0.95) * esc, 0.22).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
			tw.tween_property(funil, "rotation:y", TAU * 4.0, 0.9)
			tw.chain().tween_callback(funil.hide)
			P.esmaecer(funil, fmat, 0.3, 0.55, 0.6)
			gasto += _emitir(r, solo + Vector3(0, 0.3, 0), 40, {"cor": c2, "cor_fim": c1, "malha": &"areia",
				"tamanho": 0.16, "vida": 0.9, "vel_min": 1.0, "vel_max": 2.5, "tangencial": 14.0, "radial": 1.5,
				"gravidade": Vector3(0, 4.0, 0), "forma": "anel", "raio_forma": 1.0})
		&"garra":
			# Três riscos de brasa enormes, de frente para quem ataca, que ficam no ar e pingam brasa.
			for i in 3:
				var desloc: Vector3 = -d * 0.4 + lado * (i - 1) * 0.55 * esc + Vector3(0, (1 - absf(i - 1)) * 0.15, 0)
				_risco(r, desloc, giro, 1.05, raio * 0.62, Color("#ff6a14").lerp(c2, 0.3), Color(1, 0.86, 0.4), 0.05 + i * 0.05,
					FICAR_NO_AR, true)
			gasto += _emitir(r, -d * 0.4, 24, {"cor": Color(1, 0.85, 0.45), "cor_fim": c2, "malha": &"brasa",
				"tamanho": 0.1, "vida": 0.8, "vel_min": 0.3, "vel_max": 1.2, "direcao": Vector3.DOWN, "abertura": 30.0,
				"gravidade": Vector3(0, -5, 0), "forma": "esfera", "raio_forma": 1.0, "explosividade": 0.3})
			gasto += _emitir(r, -d * 0.4, 12, {"cor": Color(c1.r, c1.g, c1.b, 0.85), "cor_fim": escuro, "malha": &"fumaca",
				"tamanho": 0.5, "vida": 1.0, "vel_min": 0.6, "vel_max": 1.8, "gravidade": Vector3(0, 0.8, 0),
				"forma": "esfera", "raio_forma": 0.7})
			gasto += _emitir(r, -d * 0.4, 14, {"cor": Color(1, 0.9, 0.5), "cor_fim": c2, "malha": &"fagulha",
				"tamanho": 0.09, "vida": 0.4, "vel_min": 5.0, "vel_max": 10.0, "direcao": -d, "abertura": 70.0,
				"gravidade": Vector3(0, -10, 0)})
		&"muralha":
			# Placas de pedra brotam do chão dos lados e atrás do alvo (o lado da câmera fica livre).
			var mat_a := P.mat_solido(c1, 0.05)
			var mat_b := P.mat_solido(c1.darkened(0.12), 0.05)
			var lugares: Array = [[-1.6, 0.2, 1.8], [1.6, 0.2, 1.8], [-0.9, 1.1, 2.3], [0.9, 1.1, 2.3], [0.0, 1.6, 2.7]]
			for i in lugares.size():
				var l: Array = lugares[i]
				var pos: Vector3 = solo + lado * float(l[0]) * esc + d * float(l[1]) * esc
				var alt: float = float(l[2]) * esc
				var base := Basis(Vector3.UP, giro + float(l[0]) * 0.35) * Basis(Vector3.RIGHT, -0.15 * signf(float(l[1]) - 0.5))
				EfeitoPoder._brotar(r, P.malha(&"placa"), mat_a if i % 2 == 0 else mat_b, pos + Vector3(0, alt * 0.5, 0),
					Vector3(1.1, alt, 1.0) * esc, base, 0.12, 0.45, 0.3, 0.03 * i)
			EfeitoPoder._parede(r, 0.4, raio * 1.2, 0.8, c2, c1, 0.5, 0.05, 2.0).position.y = chao
			gasto += _emitir(r, solo + Vector3(0, 0.4, 0), 20, {"cor": c1, "cor_fim": c1.darkened(0.3), "malha": &"seixo",
				"tamanho": 0.22, "vida": 0.9, "vel_min": 5.0, "vel_max": 9.0, "direcao": Vector3.UP, "abertura": 50.0,
				"gravidade": Vector3(0, -20, 0), "forma": "anel", "raio_forma": 1.6, "girar": 300.0})
			gasto += _emitir(r, solo + Vector3(0, 0.3, 0), 14, {"cor": Color(c2.r, c2.g, c2.b, 0.85), "cor_fim": c2,
				"malha": &"fumaca", "tamanho": 0.5, "vida": 1.0, "vel_min": 1.0, "vel_max": 2.5, "radial": 2.0,
				"gravidade": Vector3(0, 0.5, 0), "forma": "anel", "raio_forma": 1.6})
		&"talho":
			# Talho de pedra em pé, acima das cabeças, e os seixos da órbita voando para fora e caindo.
			var mat_t := P.mat_solido(c1, 0.25)
			var base := Basis(Vector3.UP, giro) * Basis(Vector3.BACK, -0.5) * Basis(Vector3.RIGHT, PI / 2.0)
			var talho := P.malha_em(r, P.malha(&"meia_lua"), mat_t, Vector3(0, 0.3, 0) - d * 0.4,
				Vector3.ONE * raio * 0.3, base)
			var tt := talho.create_tween()
			tt.tween_property(talho, "scale", Vector3.ONE * raio * 0.75, 0.1).set_trans(Tween.TRANS_CUBIC) \
				.set_ease(Tween.EASE_OUT)
			tt.tween_interval(0.25)
			tt.tween_property(talho, "scale", Vector3.ONE * 0.02, 0.18)
			EfeitoPoder._estrela(r, -d * 0.4, 1.2 * esc, Color(1, 0.9, 0.6), c1, 0.18)
			for i in 3:
				var a: float = TAU * i / 3.0 + giro
				var sx := P.malha_em(r, P.malha(&"seixo"), P.mat_solido(c1.darkened(0.1 * i), 0.15), Vector3.ZERO,
					Vector3.ONE * 0.7 * esc)
				var ts := sx.create_tween()
				ts.set_parallel(true)
				ts.tween_property(sx, "position", Vector3(cos(a) * 1.8, 0.8, sin(a) * 1.8), 0.2).set_trans(Tween.TRANS_QUAD) \
					.set_ease(Tween.EASE_OUT)
				ts.chain().tween_property(sx, "position:y", chao + 0.2, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				ts.chain().tween_property(sx, "scale", Vector3.ONE * 0.05, 0.2)
			gasto += _emitir(r, Vector3.ZERO, 18, {"cor": c1, "cor_fim": c2, "malha": &"seixo", "tamanho": 0.15,
				"vida": 0.7, "vel_min": 4.0, "vel_max": 8.0, "gravidade": Vector3(0, -20, 0), "girar": 300.0})
			gasto += _emitir(r, solo + Vector3(0, 0.3, 0), 10, {"cor": Color(c2.r, c2.g, c2.b, 0.8), "cor_fim": c2,
				"malha": &"fumaca", "tamanho": 0.45, "vida": 0.9, "vel_min": 0.8, "vel_max": 2.0, "radial": 2.0,
				"gravidade": Vector3(0, 0.4, 0), "forma": "anel", "raio_forma": 0.8})
		&"poeira":
			# Pisão de areia: dois jatos de areia sobem dos lados do alvo, nuvem baixa e grãos que chovem.
			var mat_j := P.mat_energia(c1.lightened(0.2), c1.lightened(0.5), 0.9, 1.1, 3.0, 0.0, 0.4)
			for s in [-1.0, 1.0]:
				var pe: Vector3 = solo + lado * s * 1.1 * esc
				var jato := P.malha_em(r, P.malha(&"funil"), mat_j, pe, Vector3(0.2, 0.2, 0.2),
					Basis(Vector3.BACK, -0.25 * s))
				var tj := jato.create_tween()
				tj.tween_property(jato, "scale", Vector3(0.45, 1.6, 0.45) * esc, 0.14).set_trans(Tween.TRANS_BACK) \
					.set_ease(Tween.EASE_OUT)
				tj.tween_interval(0.2)
				tj.tween_property(jato, "scale", Vector3(0.05, 0.05, 0.05), 0.3).set_trans(Tween.TRANS_QUAD) \
					.set_ease(Tween.EASE_IN)
				gasto += _emitir(r, pe + Vector3(0, 0.3, 0), 18, {"cor": c1, "cor_fim": c2, "malha": &"areia",
					"tamanho": 0.2, "vida": 0.9, "vel_min": 6.0, "vel_max": 10.0, "direcao": (Vector3.UP + lado * s * 0.3)
					.normalized(), "abertura": 18.0, "gravidade": Vector3(0, -10, 0)})
			EfeitoPoder._parede(r, 0.3, raio * 1.1, 0.7, c1, c2, 0.5, 0.0, 2.0).position.y = chao
			gasto += _emitir(r, solo + Vector3(0, 0.3, 0), 14, {"cor": Color(c1.r, c1.g, c1.b, 0.85), "cor_fim": c2,
				"malha": &"fumaca", "tamanho": 0.55, "vida": 1.1, "vel_min": 0.8, "vel_max": 2.2, "radial": 2.0,
				"gravidade": Vector3(0, 0.4, 0), "forma": "anel", "raio_forma": 1.0})
			gasto += _emitir(r, Vector3(0, 1.4, 0), 16, {"cor": c1, "cor_fim": c2, "malha": &"areia", "tamanho": 0.12,
				"vida": 0.9, "vel_min": 0.2, "vel_max": 1.0, "direcao": Vector3.DOWN, "gravidade": Vector3(0, -6, 0),
				"forma": "disco", "raio_forma": 1.6, "explosividade": 0.4})
		_:
			return -1
	return gasto


static func _plano(dir: Vector3) -> Vector3:
	var d := Vector3(dir.x, 0.0, dir.z)
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


static func _emitir(r: Node3D, desloc: Vector3, n: int, o: Dictionary) -> int:
	o["quantidade"] = n
	P.particulas(r, r.global_position + desloc, o)
	return n


## Risco em pé (lâmina em meia-lua num plano de frente para quem ataca, girado por `rolar`) que abre rápido, fica
## `ficar` s no ar e some. `brasa`: miolo quente e contorno escuro (garra); senão, vento claro.
static func _risco(r: Node3D, pos: Vector3, giro: float, rolar: float, tam: float, cor: Color, borda: Color,
		atraso: float, ficar: float, brasa := false) -> void:
	# Brasa: laranja forte com borda clara (miolo pouco branco, senão o glow lava a cor); vento: branco.
	var mat := P.mat_energia(cor, borda, 0.98, 1.35 if brasa else 1.5, 0.0, 0.12 if brasa else 0.2)
	var base := Basis(Vector3.UP, giro) * Basis(Vector3.BACK, rolar) * Basis(Vector3.RIGHT, PI / 2.0)
	var m := P.malha_em(r, P.malha(&"lamina"), mat, pos, Vector3.ONE * tam * 0.2, base)
	if brasa:
		var contorno := Efeitos.material_contorno(2.0)
		mat.next_pass = contorno
	m.visible = false
	var tw := m.create_tween()
	tw.tween_interval(atraso)
	tw.tween_callback(m.show)
	tw.tween_property(m, "scale", Vector3.ONE * tam, 0.07).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(ficar)
	tw.tween_property(m, "scale", Vector3(tam, tam * 0.1, tam), 0.15)
	tw.tween_callback(m.hide)
	P.esmaecer(m, mat, 0.15, atraso + 0.07 + ficar, 0.98)
