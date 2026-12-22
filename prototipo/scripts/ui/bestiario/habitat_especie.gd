class_name HabitatEspecie
extends ColorRect
## Fundo 3D do Bestiário: a espécie em foco, em pé na arena da região onde ela vive (LadoConfronto, o mesmo palco da
## Preparação). Não escaneada: só a silhueta dela, num lugar quase sem cor. Andar depressa pela grade não carrega cada
## espécie do caminho: espera o foco parar por ESPERA. Enquanto está à vista, o 3D da cena de trás não é desenhado.
## Em headless (testes) não monta o 3D, mas guarda o que foi pedido.

## Cenário que representa cada região (dados/locais).
const LOCAL_DA_REGIAO := {
	&"bosque": "bosque_sussurrante", &"cinzas": "caldeira_rubra", &"mares": "terraco_mares", &"rocha": "pedreira_viva",
	&"dunas": "dunas_vidro",
}
const LOCAL_PADRAO := "patio_primeiro_eco"
const ESPERA := 0.14
const RESOLUCAO := 0.85
const DURACAO_TROCA := 0.3
## Parte da tela em que a criatura cabe e o centro dela (entre a grade e os dados).
const FRACAO := Vector2(0.27, 0.6)
const NA_TELA := Vector2(0.21, 0.0)

var _palco: LadoConfronto
var _entrada: EntradaBestiario
var _falta := 0.0
var _ativo := false
var _troca: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	if not FundoTitulo.ligado():
		return
	_palco = LadoConfronto.new()
	_palco.sentido = -1.0
	_palco.virada = 0.4
	_palco.fracao = FRACAO
	_palco.na_tela = NA_TELA
	add_child(_palco)
	_palco.pronto.connect(_aparecer)
	_uniforme(&"habitat", _palco.get_texture())
	_uniforme(&"visivel", 0.0)
	resized.connect(_redimensionar)
	# Janela maior ou tela cheia: a interface só muda de escala (o tamanho dela aqui é o mesmo), a imagem 3D não pode.
	get_tree().root.size_changed.connect(_redimensionar)
	_redimensionar()


func _exit_tree() -> void:
	parar()


## Pede a espécie da entrada; ela aparece quando o foco para nela.
func mostrar(e: EntradaBestiario) -> void:
	_ativo = true
	var primeira := _entrada == null
	_entrada = e
	_falta = 0.0 if primeira else ESPERA
	if _palco != null:
		get_tree().root.disable_3d = true
		_palco.process_mode = Node.PROCESS_MODE_INHERIT
		if _palco.montado():
			_palco.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		set_process(true)


## Para o 3D (a tela fechou) e devolve o da cena de trás.
func parar() -> void:
	_ativo = false
	set_process(false)
	if _palco == null:
		return
	_palco.process_mode = Node.PROCESS_MODE_DISABLED
	_palco.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_inside_tree():
		get_tree().root.disable_3d = false


## O 3D está ligado (testes).
func ativo() -> bool:
	return _ativo


## Espécie pedida por último e se ela aparece só em silhueta (testes): {"especie": id, "silhueta": bool, "local": id}.
func pedido() -> Dictionary:
	if _entrada == null:
		return {}
	return {"especie": _entrada.id, "silhueta": not _entrada.escaneada, "local": local_da_entrada(_entrada)}


## Cenário (dados/locais) onde a espécie aparece: o da região dela.
static func local_da_entrada(e: EntradaBestiario) -> String:
	return LOCAL_DA_REGIAO.get(e.regiao_pista, LOCAL_PADRAO)


func _process(delta: float) -> void:
	_falta -= delta
	if _falta > 0.0:
		return
	set_process(false)
	var local := load("res://dados/locais/%s.tres" % local_da_entrada(_entrada)) as LocalDados
	if _palco.mostra(local, _entrada.especie, not _entrada.escaneada):
		return
	# Arena nova: apaga antes (ela demora a carregar). Mesma arena: a criatura troca no lugar, com um piscar leve.
	_animar(0.0 if not _palco.mostra_local(local) else 0.6, 0.1)
	_palco.definir(local, _entrada.especie, not _entrada.escaneada)


func _aparecer() -> void:
	_uniforme(&"desconhecida", 0.0 if _entrada.escaneada else 1.0)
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
