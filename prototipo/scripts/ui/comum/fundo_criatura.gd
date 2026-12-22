class_name FundoCriatura
extends ColorRect
## Fundo de tela cheia com uma criatura em pé numa arena em 3D (LadoConfronto), nítido no meio e escuro e desfocado dos
## lados (shaders/habitat.gdshader). Base do Bestiário (HabitatEspecie) e do Acervo. Enquanto está à vista, o 3D da cena
## de trás não é desenhado. Em headless (testes) não monta o 3D, mas guarda o que foi pedido.

const RESOLUCAO := 0.85
const DURACAO_TROCA := 0.3

## Parte da tela em que a criatura cabe, o centro dela (-1 a 1) e quanto ela vira de lado (rad).
@export var fracao := Vector2(0.3, 0.6)
@export var na_tela := Vector2.ZERO
@export var virada := 0.4
## Base iluminada debaixo da criatura.
@export var pedestal := false

var _palco: LadoConfronto
var _ativo := false
var _troca: Tween
var _desconhecida := false
var _lados := Vector2.INF
var _tween_lados: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not FundoTitulo.ligado():
		return
	_palco = _criar_palco()
	_palco.sentido = -1.0
	_palco.virada = virada
	_palco.fracao = fracao
	_palco.na_tela = na_tela
	_palco.pedestal = pedestal
	add_child(_palco)
	_palco.pronto.connect(_aparecer)
	_uniforme(&"habitat", _palco.get_texture())
	_uniforme(&"visivel", 0.0)
	resized.connect(_redimensionar)
	# Janela maior ou tela cheia: a interface só muda de escala (o tamanho dela aqui é o mesmo), a imagem 3D não pode.
	get_tree().root.size_changed.connect(_redimensionar)
	_redimensionar()


## O palco 3D deste fundo (a tela Final usa um próprio).
func _criar_palco() -> LadoConfronto:
	return LadoConfronto.new()


func _exit_tree() -> void:
	parar()


## Mostra `monstro` (null = só o lugar) na arena de `local`; `silhueta` = só o vulto dele, num lugar quase sem cor.
func mostrar_em(local: LocalDados, monstro: MonstroDados, silhueta := false) -> void:
	ligar()
	_desconhecida = silhueta
	if _palco == null or _palco.mostra(local, monstro, silhueta):
		return
	# Arena nova: apaga antes (ela demora a carregar). Mesma arena: a criatura troca no lugar, com um piscar leve.
	_animar(0.6 if _palco.mostra_local(local) else 0.0, 0.1)
	_palco.definir(local, monstro, silhueta)


## Liga o 3D daqui e desliga o da cena de trás.
func ligar() -> void:
	_ativo = true
	if _palco == null:
		return
	get_tree().root.disable_3d = true
	_palco.process_mode = Node.PROCESS_MODE_INHERIT
	if _palco.montado():
		_palco.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Para o 3D (a tela fechou) e devolve o da cena de trás.
func parar() -> void:
	_ativo = false
	if _palco == null:
		return
	_palco.process_mode = Node.PROCESS_MODE_DISABLED
	_palco.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_inside_tree():
		get_tree().root.disable_3d = false


## O 3D está ligado (testes).
func ativo() -> bool:
	return _ativo


## Muda até onde vão os lados escuros (frações da largura; 1,2 e -0,2 = a tela toda escura), animado.
func escurecer_lados(fim_esquerda: float, inicio_direita: float) -> void:
	var novo := Vector2(fim_esquerda, inicio_direita)
	if novo == _lados:
		return
	_lados = novo
	var mat := material as ShaderMaterial
	if _tween_lados != null:
		_tween_lados.kill()
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tween_lados = tw
	for par: Array in [[&"fim_esquerda", fim_esquerda], [&"inicio_direita", inicio_direita]]:
		var atual: float = mat.get_shader_parameter(par[0])
		tw.tween_method(func(v: float) -> void: _uniforme(par[0], v), atual, par[1], 0.25)


func _aparecer() -> void:
	_uniforme(&"desconhecida", 1.0 if _desconhecida else 0.0)
	_animar(1.0, DURACAO_TROCA)


func _animar(alvo: float, duracao: float) -> void:
	if _troca != null:
		_troca.kill()
	var atual: float = (material as ShaderMaterial).get_shader_parameter(&"visivel")
	_troca = create_tween()
	_troca.tween_method(func(v: float) -> void: _uniforme(&"visivel", v), atual, alvo, duracao)


func _uniforme(nome: StringName, valor: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(nome, valor)


func _redimensionar() -> void:
	var escala := get_viewport().get_screen_transform().get_scale().x * RESOLUCAO
	_palco.size = Vector2i((size * escala).max(Vector2(64.0, 64.0)))
