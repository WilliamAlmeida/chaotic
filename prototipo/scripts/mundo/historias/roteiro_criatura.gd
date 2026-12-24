class_name RoteiroCriatura
extends Node
## Roteiro curto de uma criatura sem história própria (as que têm usam HistoriaCriatura.encenar, com os mesmos passos):
## conduz a criatura passo a passo e a devolve à rotina. Se ela some no meio, o roteiro acaba.

const LIMITE_IDA := 25.0
const CHEGADA := 1.0

var criatura: Criatura
var passos: Array = []
var depois := Callable()

var _t := 0.0


static func encenar(c: Criatura, p_passos: Array, p_depois := Callable()) -> RoteiroCriatura:
	var r := RoteiroCriatura.new()
	r.name = "Roteiro"
	r.criatura = c
	r.passos = p_passos.duplicate()
	r.depois = p_depois
	c.conduzir(true)
	c.add_child(r)
	r._comecar()
	return r


func _comecar() -> void:
	_t = 0.0
	if passos.is_empty():
		criatura.conduzir(false)
		if depois.is_valid():
			depois.call()
		queue_free()
		set_process(false)
		return
	var p: Array = passos[0]
	match String(p[0]):
		"ir":
			criatura.velocidade = p[2] if p.size() > 2 else 2.4
			criatura.ir_para(p[1])
		"gesto":
			criatura.parar()
			criatura.gesto(p[1], p[2])
		"olhar":
			criatura.parar()
			criatura.olhar_para(p[1])
		"faz":
			(p[1] as Callable).call()


func _process(delta: float) -> void:
	if criatura.fora_de_cena or passos.is_empty():
		return
	_t += delta
	var p: Array = passos[0]
	var acabou := true
	match String(p[0]):
		"ir":
			var d: Vector3 = p[1] - criatura.global_position
			acabou = Vector2(d.x, d.z).length() <= CHEGADA or _t >= LIMITE_IDA
		"gesto":
			acabou = _t >= float(p[2])
		"espera":
			acabou = _t >= float(p[1])
	if acabou:
		passos.pop_front()
		_comecar()
