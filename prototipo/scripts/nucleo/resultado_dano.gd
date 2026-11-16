class_name ResultadoDano
extends RefCounted
## Saída de Combate.calcular_dano.

## Dano do golpe já com o mínimo, antes do escudo (R2).
var dano := 0.0
var critico := false
## Parte absorvida pelo escudo.
var absorvido := 0.0
## O que chega à Energia.
var na_energia := 0.0
