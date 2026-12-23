class_name FundoConfronto
extends ColorRect
## Fundo 3D da Preparação: a sua criatura na arena do seu Cenário à esquerda e a do oponente na dele à direita, com uma
## diagonal de luz no meio (shaders/confronto.gdshader). As duas arenas são os candidatos do sorteio. Enquanto está à
## vista, o 3D da cena de trás (o Salão, todo coberto) não é desenhado. Com uma etapa aberta por cima, fica só a arena da
## esquerda, sem a criatura, na tela toda, desfocada e escura. Em headless (testes) fica vazio: é só visual.

const LARGURA_LADO := 0.62
## Escala da imagem 3D de cada lado em relação à tela.
const RESOLUCAO := 0.85
const DURACAO_ENTRADA := 0.55
const DURACAO_ETAPA := 0.25

var _lados: Array[LadoConfronto] = []
var _em_etapa := false
var _troca: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not FundoTitulo.ligado():
		return
	var mat := material as ShaderMaterial
	mat.set_shader_parameter(&"largura", LARGURA_LADO)
	mat.set_shader_parameter(&"etapa", 1.0 if _em_etapa else 0.0)
	for i in 2:
		var lado := LadoConfronto.new()
		lado.sentido = 1.0 if i == 0 else -1.0
		lado.na_tela.x *= lado.sentido
		add_child(lado)
		_lados.append(lado)
		var nome: StringName = [&"esquerda", &"direita"][i]
		mat.set_shader_parameter(nome, lado.get_texture())
		mat.set_shader_parameter("entrada_" + nome, 0.0)
		lado.pronto.connect(_entrar.bind("entrada_" + nome))
	resized.connect(_redimensionar)
	# Janela maior ou tela cheia: a interface só muda de escala (o tamanho dela aqui é o mesmo), a imagem 3D não pode.
	get_tree().root.size_changed.connect(_redimensionar)
	visibility_changed.connect(_ao_mudar_visibilidade)
	_redimensionar()
	_ao_mudar_visibilidade()


func _exit_tree() -> void:
	if not _lados.is_empty():
		get_tree().root.disable_3d = false


## Mostra os dois lados: Cenário e espécie do jogador e do oponente.
func definir(local_a: LocalDados, monstro_a: MonstroDados, local_b: LocalDados, monstro_b: MonstroDados) -> void:
	if _lados.is_empty():
		return
	_lados[0].definir(local_a, monstro_a)
	_lados[1].definir(local_b, monstro_b)


## Passa do confronto para o fundo das etapas (true) e de volta. Nas etapas, o lado direito não é desenhado.
func recuar(em_etapa: bool) -> void:
	if em_etapa == _em_etapa:
		return
	_em_etapa = em_etapa
	if _lados.is_empty():
		return
	var mat := material as ShaderMaterial
	if _troca != null:
		_troca.kill()
	_lados[0].so_arena = em_etapa
	if not em_etapa:
		_ao_mudar_visibilidade()
	var atual := float(mat.get_shader_parameter(&"etapa"))
	_troca = create_tween()
	_troca.tween_method(func(v: float) -> void: mat.set_shader_parameter(&"etapa", v), atual, 1.0 if em_etapa else 0.0,
			DURACAO_ETAPA)
	if em_etapa:
		_troca.tween_callback(_ao_mudar_visibilidade)


## O fundo está no modo das etapas (testes).
func em_etapa() -> bool:
	return _em_etapa


## Clarão no meio da tela (o VS bateu).
func clarear() -> void:
	var mat := material as ShaderMaterial
	create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter(&"clarao", v), 1.0, 0.0, 0.5) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _entrar(parametro: String) -> void:
	var mat := material as ShaderMaterial
	# Escolha trocada numa etapa: a arena nova toma o lugar da outra, sem apagar.
	if _em_etapa and float(mat.get_shader_parameter(parametro)) >= 1.0:
		return
	create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter(parametro, v), 0.0, 1.0,
			DURACAO_ENTRADA).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _redimensionar() -> void:
	(material as ShaderMaterial).set_shader_parameter(&"aspecto", size.x / maxf(size.y, 1.0))
	var escala := get_viewport().get_screen_transform().get_scale().x * RESOLUCAO
	var tamanho := Vector2i((size * Vector2(LARGURA_LADO, 1.0) * escala).max(Vector2(64.0, 64.0)))
	for lado in _lados:
		lado.size = tamanho


func _ao_mudar_visibilidade() -> void:
	get_tree().root.disable_3d = true
	for lado in _lados:
		var ligado := is_visible_in_tree() and not (_em_etapa and lado == _lados[1])
		lado.process_mode = Node.PROCESS_MODE_INHERIT if ligado else Node.PROCESS_MODE_DISABLED
		if not ligado:
			lado.render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif lado.montado():
			lado.render_target_update_mode = SubViewport.UPDATE_ALWAYS
