class_name AnelAetheris
extends Node3D
## Anel gravado no piso em volta do Núcleo (design/conteudo/historia-completa.md): riscos que nem o Leitor lê até a sexta
## luz, quando viram o nome antigo do mundo, repetido em volta. Quem manda revelar é o NucleoRede.

const NOME := "AETHERIS"
## Quantas vezes o nome cabe na volta e o que fica entre uma e outra.
const VOLTAS := 3
const SEPARADOR := "·"
const RAIO := 1.72
const ALTURA := 0.05
const COR_RISCO := Color(0.62, 0.66, 0.86)
const COR_LETRA := Color(0.75, 0.98, 1.0)
const COR_FAIXA := Color(0.09, 0.1, 0.24)
const LARGURA_FAIXA := 0.5
const TEMPO := 2.6

## 0 = só riscos; 1 = o nome inteiro.
var revelado := 0.0

var _letras: Array[Label3D] = []
var _riscos: Array[MeshInstance3D] = []


func _ready() -> void:
	_faixa()
	var texto := (NOME + SEPARADOR).repeat(VOLTAS)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 9
	for i in texto.length():
		var casa := Node3D.new()
		# A primeira cópia fica centrada para quem chega (+Z).
		casa.rotation.y = TAU * (i - (NOME.length() - 1) * 0.5) / texto.length()
		add_child(casa)
		_letras.append(_letra(casa, texto[i]))
		_riscos.append(_risco(casa, sorte, texto[i] == SEPARADOR))
	mostrar(0.0)


## Mostra de uma vez a fração `u` do nome.
func mostrar(u: float) -> void:
	revelado = u
	var volta := NOME.length() + 1
	for i in _letras.size():
		# As três cópias se formam juntas, da primeira letra à última.
		var vez := float(i % volta) / volta
		var a := smoothstep(vez * 0.7, vez * 0.7 + 0.3, u)
		_letras[i].visible = a > 0.0
		_letras[i].modulate.a = a
		_riscos[i].visible = a < 1.0
		_riscos[i].transparency = a


## Os riscos viram letras, uma a uma.
func revelar() -> void:
	create_tween().tween_method(mostrar, revelado, 1.0, TEMPO)


## Aro escuro de pedra onde tudo está gravado (cobre o desenho do piso por baixo).
func _faixa() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = COR_FAIXA
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 64:
		var a := Vector3.BACK.rotated(Vector3.UP, TAU * i / 64)
		var b := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 1) / 64)
		var de := RAIO - LARGURA_FAIXA * 0.5
		var ate := RAIO + LARGURA_FAIXA * 0.5
		for p: Vector3 in [a * de, b * de, b * ate, a * de, b * ate, a * ate]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var no := MeshInstance3D.new()
	no.name = "Faixa"
	no.mesh = st.commit()
	no.material_override = m
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.position.y = ALTURA - 0.008
	add_child(no)


func _letra(casa: Node3D, letra: String) -> Label3D:
	var l := Label3D.new()
	l.text = letra
	l.font = Tema.fonte("titulo")
	l.font_size = 120
	l.pixel_size = 0.0036
	l.outline_size = 0
	l.modulate = COR_LETRA
	l.double_sided = false
	l.position = Vector3(0, ALTURA + 0.004, RAIO)
	l.rotation.x = -PI * 0.5
	casa.add_child(l)
	return l


## De dois a quatro traços tortos, no lugar da letra.
func _risco(casa: Node3D, sorte: RandomNumberGenerator, curto: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in (1 if curto else sorte.randi_range(2, 4)):
		var meio := Vector3(sorte.randf_range(-0.09, 0.09), 0.0, sorte.randf_range(-0.09, 0.09))
		var rumo := Vector3.FORWARD.rotated(Vector3.UP, sorte.randf_range(-0.9, 0.9)) \
			* (0.05 if curto else sorte.randf_range(0.1, 0.18))
		var lado := rumo.normalized().cross(Vector3.UP) * 0.022
		var cantos := [meio - rumo, meio + lado, meio + rumo, meio - lado]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(cantos[k])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = COR_RISCO
	var no := MeshInstance3D.new()
	no.mesh = st.commit()
	no.material_override = m
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.position = Vector3(0, ALTURA, RAIO)
	casa.add_child(no)
	return no
