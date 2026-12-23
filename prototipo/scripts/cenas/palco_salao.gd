class_name PalcoSalao
extends PalcoCena
## Palco do Salão: o Leitor, a câmera e o HUD de lá, com o Lume da CenasSalao.

var _lume: Companheiro


static func do_salao(salao: Salao, p_lume: Companheiro) -> PalcoSalao:
	var p := PalcoSalao.new()
	p._lume = p_lume
	p.definir(salao, salao.explorador, salao.camera, salao.get_node_or_null(^"HUD") as CanvasLayer)
	return p


func lume() -> Companheiro:
	return _lume
