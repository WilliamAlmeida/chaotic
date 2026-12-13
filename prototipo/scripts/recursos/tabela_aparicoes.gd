class_name TabelaAparicoes
extends Resource
## Tabela de aparições de uma região (ia-de-criatura.md, regra 2a; plano de regiões, E1, 2026-12-13): ao carregar a
## região, cada ponto de origem sorteia uma das linhas que valem para o período e o clima de agora (`sortear`).
## Assim há espécies que só saem de noite, com chuva ou no crepúsculo. As anciãs não passam por aqui.

@export var linhas: Array[AparicaoDados] = []


## Espécie de cada ponto: {ponto: id da espécie}; pontos que ficaram vazios não entram. Determinístico: a mesma
## `semente` (da região e do período) dá o mesmo resultado.
func sortear(pontos: Array[StringName], periodo: StringName, clima: StringName, semente: int) -> Dictionary:
	var r := {}
	for ponto: StringName in pontos:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%s" % [semente, ponto])
		var especie := escolher(ponto, periodo, clima, rng.randf())
		if especie != &"":
			r[ponto] = especie
	return r


## Escolhe pela fração `sorteio` (0–1): as linhas válidas do ponto ocupam faixas do tamanho da chance de cada uma,
## na ordem da tabela; acima da soma, o ponto fica vazio (&"").
func escolher(ponto: StringName, periodo: StringName, clima: StringName, sorteio: float) -> StringName:
	var acumulado := 0.0
	for l: AparicaoDados in linhas:
		if l == null or not l.vale(ponto, periodo, clima):
			continue
		acumulado += l.chance
		if sorteio < acumulado:
			return l.especie
	return &""


## Espécies que aparecem na região em algum momento mas não valem agora (pista de horário do mapa "Para onde?").
func fora_de_hora(periodo: StringName, clima: StringName) -> Array[StringName]:
	var agora: Array[StringName] = []
	var todas: Array[StringName] = []
	for l: AparicaoDados in linhas:
		if l == null or l.especie == &"":
			continue
		if not todas.has(l.especie):
			todas.append(l.especie)
		if (l.periodos.is_empty() or l.periodos.has(periodo)) and (l.climas.is_empty() or l.climas.has(clima)):
			if not agora.has(l.especie):
				agora.append(l.especie)
	var r: Array[StringName] = []
	for e: StringName in todas:
		if not agora.has(e):
			r.append(e)
	return r
