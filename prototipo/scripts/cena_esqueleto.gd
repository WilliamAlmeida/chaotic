class_name CenaEsqueleto
extends Node
## Raiz placeholder de Região e Salão: cumpre o contrato configurar/ao_sair do Fluxo (ADR-0004).
## As stories de exploração e do Salão substituem estas cenas.

## Id da região (ou &"salao").
@export var id_cena: StringName = &"salao"
## Contexto recebido no último configurar.
var contexto: Dictionary = {}


## Chamado pelo Fluxo depois do add_child, antes do fade de entrada.
func configurar(ctx: Dictionary) -> void:
	contexto = ctx


## Chamado pelo Fluxo ao sair; a Região grava o próprio estado.
func ao_sair() -> void:
	if id_cena != &"salao":
		Jogo.salvar_estado_regiao(id_cena, Jogo.estado_regiao(id_cena))
