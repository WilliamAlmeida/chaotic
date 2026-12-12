class_name RegrasPercepcao
extends RefCounted
## Regras puras da Percepção e furtividade (design/gdd/percepcao-e-furtividade.md, Formulas e Core Rules 2–5, 8,
## 13). Sem estado e sem cena: o MedidorAlerta, a PercepcaoCriatura e os testes chamam as mesmas funções. Todos os
## números vêm de AjustesPercepcao.

const CALMA: StringName = &"calma"
const DESCONFIADA: StringName = &"desconfiada"
const ALERTA: StringName = &"alerta"
## Sub-estado de Desconfiada depois de perder o rastro (States and Transitions).
const PROCURANDO: StringName = &"procurando"


## Faixa do medidor (regra 1): Calma < 40 ≤ Desconfiada < 100 = Alerta.
static func faixa(medidor: float, aj: AjustesPercepcao) -> StringName:
	if medidor >= aj.medidor_max:
		return ALERTA
	if medidor >= aj.limiar_desconfiada:
		return DESCONFIADA
	return CALMA


## f_periodo: noite 0,6; amanhecer e entardecer 0,85; dia 1. Vale 1 se o período é favorito da espécie (regra 8).
static func f_periodo(periodo: StringName, favorito: bool, aj: AjustesPercepcao) -> float:
	if favorito:
		return 1.0
	match periodo:
		RegrasTempo.NOITE:
			return aj.f_periodo_noite
		RegrasTempo.AMANHECER, RegrasTempo.ENTARDECER:
			return aj.f_periodo_crepusculo
	return 1.0


## f_clima da visão: névoa 0,5; chuva 0,85; outros 1. Vale 1 se o clima é favorito.
static func f_clima_visao(clima: StringName, favorito: bool, aj: AjustesPercepcao) -> float:
	if favorito:
		return 1.0
	match clima:
		&"nevoa":
			return aj.f_clima_nevoa
		&"chuva":
			return aj.f_clima_chuva_visao
	return 1.0


## f_audicao: chuva 0,6; vento 0,8; outros 1. Vale 1 se o clima é favorito.
static func f_audicao(clima: StringName, favorito: bool, aj: AjustesPercepcao) -> float:
	if favorito:
		return 1.0
	match clima:
		&"chuva":
			return aj.f_audicao_chuva
		&"vento":
			return aj.f_audicao_vento
	return 1.0


## alcance_visao = visao_base × f_periodo × f_clima (3 a 35 m).
static func alcance_visao(visao_base: float, periodo: StringName, periodo_favorito: bool, clima: StringName,
		clima_favorito: bool, aj: AjustesPercepcao) -> float:
	return visao_base * f_periodo(periodo, periodo_favorito, aj) * f_clima_visao(clima, clima_favorito, aj)


## true se `para_alvo` (da cabeça ao explorador) está dentro do cone de `angulo_total` graus em torno de `frente`.
## Só o plano do chão conta (a criatura não ignora quem está numa elevação logo à frente).
static func no_cone(frente: Vector3, para_alvo: Vector3, angulo_total: float) -> bool:
	var f := Vector2(frente.x, frente.z)
	var a := Vector2(para_alvo.x, para_alvo.z)
	if a.length() < 0.001:
		return true
	if f.length() < 0.001:
		return false
	return rad_to_deg(absf(f.angle_to(a))) <= angulo_total * 0.5


## Pode ser visto a esta distância? Dentro do alcance e, escondido, só até alcance_escondido (regra 3).
static func visivel(d: float, alcance: float, escondido: bool, aj: AjustesPercepcao) -> bool:
	if d >= alcance:
		return false
	return not escondido or d <= aj.alcance_escondido


## ganho_visao (por s) = taxa × f_auge × (1 − d / alcance) × f_postura; 0 dormindo ou fora do alcance.
static func ganho_visao(d: float, alcance: float, agachado: bool, auge: bool, dormindo: bool,
		aj: AjustesPercepcao, taxa: float = -1.0) -> float:
	if dormindo or alcance <= 0.0 or d >= alcance:
		return 0.0
	var t: float = aj.taxa_visao if taxa < 0.0 else taxa
	var f_auge: float = aj.f_auge_visao if auge else 1.0
	var f_postura: float = aj.f_postura_agachado if agachado else 1.0
	return t * f_auge * (1.0 - maxf(d, 0.0) / alcance) * f_postura


## raio_efetivo = raio_ruido × f_audicao × f_sono.
static func raio_efetivo(raio_ruido: float, clima: StringName, clima_favorito: bool, dormindo: bool,
		aj: AjustesPercepcao) -> float:
	return raio_ruido * f_audicao(clima, clima_favorito, aj) * (aj.f_sono if dormindo else 1.0)


## ganho_ruido (por evento) = pontos × (1 − d / raio_efetivo); 0 se d ≥ raio_efetivo. Não precisa de visão.
static func ganho_ruido(d: float, raio_ef: float, aj: AjustesPercepcao) -> float:
	if raio_ef <= 0.0 or d >= raio_ef:
		return 0.0
	return aj.pontos_ruido * (1.0 - maxf(d, 0.0) / raio_ef)


## Proximidade (regra 5): sente a até alcance_proximidade, exceto o explorador escondido e parado.
static func sente_proximidade(d: float, escondido: bool, parado: bool, aj: AjustesPercepcao) -> bool:
	if escondido and parado:
		return false
	return d <= aj.alcance_proximidade


## Ganho por segundo da proximidade. Decidido (Open Questions, 2026-12-12): igual ao da visão a distância zero
## (taxa × f_postura), sem f_auge; a 1,5 m a criatura nota em ~1,7 s em pé.
static func ganho_proximidade(agachado: bool, aj: AjustesPercepcao) -> float:
	return aj.taxa_visao * (aj.f_postura_agachado if agachado else 1.0)


## O explorador está dentro de capim alto? zonas: Vector4(x, y, z, raio) de cada moita (plano do chão).
static func dentro_de_capim(posicao: Vector3, zonas: Array[Vector4]) -> bool:
	for z: Vector4 in zonas:
		if Vector2(posicao.x - z.x, posicao.z - z.z).length() <= z.w:
			return true
	return false


## Escondido (regra 3, MVP): agachado no capim alto e não revelado. Névoa densa e sombra de caverna ainda não têm
## zonas no cenário (Open Questions).
static func escondido(agachado: bool, no_capim: bool, revelado: bool) -> bool:
	return agachado and no_capim and not revelado
