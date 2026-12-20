extends "res://ferramentas/capturar_vistas_criaturas.gd"
## Mesmas vistas de capturar_vistas_criaturas.gd (frente, lado e costas, câmera ortográfica parada e a mesma luz), com
## uma folga extra no enquadramento para criaturas compridas cuja cauda saía da moldura na vista de lado (Velamar,
## Sirocal). Usada nas folhas antes/depois da frente H2b. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_vistas_folga.tscn -- --pasta=C:/... --id=velamar --folga=1.5

## Multiplica o tamanho do enquadramento (1 = o mesmo da ferramenta original).
var _folga := 1.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--folga="):
			_folga = float(arg.get_slice("=", 1))
	super._ready()


func _enquadrar(centro: Vector3, tamanho: float, distancia: float) -> void:
	super._enquadrar(centro, tamanho * _folga, distancia)
