extends GdUnitTestSuite
## Configuracao fixada do projeto: camadas, Jolt, 60 ticks, interpolacao, renderer (ADR-0005/0007/0008).
## Chave do motor 3D confirmada: physics/3d/physics_engine = "Jolt Physics".

const NOMES: Array[String] = ["terreno", "atores", "criaturas", "obstaculos", "zonas", "fino"]
const PROIBIDOS: Array[String] = ["randf(", "randi(", "randomize(", "seed(", ".shuffle(", ".pick_random("]


func test_nomes_das_camadas_3d() -> void:
	for i: int in NOMES.size():
		var chave: String = "layer_names/3d_physics/layer_%d" % (i + 1)
		assert_str(str(ProjectSettings.get_setting(chave, ""))).is_equal(NOMES[i])


func test_constantes_de_camadas_correspondem_aos_bits() -> void:
	assert_int(Camadas.TERRENO).is_equal(1)
	assert_int(Camadas.ATORES).is_equal(2)
	assert_int(Camadas.CRIATURAS).is_equal(4)
	assert_int(Camadas.OBSTACULOS).is_equal(8)
	assert_int(Camadas.ZONAS).is_equal(16)
	assert_int(Camadas.FINO).is_equal(32)


func test_fisica_e_renderer_fixados() -> void:
	assert_str(str(ProjectSettings.get_setting("physics/3d/physics_engine", ""))).is_equal("Jolt Physics")
	assert_int(int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 0))).is_equal(60)
	assert_bool(bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false))).is_true()
	assert_str(str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))).is_equal("gl_compatibility")
	assert_str(str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", ""))).is_equal("gl_compatibility")


func _escapar(s: String) -> String:
	return s.replace(".", "\\.").replace("(", "\\(")


func _varrer(pasta: String, achados: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	for arq: String in dir.get_files():
		if not arq.ends_with(".gd"):
			continue
		var texto: String = FileAccess.get_file_as_string(pasta.path_join(arq))
		for proibido: String in PROIBIDOS:
			# Chamada em instancia (rng.randf()) e permitida; so a global e proibida.
			var re: RegEx = RegEx.new()
			if proibido.begins_with("."):
				re.compile(_escapar(proibido))
			else:
				re.compile("(?<![\\w.])" + _escapar(proibido))
			if re.search(texto) != null:
				achados.append("%s: %s" % [arq, proibido])
	for sub: String in dir.get_directories():
		_varrer(pasta.path_join(sub), achados)


func test_varredura_sem_aleatoriedade_global() -> void:
	var achados: Array[String] = []
	for pasta: String in ["res://scripts/nucleo", "res://scripts/mundo", "res://scripts/luta"]:
		_varrer(pasta, achados)
	assert_array(achados).is_empty()
