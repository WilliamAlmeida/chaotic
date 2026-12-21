class_name EstrelasEstado
extends Control
## As estrelas do estado da carta como Control (cabeçalhos do Acervo e do Bestiário): desenha com DesenhoEstrelas e
## mostra o nome do estado na tooltip ("No Auge", "Normal", "Ferida"). Estado vazio = não desenha nada.

## &"ferida", &"normal", &"auge" ou &"" (nada).
@export var estado: StringName = &"normal":
	set(v):
		estado = v
		tooltip_text = RegrasEstadoCarta.nome(v) if v != &"" else ""
		queue_redraw()
## Raio de cada estrela (px).
@export var raio := 11.0:
	set(v):
		raio = v
		_medir()
## Encosta as estrelas à direita do espaço (cabeçalhos alinhados à direita).
@export var a_direita := true:
	set(v):
		a_direita = v
		queue_redraw()


func _ready() -> void:
	# Passa o mouse para a tooltip, sem roubar o clique de quem está embaixo.
	mouse_filter = Control.MOUSE_FILTER_PASS
	estado = estado
	_medir()


func _medir() -> void:
	custom_minimum_size = Vector2(DesenhoEstrelas.largura(raio) + 4.0, raio * 2.0 + 4.0)
	queue_redraw()


func _draw() -> void:
	if estado == &"":
		return
	var w := DesenhoEstrelas.largura(raio)
	var x := size.x - w - 2.0 if a_direita else 2.0
	DesenhoEstrelas.desenhar(self, Vector2(x, size.y * 0.5), estado, raio)
