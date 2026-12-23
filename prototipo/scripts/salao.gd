class_name Salao
extends Node3D
## Salão da Rede (fluxo-de-cenas.md, Marco A): o Explorador anda (contexto Exploração) do átrio, por quatro portões e
## pontes, até as extensões, onde ficam as estações (production/planos/salao-expandido.md): o Acervo (Pasta) e o livro
## do Bestiário (Consulta) no Claustro, a treinadora (Treino: conversa e abre a Sala de Treino) no Anexo, a saída para a
## Região (Saida) e o telescópio (Telescopio) no Observatório e, na Arena, os rivais: fala-se com eles para desafiar
## (BasesRivais), e o projetor no meio mostra a criatura do rival de quem se chega perto. A estação ao alcance acende o anel; o portão ao alcance, a linha de
## energia dele. Interagir abre a estação como camada do Fluxo (ADR-0004), que passa o contexto a Interface; fechar
## volta à Exploração (entrada AC 14). Ao chegar, mostra o painel de carta nova
## adiado (R12). Cumpre o contrato configurar/ao_sair do Fluxo.
## Jogo novo (playtest de 2026-12-19): Acervo, Desafiar e Treino ficam apagados e travados até o primeiro scan; só a
## Saída funciona, e chegar perto de uma estação travada diz o que falta. (O atalho F2 da Sala de Treino não passa
## pela estação e continua abrindo.)

const ESTACAO_PASTA: StringName = &"pasta"
const ESTACAO_DESAFIAR: StringName = &"desafiar"
const ESTACAO_SAIDA: StringName = &"saida"
const ESTACAO_TREINO: StringName = &"treino"
const ESTACAO_CONSULTA: StringName = &"consulta"
const ESTACAO_TELESCOPIO: StringName = &"telescopio"
## Região de saída quando o contexto não traz outra: o mundo de Teralume (mundo-de-teralume.md).
const REGIAO_PADRAO: StringName = &"teralume"
## Mapa "Para onde?" (fluxo-de-cenas.md, regra 5a; plano de regiões, E3).
const CENA_MAPA := "res://cenas/ui/mapa_destinos.tscn"
## Bestiário (estação Consulta do Claustro do Acervo).
const CENA_BESTIARIO := "res://cenas/ui/bestiario/bestiario.tscn"
## Luneta do Observatório (estação Telescopio).
const CENA_TELESCOPIO := "res://cenas/ui/tela_telescopio.tscn"
## Guia de controles (aparece sozinho na primeira vez; depois fica na Pausa).
const CENA_GUIA := "res://cenas/ui/guia_controles.tscn"
const NOMES := {&"pasta": "Abrir o Acervo", &"desafiar": "Desafiar", &"saida": "Sair para a Região",
	&"consulta": "Abrir o Bestiário",
	&"telescopio": "Olhar pelo telescópio"}
## Estações que só abrem depois do primeiro scan.
const TRAVADAS_SEM_SCAN: Array[StringName] = [&"pasta", &"desafiar", &"treino"]
## Portões do átrio que ficam apagados com a estação aonde levam.
const PORTOES_TRAVADOS := {"Desafiar": &"desafiar", "Treino": &"treino", "Acervo": &"pasta"}
## Projetor no meio das bases dos rivais.
const HOLOGRAMA := ^"Extensoes/ArenaDesafios/Holograma"
## O que o Vigia diz enquanto não aceita lutar.
const FALAS_RECUSA: Array[FalaCenaDados] = [preload("res://dados/falas/vigia_recusa_1.tres"),
	preload("res://dados/falas/vigia_recusa_2.tres")]
## Mensagem ao tentar usar uma estação travada (perto dela o aviso mostra só a ação).
const AVISO_TRAVADA := "Escaneie uma criatura na Região primeiro"

## Distância (m) para o aviso e a interação de uma estação. Origem: estimativa do protótipo.
@export var raio_interacao := 2.6
## Distância (m, no plano) do meio de um portão em que a linha de energia dele acende.
@export var raio_portao := 3.5
## Volta de uma luta: distância (m) da treinadora e giro (graus) da câmera em volta de quem chega no rival.
@export var distancia_treinadora := 1.7
@export var giro_camera_rival := 38.0
## Distância (m, no plano) do assento de um banco para poder sentar.
@export var raio_assento := 1.3
## Duração (s) da mensagem "Escaneie uma criatura primeiro".
@export var duracao_mensagem := 2.5
## Altura (m) abaixo da qual o Explorador é devolvido ao ponto de chegada (rede de segurança da borda).
@export var altura_queda: float = -6.0

## Injeção (testes): Callable(config: ConfigPartida) que inicia a luta. Vazio = Fluxo.iniciar_luta.
var iniciar_luta: Callable = Callable()
## Contexto recebido no último configurar.
var contexto: Dictionary = {}
## Estação ao alcance do Explorador (&"" se nenhuma).
var estacao_proxima: StringName = &""

## Assentos dos bancos (dois por banco): [{"sentar": Transform3D, "levantar": Transform3D}].
var assentos: Array[Dictionary] = []
## Assento ao alcance do Explorador (-1 se nenhum; não conta com uma estação ao alcance).
var assento_proximo := -1

## Guia de objetivos (criado no _ready) e rastro de passos até a estação do objetivo.
var guia: GuiaObjetivos
var rastro: RastroPassos
## Lições "faça para aprender" (TutorLicoes).
var tutor: TutorLicoes
## Bases dos seis rivais no miradouro da Arena de Desafios (plano de finalização v1, G1; salao-expandido.md).
var bases_rivais: BasesRivais
## Conversa com o rival que fica no Salão, no primeiro desafio (cenas de câmera).
var encontro: EncontroSalao
## Prólogo, despertar do Núcleo e luzes da escada, e o Lume do Salão.
var cenas: CenasSalao

var _camada: Control
var _sentado_ant := false
var _estacoes: Array[Node3D] = []
## Pontos de passagem de cada extensão, do átrio para dentro (CaminhoExtensoes).
var _caminhos: Array[PackedVector3Array] = []
## Portão do átrio ao alcance (null se nenhum).
var _portao_proximo: EstacaoSalao
var _lutas := 0
## Rival cuja criatura está no projetor da Arena.
var _npc_holograma: NpcDados

@onready var explorador: Explorador = $Explorador
@onready var camera: CameraOrbita = $Camera
@onready var _aviso: Label = %Aviso
## Aviso de interagir no estilo único do jogo (DicaInteracao); o rótulo %Aviso fica escondido e guarda o texto.
var _dica_aviso: DicaInteracao
@onready var _mensagem: Label = %Mensagem
@onready var _tempo_mensagem: Timer = %TempoMensagem


func _ready() -> void:
	for corpo in $Cenario.find_children("*", "StaticBody3D", true, false):
		(corpo as StaticBody3D).collision_layer = Camadas.TERRENO
		(corpo as StaticBody3D).collision_mask = 0
	# As estações ficam dentro das cenas das extensões (por isso owned = false).
	for no in $Extensoes.find_children("*", "Node3D", true, false):
		if no is EstacaoSalao:
			_estacoes.append(no as Node3D)
		elif no is NpcSalao:
			(no as NpcSalao).visitante = explorador
	for ext in $Extensoes.get_children():
		var pontos := PackedVector3Array()
		for ponto in ext.get_node(^"Caminho").get_children():
			pontos.append((ponto as Node3D).global_position)
		_caminhos.append(pontos)
	_montar_holograma()
	_montar_assentos()
	_travar_estacoes()
	($Explorador/Controle as ControleExplorador).camera = camera
	# Sem os anéis de ruído no Salão: eles mostram o que as criaturas ouvem, e aqui não há criaturas.
	var sonar := explorador.get_node_or_null(^"Sonar") as SonarRuido
	if sonar != null:
		sonar.ligado = false
	var inicio := $Spawns/Inicio as Marker3D
	explorador.teleportar(inicio.global_transform)
	camera.iniciar_exploracao(explorador, inicio.global_rotation.y)
	_mensagem.visible = false
	_tempo_mensagem.timeout.connect(func() -> void: _mensagem.visible = false)
	Entrada.dispositivo_mudou.connect(func(_t: StringName) -> void: _atualizar_aviso())
	_atualizar_aviso()
	guia = GuiaObjetivos.criar(RegrasGuia.SALAO, self)
	$HUD.add_child(guia)
	rastro = RastroPassos.criar(explorador, self)
	add_child(rastro)
	tutor = TutorLicoes.criar(RegrasGuia.SALAO, self)
	$HUD.add_child(tutor)
	bases_rivais = BasesRivais.criar(self)
	bases_rivais.desafio_pedido.connect(_ao_desafiar_base)
	bases_rivais.base_mudou.connect(_ao_mudar_base)
	encontro = EncontroSalao.criar(self)
	encontro.acabou.connect(_ao_acabar_encontro)
	cenas = CenasSalao.criar(self)


## Estado para as lições (TutorLicoes): perto de algo para interagir e andando.
func estado_licoes() -> Dictionary:
	var v: Vector3 = explorador.velocity if explorador != null else Vector3.ZERO
	return {
		"estacao_perto": camada_aberta() == null and (estacao_proxima != &"" or assento_proximo >= 0),
		"andando": Vector2(v.x, v.z).length() > 1.0,
	}


## Estação pelo id ("pasta", "treino", "saida", "consulta"; null se não existe).
func estacao(id: StringName) -> EstacaoSalao:
	for e in _estacoes:
		if String(e.name).to_lower() == String(id):
			return e as EstacaoSalao
	return null


## Caminho a pé de `de` até `ate`, pelos portões e pontes (o RastroPassos usa).
func caminho_ate(de: Vector3, ate: Vector3) -> PackedVector3Array:
	return CaminhoExtensoes.montar(de, ate, _caminhos)


## Para onde o rastro de passos leva: a estação do objetivo atual ou, no desafio, a base do rival (null = sem rastro,
## ex.: com uma tela aberta).
func ponto_objetivo() -> Node3D:
	if guia == null or camada_aberta() != null:
		return null
	match guia.objetivo:
		RegrasGuia.IR_SAIDA, RegrasGuia.LIVRE, RegrasGuia.PROCURAR, RegrasGuia.RECAIDA:
			return estacao(ESTACAO_SAIDA)
		RegrasGuia.ABRIR_PASTA:
			return estacao(ESTACAO_PASTA)
		RegrasGuia.DESAFIAR:
			return bases_rivais.base(oponente()) if bases_rivais != null else null
	return null


## Chamado pelo Fluxo depois do add_child. ctx: {}, {"regiao": id}, {"rival": id do NPC} ou {"abrir_treino": true}.
func configurar(ctx: Dictionary) -> void:
	contexto = ctx
	_chegar_no_lugar()
	if cenas.preparar_chegada():
		_travar_estacoes()
		cenas.tocar_chegada()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not Fluxo.cena_trocada.is_connected(_ao_chegar):
		Fluxo.cena_trocada.connect(_ao_chegar, CONNECT_ONE_SHOT)


## Volta de uma luta: põe o Explorador na frente do rival, ou da treinadora, já olhando para ele. Sem um dos
## dois no contexto, fica o ponto de chegada do átrio.
func _chegar_no_lugar() -> void:
	var alvo: Node3D = null
	var lugar := Vector3.ZERO
	if contexto.has("rival"):
		var base := bases_rivais.base(Dados.npc(contexto["rival"]))
		if base != null:
			alvo = base
			lugar = base.ponto_frente()
	elif contexto.get("abrir_treino", false):
		alvo = estacao(ESTACAO_TREINO)
		lugar = alvo.global_position + alvo.global_basis.z * distancia_treinadora
	if alvo == null:
		return
	var rumo := atan2(lugar.x - alvo.global_position.x, lugar.z - alvo.global_position.z)
	explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), lugar))
	camera.iniciar_exploracao(explorador, rumo + (_giro_da_volta(rumo) if alvo is BaseRival else 0.0))


## Giro (rad) da câmera na frente de um rival: de lado, para o projetor do meio da Arena não ficar entre os dois, e
## sempre para o lado da ponte, que é o aberto do semicírculo (do outro, ela pararia em cima de outro rival).
func _giro_da_volta(rumo: float) -> float:
	var giro := deg_to_rad(giro_camera_rival)
	var ponte := bases_rivais.global_basis.z
	var para_a_ponte := func(g: float) -> float: return Vector3(sin(rumo + g), 0.0, cos(rumo + g)).dot(ponte)
	return giro if para_a_ponte.call(giro) >= para_a_ponte.call(-giro) else -giro


## Chamado pelo Fluxo ao sair (as camadas o Fluxo limpa).
func ao_sair() -> void:
	_camada = null


func _physics_process(_delta: float) -> void:
	var proxima: StringName = &""
	if Entrada.em(Entrada.Contexto.EXPLORACAO):
		var melhor := raio_interacao
		var p := explorador.global_position
		for e in _estacoes:
			var d := Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length()
			if d <= melhor:
				melhor = d
				proxima = StringName(String(e.name).to_lower())
	var assento := -1
	if proxima == &"" and Entrada.em(Entrada.Contexto.EXPLORACAO) and not explorador.sentado:
		assento = _assento_perto(explorador.global_position)
	if proxima != estacao_proxima or assento != assento_proximo or explorador.sentado != _sentado_ant:
		estacao_proxima = proxima
		assento_proximo = assento
		_sentado_ant = explorador.sentado
		_atualizar_aviso()
	_atualizar_portao()
	if explorador.global_position.y < altura_queda:
		explorador.teleportar(($Spawns/Inicio as Marker3D).global_transform)


func _unhandled_input(event: InputEvent) -> void:
	if not Entrada.em(Entrada.Contexto.EXPLORACAO) or not event.is_action_pressed(&"expl_interagir"):
		return
	if explorador.sentado:
		get_viewport().set_input_as_handled()
		levantar()
	elif estacao_proxima != &"":
		get_viewport().set_input_as_handled()
		interagir(estacao_proxima)
	elif assento_proximo >= 0:
		get_viewport().set_input_as_handled()
		sentar(assento_proximo)


## Senta o Explorador no assento i dos bancos (playtest de 2026-12-12: "chegar perto do banco, apertar E e sentar").
func sentar(i: int) -> void:
	if i < 0 or i >= assentos.size():
		return
	explorador.sentar(assentos[i]["sentar"], assentos[i]["levantar"])
	assento_proximo = -1
	_atualizar_aviso()


## Levanta do banco (E de novo, andar, pular ou agachar).
func levantar() -> void:
	explorador.levantar()
	_atualizar_aviso()


## Assento mais perto de `p` dentro de raio_assento (-1 se nenhum).
func _assento_perto(p: Vector3) -> int:
	var melhor := -1
	var menor := raio_assento
	for i in assentos.size():
		var o: Vector3 = (assentos[i]["sentar"] as Transform3D).origin
		var d := Vector2(o.x - p.x, o.z - p.z).length()
		if d <= menor:
			menor = d
			melhor = i
	return melhor


## Dois assentos por banco, a partir dos colisores "<nome>_Banco" (gerar_salao.py: caixa 1,9 x 1,1 x 0,7 centrada
## em (0; 0,55; -0,05) do banco, frente = +Z do banco).
func _montar_assentos() -> void:
	assentos.clear()
	var colisores := get_node_or_null(^"Estrutura/Colisores")
	if colisores == null:
		return
	for filho: Node in colisores.get_children():
		var forma := filho as CollisionShape3D
		if forma == null or not String(forma.name).ends_with("_Banco"):
			continue
		var b := forma.global_basis.orthonormalized()
		var frente := Vector3(b.z.x, 0.0, b.z.z).normalized()
		var lado := Vector3(b.x.x, 0.0, b.x.z).normalized()
		var centro := forma.global_position + frente * 0.02
		centro.y -= 0.55
		# O Explorador olha para -Z: o giro que leva o -Z dele para a frente do banco.
		var giro := Basis(Vector3.UP, atan2(-frente.x, -frente.z))
		for deslocamento: float in [-0.45, 0.45]:
			var ponto := centro + lado * deslocamento
			assentos.append({
				"sentar": Transform3D(giro, ponto),
				"levantar": Transform3D(giro, ponto + frente * 0.9),
			})


## Usa uma estação; devolve a camada aberta (TelaPasta, PreLuta) ou null.
## A estação abre com esta coleção? Acervo, Desafiar e Treino precisam de ao menos uma carta escaneada.
static func estacao_liberada(id: StringName, colecao: Colecao) -> bool:
	if not TRAVADAS_SEM_SCAN.has(id):
		return true
	return colecao != null and not colecao.scans.is_empty()


func _liberada(id: StringName) -> bool:
	return Jogo.estado == null or estacao_liberada(id, Jogo.estado.colecao)


func interagir(id: StringName) -> Node:
	var pessoa := npc_da_estacao(id)
	if pessoa != null:
		return conversar(id, pessoa)
	if not _liberada(id):
		mostrar_mensagem(AVISO_TRAVADA)
		return null
	match id:
		ESTACAO_PASTA:
			return abrir_pasta()
		ESTACAO_DESAFIAR:
			return desafiar()
		ESTACAO_SAIDA:
			return sair()
		ESTACAO_CONSULTA:
			return abrir_bestiario()
		ESTACAO_TELESCOPIO:
			return olhar_pelo_telescopio()
	return null


## Pessoa que cuida da estação (null = a estação abre direto).
func npc_da_estacao(id: StringName) -> NpcSalao:
	var e := estacao(id)
	return e.get_node_or_null(^"Npc") as NpcSalao if e != null else null


## Fala com quem cuida da estação; no fim da conversa a estação abre. Travada (sem carta), ela só explica o que falta.
## Sair antes da última fala não abre nada.
func conversar(id: StringName, pessoa: NpcSalao) -> ConversaRival:
	var liberada := _liberada(id)
	var conversa := abrir_conversa(pessoa.dados, pessoa.falas(not liberada),
			pessoa.dados.texto_abrir if liberada else pessoa.dados.texto_travada)
	if conversa == null:
		return null
	pessoa.reagir()
	conversa.terminada.connect(func(_npc: NpcDados, completa: bool) -> void:
		if not completa or not liberada:
			return
		if pessoa.marcar_conhecida():
			Fluxo.autosalvar(&"conversa")
		_abrir_estacao_com_npc(id), CONNECT_ONE_SHOT)
	return conversa


func _abrir_estacao_com_npc(id: StringName) -> void:
	if id == ESTACAO_TREINO:
		abrir_treino()


## Estação Consulta (Claustro do Acervo): o Bestiário, só leitura; B ou Voltar fecham.
func abrir_bestiario() -> TelaBestiario:
	var tela := _abrir(CENA_BESTIARIO) as TelaBestiario
	if tela == null:
		return null
	tela.fechado.connect(fechar_camada)
	tela.abrir()
	return tela


## Estação Telescopio (Observatório): a câmera encosta na ocular e a tela mostra as ilhas misteriosas; B/Esc voltam.
func olhar_pelo_telescopio() -> TelaTelescopio:
	var olho := estacao(ESTACAO_TELESCOPIO).get_node(^"Olho") as Node3D
	var tela := _abrir(CENA_TELESCOPIO) as TelaTelescopio
	if tela == null:
		return null
	tela.fechado.connect(fechar_camada)
	# A câmera passa por onde ele está: some durante a olhada.
	explorador.visible = false
	tela.tree_exited.connect(func() -> void: explorador.visible = true)
	tela.abrir(get_viewport().get_camera_3d(), olho.global_transform)
	return tela


## Sala de Treino (pela treinadora ou F2): a tela de configuração da Sala de Treino, com as últimas escolhas.
func abrir_treino() -> TreinoConfig:
	var tela := _abrir(_ajustes().cena_treino_config) as TreinoConfig
	if tela == null:
		return null
	tela.fechar_pedido.connect(fechar_camada)
	tela.entrar_pedido.connect(_ao_entrar_treino)
	tela.abrir(TreinoConfig.ultima)
	return tela


## Estação Pasta: a Tela da pasta sem Lutar (a montagem inválida pode ser salva, A6).
func abrir_pasta() -> TelaPasta:
	var tela := _abrir(_ajustes().cena_tela_pasta) as TelaPasta
	if tela == null:
		return null
	tela.carta_vista.connect(Jogo.marcar_vista)
	tela.fechar_pedido.connect(_ao_fechar_pasta)
	tela.abrir(EstadoTelaPasta.new(Jogo.estado.colecao, Dados.para_pasta(), Jogo.montagem_atual()))
	return tela


## Desafiar: sem carta de monstro não abre e avisa (fluxo AC 18); senão abre a Pré-luta contra `npc`
## (padrão: o oponente atual da escada).
func desafiar(npc: NpcDados = null) -> PreLuta:
	if not EstadoTelaPasta.pode_desafiar(Jogo.estado.colecao):
		mostrar_mensagem(ResultadoValidacao.texto(ResultadoValidacao.Motivo.SEM_MONSTRO))
		return null
	var alvo := npc if npc != null else oponente()
	if StringName(alvo.id) == RegrasRecaida.ANTES_DE and RegrasRecaida.pendente_estado(Jogo.estado):
		_recusar(alvo)
		return null
	var pre := _abrir(_ajustes().cena_pre_luta) as PreLuta
	if pre == null:
		return null
	pre.rng = Sorteio.gerador(Jogo.estado.semente_mundo + _lutas, &"pre_luta")
	_lutas += 1
	pre.carta_vista.connect(Jogo.marcar_vista)
	pre.fechar_pedido.connect(_ao_fechar_pasta)
	pre.lutar_pedido.connect(_ao_lutar)
	pre.abrir(EstadoTelaPasta.new(Jogo.estado.colecao, Dados.para_pasta(), Jogo.montagem_atual(),
		EstadoTelaPasta.Modo.PRE_LUTA, alvo))
	return pre


## O Vigia não luta enquanto a criatura do Bosque está perdida (RegrasRecaida): só manda voltar lá.
func _recusar(npc: NpcDados) -> void:
	var textos := PackedStringArray()
	for f in FALAS_RECUSA:
		textos.append(f.texto)
	var conversa := abrir_conversa(npc, textos, "Entendi")
	if conversa == null:
		return
	var voz := VozCena.new()
	conversa.add_child(voz)
	conversa.fala_mudou.connect(func(i: int) -> void: voz.falar(FALAS_RECUSA[i]))
	voz.falar(FALAS_RECUSA[0])


## Oponente de agora: o último escolhido na Arena, se destravado; senão o próximo da escada (jogo novo: o Novato).
func oponente() -> NpcDados:
	return EscadaNpcs.adversario(Dados.npcs_em_ordem(), Jogo.estado.npcs_vencidos, Jogo.estado.adversario_escolhido)


## Sai pelo Nó para a Região, no último Nó usado (fluxo AC 2). A cena vem da região desse Nó (RegrasViagem): o Portal
## das Cinzas leva à cena própria delas (plano de regiões, E2); os outros Nós, a Teralume. Com 2+ destinos liberados
## (regra 5a), abre antes o mapa "Para onde?" e devolve a camada dele (null quando sai direto).
func sair() -> Control:
	var no: StringName = Jogo.estado.ultimo_no
	if contexto.has("regiao"):
		Fluxo.ir_para_regiao(StringName(contexto["regiao"]), no)
		return null
	var regiao := RegrasViagem.regiao_do_no(no)
	if regiao == &"":
		Fluxo.ir_para_regiao(REGIAO_PADRAO, no)
		return null
	if RegrasViagem.precisa_mapa(Jogo.estado.destinos_liberados, regiao):
		return abrir_mapa(regiao)
	viajar(regiao)
	return null


## Mapa "Para onde?" com a origem em destaque (origem fora do mapa: a região inicial). Abre pela Saída, com 2+
## destinos liberados.
func abrir_mapa(origem: StringName) -> MapaDestinos:
	var tela := _abrir(CENA_MAPA) as MapaDestinos
	if tela == null:
		return null
	tela.fechar_pedido.connect(fechar_camada)
	tela.escolhido.connect(func(id: StringName) -> void:
		fechar_camada()
		viajar(id))
	tela.mostrar(Jogo.estado.destinos_liberados, origem, Jogo.relogio, Jogo.estado.colecao.scans)
	return tela


## Vai para a região `id`, chegando no Portal dela (que passa a ser o último Portal usado).
func viajar(id: StringName) -> void:
	var chegada := RegrasViagem.chegada(id)
	Jogo.registrar_no(chegada[1])
	Fluxo.ir_para_regiao(chegada[0], chegada[1])


## Painel de carta nova com as cartas pendentes (R12); null se não há nenhuma.
func abrir_painel_carta_nova() -> PainelCartaNova:
	if is_instance_valid(_camada) or Jogo.estado.cartas_novas_pendentes.is_empty():
		return null
	var novas := Jogo.consumir_cartas_novas()
	var painel := _abrir(_ajustes().cena_painel_carta_nova) as PainelCartaNova
	painel.fechado.connect(fechar_camada)
	painel.mostrar(novas)
	return painel


## Fecha a camada aberta e volta à Exploração.
func fechar_camada() -> void:
	if is_instance_valid(_camada):
		Fluxo.fechar_camada(_camada)
	_camada = null
	if Entrada.em(Entrada.Contexto.EXPLORACAO):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Camada aberta agora (ou null).
func camada_aberta() -> Control:
	return _camada if is_instance_valid(_camada) else null


func mostrar_mensagem(texto: String) -> void:
	_mensagem.text = texto
	_mensagem.visible = true
	_tempo_mensagem.start(duracao_mensagem)


## Texto da mensagem visível ("" se nenhuma).
func mensagem_visivel() -> String:
	return _mensagem.text if _mensagem.visible else ""


func _abrir(caminho: String) -> Control:
	if is_instance_valid(_camada):
		return null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_camada = Fluxo.abrir_camada(load(caminho) as PackedScene) as Control
	estacao_proxima = &""
	_atualizar_aviso()
	return _camada


func _ao_chegar(tipo: StringName) -> void:
	if tipo != Fluxo.SALAO:
		return
	# A cena de câmera vem antes do guia, do final e da carta nova.
	if cenas.com_chegada():
		cenas.chegada_terminada.connect(_ao_chegar.bind(tipo), CONNECT_ONE_SHOT)
		return
	if contexto.get("abrir_treino", false):
		abrir_treino()
	elif RegrasFinal.deve_mostrar_estado(Jogo.estado, Dados.npcs_em_ordem()):
		abrir_final()
	elif Preferencias.mostrar_guia_automatico(RegrasGuia.SALAO):
		abrir_guia_controles()
	else:
		abrir_painel_carta_nova()


## Tela "Campeão da Rede" (uma vez, depois da 1ª vitória sobre o último degrau): ao fechar, marca como vista, grava
## e segue para o painel de carta nova (se houver).
func abrir_final() -> TelaFinal:
	var tela := _abrir(TelaFinal.CENA) as TelaFinal
	if tela == null:
		return null
	tela.mostrar(RegrasFinal.estatisticas(Jogo.estado, Dados.npcs_em_ordem(), Dados.monstros.size()))
	tela.fechado.connect(func() -> void:
		Jogo.marcar_final_visto()
		Fluxo.autosalvar(&"final")
		fechar_camada()
		abrir_painel_carta_nova())
	return tela


## Guia de controles do Salão como camada; ao fechar, segue para o painel de carta nova (se houver).
func abrir_guia_controles() -> GuiaControles:
	var guia := _abrir(CENA_GUIA) as GuiaControles
	if guia == null:
		return null
	guia.mostrar(RegrasGuia.SALAO)
	Preferencias.marcar_guia_visto(RegrasGuia.SALAO)
	guia.fechado.connect(func() -> void:
		fechar_camada()
		abrir_painel_carta_nova())
	return guia


## Entrar na luta de treino: a partida sai da ConfigTreino com uma semente do mundo (ADR-0005).
func _ao_entrar_treino(cfg: ConfigTreino) -> void:
	var semente: int = Sorteio.gerador(Jogo.estado.semente_mundo + _lutas, &"treino").randi()
	_lutas += 1
	var partida := cfg.montar_partida(semente)
	if iniciar_luta.is_valid():
		iniciar_luta.call(partida)
	else:
		Fluxo.iniciar_luta(partida)


## Base de um rival no Salão (BasesRivais): escolhe o adversário e abre a Pré-luta contra ele (fechar volta ao Salão).
func _ao_desafiar_base(npc: NpcDados) -> void:
	if not _liberada(ESTACAO_DESAFIAR):
		mostrar_mensagem(AVISO_TRAVADA)
		return
	Jogo.escolher_adversario(StringName(npc.id))
	_montar_holograma()
	if not encontro.tentar(npc):
		desafiar()


## Depois da conversa do primeiro desafio, a Pré-luta abre sozinha (menos para quem saiu no meio).
func _ao_acabar_encontro(_npc: NpcDados, completa: bool) -> void:
	if completa:
		desafiar()


## Conversa com um rival aqui no Salão, com as falas dadas; fecha sozinha no fim. null com outra tela aberta.
func abrir_conversa(npc: NpcDados, falas: PackedStringArray, texto_fim: String) -> ConversaRival:
	if is_instance_valid(_camada):
		return null
	var conversa := (load(RivaisNaRegiao.CENA_CONVERSA) as PackedScene).instantiate() as ConversaRival
	conversa.texto_fim = texto_fim
	if not Fluxo.abrir_camada_no(conversa):
		$HUD.add_child(conversa)
		Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	_camada = conversa
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	estacao_proxima = &""
	_atualizar_aviso()
	conversa.mostrar(npc, falas)
	conversa.terminada.connect(_ao_fechar_conversa, CONNECT_ONE_SHOT)
	return conversa


func _ao_fechar_conversa(_npc: NpcDados, _completa: bool) -> void:
	if _camada.get_parent() == $HUD:
		_camada.queue_free()
		Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	fechar_camada()


func _ao_fechar_pasta(montagem: Montagem) -> void:
	Jogo.salvar_montagem(montagem)
	fechar_camada()


func _ao_lutar(config: ConfigPartida, montagem: Montagem) -> void:
	Jogo.salvar_montagem(montagem)
	if iniciar_luta.is_valid():
		iniciar_luta.call(config)
	else:
		Fluxo.iniciar_luta(config)


func _atualizar_aviso() -> void:
	_destacar_estacao()
	if _aviso == null:
		return
	var sentado: bool = explorador != null and explorador.sentado
	var visivel := estacao_proxima != &"" or assento_proximo >= 0 or sentado
	if sentado:
		_aviso.text = "Levantar"
	elif estacao_proxima != &"":
		# Travada ou não, só a ação: o motivo da trava aparece ao apertar (mostrar_mensagem).
		var pessoa := npc_da_estacao(estacao_proxima)
		_aviso.text = pessoa.dados.acao if pessoa != null else String(NOMES.get(estacao_proxima, ""))
	elif assento_proximo >= 0:
		_aviso.text = "Sentar"
	# Mesmo estilo da conversa com os rivais (pedido de 2026-12-20): a tag do botão colada ao texto numa faixa escura.
	if _dica_aviso == null:
		_dica_aviso = DicaInteracao.criar(_aviso.get_parent())
	_aviso.visible = false
	if visivel:
		_dica_aviso.mostrar(_aviso.text)
	else:
		_dica_aviso.esconder()


## Acende a linha de energia do portão ao alcance (a placa dele some de perto) e apaga a do anterior.
func _atualizar_portao() -> void:
	var novo: EstacaoSalao = null
	var p := explorador.global_position
	for no in $Portoes.get_children():
		var portao := no as EstacaoSalao
		if Vector2(portao.global_position.x - p.x, portao.global_position.z - p.z).length() <= raio_portao:
			novo = portao
	if novo == _portao_proximo:
		return
	for portao: EstacaoSalao in [_portao_proximo, novo]:
		if portao == null:
			continue
		portao.definir_ativa(portao == novo)
		var linha := get_node_or_null("Linhas/" + String(portao.name)) as BrilhoAtivavel
		if linha != null:
			linha.definir_ativa(portao == novo)
	_portao_proximo = novo


## Acende o anel da estação ao alcance e apaga os das outras.
func _destacar_estacao() -> void:
	for e in _estacoes:
		var id := StringName(String(e.name).to_lower())
		var ativa: bool = estacao_proxima != &"" and id == estacao_proxima and _liberada(id)
		if e.has_method(&"definir_ativa"):
			e.call(&"definir_ativa", ativa)


## Apaga as estações que ainda não abrem (jogo novo, sem scan) e os portões que levam a elas: placa cinza e fraca, anel
## desligado, e o projetor da Arena sem o holograma do oponente.
func _travar_estacoes() -> void:
	for e in _estacoes:
		var travada := not _liberada(StringName(String(e.name).to_lower()))
		if e.has_method(&"definir_travada"):
			e.call(&"definir_travada", travada)
	for nome: String in PORTOES_TRAVADOS:
		var espera := cenas != null and cenas.portoes_esperando()
		($Portoes.get_node(nome) as EstacaoSalao).definir_travada(espera or not _liberada(PORTOES_TRAVADOS[nome]))
	mostrar_projetor()


## O projetor da Arena só tem o que mostrar depois da primeira carta.
func mostrar_projetor() -> void:
	(get_node(HOLOGRAMA) as Node3D).visible = _liberada(ESTACAO_DESAFIAR)


## Núcleo da Rede, no meio do átrio.
func nucleo() -> NucleoRede:
	return get_node_or_null(^"Nucleo") as NucleoRede


## Os portões que a primeira carta libera acendem, com a linha de energia de cada um (despertar do Núcleo).
func abrir_portoes() -> void:
	for nome: String in PORTOES_TRAVADOS:
		($Portoes.get_node(nome) as EstacaoSalao).definir_travada(false)
		var linha := get_node_or_null("Linhas/" + nome) as BrilhoAtivavel
		if linha != null:
			linha.definir_ativa(true)
			get_tree().create_timer(9.0).timeout.connect(linha.definir_ativa.bind(false))


## O Explorador chegou perto de outro rival: o projetor mostra a criatura dele. Longe de todos, fica a última.
func _ao_mudar_base(base: BaseRival) -> void:
	if base != null:
		_montar_holograma(base.npc, base.desconhecido)


## Põe no projetor da Arena a criatura de `npc` (padrão: o oponente atual). Sem oponente, ou com um rival que o jogador
## ainda não encontrou (`secreto`), fica o marcador vazio.
func _montar_holograma(npc: NpcDados = null, secreto := false) -> void:
	var holograma := get_node(HOLOGRAMA) as HologramaMonstro
	if npc == null:
		npc = oponente()
	if npc == _npc_holograma and not secreto:
		return
	_npc_holograma = null if secreto else npc
	if secreto:
		holograma.limpar()
		return
	var especie: MonstroDados = null
	if npc != null and npc.monstro != null:
		especie = Dados.monstro(npc.monstro.especie_id)
	holograma.mostrar(especie)


func _ajustes() -> AjustesFluxo:
	return Dados.ajustes(&"fluxo") as AjustesFluxo
