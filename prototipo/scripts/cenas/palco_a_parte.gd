class_name PalcoAParte
extends PalcoCena
## Palco de uma cena que acontece em outro mundo 3D (CenaAParte): o quarto da abertura, o céu da luneta. O Leitor e o HUD
## são os do Salão, que espera por baixo.

## Chão desse mundo (a lente não passa dele).
var chao := 0.0


static func criar_em(mundo: Node3D, salao: Salao, p_chao := 0.0) -> PalcoAParte:
	var p := PalcoAParte.new()
	p.chao = p_chao
	p.definir(mundo, salao.explorador, salao.camera, salao.get_node_or_null(^"HUD") as CanvasLayer)
	return p


func altura_chao(_x: float, _z: float) -> float:
	return chao


## A câmera do jogo está em outro mundo e nunca deixou de ser a dele.
func devolver_camera() -> void:
	pass
