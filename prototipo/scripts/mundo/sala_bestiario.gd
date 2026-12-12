class_name SalaBestiario
extends Regiao
## Bestiário da Sala de Treino (cena sala_bestiario.tscn, herdada da Região cinza): tira rochas, capim e as
## criaturas da cena base e põe UMA criatura da espécie escolhida à frente do Explorador. 1 e 2 forçam o poder 1
## ou 2 (com o anúncio normal de 0,6 s). O Scan funciona, mas a carta NÃO entra na coleção. O log (L) mostra
## estados, estímulos, poderes e o Scan, e é gravado em AjustesFluxo.caminho_log_treino.
## No controle, Back (ação treino_menu; M no teclado; o RB troca o eco desde 2026-12-12) abre o MenuBestiario
## com as mesmas ações (forçar 1/2 e log), navegável com D-pad, A e B.

const CENA_CRIATURA := preload("res://cenas/mundo/criatura.tscn")
## Distância (m) da criatura à frente do ponto de início, e raio do passeio dela.
const DISTANCIA_CRIATURA := 9.0
const RAIO_PASSEIO := 3.0
const CENA_MENU := preload("res://cenas/ui/menu_bestiario.tscn")

## Espécie mostrada (de preparar(); sem ela, a 1ª com poderes-assinatura).
var especie: MonstroDados
var criatura: Criatura
var log_combate := LogCombate.new()
var painel: PainelLog
## Caminho do log ("-" = AjustesFluxo.caminho_log_treino; "" = não grava, nos testes).
var caminho_log := "-"
var tempo := 0.0

var _menu: MenuBestiario
var _dicas: Label
var _mouse_antes := Input.MOUSE_MODE_VISIBLE


## Chamado pelo Fluxo antes do add_child. ctx: {"treino": true, "especie": id}.
func preparar(ctx: Dictionary) -> void:
	especie = Dados.monstro(StringName(ctx.get("especie", &"")))


func _ready() -> void:
	_esvaziar()
	# Sala de treino: a criatura não percebe nem ataca o explorador (quem estuda a espécie não corre risco).
	percepcao_ligada = false
	super._ready()
	guia.visible = false
	_montar_interface()
	_ligar_log()


func _physics_process(delta: float) -> void:
	tempo += delta
	super._physics_process(delta)


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and Entrada.em(Entrada.Contexto.EXPLORACAO):
		match tecla.physical_keycode:
			KEY_1:
				get_viewport().set_input_as_handled()
				forcar_poder(0)
				return
			KEY_2:
				get_viewport().set_input_as_handled()
				forcar_poder(1)
				return
			KEY_L:
				get_viewport().set_input_as_handled()
				painel.alternar()
				return
	if Entrada.em(Entrada.Contexto.EXPLORACAO) and event.is_action_pressed(&"treino_menu"):
		get_viewport().set_input_as_handled()
		abrir_menu()
		return
	super._unhandled_input(event)


## Abre o menu do treino (controle): camada do Fluxo quando há moldura; sem ela (ferramentas e testes), na
## CamadaTreino. O contexto vai para Interface (o Explorador para) até fechar. Devolve o menu (o mesmo se já aberto).
func abrir_menu() -> MenuBestiario:
	if is_instance_valid(_menu):
		return _menu
	_mouse_antes = Input.mouse_mode
	if Fluxo.cena() == self:
		_menu = Fluxo.abrir_camada(CENA_MENU) as MenuBestiario
	else:
		_menu = CENA_MENU.instantiate() as MenuBestiario
		$CamadaTreino.add_child(_menu)
		Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var nomes: Array[String] = []
	for p: PoderDados in criatura.executor.assinaturas():
		nomes.append(p.nome)
	_menu.mostrar(nomes)
	_menu.forcar_pedido.connect(func(i: int) -> void: forcar_poder(i))
	_menu.log_pedido.connect(painel.alternar)
	_menu.fechar_pedido.connect(fechar_menu)
	return _menu


## Fecha o menu do treino e devolve o contexto de Exploração.
func fechar_menu() -> void:
	if not is_instance_valid(_menu):
		return
	var menu := _menu
	_menu = null
	if menu.get_parent() != $CamadaTreino:
		Fluxo.fechar_camada(menu)
	else:
		menu.queue_free()
		Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	Input.mouse_mode = _mouse_antes


## Menu do treino aberto agora (ou null).
func menu_aberto() -> MenuBestiario:
	return _menu if is_instance_valid(_menu) else null


## Força o poder `indice` (0 ou 1) da criatura: se estiver em recarga, a recarga é zerada antes. O anúncio de
## 0,6 s e o telégrafo são os normais (ExecutorPoder). false se não há esse poder ou ela já está anunciando.
func forcar_poder(indice: int) -> bool:
	var lista: Array[PoderDados] = criatura.executor.assinaturas()
	if indice < 0 or indice >= lista.size():
		registrar("Treino", "a criatura não tem a habilidade %d" % (indice + 1))
		return false
	if criatura.executor.ocupado():
		registrar("Treino", "a criatura já está anunciando %s" % criatura.executor.poder_atual().nome)
		return false
	var poder: PoderDados = lista[indice]
	if not criatura.executor.pode_usar(poder):
		registrar("Treino", "recarga de %s zerada para forçar" % poder.nome)
		criatura.executor.reiniciar_round()
	registrar("Treino", "forçou a habilidade %d: %s" % [indice + 1, poder.nome])
	criatura.parar()
	var aj := Dados.ajustes(&"criatura") as AjustesCriatura
	criatura.executor.usar(poder, criatura.global_position - criatura.global_basis.z * aj.distancia_mira_poder)
	return true


func registrar(quem: String, oque: String) -> String:
	return log_combate.registrar(tempo, quem, oque)


## Treino: volta ao Salão sem registrar o Nó.
func voltar_ao_salao() -> void:
	Fluxo.ir_para_salao()


## Treino: não grava estado de Região.
func ao_sair() -> void:
	scan.zerar()
	log_combate.fechar()


## Treino: o scan concluído vai só para o log, nunca para Jogo (coleção e poderes registrados intactos).
func _ao_concluir_scan(s: ScanDados) -> void:
	registrar("Scan", "carta concluída (%s, %s) — NÃO registrada no Acervo (treino)" % [
		Dados.monstro(s.especie_id).nome if Dados.monstro(s.especie_id) else String(s.especie_id), s.estado])


func _esvaziar() -> void:
	for no: Node in cenario.get_children():
		if no.name != &"Chao":
			no.free()
	for no: Node in criaturas.get_children():
		no.free()
	for no: Node in pontos_interesse.get_children():
		no.free()
	var vegetacao := get_node_or_null(^"Vegetacao")
	if vegetacao != null:
		vegetacao.free()
	if especie == null or especie.poderes_assinatura.is_empty():
		for m: MonstroDados in Dados.catalogo.monstros:
			if not m.poderes_assinatura.is_empty():
				especie = m
				break
	var inicio := spawns.get_node(NodePath(String(SPAWN_PADRAO))) as Marker3D
	var frente: Vector3 = -inicio.global_basis.z
	frente.y = 0.0
	var centro: Vector3 = inicio.global_position + frente.normalized() * DISTANCIA_CRIATURA
	criatura = CENA_CRIATURA.instantiate() as Criatura
	criatura.name = "Criatura"
	criatura.especie = especie
	criaturas.add_child(criatura)
	criatura.global_position = centro
	for i in 4:
		var ponto := Marker3D.new()
		ponto.name = "Ponto%d" % i
		pontos_interesse.add_child(ponto)
		var ang: float = TAU * i / 4.0
		ponto.global_position = centro + Vector3(cos(ang), 0.0, sin(ang)) * RAIO_PASSEIO


func _montar_interface() -> void:
	var aj := Dados.ajustes(&"fluxo") as AjustesFluxo
	var camada := CanvasLayer.new()
	camada.name = "CamadaTreino"
	camada.layer = 5
	add_child(camada)
	painel = PainelLog.new()
	painel.max_linhas = aj.linhas_painel_log
	camada.add_child(painel)
	var barra := VBoxContainer.new()
	barra.name = "DicasTreino"
	barra.anchor_left = 1.0
	barra.anchor_right = 1.0
	barra.offset_left = -640.0
	barra.offset_right = -16.0
	barra.offset_top = 150.0
	barra.offset_bottom = 244.0
	camada.add_child(barra)
	var dicas := Label.new()
	_dicas = dicas
	_atualizar_dicas()
	Entrada.dispositivo_mudou.connect(_ao_dispositivo_treino)
	dicas.add_theme_font_size_override(&"font_size", 22)
	dicas.add_theme_color_override(&"font_color", Color("#ffe3a0"))
	dicas.add_theme_color_override(&"font_outline_color", Color.BLACK)
	dicas.add_theme_constant_override(&"outline_size", 6)
	barra.add_child(dicas)
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override(&"separation", 10)
	barra.add_child(botoes)
	var lista: Array[PoderDados] = criatura.executor.assinaturas()
	for i in lista.size():
		var b := Button.new()
		b.text = "%d · %s" % [i + 1, lista[i].nome]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override(&"font_size", 20)
		b.pressed.connect(forcar_poder.bind(i))
		botoes.add_child(b)
	log_combate.linha_adicionada.connect(painel.adicionar)
	painel.definir_caminho(log_combate.abrir_arquivo(aj.caminho_log_treino if caminho_log == "-" else caminho_log)
		if caminho_log != "" else "")


func _ao_dispositivo_treino(_tipo: StringName) -> void:
	_atualizar_dicas()


## Dicas do topo conforme o dispositivo: no controle, o botão que abre o menu do treino.
func _atualizar_dicas() -> void:
	if _dicas == null or especie == null:
		return
	if Entrada.dispositivo == Entrada.CONTROLE:
		_dicas.text = "BESTIÁRIO · %s   %s habilidades e log · %s pausa" % [especie.nome,
				NomesBotoes.nome(&"treino_menu", Entrada.CONTROLE), NomesBotoes.nome(&"pausa", Entrada.CONTROLE)]
	else:
		_dicas.text = "BESTIÁRIO · %s   1/2 habilidades · L log · M menu · Esc pausa" % especie.nome


func _ligar_log() -> void:
	var nome: String = especie.nome
	registrar("Treino", "bestiário: %s (habilidades inatas: %s)" % [nome, ", ".join(
		criatura.executor.assinaturas().map(func(p: PoderDados) -> String: return p.nome))])
	criatura.poder_anunciado.connect(func(p: PoderDados, _c: Criatura) -> void:
		registrar(nome, "anunciou %s (aviso %s s)" % [p.nome, LogCombate.numero(criatura.executor.duracao_anuncio())]))
	criatura.executor.poder_executado.connect(func(p: PoderDados, _a: Node3D, _ponto: Vector3) -> void:
		registrar(nome, "usou %s (recarga %s s)" % [p.nome, LogCombate.numero(criatura.executor.recarga_restante(p))]))
	criatura.executor.poder_interrompido.connect(func(p: PoderDados, _a: Node3D) -> void:
		registrar(nome, "%s interrompido" % p.nome))
	criatura.preparando_poder.connect(func(_c: Criatura, s: float) -> void:
		registrar(nome, "vai usar uma habilidade em %s s" % LogCombate.numero(s)))
	criatura.estimulo_recebido.connect(func(_c: Criatura, tipo: StringName, faixa: StringName) -> void:
		registrar(nome, "estímulo %s → %s" % [tipo, faixa]))
	criatura.cerebro.comportamento_mudou.connect(func(novo: StringName) -> void:
		registrar(nome, "estado: %s" % novo))
	scan.criatura_marcada.connect(func(_c: Criatura, total: int) -> void:
		registrar("Scan", "criatura marcada (%d habilidades para registrar)" % total))
	scan.poder_registrado.connect(func(p: PoderDados, n: int, total: int) -> void:
		registrar("Scan", "habilidade registrada: %s (%d/%d)" % [p.nome, n, total]))
	scan.poder_ignorado.connect(func(p: PoderDados, motivo: StringName) -> void:
		registrar("Scan", "habilidade ignorada: %s (%s)" % [p.nome, motivo]))
	scan.marca_perdida.connect(func(_c: Criatura) -> void: registrar("Scan", "marca perdida"))
