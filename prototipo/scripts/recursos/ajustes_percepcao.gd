class_name AjustesPercepcao
extends Resource
## Percepção e furtividade no mundo (design/gdd/percepcao-e-furtividade.md, Formulas e Core Rules). A Percepção é a
## dona destes valores (A3); a IA de criatura e o Movimento só os citam. Carregado pelo caminho (como o AjustesSom),
## sem entrar no catálogo: AjustesPercepcao.padrao().

const CAMINHO := "res://dados/ajustes/percepcao.tres"

static var _cache: AjustesPercepcao


## Os ajustes do jogo (res://dados/ajustes/percepcao.tres); sem o arquivo, os valores padrão do GDD.
static func padrao() -> AjustesPercepcao:
	if _cache == null:
		_cache = load(CAMINHO) as AjustesPercepcao if ResourceLoader.exists(CAMINHO) else null
		if _cache == null:
			_cache = AjustesPercepcao.new()
	return _cache


@export_group("Medidor (regra 1)")
## Começo da faixa Desconfiada (Calma é abaixo disto).
@export var limiar_desconfiada := 40.0
## Medidor cheio: Alerta.
@export var medidor_max := 100.0
## Valor ao perder o rastro ou passar de distancia_soltar (regra 7) e ao levar impacto_direto dormindo (A5).
@export var medidor_apos_alerta := 60.0
@export var medidor_impacto_dormindo := 60.0

@export_group("Visão (regras 2, 3 e 13; alcance_visao e ganho_visao)")
## Abertura total do cone de visão, à frente da cabeça (graus).
@export_range(60.0, 180.0) var angulo_cone := 120.0
## Alcance de visão de dia, céu limpo (m). Faixa 10–35; padrão 20 (por espécie no futuro; Open Questions).
@export_range(10.0, 35.0) var visao_base := 20.0
## Ganho máximo da visão a distância zero (/s). Faixa 30–120; padrão 60.
@export_range(30.0, 120.0) var taxa_visao := 60.0
## f_auge_visao: a criatura no auge vê mais rápido.
@export_range(1.0, 1.5) var f_auge_visao := 1.25
## f_postura: agachado enche a visão pela metade.
@export_range(0.1, 1.0) var f_postura_agachado := 0.5
## f_periodo (noite; amanhecer e entardecer). 1 no dia ou se o período é favorito da espécie.
@export_range(0.3, 1.0) var f_periodo_noite := 0.6
@export_range(0.3, 1.0) var f_periodo_crepusculo := 0.85
## f_clima da visão (névoa; chuva). 1 nos outros ou se o clima é favorito.
@export_range(0.3, 1.0) var f_clima_nevoa := 0.5
@export_range(0.3, 1.0) var f_clima_chuva_visao := 0.85
## O explorador escondido não é visto além disto (m).
@export var alcance_escondido := 3.0
## Usar um eco ou arremessar algo revela o explorador escondido por este tempo (s).
@export var tempo_revelado := 1.0
## Altura dos olhos da criatura (m, vezes a escala da espécie) e do ponto mirado no explorador (m), para a linha
## de visão.
@export var altura_olhos := 1.1
@export var altura_alvo := 1.0

@export_group("Audição (regra 4; ganho_ruido)")
## Pontos de um evento de ruído a distância zero. Faixa 5–25; padrão 12.
@export_range(5.0, 25.0) var pontos_ruido := 12.0
## f_audicao (chuva; vento). 1 nos outros ou se o clima é favorito.
@export_range(0.3, 1.0) var f_audicao_chuva := 0.6
@export_range(0.3, 1.0) var f_audicao_vento := 0.8
## f_sono: dormindo, o raio efetivo cai pela metade.
@export_range(0.3, 1.0) var f_sono := 0.5

@export_group("Proximidade (regra 5)")
## A esta distância a criatura sente o explorador sem ver nem ouvir (exceto escondido parado).
@export var alcance_proximidade := 1.5

@export_group("Esvaziar e perder o rastro (regras 6 e 7)")
@export_range(5.0, 25.0) var taxa_esvazia := 10.0
@export_range(0.5, 3.0) var espera_esvazia := 1.0
## Fora de vista por isto, o Alerta cai a medidor_apos_alerta (s).
@export var tempo_perder_rastro := 4.0
## Mais longe que isto (m), o Alerta solta na hora.
@export var distancia_soltar := 30.0
## Território (playtest 2026-12-12: "ele persegue você infinitamente"): desconfiada, procurando ou em alerta, a
## criatura que passa desta distância (m) da própria origem desiste, o medidor zera e ela volta para a rotina.
@export var raio_territorio := 35.0
## Depois de desistir, por este tempo (s) ela não percebe o explorador (dá tempo de voltar e de ele fugir).
@export var calma_apos_desistir := 8.0

@export_group("Chamado de alerta (regra 10)")
@export var raio_chamado := 15.0
@export var bonus_chamado := 40.0

@export_group("HUD (UI Requirements)")
## Ícone ?/! visível até esta distância (m).
@export var alcance_icone := 30.0
## Máximo de setas na borda (hud-exploracao.md, Edge Cases: 4).
@export var max_setas := 4
