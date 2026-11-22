extends Node
## Sonda de teste: conta quadros de _process e _physics_process e disparos de um timer da árvore.

var processos := 0
var fisicas := 0
var timer_disparou := false


## Arma o timer de 0,1 s. O teste chama logo antes de pausar: armado no _ready, um quadro lento de
## carregamento (arena pesada) deixava o timer disparar antes da pausa e o teste falhava sem motivo.
func armar() -> void:
	get_tree().create_timer(0.1, false).timeout.connect(func() -> void: timer_disparou = true)


func _process(_delta: float) -> void:
	processos += 1


func _physics_process(_delta: float) -> void:
	fisicas += 1
