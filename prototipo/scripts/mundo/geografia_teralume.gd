class_name GeografiaTeralume
extends GeografiaRegiao
## Geografia do mundo único de Teralume (440 m, as 5 regiões por setores): só repassa ao MapaTeralume e às cores do
## TerrenoTeralume, como era antes do plano de regiões. Some quando todas as regiões tiverem cena própria (E5).


func id() -> StringName:
	return &"teralume"


func lado() -> float:
	return 440.0


func tem_colisao(x: float, z: float) -> bool:
	return x * x + z * z <= TerrenoTeralume.RAIO_COLISAO * TerrenoTeralume.RAIO_COLISAO


func altura(x: float, z: float) -> float:
	return MapaTeralume.altura(x, z)


func pesos(x: float, z: float) -> PackedFloat32Array:
	return MapaTeralume.pesos(x, z)


func cor_do_chao(x: float, z: float, h: float, nm: Vector3, w: PackedFloat32Array, regioes: Array[BiomaDados],
		semente: int) -> Color:
	return TerrenoTeralume.cor_do_chao(x, z, h, nm, w, regioes, semente)


func nivel_mar() -> float:
	return MapaTeralume.MAR_NIVEL


func regiao_em(x: float, z: float) -> Dictionary:
	return MapaTeralume.regiao_em(x, z)


## Água rasa do lago, das poças e da Costa é água; fora d'água, a região de maior peso (o recife e o cânion são
## pedra).
func superficie_em(x: float, z: float, h: float) -> StringName:
	if Vector2(x, z).distance_to(MapaTeralume.LAGO) < MapaTeralume.LAGO_RAIO and h < MapaTeralume.LAGO_NIVEL - 0.05:
		return &"agua"
	for p: Vector4 in MapaTeralume.POCAS:
		if Vector2(x, z).distance_to(Vector2(p.x, p.y)) < p.z + 0.4:
			return &"agua"
	var w := MapaTeralume.pesos(x, z)
	if w[2] > 0.3 and h < MapaTeralume.MAR_NIVEL - 0.05:
		return &"agua"
	match StringName(MapaTeralume.regiao_em(x, z)["id"]):
		MapaTeralume.BOSQUE:
			return &"grama"
		MapaTeralume.MARES:
			return &"pedra" if Vector2(x, z).length() > 141.0 else &"areia"
		MapaTeralume.DUNAS:
			return &"areia"
	return &"pedra"


func em_liquido(x: float, z: float, folga := 0.0) -> bool:
	return MapaTeralume.em_liquido(x, z, folga)


func ocupado(x: float, z: float, raio: float) -> bool:
	# Grota Velha e segredos; e o desfiladeiro da passagem para as Cinzas.
	return TravessiaTeralume.ocupa(x, z, raio) \
			or Vector2(x, z).distance_to(MapaTeralume.PASSAGEM_CINZAS) < 10.0 + raio


func topo_estrutura(x: float, z: float, altura_fn: Callable) -> float:
	return SegredosTeralume.topo_estrutura(x, z, altura_fn)
