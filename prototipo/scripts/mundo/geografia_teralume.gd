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
