class_name LimiteTeralume
extends RefCounted
## Limite do mundo (corpo `Limite`): o anel de colisão atrás da borda de Teralume ou as quatro paredes atrás da área
## jogável de uma cena de região. Só segura o corpo; a vista já é segurada pelo relevo.

var _ctx: ContextoCenario


func _init(contexto: ContextoCenario) -> void:
	_ctx = contexto


## Anel de colisão de Teralume (o paredão, o recife e a duna alta já seguram a vista; isto segura o corpo). Fica em
## MapaTeralume.RAIO_LIMITE, onde a borda já é íngreme ou é o platô do recife.
func montar_anel() -> void:
	var limite := _corpo()
	var lados := 72
	var r := MapaTeralume.RAIO_LIMITE
	var largura := TAU * r / lados * 1.15
	for i: int in lados:
		var ang := TAU * i / lados
		var centro := Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		centro.y = _ctx.altura(centro.x, centro.z) + 10.0
		ContextoCenario.caixa_col(limite, centro, Vector3(largura, 60.0, 2.0), -ang + PI * 0.5)


## Limite quadrado de uma cena de região: paredes logo atrás da área jogável de meia largura `meio` (a serra segura a
## vista). Sem área (meio <= 0), nada.
func montar_quadrado(meio: float) -> void:
	if meio <= 0.0:
		return
	var limite := _corpo()
	var d := meio + 8.0
	for k: int in 4:
		var giro := PI * 0.5 * k
		var centro := Vector3(sin(giro) * d, 20.0, cos(giro) * d)
		ContextoCenario.caixa_col(limite, centro, Vector3(2.0 * d + 4.0, 80.0, 2.0), giro)


func _corpo() -> StaticBody3D:
	var limite := StaticBody3D.new()
	limite.name = "Limite"
	_ctx.raiz.add_child(limite)
	return limite
