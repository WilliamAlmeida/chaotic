class_name Estado
extends Node
## Um estado do Lutador (filho de MaquinaEstados). Só o estado atual roda fisica().

var lutador: Lutador
var maquina: MaquinaEstados
## Falso quando o estado posiciona o lutador sozinho (salto), sem move_and_slide.
var usa_fisica := true


func entrar(_dados: Dictionary) -> void:
	pass


func sair() -> void:
	pass


## Retorna a velocidade horizontal desejada neste quadro.
func fisica(_delta: float) -> Vector3:
	return Vector3.ZERO
