class_name PlacarLutador
extends RefCounted
## Placar de um lutador na melhor de 3 e os números do desempate único (combate-na-rede.md R6, R15).
## Classe pura: a Batalha preenche os campos no fim do round e chama resolver_fim (ADR-0007).

enum Desfecho { VENCE_A, VENCE_B, REFAZER }

## Rounds vencidos.
var vitorias := 0
## Energia / Energia máxima no fim do round.
var fracao_energia := 1.0
## Dano causado no round e na luta (critérios 2 e 3 do desempate).
var dano_round := 0.0
var dano_luta := 0.0


## Resolve o fim de um round. perdeu_x: KO ou ring-out no tick. Os dois = empate: refeito uma vez
## (ja_refeito = false); o 2º empate e o fim por tempo vão para o desempate (Combate.desempatar).
static func resolver_fim(a: PlacarLutador, b: PlacarLutador, perdeu_a: bool, perdeu_b: bool,
		ja_refeito: bool, rng: RandomNumberGenerator) -> Desfecho:
	if perdeu_a and perdeu_b and not ja_refeito:
		return Desfecho.REFAZER
	if perdeu_a and not perdeu_b:
		return Desfecho.VENCE_B
	if perdeu_b and not perdeu_a:
		return Desfecho.VENCE_A
	return Desfecho.VENCE_A if Combate.desempatar(a, b, rng) else Desfecho.VENCE_B


## A luta acaba quando um lado chega a rounds_para_vencer (R6: 2).
static func luta_acabou(a: PlacarLutador, b: PlacarLutador, rounds_para_vencer: int) -> bool:
	return a.vitorias >= rounds_para_vencer or b.vitorias >= rounds_para_vencer
