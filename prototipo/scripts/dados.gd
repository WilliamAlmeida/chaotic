extends Node
## Autoload "Dados": dá acesso às cartas do catálogo (res://dados/catalogo.tres) por id
## e monta loadouts. Carta nova: crie o .tres em res://dados/<tipo>/ e adicione ao catálogo.
## As constantes de regra (atributos, elementos, deck) ficam em Regras.

const catalogo: Catalogo = preload("res://dados/catalogo.tres")

## id -> recurso, na ordem do catálogo.
var monstros: Dictionary[String, MonstroDados] = {}
var ataques: Dictionary[String, AtaqueDados] = {}
var equipamentos: Dictionary[String, EquipamentoDados] = {}
var canticos: Dictionary[String, CanticoDados] = {}
var locais: Dictionary[String, LocalDados] = {}


func _ready() -> void:
	for m in catalogo.monstros:
		monstros[m.id] = m
	for a in catalogo.ataques:
		ataques[a.id] = a
	for e in catalogo.equipamentos:
		equipamentos[e.id] = e
	for c in catalogo.canticos:
		canticos[c.id] = c
	for l in catalogo.locais:
		locais[l.id] = l


## Sugere um deck que combine com os elementos do monstro, respeitando o orçamento.
func deck_sugerido(monstro: MonstroDados) -> Array[AtaqueDados]:
	var candidatos: Array[AtaqueDados] = catalogo.ataques.duplicate()
	candidatos.sort_custom(func(a, b): return _nota_ataque(a, monstro.elementos) > _nota_ataque(b, monstro.elementos))
	var deck: Array[AtaqueDados] = []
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


func _nota_ataque(atk: AtaqueDados, elementos_monstro: Array[String]) -> float:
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
