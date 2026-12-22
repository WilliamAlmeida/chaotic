class_name SorteioArrumacao
extends RefCounted
## Sorteia onde ficam os obstáculos e perigos de uma luta (arenas-e-locais-vivos.md, "Arrumação sorteada"). Sem nós: recebe os
## dados e um gerador, devolve o plano no formato do Arena.resumo(), e o Arena.arrumar() monta.
## Justiça: cada peça tem um par do mesmo tipo e tamanho no ponto oposto da arena (com um desvio, para não parecer
## espelho); a que sobra sem par fica na faixa do meio, à mesma distância dos dois lutadores.

## Onde os lutadores começam (plano XZ; Batalha: InicioJogador e InicioInimigo).
const INICIOS: Array[Vector2] = [Vector2(0.0, 9.0), Vector2(0.0, -9.0)]
## Distância máxima (m) do centro até a borda de uma peça.
const RAIO_UTIL := 15.0
## Espaço livre (m) entre a borda de qualquer peça e o começo de um lutador.
const FOLGA_INICIO := 3.0
## Passagem (m) entre dois obstáculos: cabe o maior lutador.
const PASSAGEM := 2.4
## Espaço (m) entre um perigo ou armadilha e qualquer outra peça.
const FOLGA_PERIGO := 0.6
## Maior desvio (m) do par em relação ao ponto oposto exato.
const DESVIO_PAR := 1.2
## Meia largura (m) da faixa do meio, onde ficam as peças sem par.
const FAIXA_MEIO := 1.0
## Tentativas de achar lugar para uma peça e de refazer o plano inteiro.
const TENTATIVAS_PECA := 60
const TENTATIVAS_PLANO := 40


## Plano da arena: {"obstaculos": [{posicao: Vector2, raio, altura, estilo, giro}], "perigos": [{tipo, posicao: Vector2,
## raio, semente}], "armadilhas": [{forma, posicao: Vector2, raio}], "extras": [perigos de cada
## ArrumacaoDados.rodadas]}. Vazio ({}) se não couber (dados impossíveis): a arena fica como está na cena.
static func sortear(dados: ArrumacaoDados, rng: RandomNumberGenerator) -> Dictionary:
	for _i: int in TENTATIVAS_PLANO:
		var plano := _tentar(dados, rng)
		if not plano.is_empty():
			return plano
	push_warning("SorteioArrumacao: nenhuma arrumação coube em %s" % dados.resource_path)
	return {}


static func _tentar(dados: ArrumacaoDados, rng: RandomNumberGenerator) -> Dictionary:
	var plano := {"obstaculos": [], "perigos": [], "armadilhas": []}
	# Perigos primeiro: são os maiores.
	for peca: PecaArrumacao in dados.perigos:
		if not _espalhar(plano, "perigos", rng.randi_range(peca.quantidade.x, peca.quantidade.y),
				func() -> Dictionary: return _perigo(peca, rng), rng):
			return {}
	for peca: PecaArrumacao in dados.armadilhas:
		if not _espalhar(plano, "armadilhas", rng.randi_range(peca.quantidade.x, peca.quantidade.y),
				func() -> Dictionary: return {"forma": peca.forma, "raio": _entre(peca.raio, rng)}, rng):
			return {}
	if not _espalhar(plano, "obstaculos", rng.randi_range(dados.quantidade_obstaculos.x, dados.quantidade_obstaculos.y),
			func() -> Dictionary: return _obstaculo(dados.obstaculos, rng), rng):
		return {}
	# Perigos de cada rodada: respeitam os outros perigos, mas podem cobrir obstáculos e armadilhas (é névoa, capim).
	var extras: Array = []
	for estado: EstadoRodada in dados.rodadas:
		var so_perigos := {"obstaculos": [], "perigos": (plano["perigos"] as Array).duplicate(), "armadilhas": []}
		var antes: int = so_perigos["perigos"].size()
		for peca: PecaArrumacao in estado.perigos_extras:
			if not _espalhar(so_perigos, "perigos", rng.randi_range(peca.quantidade.x, peca.quantidade.y),
					func() -> Dictionary: return _perigo(peca, rng), rng):
				return {}
		extras.append((so_perigos["perigos"] as Array).slice(antes))
	plano["extras"] = extras
	return plano


## Põe `quantos` itens em pares opostos (e um no meio, se for ímpar). `novo` cria o item, ainda sem posição.
static func _espalhar(plano: Dictionary, lista: String, quantos: int, novo: Callable, rng: RandomNumberGenerator) -> bool:
	if quantos % 2 == 1 and not _por_no_meio(plano, lista, novo.call(), rng):
		return false
	for _i: int in quantos / 2:
		if not _por_par(plano, lista, novo.call(), rng):
			return false
	return true


static func _por_no_meio(plano: Dictionary, lista: String, item: Dictionary, rng: RandomNumberGenerator) -> bool:
	var alcance := RAIO_UTIL - float(item["raio"]) - FAIXA_MEIO
	for _i: int in TENTATIVAS_PECA:
		var pos := Vector2(rng.randf_range(-alcance, alcance), rng.randf_range(-FAIXA_MEIO, FAIXA_MEIO))
		if cabe(plano, lista, pos, item["raio"]):
			_por(plano, lista, item, pos, rng)
			return true
	return false


static func _por_par(plano: Dictionary, lista: String, item: Dictionary, rng: RandomNumberGenerator) -> bool:
	var raio: float = item["raio"]
	for _i: int in TENTATIVAS_PECA:
		var pos := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (RAIO_UTIL - raio)
		var par := -pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * DESVIO_PAR
		if not cabe(plano, lista, pos, raio) or not cabe(plano, lista, par, raio):
			continue
		if pos.distance_to(par) < raio * 2.0 + _folga(lista, lista):
			continue
		_por(plano, lista, item, pos, rng)
		_por(plano, lista, item, par, rng)
		return true
	return false


## true se uma peça de `raio` em `pos` respeita a borda, o começo dos lutadores e as peças já postas.
static func cabe(plano: Dictionary, lista: String, pos: Vector2, raio: float) -> bool:
	if pos.length() + raio > RAIO_UTIL:
		return false
	for inicio: Vector2 in INICIOS:
		if pos.distance_to(inicio) < raio + FOLGA_INICIO:
			return false
	for outra: String in ["obstaculos", "perigos", "armadilhas"]:
		for o: Dictionary in plano[outra]:
			if pos.distance_to(o["posicao"]) < raio + float(o["raio"]) + _folga(lista, outra):
				return false
	return true


static func _folga(a: String, b: String) -> float:
	return PASSAGEM if a == "obstaculos" and b == "obstaculos" else FOLGA_PERIGO


static func _por(plano: Dictionary, lista: String, item: Dictionary, pos: Vector2, rng: RandomNumberGenerator) -> void:
	var posto := item.duplicate()
	posto["posicao"] = pos
	if lista == "obstaculos":
		posto["giro"] = rng.randf() * TAU
	elif lista == "perigos":
		posto["semente"] = rng.randi_range(1, 99999)
	(plano[lista] as Array).append(posto)


static func _perigo(peca: PecaArrumacao, rng: RandomNumberGenerator) -> Dictionary:
	return {"tipo": peca.forma, "raio": _entre(peca.raio, rng)}


static func _obstaculo(pecas: Array[PecaArrumacao], rng: RandomNumberGenerator) -> Dictionary:
	var total := 0
	for p: PecaArrumacao in pecas:
		total += p.peso
	var bilhete := rng.randi_range(1, total)
	var peca := pecas[0]
	for p: PecaArrumacao in pecas:
		bilhete -= p.peso
		if bilhete <= 0:
			peca = p
			break
	return {"estilo": peca.forma, "raio": _entre(peca.raio, rng), "altura": _entre(peca.altura, rng)}


## Medida sorteada na faixa, arredondada a 0,1 m (as malhas dos obstáculos ficam em cache por medida).
static func _entre(faixa: Vector2, rng: RandomNumberGenerator) -> float:
	return snappedf(rng.randf_range(faixa.x, faixa.y), 0.1)
