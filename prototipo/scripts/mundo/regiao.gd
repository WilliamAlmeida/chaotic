class_name Regiao
extends Node3D
## Raiz de composição de uma Região (ADR-0004): injeta a câmera no controle do Explorador, aplica as camadas
## de colisão do cenário (Camadas, ADR-0007) e cumpre o contrato configurar/ao_sair do Fluxo.
## Cenário: StaticBody3D filhos de "Cenario"; os do grupo `fino` vão para obstáculos+fino (a câmera não os
## testa), os demais para `terreno`. Pontos de spawn: Marker3D em "Spawns", nomeados pelo id do Nó.
## Percepção e risco (percepcao-e-furtividade.md; movimento-do-explorador.md, regra 10): liga os sentidos de cada
## criatura ao Explorador, entrega o ruído dos passos a quem está perto, faz o chamado de alerta (mesma espécie a até
## 15 m) e processa a derrota (Fôlego 0): o scan concluído no mesmo quadro tem prioridade (R12), os medidores zeram e
## o Explorador volta ao Salão pelo último Portal usado.

## O Explorador foi derrotado (antes da troca de cena).
signal explorador_derrotado()

const GRUPO_FINO: StringName = &"fino"
## Spawn usado quando o contexto não traz um Nó conhecido.
const SPAWN_PADRAO: StringName = &"Inicio"
## Guia de controles (aparece sozinho na primeira vez; depois fica na Pausa).
const CENA_GUIA := "res://cenas/ui/guia_controles.tscn"

## Id da região (chave do EstadoRegiao no Jogo).
@export var id_regiao: StringName = &"regiao_cinza"
## Contexto recebido no último configurar.
var contexto: Dictionary = {}

@onready var explorador: Explorador = $Explorador
@onready var camera: CameraOrbita = $Camera
@onready var spawns: Node3D = $Spawns
@onready var cenario: Node3D = $Cenario
@onready var pontos_interesse: Node3D = $PontosInteresse
@onready var agendador: AgendadorIA = $AgendadorIA
## Criaturas da Região (instâncias de criatura.tscn com a espécie definida na cena; a posição na cena é a origem).
@onready var criaturas: Node3D = $Criaturas
## Scan por observação (componente do Explorador) e o painel dele na HUD (story exploracao-e-scan/003).
@onready var scan: Scan = $Explorador/Scan
@onready var barra_scan: BarraScan = $HUD/BarraScan
## Provocação com a pedra (componente do Explorador), o feedback no mundo e o guia de objetivos (playtest do
## Marco A, 2026-11-21).
@onready var provocacao: Provocacao = $Explorador/Provocacao
@onready var hud_exploracao: HudExploracao = $HUD/HudExploracao
@onready var guia: GuiaObjetivos = $HUD/GuiaObjetivos
@onready var reticulo: Reticulo = $HUD/Reticulo
## Ponto de saída para o Salão (o Nó central; story luta-com-carta/003) e o aviso dele na HUD. Opcional: o mundo
## de Teralume tem vários Nós e cuida deles (MundoTeralume).
@onready var saida: Node3D = get_node_or_null(^"Saida") as Node3D
@onready var _aviso: Label = $HUD/Aviso
## Ecos do scanner (componente opcional do Explorador) e os bloqueios da Região (nó opcional "Travessia"):
## travessia-e-bloqueios.md. Sem eles, a Região funciona como antes (Região cinza, sala do bestiário).
@onready var ecos: Ecos = get_node_or_null(^"Explorador/Ecos") as Ecos
## Roda de ecos aberta (null = fechada).
var roda_ecos: RodaEcos
@onready var travessia: Travessia = get_node_or_null(^"Travessia") as Travessia

## Distância (m) para o aviso e a interação da Saída. Origem: igual ao raio das estações do Salão.
@export var raio_saida := 2.6
## true com o Explorador perto da Saída.
var perto_saida := false
## false: as criaturas não percebem nem atacam o Explorador (sala de treino do bestiário).
@export var percepcao_ligada := true

var _derrotado := false
var _ecos_na_hud := false

var _lista: Array[Criatura] = []
## Rastro de passos até o Portal quando o objetivo é voltar (criado no _ready).
var rastro: RastroPassos
## Lições "faça para aprender" (TutorLicoes).
var tutor: TutorLicoes
## Luz do scanner no mundo (feixe do scan, anel holográfico, partículas de registro).
var efeito_scanner: EfeitoScanner
## Game feel do scan (vinheta, FOV, pausa de impacto e a carta voando), sobre o HUD.
var juice_scan: JuiceScan
## Game feel do mundo (poeira dos passos, tic da pedra, Fôlego baixo).
var juice_mundo: JuiceMundo


func _ready() -> void:
	_aplicar_camadas()
	_assar_navegacao()
	_configurar_criaturas()
	_configurar_scan()
	_configurar_travessia()
	($Explorador/Controle as ControleExplorador).camera = camera
	posicionar_explorador(SPAWN_PADRAO)
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)
	_atualizar_aviso()
	rastro = RastroPassos.criar(explorador, self)
	add_child(rastro)


## Para onde o rastro de passos leva: o Portal quando o objetivo é voltar a ele (null = sem rastro).
func ponto_objetivo() -> Node3D:
	if guia == null or guia.objetivo != RegrasGuia.VOLTAR_NO:
		return null
	return portal_mais_perto()


## Portal (Saída) para onde o rastro leva; o mundo de Teralume troca pelo Nó mais perto.
func portal_mais_perto() -> Node3D:
	return saida


func _physics_process(_delta: float) -> void:
	var perto := false
	if saida != null and Entrada.em(Entrada.Contexto.EXPLORACAO):
		var p := explorador.global_position
		perto = Vector2(saida.global_position.x - p.x, saida.global_position.z - p.z).length() <= raio_saida
	if perto != perto_saida:
		perto_saida = perto
		_atualizar_aviso()


func _unhandled_input(event: InputEvent) -> void:
	# Mirando o arremesso, Interagir cancela a mira e não usa a Saída (provocacao-e-estimulos.md, A2).
	if provocacao.mirando():
		return
	if perto_saida and Entrada.em(Entrada.Contexto.EXPLORACAO) and event.is_action_pressed(&"expl_interagir"):
		get_viewport().set_input_as_handled()
		voltar_ao_salao()


## Volta ao Salão pelo Nó central (a troca de cena é sempre do Fluxo).
func voltar_ao_salao() -> void:
	Jogo.registrar_no(Jogo.NO_INICIAL)
	Fluxo.ir_para_salao()


## Texto do aviso da Saída ("" quando escondido).
func texto_aviso() -> String:
	return _aviso.text if _aviso.visible else ""


## Chamado pelo Fluxo depois do add_child, antes do fade de entrada. ctx: {"id", "no"}.
func configurar(ctx: Dictionary) -> void:
	contexto = ctx
	_derrotado = false
	posicionar_explorador(StringName(ctx.get("no", SPAWN_PADRAO)))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Preferencias.mostrar_guia_automatico(RegrasGuia.REGIAO) and not Fluxo.cena_trocada.is_connected(_ao_chegar_guia):
		Fluxo.cena_trocada.connect(_ao_chegar_guia, CONNECT_ONE_SHOT)


func _ao_chegar_guia(tipo: StringName) -> void:
	if tipo == Fluxo.REGIAO:
		abrir_guia_controles()


## Guia de controles da Região como camada do Fluxo (só com a moldura do Fluxo); devolve null sem ela.
func abrir_guia_controles() -> GuiaControles:
	if Fluxo.cena() != self:
		return null
	var painel := Fluxo.abrir_camada(load(CENA_GUIA) as PackedScene) as GuiaControles
	painel.mostrar(RegrasGuia.REGIAO)
	Preferencias.marcar_guia_visto(RegrasGuia.REGIAO)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	painel.fechado.connect(func() -> void:
		Fluxo.fechar_camada(painel)
		if Entrada.em(Entrada.Contexto.EXPLORACAO):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	return painel


## Chamado pelo Fluxo ao sair; a Região grava o próprio estado.
func ao_sair() -> void:
	scan.zerar()
	Jogo.salvar_estado_regiao(id_regiao, Jogo.estado_regiao(id_regiao))


## Criaturas configuradas da Região (cópia).
## Estado para as lições (TutorLicoes; as chaves são as `condicoes` de dados/licoes/licoes.tres).
func estado_licoes() -> Dictionary:
	var e := {}
	if explorador == null or not explorador.is_inside_tree():
		return e
	var v := explorador.velocity
	e["andando"] = Vector2(v.x, v.z).length() > 1.0
	var raio: float = explorador.ajustes.raio_encontrar
	var menor := INF
	for c: Criatura in lista_criaturas():
		if is_instance_valid(c) and c.is_inside_tree():
			menor = minf(menor, explorador.global_position.distance_to(c.global_position))
	e["criatura_vista"] = menor <= raio * 1.8
	e["criatura_perto"] = menor <= raio
	e["mirando"] = Input.is_action_pressed(&"expl_mirar")
	e["marcada"] = scan != null and is_instance_valid(scan.marcada)
	if ecos != null and ecos.ajustes != null:
		var n := ecos.equipados().size()
		e["tem_eco"] = n > 0
		e["ecos_varios"] = n >= 2
		e["eco_fora"] = ecos.disponiveis().size() > n
		e["bloqueio_mirado"] = is_instance_valid(ecos.alvo)
	return e


func lista_criaturas() -> Array[Criatura]:
	return _lista.duplicate()


## Marker3D do spawn do Nó `no`, ou o spawn padrão.
func ponto_spawn(no: StringName) -> Marker3D:
	var nome := String(no)
	if nome != "" and spawns.has_node(NodePath(nome)):
		return spawns.get_node(NodePath(nome)) as Marker3D
	return spawns.get_node(NodePath(String(SPAWN_PADRAO))) as Marker3D


## Coloca o Explorador no spawn e reinicia a câmera atrás dele, sem suavizar. `no` pode ser o id de uma Passagem
## (chegada vinda da região vizinha, fluxo-de-cenas.md regra 9): aí ele aparece na chegada dela.
func posicionar_explorador(no: StringName) -> void:
	var passagem := passagem_por_id(no)
	if passagem != null:
		var t := passagem.transformacao_chegada()
		explorador.teleportar(t)
		camera.iniciar_exploracao(explorador, t.basis.get_euler().y)
		return
	var m := ponto_spawn(no)
	explorador.teleportar(m.global_transform)
	camera.iniciar_exploracao(explorador, m.global_rotation.y)


## Passagem desta região com o id dado (null se não há).
func passagem_por_id(id: StringName) -> Passagem:
	if id == &"":
		return null
	for p: Node in find_children("*", "Passagem", true, false):
		if (p as Passagem).id_passagem == id:
			return p as Passagem
	return null


## Configura cada criatura (ADR-0010 §1, §8): renasce na origem, com um gerador derivado de semente_mundo e do
## índice (mesma semente e mesmo índice = mesma criatura). Relógio e canal de estímulos: null no Marco A.
func _configurar_criaturas() -> void:
	var ajustes := Dados.ajustes(&"criatura") as AjustesCriatura
	agendador.configurar(ajustes)
	var semente: int = Jogo.estado.semente_mundo if Jogo.estado else 0
	var i := 0
	for no in criaturas.get_children():
		var c := no as Criatura
		if c == null or c.especie == null:
			continue
		# A anciã escaneada não renasce (segredos de Teralume).
		if c.ancia and Jogo.estado != null and Jogo.estado.ancias_escaneadas.has(StringName(c.name)):
			criaturas.remove_child(c)
			c.queue_free()
			continue
		var rng := Sorteio.gerador(semente, StringName("regiao:%s:criatura:%d" % [id_regiao, i]))
		c.regiao_clima = _regiao_clima_de(c)
		c.configurar(c.especie, c.global_position, _pontos_de(c), _relogio_das_criaturas(), null, rng, ajustes,
				agendador)
		i += 1


## Relógio do mundo injetado nas criaturas (a Região cinza não tem tempo nem clima: null). O mundo sobrescreve.
func _relogio_das_criaturas() -> Object:
	return null


## Região de clima da criatura (sem relógio, vazia). O mundo sobrescreve.
func _regiao_clima_de(_c: Criatura) -> StringName:
	return &""


## Pontos de interesse da criatura: os Marker3D do grupo com o nome dela em PontosInteresse (cada criatura tem a
## sua área); sem grupo próprio, todos os Marker3D diretos.
func _pontos_de(c: Criatura) -> PackedVector3Array:
	var pontos := PackedVector3Array()
	var grupo: Node = pontos_interesse.get_node_or_null(NodePath(String(c.name)))
	var fonte: Node = grupo if grupo != null else pontos_interesse
	for p: Node in fonte.get_children():
		if p is Marker3D:
			pontos.append((p as Marker3D).global_position)
	return pontos


## Reassa o navmesh com as colisões atuais do Cenário (rochas novas não exigem reassar no editor). Se o resultado
## vier vazio, fica o navmesh salvo na cena.
func _assar_navegacao() -> void:
	var nav: NavigationRegion3D = get_node_or_null(^"Navegacao") as NavigationRegion3D
	if nav == null or nav.navigation_mesh == null:
		return
	var salvo: NavigationMesh = nav.navigation_mesh.duplicate() as NavigationMesh
	nav.bake_navigation_mesh(false)
	if nav.navigation_mesh.get_polygon_count() == 0:
		nav.navigation_mesh = salvo


## Injeta câmera, explorador, criaturas e ajustes no Scan e liga carta_concluida -> Jogo.registrar_scan (ADR-0002).
func _configurar_scan() -> void:
	var lista: Array[Criatura] = []
	for no in criaturas.get_children():
		var c := no as Criatura
		if c != null and c.especie != null:
			lista.append(c)
	_lista = lista
	var aj_criatura: AjustesCriatura = Dados.ajustes(&"criatura") as AjustesCriatura
	provocacao.configurar(camera, explorador, lista, Dados.ajustes(&"exploracao") as AjustesExploracao, self,
			aj_criatura.limiar_reagir)
	if not scan.carta_concluida.is_connected(_ao_concluir_scan):
		reticulo.ligar(scan, provocacao)
		hud_exploracao.ligar(camera, scan, lista, (Dados.ajustes(&"poderes") as AjustesPoderes).anuncio_duracao)
		guia.fonte = self
		if tutor == null:
			tutor = TutorLicoes.criar(RegrasGuia.REGIAO, self)
			$HUD.add_child(tutor)
	scan.configurar(camera, explorador, lista, Dados.ajustes(&"scan") as AjustesScan,
			Dados.ajustes(&"combate") as AjustesCombate)
	if not scan.carta_concluida.is_connected(_ao_concluir_scan):
		scan.carta_concluida.connect(_ao_concluir_scan)
	barra_scan.ligar(scan)
	if efeito_scanner == null:
		efeito_scanner = EfeitoScanner.new()
		efeito_scanner.name = "EfeitoScanner"
		add_child(efeito_scanner)
	efeito_scanner.ligar(scan, explorador)
	if juice_scan == null:
		juice_scan = JuiceScan.new()
		juice_scan.name = "JuiceScan"
		$HUD.add_child(juice_scan)
	juice_scan.ligar(scan, camera)
	if juice_mundo == null:
		juice_mundo = JuiceMundo.new()
		juice_mundo.name = "JuiceMundo"
		add_child(juice_mundo)
	juice_mundo.ligar(explorador, provocacao)
	_configurar_percepcao(lista)


## Liga os ecos (mira, bloqueios, criaturas que recebem o estímulo) e as habilidades das criaturas selvagens aos
## bloqueios (regra 12: a criatura também abre caminho, sem estímulo).
func _configurar_travessia() -> void:
	if travessia != null:
		for c: Criatura in _lista:
			if not c.habilidade_executada.is_connected(_ao_habilidade_criatura):
				c.habilidade_executada.connect(_ao_habilidade_criatura)
	if ecos == null:
		return
	ecos.configurar(camera, explorador, travessia, _lista, AjustesTravessia.padrao(), self)
	if not ecos.roda_pedida.is_connected(abrir_roda_ecos):
		ecos.roda_pedida.connect(abrir_roda_ecos)
	if not _ecos_na_hud:
		_ecos_na_hud = true
		hud_exploracao.ligar_ecos(ecos, travessia)


func _ao_habilidade_criatura(_c: Criatura, poder: PoderDados, ponto: Vector3) -> void:
	if travessia != null:
		travessia.aplicar_habilidade_de_criatura(poder, ponto)


## Abre a roda de ecos (segurar Eco ou Trocar eco): câmera lenta, escolhe e equipa ao soltar. Sem moldura do Fluxo
## (cena sozinha, testes) vai para o HUD.
func abrir_roda_ecos(acao: StringName = &"") -> RodaEcos:
	if ecos == null:
		return null
	if is_instance_valid(roda_ecos):
		return roda_ecos
	if ecos.disponiveis().is_empty():
		ecos.sem_eco.emit()
		return null
	roda_ecos = RodaEcos.criar(ecos, acao)
	if tutor != null:
		tutor.notificar(&"roda_aberta")
	roda_ecos.fechada.connect(_ao_fechar_roda.bind(roda_ecos))
	if not Fluxo.abrir_camada_no(roda_ecos):
		$HUD.add_child(roda_ecos)
	_esconder_hud_sob_roda(true)
	return roda_ecos


## A roda cobre a tela inteira e já mostra os ecos: a lição do tutor e a HUD da exploração somem enquanto ela está
## aberta, para nada aparecer atravessando a roda (playtest de 2026-12-13).
func _esconder_hud_sob_roda(esconder: bool) -> void:
	for no: CanvasItem in [tutor, hud_exploracao]:
		if is_instance_valid(no):
			no.modulate.a = 0.0 if esconder else 1.0


func _ao_fechar_roda(id: StringName, roda: RodaEcos) -> void:
	if id != &"" and ecos != null:
		ecos.escolher(id)
	if roda.get_parent() != null and roda.get_parent() != $HUD:
		Fluxo.fechar_camada(roda)
	else:
		roda.queue_free()
	if roda == roda_ecos:
		roda_ecos = null
		_esconder_hud_sob_roda(false)


## Habilidades recém-registradas com uso de travessia entram como ecos nos lugares vagos. Com os ecos cheios nada sai:
## o aviso diz como equipar pela roda (playtest de 2026-12-12).
func _equipar_ecos_novos(novos: Array[StringName]) -> void:
	var com_uso: Array[StringName] = []
	for id: StringName in novos:
		if RegrasEcos.serve_de_eco(Dados.poder(id)):
			com_uso.append(id)
	if com_uso.is_empty():
		return
	Jogo.definir_ecos(RegrasEcos.com_novos(Jogo.estado.colecao.ecos, com_uso, AjustesTravessia.padrao().max_ecos))
	var fora := RegrasEcos.fora(Jogo.estado.colecao.ecos, com_uso)
	if not fora.is_empty() and hud_exploracao != null:
		var botao := NomesBotoes.nome(&"expl_eco_trocar", Entrada.dispositivo)
		if Entrada.dispositivo != Entrada.CONTROLE:
			botao = NomesBotoes.nome(&"expl_eco", Entrada.dispositivo)
		hud_exploracao.mostrar_aviso("Eco novo: %s. Segure %s para equipar" % [Dados.poder(fora[0]).nome, botao],
				Tema.OURO_CLARO, 26, Vector2(0.5, 0.7), 4.0)


## Liga os sentidos das criaturas ao Explorador, as zonas de capim alto, o ruído, o chamado e a derrota.
func _configurar_percepcao(lista: Array[Criatura]) -> void:
	var aj := AjustesPercepcao.padrao()
	explorador.zonas_capim = _zonas_capim()
	if explorador.ruido.is_connected(_ao_ruido):
		return
	explorador.ruido.connect(_ao_ruido)
	explorador.derrotado.connect(processar_derrota)
	provocacao.pedra_arremessada.connect(func(_alvo: Vector3) -> void: explorador.revelar(aj.tempo_revelado))
	if percepcao_ligada:
		for c: Criatura in lista:
			c.ligar_percepcao(explorador, aj)
			c.percepcao.medidor.entrou_alerta.connect(_ao_alertar.bind(c))
	var com_sentidos: Array[Criatura] = []
	if percepcao_ligada:
		com_sentidos = lista
	hud_exploracao.ligar_percepcao(explorador, com_sentidos, aj)


## Zonas de capim alto da Região (MoitaCapim no grupo capim_alto dentro desta cena).
func _zonas_capim() -> Array[Vector4]:
	var r: Array[Vector4] = []
	for n: Node in get_tree().get_nodes_in_group(MoitaCapim.GRUPO):
		if is_ancestor_of(n):
			r.append((n as MoitaCapim).zona())
	return r


## Um passo, pulo ou aterrissagem: cada criatura ativa dentro do raio ouve (a Percepção decide quanto).
func _ao_ruido(posicao: Vector3, raio: float) -> void:
	for c: Criatura in _lista:
		if c.percepcao == null or not c.ativa or c.fora_de_cena:
			continue
		if Vector2(c.global_position.x - posicao.x, c.global_position.z - posicao.z).length() < raio:
			c.percepcao.ouvir(posicao, raio)


## Chamado de alerta (regra 10): as da mesma espécie a até raio_chamado ganham +bonus no medidor.
func _ao_alertar(c: Criatura) -> void:
	var aj := AjustesPercepcao.padrao()
	for o: Criatura in _lista:
		if o == c or o.percepcao == null or o.fora_de_cena or o.especie != c.especie:
			continue
		if o.global_position.distance_to(c.global_position) <= aj.raio_chamado:
			o.percepcao.medidor.receber_chamado(aj.bonus_chamado, c.percepcao.medidor.ultima_posicao)


## Derrota do Explorador (Fôlego 0; movimento-do-explorador.md, regra 10): o scan que concluiu neste quadro fica
## (R12), o resto do progresso se perde, os medidores vão a 0 e as criaturas voltam à rotina. Com o Fluxo, volta ao
## Salão pelo último Portal usado (Jogo.estado.ultimo_no não muda); sem ele (testes e ferramentas), reaparece no spawn
## desse Nó com o Fôlego cheio.
func processar_derrota() -> void:
	if _derrotado:
		return
	_derrotado = true
	scan.processar_derrota()
	for c: Criatura in _lista:
		if c.percepcao != null:
			c.percepcao.medidor.zerar()
		c.cerebro.voltar_a_rotina()
	explorador_derrotado.emit()
	hud_exploracao.mostrar_derrota()
	if Fluxo.cena() == self:
		Fluxo.ir_para_salao()
		return
	var no: StringName = Jogo.estado.ultimo_no if Jogo.estado else SPAWN_PADRAO
	posicionar_explorador(no)
	explorador.folego.restaurar()
	_derrotado = false


## Região do mundo onde a criatura foi escaneada (a do clima dela; numa cena de uma região só, o id da região).
func regiao_do_scan(c: Criatura) -> StringName:
	return c.regiao_clima if c.regiao_clima != &"" else id_regiao


## A raiz é quem escreve no Jogo: a carta entra na coleção com o selo NOVA.
## Os poderes-assinatura registrados no scan entram em poderes_registrados (scan-por-observacao.md, regra 10):
## viram cartas do deck para os monstros de OUTRAS espécies.
func _ao_concluir_scan(s: ScanDados) -> void:
	Jogo.registrar_scan(s)
	var c: Criatura = scan.ultima_escaneada
	# 1º scan concluído numa região a libera como destino direto do Portal (fluxo-de-cenas.md, regra 5a).
	if is_instance_valid(c):
		Jogo.liberar_destino(regiao_do_scan(c))
	if is_instance_valid(c) and c.ancia and not Jogo.estado.ancias_escaneadas.has(StringName(c.name)):
		Jogo.estado.ancias_escaneadas.append(StringName(c.name))
	var especie: MonstroDados = Dados.monstro(s.especie_id)
	if especie == null:
		return
	# Scan repetido de quem já tinha as assinaturas rende uma carta exclusiva da espécie (regra 11a).
	var exclusiva := RegrasScan.exclusiva_a_ganhar(especie, Jogo.estado.colecao.poderes_registrados)
	var ids: Array[StringName] = []
	for p: PoderDados in especie.poderes_assinatura:
		ids.append(StringName(p.id))
	_equipar_ecos_novos(Jogo.registrar_poderes(ids))
	if exclusiva != &"":
		Jogo.registrar_poderes([exclusiva] as Array[StringName])


func _aplicar_camadas() -> void:
	for corpo in cenario.find_children("*", "StaticBody3D", true, false):
		var c := corpo as StaticBody3D
		c.collision_mask = 0
		if c.is_in_group(GRUPO_FINO):
			c.collision_layer = Camadas.OBSTACULOS | Camadas.FINO
		else:
			c.collision_layer = Camadas.TERRENO


func _ao_mudar_dispositivo(_tipo: StringName) -> void:
	_atualizar_aviso()


func _atualizar_aviso() -> void:
	_aviso.visible = perto_saida
	var botao := "E" if Entrada.dispositivo == Entrada.TECLADO_MOUSE else "X"
	_aviso.text = "[%s]  Voltar ao Salão" % botao
