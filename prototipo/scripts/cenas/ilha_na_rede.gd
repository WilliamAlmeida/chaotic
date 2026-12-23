class_name IlhaNaRede
extends Node3D
## Uma região mostrada pelo projetor da Arena durante uma cena: a ilha do mapa "Para onde?" girando devagar, com o nome
## embaixo. `esquecer` tira as últimas letras uma a uma, junto com a cor (como a criatura perdida); `lembrar` devolve.

const TEMPO_LETRA := 0.75
## Quanto da cor a ilha perde.
const SEM_COR := 0.9
const GIRO := 0.22

var ilha: Node3D
var placa: Label3D
var nome := ""
## Letras que já sumiram.
var faltando := 0

var _materiais: Array[ShaderMaterial] = []
var _tween: Tween


static func criar(pai: Node3D, id: StringName) -> IlhaNaRede:
	var i := IlhaNaRede.new()
	i.name = "IlhaNaRede"
	pai.add_child(i)
	i._montar(Dados.regiao(id))
	return i


func _process(delta: float) -> void:
	ilha.rotate_y(GIRO * delta)


func esquecer() -> void:
	_mudar(RegrasEsquecimento.LETRAS, SEM_COR)


func lembrar() -> void:
	_mudar(0, 0.0)


## Mostra o nome sem `letras` e a ilha sem `perda` da cor, de uma vez.
func definir(letras: int, perda: float) -> void:
	faltando = letras
	placa.text = RegrasEsquecimento.apagado(nome, letras)
	for m in _materiais:
		m.set_shader_parameter(&"desbotado", perda)


func _mudar(letras: int, perda: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	var de := faltando
	var cor_de := 0.0 if perda > 0.0 else SEM_COR
	var passos := absi(letras - de)
	for p in passos:
		var n := de + signi(letras - de) * (p + 1)
		_tween.tween_interval(TEMPO_LETRA)
		_tween.tween_callback(definir.bind(n, lerpf(cor_de, perda, float(p + 1) / passos)))


func _montar(regiao: BiomaDados) -> void:
	nome = regiao.nome
	ilha = regiao.ilha.instantiate() as Node3D
	add_child(ilha)
	# A cena da ilha é a mesma do mapa: aqui os materiais são cópias, para ela não perder a cor lá.
	var copias := {}
	for no in ilha.find_children("*", "GeometryInstance3D", true, false):
		var g := no as GeometryInstance3D
		var m := g.material_override as ShaderMaterial
		if m == null:
			continue
		if not copias.has(m):
			copias[m] = m.duplicate()
			_materiais.append(copias[m])
		g.material_override = copias[m]
	placa = Label3D.new()
	placa.font = Tema.fonte("titulo")
	placa.font_size = 96
	placa.outline_size = 18
	placa.pixel_size = 0.0032
	placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	placa.modulate = regiao.cor_destaque.lerp(Color.WHITE, 0.4)
	placa.outline_modulate = Color(0.05, 0.04, 0.12)
	placa.position.y = -1.08
	placa.no_depth_test = true
	add_child(placa)
	definir(0, 0.0)
