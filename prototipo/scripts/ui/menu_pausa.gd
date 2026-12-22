class_name MenuPausa
extends Control
## Menu da Pausa (CamadaPausa). Navegável só com controle: o primeiro botão recebe o foco ao abrir; B (ui_cancel)
## retoma o jogo, como o Continuar. Uma janela aberta por cima (ex.: o guia de controles) trata o ui_cancel antes e
## o marca como tratado: aí B fecha só ela.
## Visual pelo guia de interface (design/ux/guia-de-interface.md): título e menu à esquerda num painel de ouro, a tag
## do A dentro do botão com o foco e a do B no Continuar (sem barra de dicas). Os ajustes (som, câmera, tela e efeitos)
## ficam no painel Opções (PainelOpcoes), o mesmo da tela inicial. Para um botão novo no menu (ex.: Bestiário),
## basta um Button filho de Botoes na cena: a tag do A entra sozinha; o ícone vem de ICONES_BOTOES (um botão sem
## entrada ali cai no ícone padrão e avisa); ligue o `pressed` aqui.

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

## Ícone permanente de cada botão (regra de posição em Icone). "Voltar ao Salão" e "Sair para o Salão" são a mesma
## função (ir ao Salão), então o mesmo ícone. Os botões de voltar não têm ícone (pedido de 2026-12-20).
const ICONES_BOTOES := {
	&"ReiniciarTreino": &"reiniciar", &"LogTreino": &"registro", &"Opcoes": &"opcoes",
	&"Bestiario": &"bestiario", &"Rivais": &"rival", &"Guia": &"guia", &"VoltarSalao": &"salao",
	&"SalvarSair": &"salvar", &"Sair": &"sair",
}

const CENA_BESTIARIO: PackedScene = preload("res://cenas/ui/bestiario/bestiario.tscn")
const CENA_RIVAIS: PackedScene = preload("res://cenas/ui/rivais/tela_rivais.tscn")

var _tipo_cena: StringName = &"salao"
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
	# B retoma o jogo: a tag do B fica no Continuar. O A aparece no botão com o foco, em todos os botões do menu
	# (os dentro do painel Opções têm as próprias tags).
	GlifoBotao.no_botao(_continuar, &"voltar")
	for b: Node in find_children("*", "Button", true, false):
		if not _opcoes.is_ancestor_of(b):
			if ICONES_BOTOES.has(b.name):
				Icone.no_botao(b as Button, ICONES_BOTOES[b.name])
			GlifoBotao.no_foco(b as Button)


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
	_continuar.grab_focus()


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
