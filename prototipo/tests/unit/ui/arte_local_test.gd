extends GdUnitTestSuite
## Arte da carta de Local (ArteLocal): cada um dos 16 estilos de obstáculo tem silhueta própria (nenhum cai no
## desenho da rocha) e cada um dos 8 Locais tem uma paisagem de fundo diferente.

const BASE := Vector2(100, 200)
const MEIA_LARGURA := 10.0
const ALTURA := 40.0
const CHAO := Color(0.4, 0.4, 0.4)


## Assinatura da silhueta: os pontos (relativos à base) e as cores de cada polígono.
func _assinatura(estilo: String) -> String:
	var partes := PackedStringArray()
	for parte in ArteLocal.forma_obstaculo(estilo, BASE, MEIA_LARGURA, ALTURA, CHAO):
		var pts: PackedVector2Array = parte["pontos"]
		var linha := PackedStringArray()
		for p in pts:
			linha.append("%.1f,%.1f" % [p.x - BASE.x, p.y - BASE.y])
		partes.append("%s|%s" % [";".join(linha), (parte["cor"] as Color).to_html()])
	return "/".join(partes)


func test_os_16_estilos_sao_conhecidos_e_tem_forma() -> void:
	assert_int(FormasCenario.ESTILOS_OBSTACULO.size()).is_equal(16)
	for estilo in FormasCenario.ESTILOS_OBSTACULO:
		assert_bool(ArteLocal.estilo_conhecido(estilo)).override_failure_message("estilo %s sem silhueta" % estilo).is_true()
		assert_array(ArteLocal.forma_obstaculo(estilo, BASE, MEIA_LARGURA, ALTURA, CHAO)).is_not_empty()


func test_cada_estilo_tem_silhueta_distinta() -> void:
	var vistas: Dictionary = {}
	for estilo in FormasCenario.ESTILOS_OBSTACULO:
		var a := _assinatura(estilo)
		assert_bool(vistas.has(a)).override_failure_message("%s repete a silhueta de %s" % [estilo, vistas.get(a, "")]).is_false()
		vistas[a] = estilo
	assert_int(vistas.size()).is_equal(16)


func test_estilo_desconhecido_cai_na_rocha() -> void:
	assert_bool(ArteLocal.estilo_conhecido("inexistente")).is_false()
	assert_str(_assinatura("inexistente")).is_equal(_assinatura("rocha"))


func test_cada_local_tem_paisagem_propria() -> void:
	var vistas: Dictionary = {}
	for arquivo in DirAccess.get_files_at("res://dados/locais"):
		if not arquivo.ends_with(".tres"):
			continue
		var loc := load("res://dados/locais/" + arquivo) as LocalDados
		assert_bool(ArteLocal.PAISAGENS.has(loc.paisagem)).is_true()
		assert_bool(vistas.has(loc.paisagem)).override_failure_message("%s repete a paisagem de %s" % [arquivo, vistas.get(loc.paisagem, "")]).is_false()
		vistas[loc.paisagem] = arquivo
	assert_int(vistas.size()).is_equal(8)
