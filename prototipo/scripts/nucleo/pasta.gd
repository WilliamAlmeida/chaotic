class_name Pasta
extends RefCounted
## Lógica pura da Pasta: validar, sugerir e montar a ConfigPartida (pasta.md, ADR-0003).
## Não acessa autoloads: dados e `rng` chegam por parâmetro.


## Mesma carta escaneada (a montagem guarda uma cópia, então compara por conteúdo).
static func mesma_carta(a: ScanDados, b: ScanDados) -> bool:
	if a == null or b == null:
		return false
	return a.especie_id == b.especie_id and a.data_scan == b.data_scan and a.estado == b.estado \
		and a.agilidade == b.agilidade and a.forca == b.forca and a.mente == b.mente \
		and a.animo == b.animo and a.energia == b.energia


## Carta repetida: mesma espécie, estado e números (o momento do scan e os traços não contam). Os atributos saem
## só de espécie e estado, então escanear de novo no mesmo estado dá uma cópia exata (playtest 2026-12-13).
static func carta_igual(a: ScanDados, b: ScanDados) -> bool:
	if a == null or b == null:
		return false
	return a.especie_id == b.especie_id and a.estado == b.estado and a.agilidade == b.agilidade \
		and a.forca == b.forca and a.mente == b.mente and a.animo == b.animo and a.energia == b.energia


## A coleção já tem uma carta igual a `scan` (carta_igual)?
static func colecao_tem_igual(colecao: Colecao, scan: ScanDados) -> bool:
	for s in colecao.scans:
		if carta_igual(s, scan):
			return true
	return false


## Soma dos números da carta (Agilidade, Força, Mente, Coragem e Vida): a medida de "versão melhor".
static func soma_atributos(s: ScanDados) -> int:
	return s.agilidade + s.forca + s.mente + s.animo + s.energia


## `scan` é uma versão melhor da espécie: a coleção já tinha outra carta dela escaneada antes (data_scan menor ou
## igual; fora a própria `scan` e a cópia dela) e a soma dos números de `scan` passa a maior soma dessas. A primeira
## carta de uma espécie não é "melhor": é nova. Cartas escaneadas depois não contam (o painel do Salão mostra cada
## carta como ela era ao sair).
static func versao_melhor(colecao: Colecao, scan: ScanDados) -> bool:
	if colecao == null or scan == null:
		return false
	var maior := -1
	for s in colecao.scans:
		if s == scan or mesma_carta(s, scan) or s.especie_id != scan.especie_id or s.data_scan > scan.data_scan:
			continue
		maior = maxi(maior, soma_atributos(s))
	return maior >= 0 and soma_atributos(scan) > maior


## Tira as cartas repetidas da coleção (fica a primeira de cada). Devolve quantas saíram.
static func remover_repetidas(colecao: Colecao) -> int:
	var ficam: Array[ScanDados] = []
	for s in colecao.scans:
		var repetida := false
		for f in ficam:
			if carta_igual(f, s):
				repetida = true
				break
		if not repetida:
			ficam.append(s)
	var removidas := colecao.scans.size() - ficam.size()
	colecao.scans = ficam
	return removidas


## A carta está na coleção do jogador?
static func colecao_tem(colecao: Colecao, scan: ScanDados) -> bool:
	for s in colecao.scans:
		if mesma_carta(s, scan):
			return true
	return false


## Valida a montagem contra a coleção. Resultado sem motivos = pronta para o Lutar.
static func validar(montagem: Montagem, colecao: Colecao, cat: CatalogoPasta) -> ResultadoValidacao:
	var r := ResultadoValidacao.new()
	if colecao.scans.is_empty():
		r.motivos.append(ResultadoValidacao.Motivo.SEM_MONSTRO)
		return r
	var especie_id: StringName = &""
	if montagem.scan == null or not colecao_tem(colecao, montagem.scan):
		r.motivos.append(ResultadoValidacao.Motivo.INCOMPLETA)
	else:
		especie_id = montagem.scan.especie_id
	var n := montagem.poderes.size()
	if n < cat.ajustes.deck_min:
		r.motivos.append(ResultadoValidacao.Motivo.DECK_CURTO)
	if n > cat.ajustes.deck_max:
		r.motivos.append(ResultadoValidacao.Motivo.DECK_LONGO)
	var custo := 0
	var vistos: Dictionary = {}
	var assinatura := false
	var repetida := false
	var nao_registrado := false
	var de_outra := false
	for id in montagem.poderes:
		if vistos.has(id):
			repetida = true
		vistos[id] = true
		if not colecao.poderes_registrados.has(id):
			nao_registrado = true
		var p: PoderDados = cat.poderes.get(String(id))
		if p == null:
			continue
		custo += p.custo
		if p.exclusiva:
			if especie_id != &"" and p.origem != especie_id:
				de_outra = true
		elif especie_id != &"" and p.origem == especie_id:
			assinatura = true
	if custo > cat.ajustes.orcamento_deck:
		r.motivos.append(ResultadoValidacao.Motivo.ORCAMENTO)
	if assinatura:
		r.motivos.append(ResultadoValidacao.Motivo.ASSINATURA_PROPRIA)
	if repetida:
		r.motivos.append(ResultadoValidacao.Motivo.CARTA_REPETIDA)
	if nao_registrado:
		r.motivos.append(ResultadoValidacao.Motivo.PODER_NAO_REGISTRADO)
	if de_outra:
		r.motivos.append(ResultadoValidacao.Motivo.EXCLUSIVA_DE_OUTRA)
	return r


## O poder pode ir no deck da espécie `especie_id`: a assinatura dela não (já vai no LT/L3) e a exclusiva só nela.
static func cabe_no_deck(p: PoderDados, especie_id: StringName) -> bool:
	if p == null:
		return false
	if p.exclusiva:
		return p.origem == especie_id
	return p.origem != especie_id


## Só uma carta de cada espécie por luta (R7): a candidata só entra se a espécie ainda não foi escolhida.
static func pode_escolher(escolhidas: Array[ScanDados], candidata: ScanDados) -> bool:
	for s in escolhidas:
		if s.especie_id == candidata.especie_id:
			return false
	return true


## Nota de afinidade de um poder com os elementos do monstro (0 = não combina).
static func nota_poder(p: PoderDados, elementos: Array[String]) -> float:
	var nota := 1.0 if p.bonus_elemento.is_empty() else 0.0
	for el in p.bonus_elemento:
		if elementos.has(el):
			nota += 2.0 + p.bonus_elemento[el] * 0.1
	if nota <= 0.0:
		return 0.0
	return nota + p.custo * 0.2


## O poder tem elemento e o time não tem nenhum deles: perde o bônus de elemento (Combate.elemental = 0) e
## causa só o dano base. Poder neutro (sem bônus de elemento nos dados) não entra: nunca teve bônus a perder.
static func sem_bonus_de_elemento(p: PoderDados, elementos: Array) -> bool:
	if p == null or p.bonus_elemento.is_empty():
		return false
	var els: Array[String] = []
	for el in elementos:
		els.append(str(el))
	return nota_poder(p, els) <= 0.0


## Deck sugerido (dados-de-cartas.md): só poderes registrados, sem a assinatura da espécie,
## 3–8 cartas, dentro do orçamento, sem cópia. Desempate por id (determinístico).
static func sugerir(colecao: Colecao, especie_id: StringName, elementos: Array[String], cat: CatalogoPasta) -> Array[PoderDados]:
	var candidatos: Array[PoderDados] = []
	for id in colecao.poderes_registrados:
		var p: PoderDados = cat.poderes.get(String(id))
		if p != null and Pasta.cabe_no_deck(p, especie_id) and not candidatos.has(p):
			candidatos.append(p)
	candidatos.sort_custom(func(a: PoderDados, b: PoderDados) -> bool:
		var na: float = nota_poder(a, elementos)
		var nb: float = nota_poder(b, elementos)
		return na > nb if na != nb else a.id < b.id)
	var deck: Array[PoderDados] = []
	var custo := 0
	for p in candidatos:
		if deck.size() >= cat.ajustes.deck_max:
			break
		if nota_poder(p, elementos) > 0.0 and custo + p.custo <= cat.ajustes.orcamento_deck:
			deck.append(p)
			custo += p.custo
	if deck.size() < cat.ajustes.deck_min:
		candidatos.sort_custom(func(a: PoderDados, b: PoderDados) -> bool:
			return a.id < b.id if a.custo == b.custo else a.custo < b.custo)
		for p in candidatos:
			if deck.size() >= cat.ajustes.deck_min:
				break
			if not deck.has(p) and custo + p.custo <= cat.ajustes.orcamento_deck:
				deck.append(p)
				custo += p.custo
	return deck


## Preenche a coleção de um jogador novo: poderes e equipamentos da Rede (kit inicial, pasta.md R2).
## Os poderes da Rede são os de origem &"rede", do mais barato ao mais caro (desempate por id).
static func aplicar_kit_inicial(colecao: Colecao, cat: CatalogoPasta) -> void:
	var rede: Array[PoderDados] = []
	for p in cat.poderes.values():
		if p.origem == &"rede":
			rede.append(p)
	rede.sort_custom(func(a: PoderDados, b: PoderDados) -> bool:
		return a.id < b.id if a.custo == b.custo else a.custo < b.custo)
	for i in mini(cat.ajustes.kit_poderes, rede.size()):
		colecao.poderes_registrados.append(StringName(rede[i].id))
	var ids_eq: Array = cat.equipamentos.keys()
	ids_eq.sort()
	for i in mini(cat.ajustes.kit_equipamentos, ids_eq.size()):
		colecao.equipamentos.append(StringName(ids_eq[i]))
	if cat.central != null:
		var id_central := StringName(cat.central.id)
		if not colecao.locais.has(id_central):
			colecao.locais.append(id_central)


## Monta a ConfigPartida: o Local é sorteado entre o do jogador e o do NPC (fluxo-de-cenas R7);
## quem não tem Local usa a Central da Rede. Devolve null se a montagem não tem monstro.
static func montar_config(montagem: Montagem, npc: NpcDados, rng: RandomNumberGenerator, cat: CatalogoPasta) -> ConfigPartida:
	if montagem.scan == null:
		return null
	var jogador := ConfigLutador.new()
	jogador.scan = montagem.scan.duplicate_deep()
	jogador.monstro = cat.monstros.get(String(montagem.scan.especie_id))
	jogador.equipamento = cat.equipamentos.get(String(montagem.equipamento_id))
	jogador.cantico = null # A4: Cântico só no Vertical Slice
	for id in montagem.poderes:
		var p: PoderDados = cat.poderes.get(String(id))
		if p != null:
			jogador.deck.append(p)
	var inimigo := ConfigLutador.new()
	inimigo.scan = npc.monstro.duplicate_deep()
	inimigo.monstro = cat.monstros.get(String(npc.monstro.especie_id))
	inimigo.equipamento = npc.equipamento
	inimigo.deck = npc.deck.duplicate()
	var local_jogador: LocalDados = cat.locais.get(String(montagem.local_id), cat.central)
	var local_npc: LocalDados = npc.local if npc.local != null else cat.central
	var cfg := ConfigPartida.new()
	cfg.jogador = jogador
	cfg.inimigo = inimigo
	cfg.local = Sorteio.escolher([local_jogador, local_npc], rng) as LocalDados
	cfg.local_sorteado = true
	cfg.semente = rng.randi()
	cfg.npc = npc
	cfg.locais_candidatos.assign([local_jogador, local_npc])
	return cfg
