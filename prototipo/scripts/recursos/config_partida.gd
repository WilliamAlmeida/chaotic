class_name ConfigPartida
extends Resource
## Tudo o que uma batalha precisa: os dois lutadores e o Local.

@export var jogador: ConfigLutador
@export var inimigo: ConfigLutador
@export var local: LocalDados
## O Local foi sorteado (a carta escolhida era "aleatório").
@export var local_sorteado := false
## IA contra IA, sem janela de resultado (modo --simular).
## Semente da luta (ADR-0005).
@export var semente := 0
@export var simulacao := false
