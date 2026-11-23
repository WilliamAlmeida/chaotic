class_name TelaResultado
extends Control
## Camada de Resultado (fluxo-de-cenas R6, R9; ADR-0004): vitória ou derrota, placar de rounds, a carta
## de Local ganha na 1ª vitória sobre o NPC, Revanche e Voltar ao Salão. Funciona só com o controle (foco).

signal revanche_pedida
signal voltar_pedido

@onready var _titulo: Label = %Titulo
@onready var _detalhe: Label = %Detalhe
@onready var _recompensa: Label = %Recompensa
@onready var _revanche: Button = %Revanche
@onready var _voltar: Button = %Voltar


func _ready() -> void:
	_revanche.pressed.connect(revanche_pedida.emit)
	_voltar.pressed.connect(voltar_pedido.emit)
	_recompensa.visible = false
	_revanche.grab_focus.call_deferred()


## Preenche a tela com o resultado da luta.
func mostrar(resultado: ResultadoLuta) -> void:
	_titulo.text = "VITÓRIA!" if resultado.vitoria_jogador else "DERROTA"
	_titulo.add_theme_color_override("font_color",
		Tema.OURO_CLARO if resultado.vitoria_jogador else Color("#ff6b5a"))
	var linhas := PackedStringArray()
	if resultado.rounds != "":
		linhas.append("Rodadas: %s" % resultado.rounds)
	linhas.append("Duração: %ds" % int(resultado.tempo))
	_detalhe.text = "\n".join(linhas)
	_recompensa.visible = resultado.local_ganho != null
	if resultado.local_ganho != null:
		_recompensa.text = "Nova carta de Cenário: %s" % resultado.local_ganho.nome
	_revanche.grab_focus()
