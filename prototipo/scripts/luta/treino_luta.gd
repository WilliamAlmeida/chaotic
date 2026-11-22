class_name TreinoLuta
extends Node
## Sessão da Sala de Treino dentro da Batalha (criada pela Batalha quando config.modo_treino): liga os sinais dos
## dois lutadores ao LogCombate, mostra o PainelLog (L) e a barra de dicas com o botão Reiniciar (R).
## Sinais sobem dos lutadores; este nó só lê e escreve no log (não muda a luta, exceto pedir o reinício).

var batalha: Batalha
var log_combate := LogCombate.new()
var painel: PainelLog
## Tempo (s) desde o começo do treino, no relógio do jogo.
var tempo := 0.0

var _aj: AjustesFluxo
var _recargas_instantaneas := false
## Por lutador: golpes usados ainda sem acerto nem desvio: [{"poder": PoderDados, "limite": float}].
var _pendentes: Dictionary = {}
## Por lutador: estado anterior (esquiva, assinaturas prontas, cartas na mão) para achar as mudanças.
var _anterior: Dictionary = {}


## Chamado pela Batalha antes do add_child. caminho_log "" = não grava arquivo (testes).
func configurar(b: Batalha, aj: AjustesFluxo, caminho_log: String) -> void:
	batalha = b
	_aj = aj
	_recargas_instantaneas = b.config.treino != null and b.config.treino.recargas_instantaneas
	var camada := CanvasLayer.new()
	camada.name = "CamadaTreino"
	camada.layer = 5
	add_child(camada)
	painel = PainelLog.new()
	painel.max_linhas = aj.linhas_painel_log
	camada.add_child(painel)
	camada.add_child(_barra_dicas())
	log_combate.linha_adicionada.connect(painel.adicionar)
	painel.definir_caminho(log_combate.abrir_arquivo(caminho_log) if caminho_log != "" else "")


func _ready() -> void:
	for l: Lutador in [batalha.jogador, batalha.inimigo]:
		_pendentes[l] = []
		_anterior[l] = _estado(l)
		l.poder_usado.connect(_ao_usar.bind(l))
		l.golpe_calculado.connect(_ao_golpe.bind(l))
		l.desviou.connect(_ao_desviar)
		l.rota_corrigida.connect(_ao_corrigir_rota.bind(l))
		l.empurrado.connect(_ao_empurrar.bind(l))
		l.atordoamento_aplicado.connect(_ao_atordoar.bind(l))
	batalha.round_terminou.connect(_ao_terminar_round)
	batalha.treino_reiniciado.connect(_ao_reiniciar)
	var t: ConfigTreino = batalha.config.treino
	registrar("Treino", "começou: %s × %s em %s · oponente: %s%s" % [batalha.jogador.nome, batalha.inimigo.nome,
		batalha.config.local.nome, ConfigTreino.NOMES_COMPORTAMENTO[t.comportamento] if t else "-", _interruptores(t)])


func _exit_tree() -> void:
	log_combate.fechar()


func _physics_process(delta: float) -> void:
	tempo += delta
	for l: Lutador in [batalha.jogador, batalha.inimigo]:
		_comparar_estado(l)
		var lista: Array = _pendentes[l]
		for i in range(lista.size() - 1, -1, -1):
			if tempo >= float(lista[i]["limite"]):
				var p := lista[i]["poder"] as PoderDados
				lista.remove_at(i)
				registrar(rotulo(l), "errou %s" % p.nome)


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_R:
			get_viewport().set_input_as_handled()
			batalha.reiniciar_treino()
		KEY_L:
			get_viewport().set_input_as_handled()
			painel.alternar()


## "Você (Nome)" ou "Oponente (Nome)".
func rotulo(l: Lutador) -> String:
	return "%s (%s)" % ["Você" if l == batalha.jogador else "Oponente", l.nome]


func registrar(quem: String, oque: String) -> String:
	return log_combate.registrar(tempo, quem, oque)


func _ao_usar(poder: PoderDados, assinatura: bool, l: Lutador) -> void:
	registrar(rotulo(l), "usou a %s %s" % ["assinatura" if assinatura else "carta", poder.nome])
	if poder.dano_base > 0.0:
		(_pendentes[l] as Array).append({"poder": poder, "limite": tempo + l.tempo_preparo(poder) + _aj.janela_erro_treino})


func _ao_golpe(alvo: Lutador, poder: PoderDados, ctx: ContextoDano, res: ResultadoDano, final: float,
		l: Lutador) -> void:
	_tirar_pendente(l, poder)
	var critico := " CRÍTICO" if res.critico else ""
	registrar(rotulo(l), "acertou %s em %s%s: %s" % [poder.nome, rotulo(alvo), critico,
		LogCombate.detalhar_dano(ctx, res, final, l.ajustes.mult_critico)])


func _ao_desviar(quem: Lutador) -> void:
	var atacante: Lutador = batalha.inimigo if quem == batalha.jogador else batalha.jogador
	var lista: Array = _pendentes.get(atacante, [])
	var nome := ""
	if not lista.is_empty():
		nome = " de %s" % (lista[0]["poder"] as PoderDados).nome
		lista.remove_at(0)
	registrar(rotulo(quem), "esquivou do golpe%s (invulnerável)" % nome)


func _ao_corrigir_rota(poder: PoderDados, l: Lutador) -> void:
	registrar(rotulo(l), "teleguiado de %s corrigiu a rota" % poder.nome)


func _ao_empurrar(impulso: float, l: Lutador) -> void:
	registrar(rotulo(l), "foi empurrado (%s m/s)" % LogCombate.numero(impulso))


func _ao_atordoar(segundos: float, l: Lutador) -> void:
	if segundos > 0.0:
		registrar(rotulo(l), "ficou atordoado por %s s" % LogCombate.numero(segundos))
	else:
		registrar(rotulo(l), "resistiu ao atordoamento")


func _ao_terminar_round(_numero: int, vencedor: int, motivo: StringName) -> void:
	var texto := "ring-out" if motivo == &"ring_out" else "KO"
	if vencedor == Batalha.EMPATE:
		registrar("Treino", "%s dos dois lados; reiniciando" % texto)
	else:
		var perdedor: Lutador = batalha.inimigo if vencedor == Batalha.LADO_A else batalha.jogador
		registrar("Treino", "%s de %s; reiniciando" % [texto, rotulo(perdedor)])


func _ao_reiniciar() -> void:
	for l: Lutador in [batalha.jogador, batalha.inimigo]:
		(_pendentes[l] as Array).clear()
		_anterior[l] = _estado(l)
	registrar("Treino", "reiniciado (posições e Energia)")


func _tirar_pendente(l: Lutador, poder: PoderDados) -> void:
	var lista: Array = _pendentes.get(l, [])
	for i in lista.size():
		if lista[i]["poder"] == poder:
			lista.remove_at(i)
			return


## Esquiva começando, assinatura que ficou pronta e carta que entrou na mão (recarga pronta).
func _comparar_estado(l: Lutador) -> void:
	var antes: Dictionary = _anterior[l]
	var agora := _estado(l)
	_anterior[l] = agora
	if agora["esquiva"] and not antes["esquiva"]:
		registrar(rotulo(l), "esquivou (rolamento)")
	if _recargas_instantaneas:
		return
	for i in l.assinaturas.size():
		if agora["assinaturas"][i] and not antes["assinaturas"][i]:
			registrar(rotulo(l), "recarga pronta: assinatura %s" % l.assinaturas[i].nome)
	for i in MaoCartas.TAMANHO:
		var carta: PoderDados = agora["mao"][i]
		if carta != null and antes["mao"][i] == null:
			registrar(rotulo(l), "recarga pronta: %s entrou na mão" % carta.nome)


func _estado(l: Lutador) -> Dictionary:
	var prontas: Array[bool] = []
	for i in l.assinaturas.size():
		prontas.append(l.assinatura_pronta(i))
	return {"esquiva": l.esquivando(), "assinaturas": prontas, "mao": l.mao.slots.duplicate()}


func _interruptores(t: ConfigTreino) -> String:
	if t == null:
		return ""
	var lista: Array[String] = []
	if t.energia_infinita:
		lista.append("Energia infinita")
	if t.recargas_instantaneas:
		lista.append("recargas instantâneas")
	if t.camera_lenta:
		lista.append("câmera lenta")
	return "" if lista.is_empty() else " · " + ", ".join(lista)


func _barra_dicas() -> Control:
	var barra := HBoxContainer.new()
	barra.name = "DicasTreino"
	barra.anchor_left = 1.0
	barra.anchor_right = 1.0
	barra.offset_left = -640.0
	barra.offset_right = -16.0
	barra.offset_top = 196.0
	barra.offset_bottom = 240.0
	barra.add_theme_constant_override(&"separation", 12)
	var dicas := Label.new()
	dicas.text = "TREINO   R reiniciar · L log · Esc pausa"
	dicas.add_theme_font_size_override(&"font_size", 20)
	dicas.add_theme_color_override(&"font_color", Color("#ffe3a0"))
	dicas.add_theme_color_override(&"font_outline_color", Color.BLACK)
	dicas.add_theme_constant_override(&"outline_size", 6)
	dicas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dicas.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	barra.add_child(dicas)
	var botao := Button.new()
	botao.name = "Reiniciar"
	botao.text = "Reiniciar (R)"
	botao.focus_mode = Control.FOCUS_NONE
	botao.add_theme_font_size_override(&"font_size", 20)
	botao.pressed.connect(func() -> void: batalha.reiniciar_treino())
	barra.add_child(botao)
	return barra
