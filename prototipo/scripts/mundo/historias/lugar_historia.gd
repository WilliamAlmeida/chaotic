class_name LugarHistoria
extends Node3D
## O lugar da história de uma região (cenas de ferramentas/gerar_lugares.py; design/conteudo/historia-completa.md, seção 6).
## Cuida do que é igual nos quatro: onde fica, o que se lê ou se faz de perto e a lembrança. Cada lugar herda daqui e diz o
## que há nele; quem conta a história da criatura é a HistoriaRegional.

const PASTA := "res://cenas/mundo/lugares/"
## Região -> [cena, (x, z) no mundo, giro (graus), altura do piso (NAN = acima do chão mais alto), meia medida (x, z)].
const LUGARES := {
	&"mares": ["casas_costa", Vector2(20, 2), 180.0, -0.1, Vector2(7, 6)],
	&"cinzas": ["forja_cla", Vector2(-64, 50), 65.0, NAN, Vector2(4.2, 4.2)],
	&"dunas": ["caravana_dunas", Vector2(-84, -37), 0.0, NAN, Vector2(0.5, 0.5)],
	&"rocha": ["oficina_pedra", Vector2(-110, -13.2), 0.0, NAN, Vector2(0.5, 0.3)],
}
## Áreas (x, z, raio) em que o cenário não planta nada.
const AREAS := {
	&"mares": [Vector3(20, 1, 10.5)],
	&"cinzas": [Vector3(-64, 50, 8.0)],
	&"dunas": [Vector3(-84, -37, 8.5)],
	&"rocha": [Vector3(-110, -10.5, 6.5)],
}
## Distância (m) em que o Lume repara no lugar.
const PERTO := 13.0

var regiao: StringName
var mundo: MundoTeralume
var falas: FalasHistoria
## Tocando agora (null = nenhuma).
var lembranca: Lembranca
## O que se faz de perto: {ponto: Vector3 (local), raio, acao, titulo, texto, faz: Callable, quando: Callable}.
var leituras: Array[Dictionary] = []

var _dica: DicaInteracao
var _perto := -1
var _tela: TelaLeitura


static func ocupa(id: StringName, p: Vector2, raio: float) -> bool:
	for a: Vector3 in AREAS.get(id, []):
		if p.distance_to(Vector2(a.x, a.y)) < a.z + raio:
			return true
	return false


## Põe o lugar da região `id` em `travessia` (entra na navegação pré-calculada com ela).
static func criar(travessia: TravessiaTeralume, id: StringName) -> LugarHistoria:
	var d: Array = LUGARES[id]
	var l := (load(PASTA + d[0] + ".tscn") as PackedScene).instantiate() as LugarHistoria
	l.regiao = id
	l.rotation.y = deg_to_rad(d[2])
	var em: Vector2 = d[1]
	var y: float = d[3]
	if is_nan(y):
		y = -INF
		var meia: Vector2 = d[4]
		for x in [-meia.x, 0.0, meia.x]:
			for z in [-meia.y, 0.0, meia.y]:
				var q := l.basis * Vector3(x, 0, z)
				y = maxf(y, travessia.altura(em.x + q.x, em.y + q.z))
		y += 0.06
	l.position = Vector3(em.x, y, em.y)
	travessia.add_child(l)
	return l


func ligar(p_mundo: MundoTeralume, p_falas: FalasHistoria) -> void:
	mundo = p_mundo
	falas = p_falas
	if _dica == null:
		_dica = DicaInteracao.criar(mundo.get_node(^"HUD"))
	leituras.clear()
	_preparar()
	atualizar()


# --- O que cada lugar diz ------------------------------------------------------------------------------------------

## Enche `leituras` (chamar `leitura`).
func _preparar() -> void:
	pass


## Mostra e esconde o que muda com a história.
func atualizar() -> void:
	pass


## Desenho da lembrança, a tela (posição local e largura) e onde ficam o Leitor e o Lume (locais).
func _figuras() -> FigurasDeLuz:
	return null


func _tela_de_luz() -> Array:
	return [Vector3(0, 1.9, -1.5), 3.6, Vector3(0, 0, 2.4), Vector3(1.0, 1.5, 2.0)]


## Alvos a mais para a cena da lembrança.
func _alvos() -> Dictionary:
	return {}


## Fala do Lume ao ver o lugar pela primeira vez.
func _fala_de_chegada() -> StringName:
	return &""


# --- Comum -----------------------------------------------------------------------------------------------------------

func leitura(ponto: Vector3, acao: String, titulo: String, texto: String, quando := Callable(), raio := 2.0) -> void:
	leituras.append({"ponto": ponto, "acao": acao, "titulo": titulo, "texto": texto, "quando": quando, "raio": raio, "faz": Callable()})


func acao_em(ponto: Vector3, acao: String, faz: Callable, quando := Callable(), raio := 2.0) -> void:
	leituras.append({"ponto": ponto, "acao": acao, "faz": faz, "quando": quando, "raio": raio})


## Ponto local -> mundo.
func em(x: float, y: float, z: float) -> Vector3:
	return to_global(Vector3(x, y, z))


## O mesmo, no chão do mundo (fora do piso).
func no_chao(x: float, z: float) -> Vector3:
	var p := to_global(Vector3(x, 0, z))
	p.y = mundo.altura_chao(p.x, p.z)
	return p


func vista() -> bool:
	return Lembranca.vista(regiao)


## A criatura daqui já fez a virada dela?
func virou() -> bool:
	return Jogo.estado.cenas_vistas.has(HistoriaRegional.marca_da(regiao))


## Toca a lembrança daqui (null = não há).
func lembrar() -> Lembranca:
	if is_instance_valid(lembranca):
		return lembranca
	var d := _tela_de_luz()
	var tela := to_global(d[0])
	var pe := to_global(d[2])
	var e := mundo.explorador
	var rumo := OuvinteCenas.rumo(pe, tela)
	e.teleportar(Transform3D(Basis(Vector3.UP, rumo), pe + Vector3.UP * 0.05))
	mundo.camera.iniciar_exploracao(e, rumo)
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.lume.ir_ao_palco(to_global(d[3]), tela, true)
	lembranca = Lembranca.tocar(mundo, regiao, _figuras(), global_transform * Transform3D(Basis.IDENTITY, d[0]), d[1], _alvos())
	if lembranca != null:
		lembranca.acabou.connect(func(_primeira: bool) -> void: atualizar())
	return lembranca


func _process(_delta: float) -> void:
	if mundo == null:
		return
	var p := mundo.explorador.global_position
	if _fala_de_chegada() != &"" and p.distance_to(global_position) <= PERTO:
		falas.dizer(_fala_de_chegada())
	var nova := perto_de(p)
	if nova == _perto:
		return
	_perto = nova
	if nova >= 0:
		_dica.mostrar(leituras[nova]["acao"])
	else:
		_dica.esconder()


## Índice do que está ao alcance de `p` (-1 = nada).
func perto_de(p: Vector3) -> int:
	if not Entrada.em(Entrada.Contexto.EXPLORACAO) or is_instance_valid(_tela) or is_instance_valid(lembranca):
		return -1
	var melhor := -1
	var menor := INF
	for i in leituras.size():
		var l := leituras[i]
		var quando: Callable = l["quando"]
		var d := p.distance_to(to_global(l["ponto"]))
		if d < menor and d <= float(l["raio"]) and (not quando.is_valid() or quando.call()):
			menor = d
			melhor = i
	return melhor


func _unhandled_input(event: InputEvent) -> void:
	if _perto < 0 or not event.is_action_pressed(&"expl_interagir") or not Entrada.em(Entrada.Contexto.EXPLORACAO):
		return
	get_viewport().set_input_as_handled()
	usar(_perto)


## Lê ou faz o item `i`.
func usar(i: int) -> void:
	var l := leituras[i]
	if (l["faz"] as Callable).is_valid():
		(l["faz"] as Callable).call()
	else:
		_tela = TelaLeitura.abrir(mundo.get_node(^"HUD"), l["titulo"], l["texto"])
