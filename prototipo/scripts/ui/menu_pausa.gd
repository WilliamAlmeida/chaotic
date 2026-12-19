class_name MenuPausa
extends Control
## Menu da Pausa (CamadaPausa). Navegável só com controle: o primeiro botão recebe o foco ao abrir; B (ui_cancel)
## retoma o jogo, como o Continuar. Uma janela aberta por cima (ex.: o guia de controles) trata o ui_cancel antes e
## o marca como tratado: aí B fecha só ela.
## Visual pelo guia de interface (design/ux/guia-de-interface.md): título e menu à esquerda num painel de ouro,
## ajustes (som, câmera e a intensidade de tremor e flash) num painel ao lado, glifos de Confirmar/Voltar na barra de baixo.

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
@onready var _lado_mira: Button = %LadoMira
@onready var _efeitos_tela: Button = %EfeitosTela
@onready var _caixa: Control = %Conteudo
@onready var _barra: Control = %Barra
@onready var _local: Label = %Local
@onready var _glifo_foco: GlifoBotao = %GlifoFoco
@onready var _voltar_salao: Button = %VoltarSalao
@onready var _sair: Button = %Sair
@onready var _voltar_treino: Button = %VoltarTreino
@onready var _reiniciar_treino: Button = %ReiniciarTreino
@onready var _log_treino: Button = %LogTreino
@onready var _salvar_sair: Button = %SalvarSair
@onready var _aviso: Label = %AvisoSalvar
@onready var _sliders: Dictionary = {
	Som.BUS_MUSICA: %SliderMusica, Som.BUS_EFEITOS: %SliderEfeitos, Som.BUS_INTERFACE: %SliderInterface,
}
@onready var _valores: Dictionary = {
	Som.BUS_MUSICA: %ValorMusica, Som.BUS_EFEITOS: %ValorEfeitos, Som.BUS_INTERFACE: %ValorInterface,
}

var _arrastando := false
var _tipo_cena: StringName = &"salao"
var _guia_aberto: GuiaControles
var _alvo_foco: Control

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
	_lado_mira.pressed.connect(alternar_lado_mira)
	_mostrar_lado_mira()
	_efeitos_tela.pressed.connect(alternar_efeitos_tela)
	_mostrar_efeitos_tela()
	get_viewport().gui_focus_changed.connect(_ao_mudar_foco)
	_ligar_foco()
	# Volumes (Som): movem o barramento na hora e ficam em user://som.cfg. Teclado e controle: esquerda/direita.
	for barramento: StringName in _sliders:
		var slider: HSlider = _sliders[barramento]
		slider.set_value_no_signal(Som.volume(barramento))
		_mostrar_valor(barramento, slider.value)
		slider.value_changed.connect(_ao_volume_mudou.bind(barramento))
		slider.drag_started.connect(func() -> void: _arrastando = true)
		slider.drag_ended.connect(_ao_soltou_slider.bind(barramento))


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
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
	_log_treino.visible = treino and _tipo_cena == &"luta"
	_voltar_salao.text = "Sair para o Salão" if treino else "Voltar ao Salão"
	_local.text = "Sala de Treino" if treino else NOMES_LOCAL.get(_tipo_cena, "")
	_continuar.grab_focus()


## Abre o guia de controles da cena atual por cima do menu (o botão Voltar do guia devolve ao menu).
func abrir_guia() -> GuiaControles:
	if is_instance_valid(_guia_aberto):
		return _guia_aberto
	_guia_aberto = GuiaControles.criar(_tipo_cena)
	_guia_aberto.na_pausa = true
	_guia_aberto.fechado.connect(_fechar_guia)
	_caixa.visible = false
	_barra.visible = false
	add_child(_guia_aberto)
	return _guia_aberto


## Guia de controles aberto sobre a Pausa (ou null).
func guia_aberto() -> GuiaControles:
	return _guia_aberto if is_instance_valid(_guia_aberto) else null


## Troca o ombro da câmera (direito <-> esquerdo) e grava a preferência; a câmera desliza para o outro lado.
func alternar_lado_mira() -> void:
	Preferencias.definir_lado_mira(-Preferencias.lado_mira())
	_mostrar_lado_mira()


## Texto do botão do ombro da câmera (para teste).
func texto_lado_mira() -> String:
	return _lado_mira.text


## Acessibilidade: Tremor e flash normal → reduzido → desligado (Preferencias.intensidade_efeitos).
func alternar_efeitos_tela() -> void:
	Preferencias.definir_intensidade_efeitos(
			Preferencias.proxima_intensidade_efeitos(Preferencias.intensidade_efeitos()))
	_mostrar_efeitos_tela()


## Texto do botão de Tremor e flash (testes).
func texto_efeitos_tela() -> String:
	return _efeitos_tela.text


func _mostrar_efeitos_tela() -> void:
	var v := Preferencias.intensidade_efeitos()
	_efeitos_tela.text = "Normal" if v > 0.75 else ("Reduzido" if v > 0.25 else "Desligado")


func _mostrar_lado_mira() -> void:
	var direito := Preferencias.lado_mira() > 0.0
	_lado_mira.text = "Ombro %s" % ("direito" if direito else "esquerdo")


func _fechar_guia() -> void:
	if is_instance_valid(_guia_aberto):
		remove_child(_guia_aberto)
		_guia_aberto.queue_free()
	_guia_aberto = null
	_caixa.visible = true
	_barra.visible = true
	_guia.grab_focus()


## Mostra "Salvar e sair" quando a gravação está ligada; aí "Sair do jogo" vira "Sair sem salvar".
func mostrar_salvar(disponivel: bool) -> void:
	_salvar_sair.visible = disponivel
	_sair.text = "Sair sem salvar" if disponivel else "Sair do jogo"


## Aviso abaixo dos botões (ex.: falha ao salvar); "" esconde.
func mostrar_aviso(texto: String) -> void:
	_aviso.text = texto
	_aviso.visible = texto != ""


## O menu (título, botões e ajustes) está à vista; some enquanto o guia de controles está aberto.
func menu_visivel() -> bool:
	return _caixa.visible


## Item com o foco que recebe o glifo de Confirmar (para teste).
func item_em_foco() -> Control:
	return _alvo_foco


## Botão que tem o foco (para teste).
func botao_focado() -> Control:
	return get_viewport().gui_get_focus_owner()


## Slider do barramento (para teste).
func slider_volume(barramento: StringName) -> HSlider:
	return _sliders.get(barramento)


func _mostrar_valor(barramento: StringName, valor: float) -> void:
	(_valores[barramento] as Label).text = "%d%%" % roundi(valor * 100.0)


func _ao_volume_mudou(valor: float, barramento: StringName) -> void:
	# Arrastando: só aplica; grava ao soltar. Teclado e controle: aplica e grava a cada passo.
	Som.definir_volume(barramento, valor, not _arrastando)
	_mostrar_valor(barramento, valor)
	if barramento == Som.BUS_EFEITOS:
		Som.tocar(&"impacto_leve")
	elif barramento == Som.BUS_INTERFACE:
		Som.tocar(&"ui_clique")


func _ao_soltou_slider(_mudou: bool, _barramento: StringName) -> void:
	_arrastando = false
	Som.salvar_volumes()


## Foco entre as duas colunas: os deslizantes usam esquerda/direita para o volume, então do painel de ajustes se
## volta ao menu por cima (Música) ou pela esquerda do botão de mira; de qualquer botão do menu, direita vai a Música.
func _ligar_foco() -> void:
	var musica: HSlider = _sliders[Som.BUS_MUSICA]
	for b: Button in [_continuar, _reiniciar_treino, _log_treino, _guia, _voltar_treino, _voltar_salao, _salvar_sair,
			_sair]:
		b.focus_neighbor_right = b.get_path_to(musica)
	musica.focus_neighbor_top = musica.get_path_to(_continuar)
	_lado_mira.focus_neighbor_left = _lado_mira.get_path_to(_continuar)
	_lado_mira.focus_neighbor_bottom = _lado_mira.get_path_to(_efeitos_tela)
	_efeitos_tela.focus_neighbor_top = _efeitos_tela.get_path_to(_lado_mira)
	_efeitos_tela.focus_neighbor_left = _efeitos_tela.get_path_to(_continuar)
	_efeitos_tela.focus_neighbor_bottom = _efeitos_tela.get_path_to(_efeitos_tela)


## Glifo de Confirmar à direita do botão com o foco (padrão do menu, como na tela inicial).
func _ao_mudar_foco(c: Control) -> void:
	_alvo_foco = c if c is Button and is_ancestor_of(c) else null
	_glifo_foco.visible = _alvo_foco != null


func _process(_delta: float) -> void:
	if _alvo_foco == null or not is_instance_valid(_alvo_foco) or not _alvo_foco.is_visible_in_tree():
		_glifo_foco.visible = false
		return
	_glifo_foco.visible = true
	var r := _alvo_foco.get_global_rect()
	var p := get_global_transform().affine_inverse() * r.position
	_glifo_foco.position = p + Vector2(r.size.x - _glifo_foco.size.x - 14.0, r.size.y * 0.5 - 14.0)


## Foco no Continuar (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	_continuar.grab_focus()
