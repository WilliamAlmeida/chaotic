class_name RegrasCriatura
extends RefCounted
## Regras numéricas puras da IA de criatura (ia-de-criatura.md, Formulas; ADR-0010 §3–5).
## Todo sorteio usa o rng recebido (ADR-0005, D7); todos os números vêm de AjustesCriatura.
## Também: temperamento em Alerta, classes de golpe e pontos de fuga e de seguir (regras 10–12).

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


## Período oposto de cada período (ia-de-criatura.md, regra 4): noite ↔ dia, amanhecer ↔ entardecer.
const OPOSTO := {&"noite": &"dia", &"dia": &"noite", &"amanhecer": &"entardecer", &"entardecer": &"amanhecer"}


## true se a espécie dorme no período (ia-de-criatura.md, regra 4): o período é o oposto de um favorito e não é ele
## mesmo favorito.
static func periodo_de_sono(especie: MonstroDados, periodo: StringName) -> bool:
	if especie == null or especie.periodos_favoritos.has(periodo):
		return false
	return especie.periodos_favoritos.has(OPOSTO.get(periodo, &""))


const ARISCA: StringName = &"arisca"
const TERRITORIAL: StringName = &"territorial"
const CURIOSA: StringName = &"curiosa"


## Temperamento que vale em Alerta: a ferida age como Arisca (regra 11). Sem dado, Curiosa (a mais branda).
static func temperamento_efetivo(temperamento: StringName, ferida: bool) -> StringName:
	if ferida:
		return ARISCA
	if temperamento in [ARISCA, TERRITORIAL, CURIOSA]:
		return temperamento
	return CURIOSA


## Classe do golpe de uma habilidade pelo custo: médio (0–2) ou pesado (3–5) (regra 12).
static func dano_habilidade(custo: int, ajustes: AjustesCriatura) -> float:
	return ajustes.dano_pesado if custo >= ajustes.custo_pesado else ajustes.dano_medio


## dano = classe × (1,2 se auge, senão 1) (dano_ataque_criatura).
static func dano_ataque(classe: float, auge: bool, ajustes: AjustesCriatura) -> float:
	return classe * (ajustes.fator_ataque_auge if auge else 1.0)


## Curiosa em Alerta: ponto a manter, entre curiosa_min e curiosa_max do explorador (regra 10). Devolve o próprio
## `pos` se já está na faixa.
static func ponto_curiosa(pos: Vector3, explorador: Vector3, ajustes: AjustesCriatura) -> Vector3:
	var para := pos - explorador
	para.y = 0.0
	var d := para.length()
	if d >= ajustes.curiosa_min and d <= ajustes.curiosa_max:
		return pos
	var dir := para / d if d > 0.01 else Vector3.FORWARD
	var meio := (ajustes.curiosa_min + ajustes.curiosa_max) * 0.5
	return Vector3(explorador.x + dir.x * meio, pos.y, explorador.z + dir.z * meio)


## Arisca em Alerta: ponto de fuga, na direção oposta ao explorador.
static func ponto_fuga(pos: Vector3, explorador: Vector3, ajustes: AjustesCriatura) -> Vector3:
	var para := pos - explorador
	para.y = 0.0
	var dir := para.normalized() if para.length() > 0.01 else Vector3.FORWARD
	return Vector3(pos.x + dir.x * ajustes.distancia_fuga, pos.y, pos.z + dir.z * ajustes.distancia_fuga)
