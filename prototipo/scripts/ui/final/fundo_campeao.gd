class_name FundoCampeao
extends FundoCriatura
## Fundo da tela Final: o PalcoCampeao na arena do primeiro eco, em luz de fim de tarde.


func _criar_palco() -> LadoConfronto:
	return PalcoCampeao.new()
