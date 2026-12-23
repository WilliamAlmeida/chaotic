class_name LenteLeitura
extends Node3D
## A lente de leitura do Posto. O Velamar a larga na margem do lago; chegar perto a pega, e chegar perto da mesa a põe no
## suporte. É a única coisa que o jogador carrega, e não ocupa nada: só fica marcada no save.

const PEGAR := 1.8
const VIDRO := Color(0.62, 0.9, 1.0)
const LATAO := Color(0.95, 0.74, 0.34)

var mundo: MundoTeralume
var falas: FalasHistoria

var _t := 0.0


static func criar(p_mundo: MundoTeralume, p_falas: FalasHistoria) -> LenteLeitura:
	var l := LenteLeitura.new()
	l.name = "LenteLeitura"
	l.mundo = p_mundo
	l.falas = p_falas
	p_mundo.add_child(l)
	var p := RegrasPosto.LENTE_NA_MARGEM
	l.global_position = Vector3(p.x, p_mundo.altura_chao(p.x, p.y) + 0.25, p.y)
	l._montar()
	l.atualizar()
	return l


## Está na margem, à espera de alguém?
func na_margem() -> bool:
	return visible


func atualizar() -> void:
	visible = RegrasPosto.lente(Jogo.estado.cenas_vistas) == RegrasPosto.Lente.NA_MARGEM
	set_process(visible)


func _process(delta: float) -> void:
	_t += delta
	rotation.y = _t * 0.8
	if mundo.explorador.global_position.distance_to(global_position) <= PEGAR:
		pegar()


func pegar() -> void:
	Jogo.marcar_cena_vista(RegrasPosto.LENTE_ACHADA)
	Som.tocar(&"ui_carta_nova")
	mundo.hud_exploracao.mostrar_aviso("LENTE DE LEITURA", Tema.OURO_CLARO, 40, mundo.get_viewport().get_visible_rect().size * Vector2(0.5, 0.3), 3.0)
	falas.dizer(&"lente", true)
	if Fluxo.cena() == mundo:
		Fluxo.autosalvar(&"cena")
	atualizar()


func _montar() -> void:
	var aro := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.17
	t.outer_radius = 0.215
	t.rings = 24
	t.ring_segments = 6
	aro.mesh = t
	aro.rotation.x = PI * 0.5
	aro.material_override = VeioMinerio.material_liso(LATAO)
	add_child(aro)
	var vidro := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.175
	c.bottom_radius = 0.175
	c.height = 0.03
	vidro.mesh = c
	vidro.rotation.x = PI * 0.5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(VIDRO, 0.65)
	vidro.material_override = m
	add_child(vidro)
	var luz := OmniLight3D.new()
	luz.light_color = VIDRO
	luz.light_energy = 1.4
	luz.omni_range = 3.5
	add_child(luz)
	# Um fio de luz, para se ver de longe na margem.
	var feixe := MeshInstance3D.new()
	var f := CylinderMesh.new()
	f.top_radius = 0.05
	f.bottom_radius = 0.16
	f.height = 3.0
	f.cap_top = false
	f.cap_bottom = false
	feixe.mesh = f
	var mf := ShaderMaterial.new()
	mf.shader = preload("res://shaders/salao_feixe.gdshader")
	mf.set_shader_parameter(&"cor", VIDRO)
	mf.set_shader_parameter(&"altura", 3.0)
	mf.set_shader_parameter(&"intensidade", 0.5)
	feixe.material_override = mf
	feixe.position.y = 1.5
	feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(feixe)
