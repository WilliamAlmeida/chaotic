class_name MenuPausa
extends Control
## Menu da Pausa (CamadaPausa). Navegável só com controle: o primeiro botão recebe o foco ao abrir; B (ui_cancel)
## retoma o jogo, como o Continuar. Uma janela aberta por cima (ex.: o guia de controles) trata o ui_cancel antes e
## o marca como tratado: aí B fecha só ela.
## Visual (docs/gui-conceito/telas-novas/pausa.webp, 2026-12-22): tela cheia sobre o jogo parado, com o lado esquerdo
## desfocado e escuro, o título na faixa diagonal e o menu em lista sem molduras nem ícones (ItemMenu); a tag do
## Enter/A só no item com o foco. A câmera da cena desloca a lente para o personagem ficar à direita da lista, e o canto
## de baixo mostra o objetivo do Guia de objetivos. Os ajustes ficam no painel Opções, o mesmo da tela inicial. Para um
## item novo, basta um ItemMenu filho de Botoes na cena; ligue o `pressed` aqui.

signal continuar_pedido
signal voltar_salao_pedido
signal sair_pedido
## Sala de Treino: voltar à tela de configuração do treino.
signal voltar_treino_pedido
## Gravar o jogo e encerrar (salvar-e-carregar.md).
signal salvar_sair_pedido
## Luta de treino: reiniciar a luta e mostrar/ocultar o log (no controle não há R nem L; auditoria de 2026-12-13).
signal reiniciar_treino_pedido
signal log_treino_pedido

@onready var _continuar: Button = %Continuar
@onready var _guia: Button = %Guia
@onready var _opcoes_botao: Button = %Opcoes
@onready var _bestiario: Button = %Bestiario
@onready var _rivais: Button = %Rivais
@onready var _opcoes: PainelOpcoes = %PainelOpcoes
@onready var _caixa: Control = %Conteudo
@onready var _local: Label = %Local
@onready var _voltar_salao: Button = %VoltarSalao
@onready var _sair: Button = %Sair
@onready var _voltar_treino: Button = %VoltarTreino
@onready var _reiniciar_treino: Button = %ReiniciarTreino
@onready var _log_treino: Button = %LogTreino
@onready var _salvar_sair: Button = %SalvarSair
@onready var _aviso: Label = %AvisoSalvar

## Quanto a lente da câmera anda para a esquerda (m), o que leva o personagem para a direita da tela.
const DESLOCAR_CAMERA := 1.5
const DURACAO_ENTRADA := 0.35
const DURACAO_VOLTA := 0.2
const META_H_OFFSET: StringName = &"h_offset_da_pausa"
const META_VOLTA: StringName = &"volta_da_pausa"
## Entrada da lista: cada item desliza da esquerda um pouco depois do de cima.
const DESLIZE_ITEM := 90.0
const ATRASO_ITEM := 0.03

const CENA_BESTIARIO: PackedScene = preload("res://cenas/ui/bestiario/bestiario.tscn")
const CENA_RIVAIS: PackedScene = preload("res://cenas/ui/rivais/tela_rivais.tscn")

var _tipo_cena: StringName = &"salao"
## Câmera deslocada enquanto a Pausa está aberta e o deslocamento que ela tinha.
var _camera: Camera3D
var _h_offset_antes := 0.0
var _guia_aberto: GuiaControles
var _bestiario_aberto: TelaBestiario
var _rivais_aberta: TelaRivais

const NOMES_LOCAL := {&"salao": "Salão da Rede", &"regiao": "Região", &"luta": "Luta"}


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	_continuar.pressed.connect(continuar_pedido.emit)
	_voltar_salao.pressed.connect(voltar_salao_pedido.emit)
	_sair.pressed.connect(sair_pedido.emit)
	_voltar_treino.pressed.connect(voltar_treino_pedido.emit)
	_reiniciar_treino.pressed.connect(reiniciar_treino_pedido.emit)
	_log_treino.pressed.connect(log_treino_pedido.emit)
	_salvar_sair.pressed.connect(salvar_sair_pedido.emit)
	_guia.pressed.connect(abrir_guia)
	_bestiario.pressed.connect(abrir_bestiario)
	_rivais.pressed.connect(abrir_rivais)
	_opcoes_botao.pressed.connect(abrir_opcoes)
	_opcoes.fechado.connect(_fechar_opcoes)
	_entrar()


func _exit_tree() -> void:
	# A lente volta deslizando; o valor de origem fica guardado na câmera até lá, para uma Pausa reaberta no meio da
	# volta não tomar o valor de passagem por original.
	if is_instance_valid(_camera) and _camera.is_inside_tree():
		var camera := _camera
		var volta := camera.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		volta.tween_property(camera, ^"h_offset", _h_offset_antes, DURACAO_VOLTA)
		volta.tween_callback(func() -> void: camera.remove_meta(META_H_OFFSET))
		camera.set_meta(META_VOLTA, volta)


## O véu escurece, a lente desliza e os itens da lista entram um depois do outro.
func _entrar() -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	%Fundo.modulate.a = 0.0
	tw.tween_property(%Fundo, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.6)
	%Objetivo.modulate.a = 0.0
	tw.tween_property(%Objetivo, ^"modulate:a", 1.0, DURACAO_ENTRADA).set_delay(0.15)
	_camera = get_viewport().get_camera_3d()
	if _camera != null:
		if _camera.has_meta(META_VOLTA):
			(_camera.get_meta(META_VOLTA) as Tween).kill()
			_camera.remove_meta(META_VOLTA)
		_h_offset_antes = _camera.get_meta(META_H_OFFSET, _camera.h_offset)
		_camera.set_meta(META_H_OFFSET, _h_offset_antes)
		tw.tween_property(_camera, ^"h_offset", _h_offset_antes - DESLOCAR_CAMERA, DURACAO_ENTRADA)


## Os itens à vista deslizam da esquerda, em sequência (depois do layout, que define a posição de cada um).
func _entrar_itens() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var i := 0
	for item: Control in %Botoes.get_children():
		if not item.visible:
			continue
		item.position.x = -DESLIZE_ITEM
		tw.tween_property(item, ^"position:x", 0.0, DURACAO_ENTRADA).set_delay(i * ATRASO_ITEM)
		i += 1


## Objetivo do Guia de objetivos da cena ("" = sem guia: luta e treino).
func _texto_objetivo() -> String:
	var guia := get_tree().get_first_node_in_group(GuiaObjetivos.GRUPO) as GuiaObjetivos
	return guia.texto_objetivo() if guia != null else ""


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not _opcoes.aberto() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		continuar_pedido.emit()


## Esconde "Voltar ao Salão" quando o jogador já está no Salão e dá foco ao primeiro botão.
## treino: mostra "Voltar à configuração" e troca o texto de "Voltar ao Salão" por "Sair para o Salão"; na luta de
## treino, mostra também "Reiniciar a luta" e "Mostrar/ocultar log".
func abrir(tipo_cena: StringName, treino := false) -> void:
	_tipo_cena = tipo_cena if tipo_cena != &"" else &"salao"
	_voltar_salao.visible = tipo_cena != &"salao"
	_voltar_treino.visible = treino
	_reiniciar_treino.visible = treino and _tipo_cena == &"luta"
	# O Bestiário e os Rivais são consulta de exploração: fora da luta e do treino.
	_bestiario.visible = not treino and _tipo_cena != &"luta"
	_rivais.visible = _bestiario.visible
	_log_treino.visible = treino and _tipo_cena == &"luta"
	_voltar_salao.text = "Sair para o Salão" if treino else "Voltar ao Salão"
	_local.text = "Sala de Treino" if treino else NOMES_LOCAL.get(_tipo_cena, "")
	var objetivo := "" if treino or _tipo_cena == &"luta" else _texto_objetivo()
	%TextoObjetivo.text = objetivo
	%Objetivo.visible = objetivo != ""
	_continuar.grab_focus()
	_entrar_itens()


## Abre o guia de controles da cena atual por cima do menu (o botão Voltar do guia devolve ao menu).
func abrir_guia() -> GuiaControles:
	if is_instance_valid(_guia_aberto):
		return _guia_aberto
	_guia_aberto = GuiaControles.criar(_tipo_cena)
	_guia_aberto.na_pausa = true
	_guia_aberto.fechado.connect(_fechar_guia)
	_caixa.visible = false
	add_child(_guia_aberto)
	return _guia_aberto


## Abre o Bestiário por cima do menu (B ou o botão Voltar dele devolvem ao menu).
func abrir_bestiario() -> TelaBestiario:
	if is_instance_valid(_bestiario_aberto):
		return _bestiario_aberto
	_bestiario_aberto = CENA_BESTIARIO.instantiate() as TelaBestiario
	_bestiario_aberto.fechado.connect(_fechar_bestiario)
	_caixa.visible = false
	add_child(_bestiario_aberto)
	_bestiario_aberto.abrir()
	return _bestiario_aberto


## Bestiário aberto sobre a Pausa (ou null).
func bestiario_aberto() -> TelaBestiario:
	return _bestiario_aberto if is_instance_valid(_bestiario_aberto) else null


## Abre a tela Rivais por cima do menu (B ou o botão Voltar dela devolvem ao menu).
func abrir_rivais() -> TelaRivais:
	if is_instance_valid(_rivais_aberta):
		return _rivais_aberta
	_rivais_aberta = CENA_RIVAIS.instantiate() as TelaRivais
	_rivais_aberta.fechado.connect(_fechar_rivais)
	_caixa.visible = false
	add_child(_rivais_aberta)
	_rivais_aberta.abrir()
	return _rivais_aberta


## Tela Rivais aberta sobre a Pausa (ou null).
func rivais_aberta() -> TelaRivais:
	return _rivais_aberta if is_instance_valid(_rivais_aberta) else null


## Guia de controles aberto sobre a Pausa (ou null).
func guia_aberto() -> GuiaControles:
	return _guia_aberto if is_instance_valid(_guia_aberto) else null


## Abre o painel Opções por cima do menu (B ou o botão Voltar do painel devolvem ao menu).
func abrir_opcoes() -> PainelOpcoes:
	if _opcoes.aberto():
		return _opcoes
	_caixa.visible = false
	_opcoes.abrir()
	return _opcoes


## O painel Opções (aberto ou não; testes).
func painel_opcoes() -> PainelOpcoes:
	return _opcoes


func _fechar_opcoes() -> void:
	_caixa.visible = true
	_opcoes_botao.grab_focus()


func _fechar_bestiario() -> void:
	if is_instance_valid(_bestiario_aberto):
		remove_child(_bestiario_aberto)
		_bestiario_aberto.queue_free()
	_bestiario_aberto = null
	_caixa.visible = true
	_bestiario.grab_focus()


func _fechar_rivais() -> void:
	if is_instance_valid(_rivais_aberta):
		remove_child(_rivais_aberta)
		_rivais_aberta.queue_free()
	_rivais_aberta = null
	_caixa.visible = true
	_rivais.grab_focus()


func _fechar_guia() -> void:
	if is_instance_valid(_guia_aberto):
		remove_child(_guia_aberto)
		_guia_aberto.queue_free()
	_guia_aberto = null
	_caixa.visible = true
	_guia.grab_focus()


## Mostra "Salvar e sair" quando a gravação está ligada; aí "Sair do jogo" vira "Sair sem salvar".
func mostrar_salvar(disponivel: bool) -> void:
	_salvar_sair.visible = disponivel
	_sair.text = "Sair sem salvar" if disponivel else "Sair do jogo"


## Aviso abaixo dos botões (ex.: falha ao salvar); "" esconde.
func mostrar_aviso(texto: String) -> void:
	_aviso.text = texto
	_aviso.visible = texto != ""


## O menu (título e botões) está à vista; some enquanto o guia de controles ou as Opções estão abertos.
func menu_visivel() -> bool:
	return _caixa.visible


## Item com o foco que recebe o glifo de Confirmar (para teste).
func item_em_foco() -> Control:
	var c := get_viewport().gui_get_focus_owner()
	return c if c is Button and is_ancestor_of(c) else null


## Botão que tem o foco (para teste).
func botao_focado() -> Control:
	return get_viewport().gui_get_focus_owner()


## Foco no Continuar, ou no painel aberto por cima (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if _opcoes.aberto():
		_opcoes.foco_inicial()
	elif is_instance_valid(_guia_aberto):
		_guia_aberto.foco_inicial()
	elif is_instance_valid(_bestiario_aberto):
		_bestiario_aberto.foco_inicial()
	elif is_instance_valid(_rivais_aberta):
		pass # a tela Rivais não tem foco: o direcional vale para ela toda
	else:
		_continuar.grab_focus()
