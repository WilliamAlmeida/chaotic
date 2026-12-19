class_name AmbienteCenario
extends RefCounted
## Monta as peças do ambiente vivo das regiões (frente G5, scripts/mundo/ambiente/) no nó do cenário: as miudezas do
## chão perto do jogador e o que for de cada região (fachos de sol no Bosque, gaivotas na Costa das Marés,
## redemoinhos e grãos de areia ao vento no Mar de Dunas). O CenarioTeralume chama no fim do
## _ready dele; nada aqui tem colisão nem entra na malha de navegação.


## Bandos de gaivotas (x, z, altura acima do chão, raio do voo) na cena da Costa das Marés: sobre a lagoa, a praia
## da chegada, o recife e o farol.
const GAIVOTAS_MARES: Array[Vector4] = [Vector4(-30.0, 20.0, 13.0, 14.0), Vector4(25.0, 30.0, 16.0, 16.0),
	Vector4(20.0, 80.0, 12.0, 12.0), Vector4(-50.0, 70.0, 17.0, 10.0)]
## No mundo de Teralume: um bando sobre a enseada da passagem para as Marés (o céu já avisa que ali é costa).
const GAIVOTAS_TERALUME: Array[Vector4] = [Vector4(0.0, 88.0, 24.0, 14.0)]
## Redemoinhos de areia na cena do Mar de Dunas (x, z, raio do passeio): longe da ruína e das trilhas, à vista da
## chegada e do campo de cristais.
const REDEMOINHOS_DUNAS: Array[Vector3] = [Vector3(-62.0, 24.0, 6.0), Vector3(15.0, -50.0, 12.0),
	Vector3(55.0, 30.0, 8.0), Vector3(-40.0, -40.0, 8.0), Vector3(-5.0, 45.0, 10.0)]


## Monta tudo no nó raiz de `ctx` (ContextoCenario).
static func montar(ctx: ContextoCenario) -> void:
	var miudezas := MiudezasChao.new()
	miudezas.configurar(ctx.geo, ctx.grade)
	ctx.raiz.add_child(miudezas)
	var bandos: Array[Vector4] = []
	var id := ctx.geo.id() if ctx.geo != null else &"teralume"
	if id == &"mares":
		bandos = GAIVOTAS_MARES
	elif id == &"teralume":
		bandos = GAIVOTAS_TERALUME
	if not bandos.is_empty():
		var lista: Array[Vector4] = []
		for b: Vector4 in bandos:
			lista.append(Vector4(b.x, b.y, ctx.altura(b.x, b.y) + b.z, b.w))
		ctx.raiz.add_child(Gaivotas.criar(lista))
	if id == &"teralume":
		ctx.raiz.add_child(RaiosSol.criar(ctx.geo, ctx.grade))
	elif id == &"dunas":
		ctx.raiz.add_child(Redemoinhos.criar(REDEMOINHOS_DUNAS, ctx.grade))
		ctx.raiz.add_child(GraosVento.new())
