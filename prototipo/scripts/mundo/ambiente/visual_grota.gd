class_name VisualGrota
extends Node3D
## Visual de caverna da Grota Velha (frente H4): troca as caixas lisas que a TravessiaTeralume monta por rocha de
## verdade e dá ao lugar luz e ar próprios. Monta, num nó só (com script, então a FusaoTravessia não mexe nele):
## - "Rocha": paredões, molduras das bocas, rochedo do mirante, estalactites, estalagmites, entulho, cristais e fungos
##   (RochaGrota, EspeleotemasGrota, BrilhosGrota) numa malha de uma superfície, cel shading com contorno;
## - "Chao": a pele do chão com lajes, musgo e seixos (ChaoGrota), sem contorno e sem sombra;
## - "Halos": o brilho dos cristais no chão e na parede (aditivo) e as poucas luzes pontuais, sem sombra;
## - "Poeira" e "Nevoa": o ar (ArGrota).
## Colisão, navegação e bloqueios são os da TravessiaTeralume (que só monta as colisões dos paredões, arcos e
## rochedo).

const APARENCIA := preload("res://dados/enfeites/grota.tres")
const SHADER_ROCHA := preload("res://shaders/mundo_rocha_grota.gdshader")
const SHADER_CONTORNO := preload("res://shaders/mundo_contorno_grota.gdshader")
const SHADER_CHAO := preload("res://shaders/mundo_chao_grota.gdshader")
const SHADER_BRILHO := preload("res://shaders/mundo_brilho_grota.gdshader")
## Distância (m) além da qual a rocha e o chão deixam de ser desenhados.
const ALCANCE := 190.0

var aparencia: AparenciaGrota = APARENCIA
## Planta lida da Travessia (para testes e ferramentas).
var planta: PlantaGrota
## Quantas peças de cada tipo entraram (para testes e capturas).
var contagem: Dictionary = {}


## Monta o visual na Travessia `t` (depois de ela montar paredões, arcos e rochedo, antes da fusão de malhas).
static func montar(t: TravessiaTeralume) -> VisualGrota:
	var v := VisualGrota.new()
	v.name = "VisualGrota"
	v.planta = PlantaGrota.de_travessia(t)
	v._construir()
	t.add_child(v)
	return v


func _construir() -> void:
	var c := ConstrutorMalha.new()
	var rocha := RochaGrota.new(planta, aparencia, c)
	rocha.montar()
	var espeleo := EspeleotemasGrota.new(planta, aparencia)
	espeleo.sortear(rocha.beirais)
	espeleo.montar(c)
	var brilhos := BrilhosGrota.new(planta, aparencia)
	brilhos.sortear(rocha.face)
	brilhos.montar(c)
	contagem = {"espeleotemas": espeleo.pecas.size(), "aglomerados": brilhos.aglomerados.size(),
			"estalactites": espeleo.pecas.filter(func(p: Dictionary) -> bool: return p["tipo"] == &"estalactite").size()}
	var sombra := ContextoCenario.sombra(&"bosque")
	var mat_rocha := ShaderMaterial.new()
	mat_rocha.shader = SHADER_ROCHA
	mat_rocha.set_shader_parameter(&"cor_sombra", sombra)
	mat_rocha.set_shader_parameter(&"cor_musgo", aparencia.cor_musgo)
	mat_rocha.set_shader_parameter(&"altura_estrato", aparencia.altura_estrato)
	var contorno := ShaderMaterial.new()
	contorno.shader = SHADER_CONTORNO
	mat_rocha.next_pass = contorno
	var m_rocha := MeshInstance3D.new()
	m_rocha.name = "Rocha"
	m_rocha.mesh = c.malha()
	m_rocha.material_override = mat_rocha
	m_rocha.visibility_range_end = ALCANCE
	add_child(m_rocha)
	contagem["triangulos_rocha"] = (m_rocha.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	var mat_chao := ShaderMaterial.new()
	mat_chao.shader = SHADER_CHAO
	mat_chao.set_shader_parameter(&"cor_sombra", sombra)
	var m_chao := MeshInstance3D.new()
	m_chao.name = "Chao"
	m_chao.mesh = ChaoGrota.new(planta, aparencia).malha()
	m_chao.material_override = mat_chao
	m_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m_chao.visibility_range_end = ALCANCE * 0.5
	add_child(m_chao)
	var mat_brilho := ShaderMaterial.new()
	mat_brilho.shader = SHADER_BRILHO
	var m_halos := MeshInstance3D.new()
	m_halos.name = "Halos"
	m_halos.mesh = brilhos.malha_halos()
	m_halos.material_override = mat_brilho
	m_halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m_halos.visibility_range_end = 80.0
	add_child(m_halos)
	var k := 0
	for l: Dictionary in brilhos.luzes():
		var luz := OmniLight3D.new()
		luz.name = "Luz%d" % k
		luz.position = l["pos"]
		luz.light_color = l["cor"]
		luz.light_energy = aparencia.energia_luz
		luz.omni_range = aparencia.alcance_luz
		luz.omni_attenuation = 1.4
		luz.light_specular = 0.0
		luz.shadow_enabled = false
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 45.0
		luz.distance_fade_length = 10.0
		add_child(luz)
		k += 1
	var ar := ArGrota.new(planta, aparencia)
	add_child(ar.poeira())
	add_child(ar.nevoa())
