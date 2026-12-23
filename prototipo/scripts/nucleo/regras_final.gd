class_name RegrasFinal
extends RefCounted
## Regras puras do final do jogo (plano de finalização v1, F1): quando a tela "Campeão da Rede" aparece e as
## estatísticas que ela mostra. Sem autoload: recebe a escada (Dados.npcs_em_ordem), o EstadoJogo e o total de
## espécies do catálogo; a tela (TelaFinal) e o Salão só leem daqui.

## Chaves do dicionário de estatisticas().
const RIVAIS := "rivais"
const RIVAIS_TOTAL := "rivais_total"
const ESPECIES := "especies"
const ESPECIES_TOTAL := "especies_total"
const CARTAS := "cartas"
const CRIATURAS := "criaturas"
const HABILIDADES := "habilidades"
const EQUIPAMENTOS := "equipamentos"
const CENARIOS := "cenarios"
const TEMPO := "tempo"


## true = mostrar o final agora: o último degrau da escada (o campeão) foi vencido e o final ainda não apareceu.
## Escada vazia nunca mostra.
static func deve_mostrar(ordem: Array[NpcDados], vencidos: Array[StringName], final_visto: bool) -> bool:
	var ultimo := EscadaNpcs.ultimo(ordem)
	return not final_visto and ultimo != null and vencidos.has(StringName(ultimo.id))


## O mesmo que deve_mostrar, lendo do estado (null = não mostra).
static func deve_mostrar_estado(estado: EstadoJogo, ordem: Array[NpcDados]) -> bool:
	return estado != null and deve_mostrar(ordem, estado.npcs_vencidos, estado.final_visto)


## Espécies diferentes na coleção (duas cartas da mesma espécie contam uma vez).
static func especies_escaneadas(colecao: Colecao) -> int:
	if colecao == null:
		return 0
	var vistas: Dictionary = {}
	for s in colecao.scans:
		if s != null and s.especie_id != &"":
			vistas[s.especie_id] = true
	return vistas.size()


## Cartas no Acervo: criaturas escaneadas, habilidades registradas, equipamentos e Cenários.
static func contar_cartas(colecao: Colecao) -> int:
	if colecao == null:
		return 0
	return colecao.scans.size() + colecao.poderes_registrados.size() + colecao.equipamentos.size() \
		+ colecao.locais.size()


## Estatísticas da tela final. `total_especies` = espécies do catálogo (Dados.monstros.size()).
static func estatisticas(estado: EstadoJogo, ordem: Array[NpcDados], total_especies: int) -> Dictionary:
	var colecao: Colecao = estado.colecao if estado != null else null
	var vencidos: Array[StringName] = estado.npcs_vencidos if estado != null else ([] as Array[StringName])
	return {
		RIVAIS: EscadaNpcs.quantos_vencidos(ordem, vencidos),
		RIVAIS_TOTAL: ordem.size(),
		ESPECIES: especies_escaneadas(colecao),
		ESPECIES_TOTAL: total_especies,
		CARTAS: contar_cartas(colecao),
		CRIATURAS: colecao.scans.size() if colecao != null else 0,
		HABILIDADES: colecao.poderes_registrados.size() if colecao != null else 0,
		EQUIPAMENTOS: colecao.equipamentos.size() if colecao != null else 0,
		CENARIOS: colecao.locais.size() if colecao != null else 0,
		TEMPO: maxf(0.0, estado.tempo_jogo) if estado != null and is_finite(estado.tempo_jogo) else 0.0,
	}


## Linhas da tela final: [rótulo, valor, detalhe] na ordem em que aparecem.
static func linhas(e: Dictionary) -> Array[PackedStringArray]:
	var lista: Array[PackedStringArray] = []
	lista.append(PackedStringArray(["Guardiões vencidos", "%d de %d" % [int(e.get(RIVAIS, 0)), int(e.get(RIVAIS_TOTAL, 0))],
		"a escada da Rede inteira"]))
	lista.append(PackedStringArray(["Espécies escaneadas", "%d de %d" % [int(e.get(ESPECIES, 0)),
		int(e.get(ESPECIES_TOTAL, 0))], _detalhe_especies(e)]))
	var detalhe_cartas := " · ".join(PackedStringArray([
		_contagem(int(e.get(CRIATURAS, 0)), "criatura", "criaturas"),
		_contagem(int(e.get(HABILIDADES, 0)), "habilidade", "habilidades"),
		_contagem(int(e.get(EQUIPAMENTOS, 0)), "equipamento", "equipamentos"),
		_contagem(int(e.get(CENARIOS, 0)), "Cenário", "Cenários")]))
	lista.append(PackedStringArray(["Cartas no Acervo", str(int(e.get(CARTAS, 0))), detalhe_cartas]))
	lista.append(PackedStringArray(["Tempo de jogo", formatar_tempo(float(e.get(TEMPO, 0.0))), "sem contar a Pausa"]))
	return lista


## "menos de 1 min", "42 min", "1 h 05 min".
static func formatar_tempo(segundos: float) -> String:
	if not is_finite(segundos) or segundos < 60.0:
		return "menos de 1 min"
	var minutos := int(segundos / 60.0)
	if minutos < 60:
		return "%d min" % minutos
	return "%d h %02d min" % [int(minutos / 60.0), minutos % 60]


static func _contagem(n: int, singular: String, plural: String) -> String:
	return "%d %s" % [n, singular if n == 1 else plural]


static func _detalhe_especies(e: Dictionary) -> String:
	var faltam := int(e.get(ESPECIES_TOTAL, 0)) - int(e.get(ESPECIES, 0))
	if faltam <= 0:
		return "todas registradas!"
	return "falta %d para completar" % faltam if faltam == 1 else "faltam %d para completar" % faltam
