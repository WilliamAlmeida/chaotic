extends EstadoJogo
## Dublê de teste: o EstadoJogo com campos @export que ainda não existem (como os que outra frente acrescenta no
## fim de estado_jogo.gd). Serve para provar que o codec salva campo novo sem mudar o código do save.

@export var degrau_escada: int = 0
@export var derrotas_por_npc: Dictionary[StringName, int] = {}
@export var notas: Array[String] = []
@export var cor_favorita: Color = Color.WHITE
@export var posicao: Vector3 = Vector3.ZERO
