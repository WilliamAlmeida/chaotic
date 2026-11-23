class_name RegrasTempo
extends RefCounted
## Regras puras de Tempo e clima (design/gdd/tempo-e-clima.md, Core Rules e Formulas): ordem dos períodos,
## duração com mínimo, sorteio de clima com a regra de não repetição e o índice de momento favorável.
## Todo sorteio usa o gerador recebido (ADR-0005). O RelogioMundo aplica estas regras ao estado do jogo.

const AMANHECER: StringName = &"amanhecer"
const DIA: StringName = &"dia"
const ENTARDECER: StringName = &"entardecer"
const NOITE: StringName = &"noite"
## Ordem fixa do ciclo (regra 1).
const PERIODOS: Array[StringName] = [AMANHECER, DIA, ENTARDECER, NOITE]
const LIMPO: StringName = &"limpo"
## Climas (regra 5).
const CLIMAS: Array[StringName] = [&"limpo", &"chuva", &"nevoa", &"vento", &"calor"]
## Quantos períodos seguidos o mesmo clima pode sair antes de ser bloqueado (regra 7: 2).
const REPETICOES_MAX := 2
## Nome mostrado de cada período.
const NOMES_PERIODO := {&"amanhecer": "Amanhecer", &"dia": "Dia", &"entardecer": "Entardecer", &"noite": "Noite"}
## Nome curto mostrado de cada clima.
const NOMES_CLIMA := {&"limpo": "limpo", &"chuva": "chuva", &"nevoa": "névoa", &"vento": "vento", &"calor": "calor"}


## Período seguinte na ordem do ciclo (descansar nunca pula dois).
static func proximo_periodo(periodo: StringName) -> StringName:
	var i := PERIODOS.find(periodo)
	return PERIODOS[(i + 1) % PERIODOS.size()] if i >= 0 else DIA


## Duração válida (s): valores ≤ 0 viram `minimo` (Edge Cases: duração 0 vira 60 s, com aviso no log).
static func duracao_valida(valor: float, minimo: float) -> float:
	return valor if valor > 0.0 else minimo


## Climas elegíveis com os pesos: peso > 0 e não bloqueado pela não repetição (regra 7). `historico` são os climas
## dos últimos períodos da região, o mais recente no fim. Se só um clima tem peso > 0, ele nunca é bloqueado.
static func elegiveis(pesos: Dictionary, historico: Array) -> Dictionary:
	var com_peso := {}
	for c: StringName in CLIMAS:
		var p := int(pesos.get(c, 0))
		if p > 0:
			com_peso[c] = p
	if com_peso.size() <= 1:
		return com_peso
	var bloqueado: StringName = &""
	if historico.size() >= REPETICOES_MAX:
		var ultimo := StringName(historico[historico.size() - 1])
		var repetiu := true
		for k: int in range(historico.size() - REPETICOES_MAX, historico.size()):
			if StringName(historico[k]) != ultimo:
				repetiu = false
		if repetiu:
			bloqueado = ultimo
	if bloqueado != &"" and com_peso.has(bloqueado):
		com_peso.erase(bloqueado)
	return com_peso


## chance_clima(c) = peso / Σ pesos elegíveis (Formulas). {clima: chance 0..1}.
static func chances(pesos: Dictionary, historico: Array) -> Dictionary:
	var e := elegiveis(pesos, historico)
	var soma := 0
	for c: StringName in e:
		soma += int(e[c])
	var r := {}
	for c: StringName in e:
		r[c] = float(e[c]) / float(soma)
	return r


## Sorteia o clima do período (regras 6 e 7). Sem clima elegível, é limpo (Edge Cases).
static func sortear_clima(pesos: Dictionary, historico: Array, rng: RandomNumberGenerator) -> StringName:
	var e := elegiveis(pesos, historico)
	var soma := 0
	for c: StringName in CLIMAS:
		soma += int(e.get(c, 0))
	if soma <= 0:
		return LIMPO
	var x := rng.randi_range(1, soma)
	for c: StringName in CLIMAS:
		x -= int(e.get(c, 0))
		if x <= 0:
			return c
	return LIMPO


## indice_momento = [período ∈ favoritos] + [clima ∈ favoritos] (0..2; repetidos contam uma vez).
static func indice_momento(periodo: StringName, clima: StringName, especie: MonstroDados) -> int:
	if especie == null:
		return 0
	var i := 0
	if especie.periodos_favoritos.has(periodo):
		i += 1
	if especie.climas_favoritos.has(clima):
		i += 1
	return i
