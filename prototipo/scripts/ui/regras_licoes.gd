class_name RegrasLicoes
extends RefCounted
## Regras puras das lições (TutorLicoes mostra): qual lição pode aparecer agora e quais uma ação completa.


## true se a lição vale na cena, não foi aprendida, as que ela requer já foram e as condições estão verdadeiras.
static func pode_aparecer(l: LicaoDados, cena: StringName, aprendidas: Array[StringName], estado: Dictionary) -> bool:
	if l == null or aprendidas.has(l.id):
		return false
	if l.cena != &"" and l.cena != cena:
		return false
	for r: StringName in l.requer:
		if not aprendidas.has(r):
			return false
	for c: StringName in l.condicoes:
		if not bool(estado.get(c, false)):
			return false
	return true


## A lição de menor prioridade que pode aparecer (null se nenhuma).
static func proxima(licoes: Array[LicaoDados], cena: StringName, aprendidas: Array[StringName],
		estado: Dictionary) -> LicaoDados:
	var melhor: LicaoDados = null
	for l: LicaoDados in licoes:
		if pode_aparecer(l, cena, aprendidas, estado) and (melhor == null or l.prioridade < melhor.prioridade):
			melhor = l
	return melhor


## Lições ainda não aprendidas que a ação completa (vale para qualquer cena: quem já agachou no Salão não precisa
## aprender a agachar na Região).
static func completadas_por_acao(licoes: Array[LicaoDados], aprendidas: Array[StringName],
		acao: StringName) -> Array[StringName]:
	var r: Array[StringName] = []
	for l: LicaoDados in licoes:
		if not aprendidas.has(l.id) and l.acoes.has(acao):
			r.append(l.id)
	return r


## Lições ainda não aprendidas que o evento completa.
static func completadas_por_evento(licoes: Array[LicaoDados], aprendidas: Array[StringName],
		evento: StringName) -> Array[StringName]:
	var r: Array[StringName] = []
	for l: LicaoDados in licoes:
		if not aprendidas.has(l.id) and evento != &"" and l.evento == evento:
			r.append(l.id)
	return r
