class_name PalcoQuarto
extends PalcoCena
## Palco da abertura: o Quarto, num mundo 3D à parte. O Leitor e o HUD são os do Salão, que espera por baixo.


static func do_quarto(quarto: Quarto, salao: Salao) -> PalcoQuarto:
	var p := PalcoQuarto.new()
	p.definir(quarto, salao.explorador, salao.camera, salao.get_node_or_null(^"HUD") as CanvasLayer)
	return p


func altura_chao(_x: float, _z: float) -> float:
	return 0.0


## A câmera do jogo está em outro mundo e nunca deixou de ser a dele.
func devolver_camera() -> void:
	pass
