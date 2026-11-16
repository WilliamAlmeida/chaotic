class_name ContextoDano
extends RefCounted
## Entrada de Combate.calcular_dano (combate-na-rede.md, fórmula dano_golpe). Só dados: nada de nós.

## Dano da carta (ou do golpe básico).
var dano_base := 0.0
## Σ (bonus_elemento[e] + modificador_local[e]) dos elementos que o atacante possui.
var elemental := 0.0
## Multiplicador do clima lógico da arena sobre o elemental (A3). 1 sem clima.
var f_clima := 1.0
var mult_elemental_passiva := 1.0
## Dano extra da condição (efeito "dano_extra"), 0 se não vale.
var dano_extra_condicao := 0.0
## Chance de crítico do atacante (0 a 1).
var chance_critico := 0.0
## Escudo ativo do alvo.
var escudo := 0.0
## Passiva do atacante: float -> float (opcional).
var passiva_causado: Callable
## Passiva do alvo: float -> float (opcional).
var passiva_recebido: Callable
var ajustes: AjustesCombate
