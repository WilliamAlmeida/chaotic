extends Node
## Autoload "Dados": dá acesso às cartas do catálogo (res://dados/catalogo.tres) por id
## e monta loadouts. Carta nova: crie o .tres em res://dados/<tipo>/ e adicione ao catálogo.
## Os Resources devolvidos são SOMENTE LEITURA por contrato (use duplicate_deep() para uma cópia).
## As constantes de regra (atributos, elementos) ficam em Regras; números de ajuste em Ajustes*.

const catalogo: Catalogo = preload("res://dados/catalogo.tres")

## id -> recurso, na ordem do catálogo.
var monstros: Dictionary[String, MonstroDados] = {}
var poderes: Dictionary[String, PoderDados] = {}
var equipamentos: Dictionary[String, EquipamentoDados] = {}
var canticos: Dictionary[String, CanticoDados] = {}
var locais: Dictionary[String, LocalDados] = {}
var npcs: Dictionary[String, NpcDados] = {}
var _ajustes: Dictionary[String, Resource] = {}


func _ready() -> void:
	for m in catalogo.monstros:
		monstros[m.id] = m
	for a in catalogo.poderes:
		poderes[a.id] = a
	for e in catalogo.equipamentos:
		equipamentos[e.id] = e
	for c in catalogo.canticos:
		canticos[c.id] = c
	for l in catalogo.locais:
		locais[l.id] = l
	for n in catalogo.npcs:
		npcs[n.id] = n
	for aj in catalogo.ajustes:
		_ajustes[aj.resource_path.get_file().get_basename()] = aj


## Espécie pelo id; null se não existir ("carta indisponível").
func monstro(id: StringName) -> MonstroDados:
	return monstros.get(String(id)) as MonstroDados


## Poder pelo id; null se não existir.
func poder(id: StringName) -> PoderDados:
	return poderes.get(String(id)) as PoderDados


## NPC pelo id; null se não existir.
func npc(id: StringName) -> NpcDados:
	return npcs.get(String(id)) as NpcDados


## Local pelo id; null se não existir.
func local(id: StringName) -> LocalDados:
	return locais.get(String(id)) as LocalDados


## Resource de ajustes do domínio (&"combate" -> AjustesCombate, &"mao"...); null se não existir.
func ajustes(tipo: StringName) -> Resource:
	return _ajustes.get(String(tipo)) as Resource


## NPCs do catálogo ordenados pela posição na escada.
func npcs_em_ordem() -> Array[NpcDados]:
	var lista: Array[NpcDados] = catalogo.npcs.duplicate()
	lista.sort_custom(func(a: NpcDados, b: NpcDados) -> bool: return a.posicao_escada < b.posicao_escada)
	return lista


## Sugere um deck que combine com os elementos do monstro, respeitando o orçamento.
func deck_sugerido(monstro: MonstroDados) -> Array[PoderDados]:
	var candidatos: Array[PoderDados] = catalogo.poderes.duplicate()
	candidatos.sort_custom(func(a, b): return _nota_ataque(a, monstro.elementos) > _nota_ataque(b, monstro.elementos))
	var deck: Array[PoderDados] = []
	var custo := 0
	for atk in candidatos:
		if deck.size() >= Regras.DECK_MAX:
			break
		if _nota_ataque(atk, monstro.elementos) > 0.0 and custo + atk.custo <= Regras.ORCAMENTO_DECK:
			deck.append(atk)
			custo += atk.custo
	if deck.size() < Regras.DECK_MIN:
		candidatos.sort_custom(func(a, b): return a.custo < b.custo)
		for atk in candidatos:
			if deck.size() >= Regras.DECK_MIN:
				break
			if not deck.has(atk) and custo + atk.custo <= Regras.ORCAMENTO_DECK:
				deck.append(atk)
				custo += atk.custo
	return deck


func _nota_ataque(atk: PoderDados, elementos_monstro: Array[String]) -> float:
	var nota := 1.0 if atk.bonus_elemento.is_empty() else 0.0
	for el in atk.bonus_elemento:
		if elementos_monstro.has(el):
			nota += 2.0 + atk.bonus_elemento[el] * 0.1
	if nota <= 0.0:
		return 0.0
	return nota + atk.custo * 0.2


## Loadout completo e aleatório para a IA (ou para as simulações).
func gerar_loadout_ia(excluir: MonstroDados = null) -> ConfigLutador:
	var opcoes := catalogo.monstros.filter(func(m): return m != excluir)
	var monstro: MonstroDados = opcoes.pick_random()
	# Prefere o Cântico da própria facção (ganha +15%), mas às vezes arrisca outro.
	var da_faccao := catalogo.canticos.filter(func(c): return c.faccao == monstro.faccao)
	var cfg := ConfigLutador.new()
	cfg.monstro = monstro
	cfg.equipamento = catalogo.equipamentos.pick_random()
	cfg.cantico = da_faccao.pick_random() if not da_faccao.is_empty() and randf() < 0.75 else catalogo.canticos.pick_random()
	cfg.deck = deck_sugerido(monstro)
	return cfg
