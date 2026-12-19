class_name VisualFundidoBloqueio
extends MeshInstance3D
## Malha única do visual de um Bloqueio fechado (frente G5): o espinheiro tem ~100 galhos, cada um uma chamada de
## desenho. Enquanto o bloqueio está fechado e parado, esta malha (uma superfície por material) aparece no lugar das
## partes, que ficam escondidas; ao abrir, as partes voltam para fazer a animação de abertura (arder, estourar,
## sumir) e esta some; ao fechar de novo (temporários), troca outra vez. Fica dentro de `Visual`, então o tremor e o
## esconder do Bloqueio valem para ela também. Não muda colisão, navegação nem a marca dourada.

var _bloqueio: Bloqueio
var _partes: Array[MeshInstance3D] = []


## Liga a malha única no bloqueio `b` (nada se o visual dele não tiver partes para juntar).
static func ligar(b: Bloqueio) -> VisualFundidoBloqueio:
	if b == null or b.visual == null:
		return null
	var fusor := FusorMalhas.new()
	var partes: Array[MeshInstance3D] = []
	for f: Node in b.visual.get_children():
		var mi := f as MeshInstance3D
		if mi == null or mi.get_child_count() > 0:
			continue
		if fusor.acrescentar(mi, mi.transform):
			partes.append(mi)
	if partes.size() < 2:
		return null
	var v := VisualFundidoBloqueio.new()
	v.name = "Fundido"
	v.mesh = fusor.malha()
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v._bloqueio = b
	v._partes = partes
	b.visual.add_child(v)
	b.abriu.connect(v._ao_abrir)
	b.fechou.connect(v._ao_fechar)
	v._mostrar(not b.aberto)
	return v


## Quantas partes a malha substitui.
func n_partes() -> int:
	return _partes.size()


func _ao_abrir(_b: Bloqueio) -> void:
	_mostrar(false)


func _ao_fechar(_b: Bloqueio) -> void:
	_mostrar(true)


## true: a malha única aparece e as partes somem; false: o contrário (para a animação de abertura).
func _mostrar(fundido: bool) -> void:
	visible = fundido
	for p: MeshInstance3D in _partes:
		if is_instance_valid(p):
			p.visible = not fundido
