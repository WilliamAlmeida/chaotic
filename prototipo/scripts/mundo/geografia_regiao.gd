class_name GeografiaRegiao
extends RefCounted
## Geografia de uma cena de região (plano de regiões, E1, 2026-12-13): o relevo, o tamanho do quadrado, a cor do
## chão e os arquivos pré-gerados (grade, malha e navegação) de UMA cena. Antes, tudo isso era constante do
## TerrenoTeralume e do MapaTeralume, presos ao mundo único de 440 m com as 5 regiões; agora cada cena de região
## (Teralume hoje, as Cinzas no piloto) diz qual geografia usa pelo id (`de`).
##
## Os pesos (`pesos`) são sempre 5, na ordem de MapaTeralume.IDS (bosque, cinzas, marés, rocha, dunas): o shader do
## chão (shaders/mundo_terreno.gdshader) lê esses canais para o detalhe de cada região. Uma cena de uma região só
## devolve 1 no canal dela.

## Pasta dos arquivos pré-gerados.
const PASTA := "res://cenas/mundo/"


## Geografia pelo id da cena de região (&"teralume" = o mundo único atual).
static func de(id: StringName) -> GeografiaRegiao:
	match id:
		&"teralume", &"":
			return GeografiaTeralume.new()
		&"cinzas":
			return GeografiaCinzas.new()
		&"mares":
			return GeografiaMares.new()
		&"dunas":
			return GeografiaDunas.new()
	push_error("GeografiaRegiao: geografia desconhecida '%s'; usando Teralume." % id)
	return GeografiaTeralume.new()


## Id da geografia (prefixo dos arquivos pré-gerados).
func id() -> StringName:
	return &""


## Lado do quadrado do relevo (m), centrado na origem.
func lado() -> float:
	return 250.0


## Distância entre amostras da grade (m).
func passo() -> float:
	return 2.0


## true se o ponto (x, z) recebe colisão (o que fica fora é paisagem atrás da borda).
func tem_colisao(_x: float, _z: float) -> bool:
	return true


## Altura do chão (m) no ponto.
func altura(_x: float, _z: float) -> float:
	return 0.0


## Pesos das 5 regiões no ponto (ordem de MapaTeralume.IDS), somando 1.
func pesos(_x: float, _z: float) -> PackedFloat32Array:
	return PackedFloat32Array([1.0, 0.0, 0.0, 0.0, 0.0])


## Cor de vértice do chão no ponto.
func cor_do_chao(_x: float, _z: float, h: float, nm: Vector3, w: PackedFloat32Array, regioes: Array[BiomaDados],
		semente: int) -> Color:
	return TerrenoTeralume.cor_base(h, nm, w, regioes, semente)


## Nível da água para o shader (m).
func nivel_mar() -> float:
	return -100.0


## As 5 regiões, na ordem dos pesos.
func biomas() -> Array[BiomaDados]:
	var r: Array[BiomaDados] = []
	for i: StringName in MapaTeralume.IDS:
		r.append(Dados.regiao(i))
	return r


## Região do mundo no ponto: {"id", "peso"} (a de maior peso). Numa cena de uma região só, sempre ela.
func regiao_em(x: float, z: float) -> Dictionary:
	var w := pesos(x, z)
	var i := 0
	for k: int in w.size():
		if w[k] > w[i]:
			i = k
	return {"id": MapaTeralume.IDS[i], "peso": w[i]}


## Superfície do chão (passos do som): &"grama", &"pedra", &"areia" ou &"agua".
func superficie_em(_x: float, _z: float, _h: float) -> StringName:
	return &"pedra"


## true dentro de um líquido (água ou lava): o cenário não planta nada aí.
func em_liquido(_x: float, _z: float, _folga := 0.0) -> bool:
	return false


## true se o ponto está numa área reservada (estruturas, segredos, passagens): sem enfeites.
func ocupado(_x: float, _z: float, _raio: float) -> bool:
	return false


## Topo de uma estrutura onde criaturas ficam em cima (ou NAN).
func topo_estrutura(_x: float, _z: float, _altura: Callable) -> float:
	return NAN


## Rio e poças de lava desta cena ({} = nenhum): {"centro": Vector2, "raio", "largura", "ang0", "ang1" (graus de
## atan2(z, x) em volta do centro), "nivel", "pocas": Array[Vector3] (x, z, raio)}.
func lava() -> Dictionary:
	return {}


## Água da cena ({} = nenhuma): {"nivel", "area": Rect2 (lagoa e mar perto), "mar_aberto_z" (daqui para o Sul, mar
## até o horizonte), "pocas": Array[Vector4] (x, z, raio, profundidade)}.
func agua() -> Dictionary:
	return {}


## "Raio" do mundo de Teralume a que o ponto corresponde (as camadas de enfeites foram calibradas por ele).
func r_virtual(x: float, z: float) -> float:
	return Vector2(x, z).length()


## Meio lado (m) da área jogável quadrada (0 = a cena usa outro limite, como o anel de Teralume).
func meio_util() -> float:
	return 0.0


## true se um enfeite da `forma` cabe no ponto (uma cena pode juntar cada tipo num canto dela, como os cristais ao
## Norte e as ossadas ao Sul do Mar de Dunas).
func aceita_enfeite(_forma: String, _x: float, _z: float) -> bool:
	return true


## Fator de quantidade dos enfeites (as camadas de dados/enfeites foram calibradas para um setor de Teralume).
func densidade() -> float:
	return 1.0


func caminho_grade() -> String:
	return PASTA + "%s_grade.res" % id()


func caminho_malha() -> String:
	return PASTA + "%s_terreno_malha.res" % id()


func caminho_navegacao() -> String:
	return PASTA + "%s_navegacao.res" % id()
