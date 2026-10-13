extends Node
## Autoload "Dados": dá acesso às cartas do catálogo (res://dados/catalogo.tres) por id
## e monta loadouts. Carta nova: crie o .tres em res://dados/<tipo>/ e adicione ao catálogo.


## Paleta dos elementos (docs/gui-conceito.md). "escura"/"clara" pintam as cartas de Ataque.
const ELEMENTOS := {
	"brasa": {"nome": "Brasa", "cor": Color("#ff5a2a"), "escura": Color("#5a1410"), "clara": Color("#ffb38a")},
	"tempestade": {"nome": "Tempestade", "cor": Color("#3fc8f0"), "escura": Color("#0f3446"), "clara": Color("#bff0ff")},
	"pedra": {"nome": "Pedra", "cor": Color("#d08a3c"), "escura": Color("#3d2410"), "clara": Color("#f0c890")},
	"mare": {"nome": "Maré", "cor": Color("#2f7fe0"), "escura": Color("#0e2a5c"), "clara": Color("#9fd4ff")},
}
const ATRIBUTOS := {"agilidade": "Agilidade", "forca": "Força", "mente": "Mente", "animo": "Ânimo"}

## Regras de montagem do deck de ataques (herdadas do card game: 20 pontos de orçamento).
const ORCAMENTO_DECK := 20
const DECK_MIN := 6
const DECK_MAX := 10

## Todas as cartas. Carregado em _ready (um preload aqui criaria um ciclo:
## o catálogo depende das classes de cartas, que usam este autoload).
var catalogo: Catalogo

## id -> recurso, na ordem do catálogo.
var monstros: Dictionary[String, MonstroDados] = {}
var ataques: Dictionary[String, AtaqueDados] = {}
var equipamentos: Dictionary[String, EquipamentoDados] = {}
var canticos: Dictionary[String, CanticoDados] = {}
var locais: Dictionary[String, LocalDados] = {}


func _ready() -> void:
	catalogo = load("res://dados/catalogo.tres")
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


func cor_elemento(elemento: String) -> Color:
	if ELEMENTOS.has(elemento):
		return ELEMENTOS[elemento]["cor"]
	return Color(0.95, 0.95, 0.95)


## Sugere um deck que combine com os elementos do monstro, respeitando o orçamento.
func deck_sugerido(monstro: MonstroDados) -> Array[AtaqueDados]:
	var candidatos: Array[AtaqueDados] = catalogo.ataques.duplicate()
	candidatos.sort_custom(func(a, b): return _nota_ataque(a, monstro.elementos) > _nota_ataque(b, monstro.elementos))
	var deck: Array[AtaqueDados] = []
	var custo := 0
	for atk in candidatos:
		if deck.size() >= DECK_MAX:
			break
		if _nota_ataque(atk, monstro.elementos) > 0.0 and custo + atk.custo <= ORCAMENTO_DECK:
			deck.append(atk)
			custo += atk.custo
	if deck.size() < DECK_MIN:
		candidatos.sort_custom(func(a, b): return a.custo < b.custo)
		for atk in candidatos:
			if deck.size() >= DECK_MIN:
				break
			if not deck.has(atk) and custo + atk.custo <= ORCAMENTO_DECK:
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
