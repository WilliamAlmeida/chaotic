class_name PosesDuelista
extends RefCounted
## Poses dos rivais (FiguraDuelista), em ângulos de Euler (rad) por osso do ConstrutorDuelista. Convenção dos ossos
## (a mesma do ModeloExplorador): a figura olha para -Z; braço com x > 0 vai para a frente, braço direito com z > 0 abre
## para fora (o esquerdo com z < 0); cotovelo (antebraço) com x > 0 dobra para a frente; tronco e cabeça com x < 0
## inclinam para a frente; canela com x < 0 dobra o joelho; capa com x < 0 se afasta das costas.
## Lógica pura (sem nó): `espera(tipo, t, tique)` e `gesto(tipo, f)` devolvem {osso: Vector3}, mais "quadril_y" (m).

const O := ConstrutorDuelista.Osso


## Pose de espera no tempo `t` (s). `tique` (0..1) é a força do gesto pequeno que se repete de tempos em tempos.
static func espera(tipo: String, t: float, tique: float) -> Dictionary:
	var respiro := sin(t * 2.1)
	var p := {
		O.TRONCO: Vector3(respiro * 0.018, 0, 0),
		O.CABECA: Vector3(0, sin(t * 0.55) * 0.12, 0),
		O.BRACO_ESQ: Vector3(0.05, 0, -0.13 - respiro * 0.015),
		O.ANTEBRACO_ESQ: Vector3(0.25, 0, 0),
		O.BRACO_DIR: Vector3(0.05, 0, 0.13 + respiro * 0.015),
		O.ANTEBRACO_DIR: Vector3(0.25, 0, 0),
		O.PERNA_ESQ: Vector3(0, 0, -0.045),
		O.PERNA_DIR: Vector3(0, 0, 0.045),
		O.CANELA_ESQ: Vector3(-0.04, 0, 0),
		O.CANELA_DIR: Vector3(-0.04, 0, 0),
		O.CAPA: Vector3(-0.07 - 0.04 * sin(t * 1.3), 0, 0.025 * sin(t * 0.9)),
		O.QUADRIL: Vector3.ZERO,
		"quadril_y": 0.0,
	}
	match tipo:
		"animado":
			# Quica na ponta dos pés com a guarda erguida; o tique é um jab de direita.
			var quique := absf(sin(t * 3.2))
			p["quadril_y"] = quique * 0.022 - 0.01
			p[O.TRONCO] = Vector3(-0.05 + respiro * 0.02, sin(t * 1.6) * 0.1, 0)
			p[O.BRACO_ESQ] = Vector3(0.55, -0.35, -0.3)
			p[O.ANTEBRACO_ESQ] = Vector3(1.75, 0, 0)
			p[O.BRACO_DIR] = Vector3(0.45 + 1.0 * tique, 0.35 - 0.25 * tique, 0.3 - 0.15 * tique)
			p[O.ANTEBRACO_DIR] = Vector3(1.85 - 1.7 * tique, 0, 0)
			p[O.CABECA] = Vector3(-0.04, sin(t * 0.8) * 0.15, 0)
			p[O.CANELA_ESQ] = Vector3(-0.12 - quique * 0.06, 0, 0)
			p[O.CANELA_DIR] = Vector3(-0.12 - quique * 0.06, 0, 0)
			p[O.PERNA_ESQ] = Vector3(0.06 + quique * 0.03, 0, -0.08)
			p[O.PERNA_DIR] = Vector3(0.06 + quique * 0.03, 0, 0.08)
		"bracos_cruzados":
			# Braços cruzados, pés bem plantados; o tique é um aceno curto de cabeça.
			p[O.BRACO_ESQ] = Vector3(0.42, -0.75, -0.24)
			p[O.ANTEBRACO_ESQ] = Vector3(2.0, 0, 0)
			p[O.BRACO_DIR] = Vector3(0.36, 0.75, 0.24)
			p[O.ANTEBRACO_DIR] = Vector3(2.05, 0, 0)
			p[O.PERNA_ESQ] = Vector3(0, 0, -0.1)
			p[O.PERNA_DIR] = Vector3(0, 0, 0.1)
			p[O.CABECA] = Vector3(-0.18 * tique, sin(t * 0.45) * 0.1, 0.05)
			p[O.TRONCO] = Vector3(respiro * 0.02, 0, 0)
		"inquieta":
			# Troca o peso de uma perna para a outra e olha em volta; o tique ajeita os óculos.
			var s := sin(t * 1.5)
			p[O.QUADRIL] = Vector3(0, 0, s * 0.07)
			p[O.PERNA_ESQ] = Vector3(0, 0, -0.06 - s * 0.07)
			p[O.PERNA_DIR] = Vector3(0, 0, 0.06 - s * 0.07)
			p[O.TRONCO] = Vector3(respiro * 0.02, 0, -s * 0.05)
			p[O.CABECA] = Vector3(0.05 * tique, sin(t * 0.9) * 0.4, s * 0.04)
			p[O.BRACO_ESQ] = Vector3(0.1, 0, -0.2 + s * 0.04)
			p[O.BRACO_DIR] = Vector3(0.15 + 2.55 * tique, 0.1 * tique, 0.18 + 0.2 * tique)
			p[O.ANTEBRACO_DIR] = Vector3(0.3 + 1.6 * tique, 0, 0)
		"apoiado":
			# Segura o cajado em pé e vigia em volta devagar; o tique ergue e bate o cajado no chão.
			p[O.BRACO_DIR] = Vector3(0.3 + 0.35 * tique, 0, 0.3)
			p[O.ANTEBRACO_DIR] = Vector3(0.85, 0, 0)
			p[O.BRACO_ESQ] = Vector3(0.0, 0, -0.1)
			p[O.CABECA] = Vector3(0.02, sin(t * 0.4) * 0.45, 0)
			p[O.PERNA_ESQ] = Vector3(0.05, 0, -0.06)
		"maos_atras":
			# Mãos para trás, olhos no chão do oponente; o tique ergue o olhar por um instante.
			p[O.BRACO_ESQ] = Vector3(-0.32, -2.6, -0.1)
			p[O.ANTEBRACO_ESQ] = Vector3(1.45, 0, 0)
			p[O.BRACO_DIR] = Vector3(-0.32, 2.6, 0.1)
			p[O.ANTEBRACO_DIR] = Vector3(1.45, 0, 0)
			p[O.CABECA] = Vector3(-0.24 + 0.22 * tique, sin(t * 0.3) * 0.08, 0)
			p[O.TRONCO] = Vector3(0.04 + respiro * 0.015, 0, 0)
		"mao_na_cintura":
			# Mão esquerda na cintura, queixo erguido, capa ao vento; o tique fecha o punho direito.
			p[O.BRACO_ESQ] = Vector3(-0.12, -1.57, -0.75)
			p[O.ANTEBRACO_ESQ] = Vector3(1.7, 0, 0)
			p[O.BRACO_DIR] = Vector3(0.1 + 0.3 * tique, 0, 0.18)
			p[O.ANTEBRACO_DIR] = Vector3(0.3 + 1.0 * tique, 0, 0)
			p[O.CABECA] = Vector3(0.08, sin(t * 0.5) * 0.1, 0)
			p[O.PERNA_ESQ] = Vector3(0, 0, -0.1)
			p[O.PERNA_DIR] = Vector3(0, 0, 0.1)
			p[O.CAPA] = Vector3(-0.14 - 0.07 * sin(t * 1.1), 0, 0.05 * sin(t * 0.7))
	return p


## Pose do gesto ao ser escolhido, com `f` de 0 a 1 ao longo do gesto. Só os ossos que o gesto mexe.
static func gesto(tipo: String, f: float) -> Dictionary:
	var p := {}
	var pulso := sin(PI * clampf(f, 0.0, 1.0))
	match tipo:
		"punho_ao_alto":
			p[O.BRACO_DIR] = Vector3(2.85, 0, 0.3)
			p[O.ANTEBRACO_DIR] = Vector3(0.35, 0, 0)
			p[O.BRACO_ESQ] = Vector3(0.3, 0, -0.35)
			p[O.ANTEBRACO_ESQ] = Vector3(1.2, 0, 0)
			p[O.CABECA] = Vector3(0.18, 0, 0)
			p[O.TRONCO] = Vector3(0.08, 0, 0)
			p["quadril_y"] = 0.07 * absf(sin(TAU * f))
		"soco_na_palma":
			var bate := absf(sin(TAU * 1.5 * f))
			p[O.BRACO_ESQ] = Vector3(1.15, -0.55, -0.1)
			p[O.ANTEBRACO_ESQ] = Vector3(1.0, 0, 0)
			p[O.BRACO_DIR] = Vector3(0.95 + 0.25 * bate, 0.45, 0.1)
			p[O.ANTEBRACO_DIR] = Vector3(1.5 - 0.5 * bate, 0, 0)
			p[O.TRONCO] = Vector3(-0.08, 0.1 * bate, 0)
			p[O.CABECA] = Vector3(-0.05, 0, 0)
		"saudacao":
			var abre := smoothstep(0.55, 0.8, f)
			p[O.BRACO_DIR] = Vector3(1.3 - 0.3 * abre, 0.15, 0.95 + 0.5 * abre)
			p[O.ANTEBRACO_DIR] = Vector3(2.25 - 0.9 * abre, 0, 0)
			p[O.TRONCO] = Vector3(0, -0.15, 0)
			p[O.CABECA] = Vector3(0.05, 0.1, -0.08)
			p[O.QUADRIL] = Vector3(0, 0, 0.06)
		"bastao_ao_chao":
			var ergue := smoothstep(0.0, 0.45, f) * (1.0 - smoothstep(0.5, 0.6, f))
			p[O.BRACO_DIR] = Vector3(0.3 + 0.9 * ergue, 0, 0.3)
			p[O.ANTEBRACO_DIR] = Vector3(0.85 - 0.3 * ergue, 0, 0)
			p[O.CABECA] = Vector3(-0.15 * smoothstep(0.55, 0.65, f), 0, 0)
			p[O.TRONCO] = Vector3(-0.06 * pulso, 0, 0)
		"reverencia":
			p[O.TRONCO] = Vector3(-0.55, 0, 0)
			p[O.CABECA] = Vector3(-0.2, 0, 0)
			p[O.QUADRIL] = Vector3(-0.08, 0, 0)
		"apontar":
			p[O.BRACO_DIR] = Vector3(1.5, 0.2, 0.08)
			p[O.ANTEBRACO_DIR] = Vector3(0.05, 0, 0)
			p[O.CABECA] = Vector3(0.12, -0.08, 0)
			p[O.TRONCO] = Vector3(0.02, 0.2, 0)
			p[O.CAPA] = Vector3(-0.35 - 0.1 * sin(TAU * 2.0 * f), 0, 0.08)
	return p
