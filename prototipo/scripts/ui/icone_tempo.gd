class_name IconeTempo
extends Control
## Ícone de período ou de clima (IconesTempo) como nó de interface, para usar em contêineres (Portal da Rede).

enum Tipo { PERIODO, CLIMA }

@export var tipo := Tipo.PERIODO:
	set(v):
		tipo = v
		queue_redraw()
## Id do período (&"noite"...) ou do clima (&"vento"...).
@export var id: StringName = &"dia":
	set(v):
		id = v
		queue_redraw()
@export var lado := 28:
	set(v):
		lado = v
		custom_minimum_size = Vector2(lado, lado)
		queue_redraw()


## Ícone de período de `p_lado` px.
static func periodo(p: StringName, p_lado := 28) -> IconeTempo:
	return _novo(Tipo.PERIODO, p, p_lado)


## Ícone de clima de `p_lado` px.
static func clima(c: StringName, p_lado := 28) -> IconeTempo:
	return _novo(Tipo.CLIMA, c, p_lado)


static func _novo(p_tipo: Tipo, p_id: StringName, p_lado: int) -> IconeTempo:
	var ic := IconeTempo.new()
	ic.tipo = p_tipo
	ic.id = p_id
	ic.lado = p_lado
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return ic


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.46
	if tipo == Tipo.PERIODO:
		IconesTempo.periodo(self, c, r, id)
	else:
		IconesTempo.clima(self, c, r, id)
