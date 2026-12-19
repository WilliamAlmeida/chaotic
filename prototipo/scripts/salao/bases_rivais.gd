class_name BasesRivais
extends Node3D
## Bases dos seis rivais no Salão (cena bases_rivais.tscn; plano de finalização v1, G1): um semicírculo de pedestais
## atrás do portão do Desafiar, em volta do centro do portão, do 1º degrau (à esquerda de quem atravessa o portão) ao
## último (à direita), cada um mais alto que o anterior. Cada base (BaseRival) mostra o rival e o estado dele na escada
## (Jogo.estado.npcs_vencidos). Chegar na frente de uma base destravada faz o rival reagir e mostra a dica; o botão de
## interagir pede o desafio (`desafio_pedido`, o Salão abre a Pré-luta). Bloqueada, o aviso diz o que falta.
## Posições no espaço da estação Desafiar (os marcadores LugarN da cena).

## O jogador pediu para desafiar o rival desta base (destravado).
signal desafio_pedido(npc: NpcDados)

const CENA := "res://cenas/salao/bases_rivais.tscn"
const CENA_BASE := "res://cenas/salao/base_rival.tscn"

## Distância (m, no plano) do ponto na frente da base em que ela fica "ao alcance".
@export var raio_interacao := 1.25

## Base ao alcance do Explorador (null se nenhuma).
var base_proxima: BaseRival

var _bases: Array[BaseRival] = []
var _salao: Salao
var _dica: PanelContainer
var _dica_texto: Label
var _dica_glifo: GlifoBotao


## Cria as bases no Salão, alinhadas à estação Desafiar, e já mostra a escada atual. Devolve a peça.
static func criar(salao: Salao) -> BasesRivais:
	var b := (load(CENA) as PackedScene).instantiate() as BasesRivais
	b._salao = salao
	salao.add_child(b)
	var desafiar := salao.get_node_or_null(^"Estacoes/Desafiar") as Node3D
	if desafiar != null:
		b.global_transform = desafiar.global_transform
	if Jogo.estado != null:
		b.mostrar(Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos)
	return b


## Põe cada rival da escada na sua base, com o estado dele (bloqueado, disponível, vencido).
func mostrar(ordem: Array[NpcDados], vencidos: Array[StringName]) -> void:
	for i in ordem.size():
		var lugar := get_node_or_null("Lugar%d" % (i + 1)) as Marker3D
		if lugar == null:
			continue
		var base: BaseRival = _bases[i] if i < _bases.size() else null
		if base == null:
			base = (load(CENA_BASE) as PackedScene).instantiate() as BaseRival
			lugar.add_child(base)
			_bases.append(base)
		var sit := EscadaNpcs.situacao(ordem[i], ordem, vencidos)
		base.definir(ordem[i], MiniaturaRival.estado_da_situacao(sit))


## Base de um rival (null se não está nas bases).
func base(npc: NpcDados) -> BaseRival:
	for b in _bases:
		if b.npc == npc:
			return b
	return null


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
	if hud == null:
		return
	# Texto solto sobre o cenário: faixa escura suave atrás (guia de interface, regra 9).
	_dica = PanelContainer.new()
	_dica.add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.03, 0.04, 0.08, 0.62), Color(0, 0, 0, 0), 0,
		10, 22, 6))
	_dica.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dica.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dica.offset_top = -160
	_dica.offset_bottom = -100
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_dica)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override(&"separation", 12)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dica.add_child(linha)
	_dica_glifo = GlifoBotao.criar(&"expl_interagir", 40.0)
	_dica_glifo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(_dica_glifo)
	_dica_texto = Label.new()
	_dica_texto.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
	_dica_texto.add_theme_font_size_override(&"font_size", 30)
	_dica_texto.add_theme_color_override(&"font_color", Tema.OURO_CLARO)
	_dica_texto.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_dica_texto.add_theme_constant_override(&"outline_size", 8)
	_dica_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(_dica_texto)
	_dica.visible = false


func _atualizar_dica() -> void:
	if _dica == null:
		return
	_dica.visible = base_proxima != null
	if base_proxima == null:
		return
	var destravada := base_proxima.destravada()
	_dica_glifo.visible = destravada
	if destravada:
		_dica_texto.text = "Desafiar %s" % base_proxima.npc.nome
	else:
		_dica_texto.text = "%s  •  %s" % [base_proxima.npc.nome, EscadaNpcs.requisito(base_proxima.npc,
			Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos)]


## Texto da dica visível ("" se escondida; testes).
func texto_dica() -> String:
	return _dica_texto.text if _dica != null and _dica.visible else ""
