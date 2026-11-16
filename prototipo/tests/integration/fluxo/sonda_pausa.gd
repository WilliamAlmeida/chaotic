extends Node
## Sonda de teste: conta quadros de _process e _physics_process e disparos de um timer da árvore.

var processos := 0
var fisicas := 0
var timer_disparou := false


func _ready() -> void:
	get_tree().create_timer(0.1, false).timeout.connect(func() -> void: timer_disparou = true)


func _process(_delta: float) -> void:
	processos += 1


func _physics_process(_delta: float) -> void:
	fisicas += 1
