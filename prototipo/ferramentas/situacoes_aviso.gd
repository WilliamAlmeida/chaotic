extends RefCounted
## Situações do aviso do Acervo e da Preparação (frente H5): cada nome vira um EstadoTelaPasta que mostra um
## texto diferente (dica, "pronto" ou motivos de erro, sozinhos e combinados). Sem class_name (a pasta ferramentas tem .gdignore): quem usa faz preload. Usado pela captura
## (capturar_dicas_acervo.gd) e pelo teste que percorre todas as dicas.

const PRE := "preparacao-"


## Nomes das situações, na ordem em que aparecem nas capturas.
static func nomes() -> PackedStringArray:
	return PackedStringArray([
		"acervo-sem-criatura", "acervo-dica", "acervo-fora-do-deck", "acervo-deck-curto", "acervo-deck-longo",
		"acervo-orcamento", "acervo-assinatura-propria", "acervo-repetida", "acervo-nao-registrada",
		"acervo-formacao-perdida", "acervo-combo-maximo", "acervo-etapa-deck", "acervo-etapa-deck-sem-bonus",
		"preparacao-pronta", "preparacao-pronta-sugerida", "preparacao-deck-curto", "preparacao-combo-maximo"])


## Etapa que a tela abre na situação (&"" = o hub, onde fica o aviso).
static func etapa(nome: String) -> StringName:
	return &"deck" if "-etapa-deck" in nome else &""


## A situação é da Preparação (com oponente e Lutar)?
static func e_preparacao(nome: String) -> bool:
	return nome.begins_with(PRE)


## Monta o estado da situação `nome`.
static func montar(nome: String) -> EstadoTelaPasta:
	var cat := Dados.para_pasta()
	var col := _colecao(cat, nome != "acervo-sem-criatura")
	var pre := e_preparacao(nome)
	var modo := EstadoTelaPasta.Modo.PRE_LUTA if pre else EstadoTelaPasta.Modo.ESTACAO
	var npc: NpcDados = Dados.npcs_em_ordem()[0] if pre else null
	var montagem := Montagem.new()
	if not col.scans.is_empty():
		montagem.scan = col.scans[0]
	var e := EstadoTelaPasta.new(col, cat, montagem, modo, npc)
	match nome.trim_prefix("acervo-").trim_prefix(PRE).replace("etapa-deck", "dica"):
		"dica", "pronta":
			e.sugerir()
		"dica-sem-bonus":
			e.sugerir()
			_trocar_por_sem_bonus(cat, e)
		"pronta-sugerida":
			e.limpar()
			e.preparar_para_lutar()
		"fora-do-deck":
			_registrar_escaneados(col, cat, e)
			e.sugerir()
		"deck-curto":
			e.limpar()
			e.mover_poder(StringName(e.poderes_livres()[0].id))
		"deck-longo":
			e.montagem.poderes.assign(_ids(cat, 9, false, false))
		"orcamento":
			e.montagem.poderes.assign(_ids(cat, 6, true, false))
		"assinatura-propria":
			e.sugerir()
			_encaixar(cat, e, _assinatura(cat, e))
		"repetida":
			e.sugerir()
			_encaixar(cat, e, e.montagem.poderes[0])
		"nao-registrada":
			e.sugerir()
			_encaixar(cat, e, _nao_registrado(cat, col))
		"formacao-perdida":
			e.montagem.scan = _scan_fora(col)
		"combo-maximo":
			var ids := _ids(cat, 8, true, false)
			ids.append(ids[0])
			ids.append(_assinatura(cat, e))
			ids.append(_nao_registrado(cat, col))
			e.montagem.poderes.assign(ids)
	return e


static func _colecao(cat: CatalogoPasta, com_scan: bool) -> Colecao:
	var col := Colecao.new()
	Pasta.aplicar_kit_inicial(col, cat)
	if com_scan:
		col.scans.append(_scan(&"craguil"))
		col.scans.append(_scan(&"fumarel"))
	var ids: Array = cat.poderes.keys()
	ids.sort()
	for id: String in ids:
		var p: PoderDados = cat.poderes[id]
		if p.origem == &"rede" and not col.poderes_registrados.has(StringName(id)):
			col.poderes_registrados.append(StringName(id))
	return col


static func _scan(especie: StringName) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = &"normal"
	s.agilidade = 50
	s.forca = 50
	s.mente = 50
	s.animo = 50
	s.energia = 40
	s.data_scan = 1
	return s


static func _scan_fora(col: Colecao) -> ScanDados:
	var s := _scan(&"abissarca")
	s.data_scan = 99
	return s


## Registra poderes escaneados com os nomes mais longos (o pior caso da lista "fora do deck").
static func _registrar_escaneados(col: Colecao, cat: CatalogoPasta, e: EstadoTelaPasta) -> void:
	var lista: Array[PoderDados] = []
	for p: PoderDados in cat.poderes.values():
		if p.origem != &"rede" and p.origem != e.montagem.scan.especie_id:
			lista.append(p)
	lista.sort_custom(func(a: PoderDados, b: PoderDados) -> bool: return a.nome.length() > b.nome.length())
	for p: PoderDados in lista.slice(0, 6):
		col.poderes_registrados.append(StringName(p.id))


## `n` ids de poderes registrados, dos mais baratos ou (caros) dos mais caros.
static func _ids(cat: CatalogoPasta, n: int, caros: bool, _x: bool) -> Array[StringName]:
	var lista: Array[PoderDados] = []
	for p: PoderDados in cat.poderes.values():
		if p.origem == &"rede":
			lista.append(p)
	lista.sort_custom(func(a: PoderDados, b: PoderDados) -> bool:
		return a.custo > b.custo if caros else a.custo < b.custo)
	var ids: Array[StringName] = []
	for i in n:
		ids.append(StringName(lista[i % lista.size()].id))
	return ids


static func _assinatura(cat: CatalogoPasta, e: EstadoTelaPasta) -> StringName:
	for p: PoderDados in cat.poderes.values():
		if p.origem == e.montagem.scan.especie_id:
			return StringName(p.id)
	return &""


static func _nao_registrado(cat: CatalogoPasta, col: Colecao) -> StringName:
	for p: PoderDados in cat.poderes.values():
		if p.origem != &"rede" and not col.poderes_registrados.has(StringName(p.id)):
			return StringName(p.id)
	return &""


## Põe no deck, no lugar dos dois últimos, poderes registrados de elemento que o time não tem.
static func _trocar_por_sem_bonus(cat: CatalogoPasta, e: EstadoTelaPasta) -> void:
	var els := e.elementos_time()
	var achados: Array[PoderDados] = []
	for p: PoderDados in cat.poderes.values():
		if p.origem == &"rede" and Pasta.sem_bonus_de_elemento(p, els):
			achados.append(p)
	achados.sort_custom(func(a: PoderDados, b: PoderDados) -> bool: return a.id < b.id)
	for i in mini(2, achados.size()):
		if not e.montagem.poderes.is_empty():
			e.montagem.poderes.pop_back()
	for i in mini(2, achados.size()):
		_encaixar(cat, e, StringName(achados[i].id))


## Põe `id` no fim do deck tirando antes as últimas cartas que não deixariam caber no limite (quantidade e custo): a
## sugestão já enche o deck, e passar do limite abre a janela que cobre o aviso da situação.
static func _encaixar(cat: CatalogoPasta, e: EstadoTelaPasta, id: StringName) -> void:
	var deck := e.montagem.poderes
	var custo := func() -> int:
		var total: int = (cat.poderes[String(id)] as PoderDados).custo
		for outro: StringName in deck:
			total += (cat.poderes[String(outro)] as PoderDados).custo
		return total
	# A primeira carta fica: é ela que se repete na situação "repetida".
	while deck.size() > 1 and (deck.size() >= cat.ajustes.deck_max or custo.call() > cat.ajustes.orcamento_deck):
		deck.pop_back()
	deck.append(id)
