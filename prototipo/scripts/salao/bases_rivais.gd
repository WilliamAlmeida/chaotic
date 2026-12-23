class_name BasesRivais
extends Node3D
## Bases dos seis rivais no Salão (cena bases_rivais.tscn; plano de finalização v1, G1): um semicírculo de pedestais
## no miradouro da Arena de Desafios (production/planos/salao-expandido.md), do 1º degrau (à esquerda de quem chega
## pela ponte) ao último (à direita), cada um mais alto que o anterior. Cada base (BaseRival) mostra o rival e o
## estado dele na escada (Jogo.estado.npcs_vencidos e npcs_conhecidos). Chegar na frente de uma base destravada faz
## o rival reagir e mostra a dica; o botão de interagir pede o desafio (`desafio_pedido`, o Salão abre a Pré-luta).
## Bloqueada, o aviso diz o que falta: vencer o anterior ou, para o rival ainda não encontrado (silhueta escura, H1),
## onde procurá-lo.
## Posições no espaço do marcador Bases da Arena (os marcadores LugarN da cena; +Z aponta para a ponte).

## O jogador pediu para desafiar o rival desta base (destravado).
signal desafio_pedido(npc: NpcDados)
## O Explorador chegou perto de outra base (null = saiu de perto de todas).
signal base_mudou(base: BaseRival)

const CENA := "res://cenas/salao/bases_rivais.tscn"
const CENA_BASE := "res://cenas/salao/base_rival.tscn"
## Onde o semicírculo das bases fica no Salão.
const LUGAR := ^"Extensoes/ArenaDesafios/Bases"

## Distância (m, no plano) do ponto na frente da base em que ela fica "ao alcance".
@export var raio_interacao := 1.25

## Base ao alcance do Explorador (null se nenhuma).
var base_proxima: BaseRival

var _bases: Array[BaseRival] = []
var _salao: Salao
var _dica: DicaInteracao


## Cria as bases no Salão, no miradouro da Arena de Desafios, e já mostra a escada atual. Devolve a peça.
static func criar(salao: Salao) -> BasesRivais:
	var b := (load(CENA) as PackedScene).instantiate() as BasesRivais
	b._salao = salao
	salao.add_child(b)
	b.global_transform = (salao.get_node(LUGAR) as Node3D).global_transform
	if Jogo.estado != null:
		b.mostrar(Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos)
	return b


## Põe cada rival da escada na sua base, com o estado dele (desconhecido, bloqueado, disponível, vencido).
## `conhecidos` = EstadoJogo.npcs_conhecidos (null = os do jogo atual).
func mostrar(ordem: Array[NpcDados], vencidos: Array[StringName], conhecidos: Variant = null) -> void:
	var lista_conhecidos := EscadaNpcs._lista(conhecidos)
	for i in ordem.size():
		var lugar := get_node_or_null("Lugar%d" % (i + 1)) as Marker3D
		if lugar == null:
			continue
		var base: BaseRival = _bases[i] if i < _bases.size() else null
		if base == null:
			base = (load(CENA_BASE) as PackedScene).instantiate() as BaseRival
			lugar.add_child(base)
			_bases.append(base)
		var sit := EscadaNpcs.situacao(ordem[i], ordem, vencidos, lista_conhecidos)
		var desconhecido := sit == EscadaNpcs.Situacao.DESCONHECIDO
		var estado := MiniaturaRival.Estado.BLOQUEADO if desconhecido else MiniaturaRival.estado_da_situacao(sit)
		base.definir(ordem[i], estado, desconhecido)


## Base de um rival (null se não está nas bases).
func base(npc: NpcDados) -> BaseRival:
	for b in _bases:
		if b.npc == npc:
			return b
	return null


## Duas bases vizinhas dão as costas uma para a outra (ou voltam para a frente).
func brigar(a: BaseRival, b: BaseRival, brigadas: bool, de_uma_vez := false) -> void:
	if a == null or b == null:
		return
	a.virar(OuvinteCenas.rumo(b.global_position, a.global_position) if brigadas else NAN, de_uma_vez)
	b.virar(OuvinteCenas.rumo(a.global_position, b.global_position) if brigadas else NAN, de_uma_vez)


## Duas bases vizinhas ficam de frente uma para a outra, conversando.
func conversar(a: BaseRival, b: BaseRival) -> void:
	if a == null or b == null:
		return
	a.virar(OuvinteCenas.rumo(a.global_position, b.global_position), true)
	b.virar(OuvinteCenas.rumo(b.global_position, a.global_position), true)


## Todas as bases, na ordem da escada.
func bases() -> Array[BaseRival]:
	return _bases


## Base ao alcance de `p` (mundo): a mais perto do ponto na frente dela, dentro do raio (null se nenhuma).
func base_perto(p: Vector3) -> BaseRival:
	var melhor: BaseRival = null
	var menor := raio_interacao
	for b in _bases:
		var f := b.ponto_frente()
		var d := Vector2(f.x - p.x, f.z - p.z).length()
		if d <= menor:
			menor = d
			melhor = b
	return melhor


## Pede o desafio da base (o mesmo que apertar o botão de interagir na frente dela). Bloqueada só avisa.
func interagir(b: BaseRival) -> void:
	if b == null:
		return
	if b.destravada():
		b.reagir()
		desafio_pedido.emit(b.npc)
	elif _salao != null:
		_salao.mostrar_mensagem("%s: %s" % [b.npc.nome, EscadaNpcs.requisito(b.npc, Dados.npcs_em_ordem(),
			Jogo.estado.npcs_vencidos)])


func _ready() -> void:
	_criar_dica()


func _physics_process(_delta: float) -> void:
	var nova: BaseRival = null
	if _salao != null and _pode_interagir():
		nova = base_perto(_salao.explorador.global_position)
	if nova != base_proxima:
		base_proxima = nova
		if nova != null:
			nova.reagir()
		_atualizar_dica()
		base_mudou.emit(nova)


func _unhandled_input(event: InputEvent) -> void:
	if base_proxima == null or not event.is_action_pressed(&"expl_interagir") or not _pode_interagir():
		return
	get_viewport().set_input_as_handled()
	interagir(base_proxima)


func _pode_interagir() -> bool:
	return Entrada.em(Entrada.Contexto.EXPLORACAO) and _salao.camada_aberta() == null \
		and _salao.estacao_proxima == &"" and not _salao.explorador.sentado


## Dica na parte de baixo da tela (no lugar do aviso das estações): tag do botão + "Desafiar <rival>".
func _criar_dica() -> void:
	if _salao == null:
		return
	var hud := _salao.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		_dica = DicaInteracao.criar(hud)


func _atualizar_dica() -> void:
	if _dica == null:
		return
	if base_proxima == null:
		_dica.esconder()
		return
	if base_proxima.destravada():
		_dica.mostrar("Desafiar %s" % base_proxima.npc.nome)
	else:
		_dica.mostrar("%s  •  %s" % [base_proxima.npc.nome, EscadaNpcs.requisito(base_proxima.npc,
			Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos)], false)


## Texto da dica visível ("" se escondida; testes).
func texto_dica() -> String:
	return _dica.texto() if _dica != null else ""
