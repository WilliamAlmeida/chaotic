class_name MaoCartas
extends Node
## Deck de ataques em combate: 3 cartas na mão (como no card game).
## Usar uma carta libera o espaço, que recarrega e compra a próxima do deck.
## Quando o deck acaba, o descarte é embaralhado e vira o novo deck.
## A cada round (e no round refeito) monte, descarte e mão são juntados e reembaralhados
## com o gerador &"mao_x" injetado (combate-na-rede.md R1, TR-mao-002; ADR-0005).

const TAMANHO := 3

## Gerador do domínio &"mao_a"/&"mao_b", injetado pelo Lutador. null = sem embaralhar.
var rng: RandomNumberGenerator
var ajustes: AjustesCombate
var compra: Array[PoderDados] = []
var descarte: Array[PoderDados] = []
## null = espaço vazio (recarregando).
var slots: Array[PoderDados] = [null, null, null]
var recarga: Array[float] = [0.0, 0.0, 0.0]
var recarga_total: Array[float] = [1.0, 1.0, 1.0]

var _deck: Array[PoderDados] = []


## atraso_inicial > 0 faz a mão começar "recarregando" (quem perde a iniciativa).
func iniciar(deck: Array[PoderDados], atraso_inicial: float) -> void:
	_deck.assign(deck)
	reiniciar(atraso_inicial)


## Novo round (ou round refeito): o deck inteiro volta ao monte, é reembaralhado e a mão é reposta.
func reiniciar(atraso_inicial: float) -> void:
	compra.assign(_deck)
	_embaralhar(compra)
	descarte.clear()
	for i in TAMANHO:
		slots[i] = null
		recarga[i] = atraso_inicial
		recarga_total[i] = maxf(atraso_inicial, 0.01)
		if atraso_inicial <= 0.0:
			_comprar(i)


func processar(delta: float) -> void:
	for i in TAMANHO:
		if slots[i] != null:
			continue
		recarga[i] -= delta
		if recarga[i] <= 0.0:
			_comprar(i)


func pode_usar(i: int) -> bool:
	return slots[i] != null


## Retira a carta do espaço i. O tempo de recarga cresce com o custo da carta
## e diminui com a Mente do monstro (mult_recarga).
func usar(i: int, mult_recarga: float) -> PoderDados:
	if ajustes == null:
		ajustes = AjustesCombate.new()
	var atk := slots[i]
	slots[i] = null
	descarte.append(atk)
	recarga_total[i] = Atributos.recarga_carta_base(atk.custo, ajustes) * mult_recarga
	recarga[i] = recarga_total[i]
	return atk


## Encurta a recarga de um espaço (passiva Rastro Quente).
func acelerar(i: int, fator: float) -> void:
	recarga[i] *= fator
	recarga_total[i] *= fator


## Diminui a recarga do espaço que está há mais tempo esperando (passivas de recarga).
func reduzir_maior_recarga(segundos: float) -> void:
	var escolhido := -1
	var maior := 0.0
	for i in TAMANHO:
		if slots[i] == null and recarga[i] > maior:
			maior = recarga[i]
			escolhido = i
	if escolhido >= 0:
		recarga[escolhido] = maxf(0.0, recarga[escolhido] - segundos)


func progresso_recarga(i: int) -> float:
	if slots[i] != null:
		return 1.0
	return clampf(1.0 - recarga[i] / recarga_total[i], 0.0, 1.0)


func _comprar(i: int) -> void:
	if compra.is_empty():
		if descarte.is_empty():
			return
		compra.assign(descarte)
		descarte.clear()
		_embaralhar(compra)
	slots[i] = compra.pop_back()


func _embaralhar(lista: Array[PoderDados]) -> void:
	if rng != null:
		Sorteio.embaralhar(lista, rng)
