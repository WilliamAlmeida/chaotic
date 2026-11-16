class_name RegrasCriatura
extends RefCounted
## Regras numéricas puras da IA de criatura (ia-de-criatura.md, Formulas; ADR-0010 §3–5).
## Todo sorteio usa o rng recebido (ADR-0005, D7); todos os números vêm de AjustesCriatura.
## Marco B acrescenta aqui dano_ataque e nasce_ferida.

const FERIDA: StringName = &"ferida"
const NORMAL: StringName = &"normal"
const AUGE: StringName = &"auge"


## estado = ferida se ferida; senão auge se indice_momento = 2; senão normal (ADR-0010 §3).
static func estado_mundo(ferida: bool, indice_momento: int) -> StringName:
	if ferida:
		return FERIDA
	if indice_momento >= 2:
		return AUGE
	return NORMAL


## f_ritmo = 0,5 se enfurecida; senão 0,7 se auge; senão 1 (R8).
static func f_ritmo(enfurecida: bool, auge: bool, ajustes: AjustesCriatura) -> float:
	if enfurecida:
		return ajustes.f_ritmo_furia
	if auge:
		return ajustes.f_ritmo_auge
	return 1.0


## intervalo = aleatorio(min_espontaneo, max_espontaneo) × f_ritmo (20–35 s no padrão).
## _dados: reservado para a faixa por espécie (MonstroDados ainda não a define; usa a de AjustesCriatura).
static func intervalo_espontaneo(_dados: MonstroDados, enfurecida: bool, auge: bool, ajustes: AjustesCriatura,
		rng: RandomNumberGenerator) -> float:
	var base: float = rng.randf_range(ajustes.poder_espontaneo_min, ajustes.poder_espontaneo_max)
	return base * f_ritmo(enfurecida, auge, ajustes)


## Primeiro uso espontâneo depois de nascer (12–20 s no padrão).
static func primeiro_intervalo(ajustes: AjustesCriatura, rng: RandomNumberGenerator) -> float:
	return rng.randf_range(ajustes.primeiro_uso_min, ajustes.primeiro_uso_max)


## Defasagem inicial do acumulador do AgendadorIA: fase = indice / N × periodo.
static func fase_inicial(indice: int, total: int, periodo: float) -> float:
	if total <= 0:
		return 0.0
	return float(indice) / float(total) * periodo
