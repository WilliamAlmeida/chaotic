class_name AjustesTempo
extends Resource
## Tempo e clima do mundo (design/gdd/tempo-e-clima.md). Um .tres por domínio em res://dados/ajustes/ (id = nome do
## arquivo); lido por Dados.ajustes(&"tempo"). Durações do ciclo, período do jogo novo, transição visual e as tabelas
## de luz e céu por período e por clima (a luz por período é dado, não código: Visual/Audio Requirements).

@export_group("Ciclo")
## Duração de cada período (s de exploração). Origem: tempo-e-clima.md, regra 1 (3 / 9 / 3 / 9 min).
@export var duracao_amanhecer := 180.0
@export var duracao_dia := 540.0
@export var duracao_entardecer := 180.0
@export var duracao_noite := 540.0
## Duração usada quando o dado é 0 ou negativo (Edge Cases: 60 s, com aviso).
@export var duracao_minima := 60.0
## Período do jogo novo. Origem: pedido do dono (2026-11-22: "jogo novo começa de dia").
@export var periodo_inicial: StringName = &"dia"

@export_group("Visual")
## Transição de luz, céu, névoa e partículas quando o período ou o clima vira (s). Origem: regra 8 (30 s).
@export var transicao_visual := 30.0
## Fade do descanso no Nó (s, cada metade). Origem: estimativa (curto, só para esconder o salto da luz).
@export var fade_descanso := 0.35

## Por período: rumo (graus em volta de Y) e altura do sol (graus; à noite é a lua), cor e força da luz, tinta do céu (topo, horizonte, chão: cor e quanto puxa),
## luz ambiente (cor, quanto puxa, multiplicador), névoa (cor, quanto puxa, multiplicador) e brilho (glow).
## A noite é escura e azulada, mas o ambiente fica alto o bastante para o chão e as criaturas serem lidos.
@export var visual_periodos: Dictionary = {
	&"amanhecer": {"sol_rumo": -70.0, "sol_altura": 14.0, "luz_cor": Color(1.0, 0.74, 0.56), "luz_forca": 0.85,
		"ceu_topo": Color(0.42, 0.46, 0.72), "ceu_horizonte": Color(1.0, 0.7, 0.55), "ceu_chao": Color(0.2, 0.16, 0.2),
		"puxa_ceu": 0.45, "ambiente_cor": Color(0.85, 0.7, 0.72), "puxa_ambiente": 0.3, "ambiente_forca": 0.85,
		"nevoa_cor": Color(0.95, 0.75, 0.66), "puxa_nevoa": 0.35, "nevoa_forca": 1.15, "glow": 0.6},
	&"dia": {"sol_rumo": 25.0, "sol_altura": 52.0, "luz_cor": Color(1, 1, 1), "luz_forca": 1.0,
		"ceu_topo": Color(1, 1, 1), "ceu_horizonte": Color(1, 1, 1), "ceu_chao": Color(1, 1, 1), "puxa_ceu": 0.0,
		"ambiente_cor": Color(1, 1, 1), "puxa_ambiente": 0.0, "ambiente_forca": 1.0,
		"nevoa_cor": Color(1, 1, 1), "puxa_nevoa": 0.0, "nevoa_forca": 1.0, "glow": 0.55},
	&"entardecer": {"sol_rumo": 115.0, "sol_altura": 11.0, "luz_cor": Color(1.0, 0.6, 0.36), "luz_forca": 0.88,
		"ceu_topo": Color(0.36, 0.3, 0.55), "ceu_horizonte": Color(1.0, 0.52, 0.3), "ceu_chao": Color(0.2, 0.12, 0.14),
		"puxa_ceu": 0.55, "ambiente_cor": Color(0.9, 0.66, 0.62), "puxa_ambiente": 0.35, "ambiente_forca": 0.85,
		"nevoa_cor": Color(0.92, 0.58, 0.45), "puxa_nevoa": 0.4, "nevoa_forca": 1.1, "glow": 0.65},
	&"noite": {"sol_rumo": 200.0, "sol_altura": 38.0, "luz_cor": Color(0.62, 0.72, 1.0), "luz_forca": 0.5,
		"ceu_topo": Color(0.03, 0.05, 0.13), "ceu_horizonte": Color(0.13, 0.18, 0.34), "ceu_chao": Color(0.03, 0.04, 0.08),
		"puxa_ceu": 0.88, "ambiente_cor": Color(0.42, 0.52, 0.85), "puxa_ambiente": 0.65, "ambiente_forca": 1.15,
		"nevoa_cor": Color(0.12, 0.16, 0.3), "puxa_nevoa": 0.75, "nevoa_forca": 0.85, "glow": 1.1},
}

## Por clima: força da luz, quanto o céu fica cinza (e a cor do cinza), névoa (multiplicador da densidade, névoa de
## altura somada e quanto a cor puxa para o cinza) e força das partículas próprias do clima.
@export var visual_climas: Dictionary = {
	&"limpo": {"luz_forca": 1.0, "cinza": 0.0, "nevoa_forca": 1.0, "nevoa_altura": 0.0, "puxa_nevoa": 0.0},
	&"chuva": {"luz_forca": 0.7, "cinza": 0.55, "nevoa_forca": 1.7, "nevoa_altura": 0.0, "puxa_nevoa": 0.45},
	&"nevoa": {"luz_forca": 0.82, "cinza": 0.35, "nevoa_forca": 2.6, "nevoa_altura": 0.1, "puxa_nevoa": 0.5},
	&"vento": {"luz_forca": 1.0, "cinza": 0.1, "nevoa_forca": 1.2, "nevoa_altura": 0.0, "puxa_nevoa": 0.1},
	&"calor": {"luz_forca": 1.12, "cinza": 0.0, "nevoa_forca": 1.25, "nevoa_altura": 0.0, "puxa_nevoa": 0.0},
}
## Cor do céu e da névoa "cinza" dos climas fechados.
@export var cor_cinza := Color(0.6, 0.64, 0.7)


## Duração (s) do período, com o mínimo do Edge Case para valores inválidos.
func duracao(periodo: StringName) -> float:
	var v := 0.0
	match periodo:
		&"amanhecer":
			v = duracao_amanhecer
		&"dia":
			v = duracao_dia
		&"entardecer":
			v = duracao_entardecer
		&"noite":
			v = duracao_noite
	if v <= 0.0:
		push_warning("AjustesTempo: duração de '%s' inválida (%.1f); usando %.0f s." % [periodo, v, duracao_minima])
	return RegrasTempo.duracao_valida(v, duracao_minima)


## Duração do ciclo inteiro (Formulas: duracao_ciclo).
func duracao_ciclo() -> float:
	var t := 0.0
	for p: StringName in RegrasTempo.PERIODOS:
		t += duracao(p)
	return t
