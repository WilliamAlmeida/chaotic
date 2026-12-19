extends GdUnitTestSuite
## Junção das malhas da travessia (frente G5; desempenho-2026-12-19.md, gargalo 3): FusorMalhas junta peças por
## material sem mudar a geometria; FusaoTravessia troca as pedras fixas por uma malha por trecho e mantém as colisões;
## VisualFundidoBloqueio mostra a malha única com o bloqueio fechado e devolve as partes para a animação ao abrir.

const CENA_BLOQUEIO := preload("res://cenas/mundo/bloqueio.tscn")
const ESPINHEIRO := preload("res://dados/bloqueios/espinheiro_seco.tres")
const NEVOA := preload("res://dados/bloqueios/nevoa_densa.tres")

var _raiz: Node3D


func before_test() -> void:
	Jogo.novo_jogo(7)
	_raiz = auto_free(Node3D.new())
	add_child(_raiz)


func after_test() -> void:
	Jogo.novo_jogo(0)


func _cor(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func _caixa(cor: Color, pos: Vector3) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.material = _cor(cor)
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = pos
	return mi


## A malha guarda a cor de vértice com 8 bits por canal: compara com folga.
func _tem_cor(cores: PackedColorArray, c: Color) -> bool:
	for k: Color in cores:
		if absf(k.r - c.r) < 0.01 and absf(k.g - c.g) < 0.01 and absf(k.b - c.b) < 0.01:
			return true
	return false


func test_pecas_simples_dividem_uma_superficie_com_a_cor_no_vertice() -> void:
	var f := FusorMalhas.new(FusorMalhas.material_cor_vertice())
	var a := _caixa(Color(0.4, 0.4, 0.3), Vector3(2, 0, 0))
	var b := _caixa(Color(0.2, 0.5, 0.2), Vector3(-2, 0, 0))
	assert_bool(f.acrescentar(a, a.transform)).is_true()
	assert_bool(f.acrescentar(b, b.transform)).is_true()
	var m := f.malha()
	assert_int(m.get_surface_count()).is_equal(1)
	var arr := m.surface_get_arrays(0)
	var n_caixa := (a.mesh as BoxMesh).get_mesh_arrays()[Mesh.ARRAY_VERTEX].size() as int
	assert_int((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()).is_equal(n_caixa * 2)
	var cores := arr[Mesh.ARRAY_COLOR] as PackedColorArray
	assert_bool(_tem_cor(cores, Color(0.4, 0.4, 0.3))).is_true()
	assert_bool(_tem_cor(cores, Color(0.2, 0.5, 0.2))).is_true()
	# A posição de cada peça vai para os vértices (a caixa da direita fica toda em x > 1).
	var aabb := m.get_aabb()
	assert_float(aabb.position.x).is_equal_approx(-2.5, 0.001)
	assert_float(aabb.end.x).is_equal_approx(2.5, 0.001)
	a.free()
	b.free()


func test_material_transparente_ou_que_brilha_fica_numa_superficie_propria() -> void:
	var f := FusorMalhas.new(FusorMalhas.material_cor_vertice())
	var a := _caixa(Color(0.4, 0.4, 0.3), Vector3.ZERO)
	var b := _caixa(Color(0.5, 0.4, 0.2, 0.85), Vector3.ONE)
	((b.mesh as BoxMesh).material as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var c := _caixa(Color(1.0, 0.7, 0.3), Vector3.ONE * 2.0)
	var mc := (c.mesh as BoxMesh).material as StandardMaterial3D
	mc.emission_enabled = true
	mc.emission = Color(1.0, 0.7, 0.3)
	for mi: MeshInstance3D in [a, b, c]:
		f.acrescentar(mi, mi.transform)
	assert_int(f.n_superficies()).is_equal(3)
	assert_object(f.malha().surface_get_material(1)).is_same((b.mesh as BoxMesh).material)
	for mi: MeshInstance3D in [a, b, c]:
		mi.free()


func test_travessia_troca_as_pedras_por_malhas_e_mantem_as_colisoes() -> void:
	var t := Node3D.new()
	_raiz.add_child(t)
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	corpo.add_child(forma)
	corpo.add_child(_caixa(Color(0.4, 0.4, 0.3), Vector3.ZERO))
	t.add_child(corpo)
	for i: int in 20:
		var pedra := _caixa(Color(0.36, 0.35, 0.31) if i % 2 == 0 else Color(0.29, 0.29, 0.26), Vector3(i * 2.0, 0, 0))
		pedra.add_child(_caixa(Color(0.25, 0.42, 0.2), Vector3.UP))
		t.add_child(pedra)
	var r := FusaoTravessia.new(t).fundir()
	assert_int(r["pecas"]).is_equal(41)
	assert_int(r["malhas"]).is_equal(1)
	var restantes := t.find_children("*", "MeshInstance3D", true, false).filter(
			func(n: Node) -> bool: return not n.is_queued_for_deletion() and (n as MeshInstance3D).mesh != null)
	assert_int(restantes.size()).is_equal(1)
	assert_object(forma.get_parent()).is_same(corpo)
	assert_bool(is_instance_valid(corpo)).is_true()


func test_bloqueio_fechado_mostra_a_malha_unica_e_aberto_devolve_as_partes() -> void:
	var b := CENA_BLOQUEIO.instantiate() as Bloqueio
	b.dados = NEVOA
	b.id_bloqueio = &"teste:nevoa"
	_raiz.add_child(b)
	var esp := CENA_BLOQUEIO.instantiate() as Bloqueio
	esp.dados = ESPINHEIRO
	esp.id_bloqueio = &"teste:espinheiro"
	_raiz.add_child(esp)
	var v := VisualFundidoBloqueio.ligar(esp)
	assert_object(v).is_not_null()
	assert_int(v.n_partes()).is_greater(50)
	assert_int(v.mesh.get_surface_count()).is_less_equal(4)
	assert_bool(v.visible).is_true()
	var partes := esp.visual.get_children().filter(func(n: Node) -> bool: return n != v)
	assert_bool(partes.all(func(n: Node) -> bool: return not (n as Node3D).visible)).is_true()
	# Abrir: as partes voltam (a animação de arder usa elas) e a malha única some.
	esp.abrir(true)
	assert_bool(v.visible).is_false()
	assert_bool(partes.all(func(n: Node) -> bool: return (n as Node3D).visible)).is_true()
	# Um bloqueio de uma peça só não ganha a malha única.
	assert_object(VisualFundidoBloqueio.ligar(b)).is_null()


func test_bloqueio_temporario_que_fecha_volta_para_a_malha_unica() -> void:
	var esp := CENA_BLOQUEIO.instantiate() as Bloqueio
	esp.dados = ESPINHEIRO
	esp.id_bloqueio = &"teste:espinheiro2"
	_raiz.add_child(esp)
	var v := VisualFundidoBloqueio.ligar(esp)
	esp.abrir(false)
	assert_bool(v.visible).is_false()
	esp.fechar()
	assert_bool(v.visible).is_true()
	var partes := esp.visual.get_children().filter(func(n: Node) -> bool: return n != v)
	assert_bool(partes.all(func(n: Node) -> bool: return not (n as Node3D).visible)).is_true()
