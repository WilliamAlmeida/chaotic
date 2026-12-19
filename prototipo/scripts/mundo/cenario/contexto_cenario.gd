class_name ContextoCenario
extends RefCounted
## O que as peças do cenário (MarcosTeralume, AguaTeralume, EnfeitesTeralume, PaisagemTeralume, MoitasTeralume,
## LimiteTeralume) dividem: o nó raiz onde penduram o que montam, a geografia e o relevo da cena, os corpos de
## colisão `Obstaculos` e `Finos` e os lugares já ocupados por peças com colisão.

## Nó do cenário (CenarioTeralume): pai de tudo o que as peças montam.
var raiz: Node3D
var geo: GeografiaRegiao
var grade: GradeAltura
## Colisão dos enfeites grandes (entra na malha de navegação).
var obstaculos: StaticBody3D
## Colisão dos pilares finos (grupo `fino`: a câmera não encolhe atrás deles).
var finos: StaticBody3D
## Pontos (x, z, raio) já ocupados por peças com colisão (não deixar duas coladas fecharem passagem).
var ocupados: Array[Vector3] = []


## Cria os corpos `Obstaculos` e `Finos` como os primeiros filhos de `raiz`.
func _init(no_raiz: Node3D, geografia: GeografiaRegiao, relevo: GradeAltura) -> void:
	raiz = no_raiz
	geo = geografia
	grade = relevo
	obstaculos = StaticBody3D.new()
	obstaculos.name = "Obstaculos"
	raiz.add_child(obstaculos)
	finos = StaticBody3D.new()
	finos.name = "Finos"
	finos.add_to_group(Regiao.GRUPO_FINO)
	raiz.add_child(finos)


## true na cena do mundo único de Teralume (marcos, lago, paisagem, capim, trilhas e anel do limite só entram nela).
func e_teralume() -> bool:
	return geo == null or geo.id() == &"teralume"


## Altura do chão (a mesma da malha).
func altura(x: float, z: float) -> float:
	return grade.altura_em(x, z)


## Menor altura do chão num círculo de 16 pontos em volta de (x, z).
func menor_altura_em_volta(x: float, z: float, raio: float) -> float:
	var menor := INF
	for i: int in 16:
		var a := TAU * i / 16.0
		menor = minf(menor, altura(x + cos(a) * raio, z + sin(a) * raio))
	return menor


## Cor de sombra da região `regiao` (dados/regioes).
static func sombra(regiao: StringName) -> Color:
	var b := Dados.regiao(regiao)
	return b.cor_sombra if b != null else FormasCenario.SOMBRA_PADRAO


## Cor de sombra da região de Teralume no ponto (x, z).
static func sombra_em(x: float, z: float) -> Color:
	return sombra(MapaTeralume.regiao_em(x, z)["id"])


## Cilindro de colisão em pé com a base em `base`.
static func cilindro(corpo: StaticBody3D, base: Vector3, raio: float, alto: float) -> void:
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = alto
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = base + Vector3(0, alto * 0.5, 0)
	corpo.add_child(cs)


## Caixa de colisão centrada em `centro`, girada `giro` em Y (o lado X da caixa fica na direção do giro).
static func caixa_col(corpo: StaticBody3D, centro: Vector3, tamanho: Vector3, giro: float) -> void:
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.transform = Transform3D(Basis(Vector3.UP, giro), centro)
	corpo.add_child(cs)
