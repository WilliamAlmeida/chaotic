class_name RegrasBestiario
extends RefCounted
## Regras puras do Bestiário (a tela das 15 espécies; plano de finalização v1, F3). Sem autoload: recebe a coleção, as
## espécies e as tabelas por parâmetro. Quem decide o que mostrar é esta classe; a tela só desenha.
## - Escaneada = o jogador tem ao menos uma carta da espécie. A melhor carta é a de maior soma de atributos.
## - "Onde": regiões onde a espécie aparece (RegrasViagem.ESPECIES, a mesma fonte do mapa "Para onde?").
## - Progresso por região: as mesmas contas do mapa (espécies escaneadas lá, RegrasViagem.especies_escaneadas).
## - Anciãs: as duas criaturas gigantes de Teralume; contam quando o nome do nó está em ancias_escaneadas.

## Anciãs do mundo: nome do nó da criatura (EstadoJogo.ancias_escaneadas) -> id da espécie. Um teste confere que os nós
## ainda existem nas cenas das regiões.
const ANCIAS := {
	&"Cinzas_Braseonte_Ancio": &"braseonte",
	&"Mares_Abissarca_Ancia": &"abissarca",
}
## Ordem das facções na grade (a primeira linha é a das Cinzas).
const ORDEM_FACCOES: Array[StringName] = [&"cinzas", &"mares", &"rocha", &"areia"]
## Região de cada facção (a pista de quem ainda não foi escaneado).
const REGIAO_DA_FACCAO := {&"cinzas": &"cinzas", &"mares": &"mares", &"rocha": &"rocha", &"areia": &"dunas"}
## Nome mostrado do estado da carta e a ordem de valor (empate na soma de atributos).
const NOMES_ESTADO := {&"auge": "NO AUGE", &"normal": "NORMAL", &"ferida": "FERIDA"}
const VALOR_ESTADO := {&"ferida": 0, &"normal": 1, &"auge": 2}
## Quantas habilidades inatas cada espécie mostra.
const MAX_HABILIDADES := 2


## As entradas do Bestiário, na ordem da grade (por facção, depois a do catálogo). `monstros` = espécies do catálogo;
## `scans` = coleção; `registrados` = poderes registrados (Colecao.poderes_registrados); `ancias` = nós de anciãs já
## escaneadas; `onde` = espécies por região (padrão: RegrasViagem.ESPECIES).
static func montar(monstros: Array[MonstroDados], scans: Array[ScanDados], registrados: Array[StringName],
		ancias: Array[StringName], onde: Dictionary = RegrasViagem.ESPECIES) -> Array[EntradaBestiario]:
	var ordenadas: Array = []
	for i: int in monstros.size():
		var m := monstros[i]
		if m != null:
			ordenadas.append([_rank_faccao(m), i, m])
	ordenadas.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var r: Array[EntradaBestiario] = []
	for item: Array in ordenadas:
		var m: MonstroDados = item[2]
		var e := EntradaBestiario.new()
		e.especie = m
		e.id = StringName(m.id)
		e.melhor = melhor_scan(scans, e.id)
		e.cartas = _contar_cartas(scans, e.id)
		e.escaneada = e.melhor != null
		e.regioes = regioes_da_especie(e.id, onde)
		e.regiao_pista = regiao_da_pista(m, e.regioes)
		e.ancia_vista = false
		for no: StringName in ANCIAS:
			if ANCIAS[no] == e.id and ancias.has(no):
				e.ancia_vista = true
		for p: PoderDados in m.poderes_assinatura:
			if p != null and registrados.has(StringName(p.id)):
				e.registradas.append(StringName(p.id))
		r.append(e)
	return r


## A melhor carta da espécie (maior soma de atributos; empate: o estado de mais valor); null se não há nenhuma.
static func melhor_scan(scans: Array[ScanDados], especie_id: StringName) -> ScanDados:
	var melhor: ScanDados = null
	for s: ScanDados in scans:
		if s == null or s.especie_id != especie_id:
			continue
		if melhor == null or _vale_mais(s, melhor):
			melhor = s
	return melhor


## Soma dos quatro atributos da carta.
static func soma_atributos(scan: ScanDados) -> int:
	var soma := 0
	for chave: String in Regras.ATRIBUTOS:
		soma += int(scan.atributo(chave))
	return soma


## Espécies escaneadas e total: Vector2i(escaneadas, total).
static func progresso(entradas: Array[EntradaBestiario]) -> Vector2i:
	var n := 0
	for e: EntradaBestiario in entradas:
		if e.escaneada:
			n += 1
	return Vector2i(n, entradas.size())


## Coleção completa (todas as espécies escaneadas).
static func completo(entradas: Array[EntradaBestiario]) -> bool:
	var p := progresso(entradas)
	return p.y > 0 and p.x == p.y


## Anciãs já escaneadas: Vector2i(escaneadas, total).
static func progresso_ancias(ancias: Array[StringName]) -> Vector2i:
	var n := 0
	for no: StringName in ANCIAS:
		if ancias.has(no):
			n += 1
	return Vector2i(n, ANCIAS.size())


## Escaneadas por região, na ordem do mapa: [{"regiao": id, "vistas": n, "total": n}]. Mesma conta do mapa.
static func progresso_regioes(scans: Array[ScanDados], onde: Dictionary = RegrasViagem.ESPECIES) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for id: StringName in RegrasViagem.REGIOES:
		r.append({"regiao": id, "vistas": RegrasViagem.especies_escaneadas(id, scans),
			"total": (onde.get(id, []) as Array).size()})
	return r


## Regiões onde a espécie aparece, na ordem do mapa.
static func regioes_da_especie(especie_id: StringName, onde: Dictionary = RegrasViagem.ESPECIES) -> Array[StringName]:
	var r: Array[StringName] = []
	for id: StringName in RegrasViagem.REGIOES:
		if (onde.get(id, []) as Array).has(especie_id):
			r.append(id)
	return r


## Região da pista: a da facção da espécie, se ela aparece lá; senão a primeira onde aparece; &"" se não aparece.
static func regiao_da_pista(m: MonstroDados, regioes: Array[StringName]) -> StringName:
	if regioes.is_empty():
		return &""
	if m != null and m.faccao != null:
		var da_faccao: StringName = REGIAO_DA_FACCAO.get(StringName(m.faccao.id), &"")
		if regioes.has(da_faccao):
			return da_faccao
	return regioes[0]


## Texto de uma lista: "A", "A e B", "A, B e C". `nomes` traduz cada id (id sem nome usa o próprio id); com
## `minusculas`, só o primeiro item fica com inicial maiúscula (períodos e climas); `vazio` se a lista é vazia.
static func lista_texto(ids: Array, nomes: Dictionary, minusculas := false, vazio := "—") -> String:
	var itens: PackedStringArray = []
	for id: Variant in ids:
		var nome := str(nomes.get(id, String(id)))
		itens.append(nome.to_lower() if minusculas else nome)
	if itens.is_empty():
		return vazio
	var texto := itens[0] if itens.size() == 1 else ", ".join(itens.slice(0, itens.size() - 1)) + " e " + itens[itens.size() - 1]
	return texto.left(1).to_upper() + texto.substr(1) if minusculas else texto


## Nome do estado da carta ("NO AUGE", "NORMAL", "FERIDA").
static func texto_estado(estado: StringName) -> String:
	return str(NOMES_ESTADO.get(estado, NOMES_ESTADO[&"normal"]))


## "7 de 15" (contadores).
static func texto_contador(p: Vector2i) -> String:
	return "%d de %d" % [p.x, p.y]


static func _vale_mais(a: ScanDados, b: ScanDados) -> bool:
	var sa := soma_atributos(a)
	var sb := soma_atributos(b)
	if sa != sb:
		return sa > sb
	return int(VALOR_ESTADO.get(a.estado, 0)) > int(VALOR_ESTADO.get(b.estado, 0))


static func _contar_cartas(scans: Array[ScanDados], especie_id: StringName) -> int:
	var n := 0
	for s: ScanDados in scans:
		if s != null and s.especie_id == especie_id:
			n += 1
	return n


static func _rank_faccao(m: MonstroDados) -> int:
	if m.faccao == null:
		return ORDEM_FACCOES.size()
	var i := ORDEM_FACCOES.find(StringName(m.faccao.id))
	return i if i >= 0 else ORDEM_FACCOES.size()
