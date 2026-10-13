class_name Cantico
extends Node
## Cargas e sequência do Cântico (mini-ritmo). O estado Cantando conduz a execução;
## aqui fica o que a HUD mostra: cargas, notas pedidas, progresso e tempo.

const TAMANHO_SEQUENCIA := 4
const TECLAS := ["mover_frente", "mover_esq", "mover_tras", "mover_dir"]

var dados: CanticoDados
var cargas := 0
var cargas_max := 0
var sequencia: Array[String] = []
var progresso := 0
var t := 0.0
var limite := 3.0


func iniciar(cantico: CanticoDados, quantidade: int) -> void:
	dados = cantico
	cargas = quantidade
	cargas_max = quantidade


func pode_iniciar() -> bool:
	return dados != null and cargas > 0


## Sorteia a sequência. Mente alta dá mais tempo para tocá-la.
func comecar(mente: float) -> void:
	t = 0.0
	progresso = 0
	limite = 2.6 + mente * 0.01
	sequencia.clear()
	for i in TAMANHO_SEQUENCIA:
		sequencia.append(TECLAS.pick_random())


func gastar_carga() -> void:
	cargas = maxi(0, cargas - 1)
