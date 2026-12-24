class_name Criatura
extends CharacterBody3D
## Criatura selvagem (ADR-0010 §1, §6, §8; ia-de-criatura.md; story exploracao-e-scan/002).
## Composição: Modelo (cena da espécie) + CerebroCriatura + NavigationAgent3D + ExecutorPoder (perfil CRIATURA) +
## Aviso (telégrafo legível do anúncio). Não decide nada no próprio _process: o CerebroCriatura decide no tick do
## AgendadorIA e a criatura só segue o caminho no _physics_process. Comportamento por dados (MonstroDados), sem
## script por espécie. Percepção (PercepcaoCriatura + MedidorAlerta) ligada pela raiz da Região em ligar_percepcao();
## em Alerta o cérebro age pelo temperamento e a criatura golpeia o explorador (ia-de-criatura.md, regras 10–12).

## Emitido no início do anúncio de um poder (o Scan conta a partir daqui, A3).
signal poder_anunciado(poder: PoderDados, criatura: Criatura)
## Um estímulo da Provocação foi avaliado; faixa = RegrasProvocacao.NOTAR/INVESTIGAR/REAGIR/DESCARTADO.
signal estimulo_recebido(criatura: Criatura, tipo: StringName, faixa: StringName)
## A criatura vai usar um poder em `segundos` (a HUD mostra o indicador).
signal preparando_poder(criatura: Criatura, segundos: float)
## A Arisca em fuga passou de 30 m e saiu de cena (A5): o Scan zera o progresso dela.
signal saiu_de_cena(criatura: Criatura)
## Voltou ao ponto de origem depois de tempo_fora_de_cena.
signal voltou_a_cena(criatura: Criatura)
## A faixa do medidor de alerta mudou (RegrasPercepcao.CALMA / DESCONFIADA / ALERTA / PROCURANDO).
signal percepcao_mudou(criatura: Criatura, estado: StringName)
## Um golpe saiu contra o explorador (aceito = tirou Fôlego; recusado na janela de 1,0 s).
signal golpeou(criatura: Criatura, dano: float, aceito: bool)
## Uma habilidade foi executada no mundo em `ponto` (R13d): a Travessia aplica o uso de terreno dela nos bloqueios
## em volta (travessia-e-bloqueios.md, regra 12). Não é estímulo para outras criaturas (A5).
signal habilidade_executada(criatura: Criatura, poder: PoderDados, ponto: Vector3)
## O estado do momento mudou (&"normal" <-> &"auge") numa virada de período ou de clima (R11).
signal estado_mudou(criatura: Criatura, estado: StringName)

const TELEGRAFO := preload("res://cenas/efeitos/telegrafo.tscn")

## Espécie (dado); a Região passa este valor a configurar().
@export var especie: MonstroDados
## Tempo que o clipe do poder fica depois do anúncio (s; só visual).
@export var duracao_clipe_poder := 0.6
## Distância (m) da câmera a partir da qual o modelo some (mundo grande: criatura longe não gasta desenho).
@export var distancia_some := 80.0

var ajustes: AjustesCriatura
## Ponto de origem do renascimento (ponto da Região).
var origem := Vector3.ZERO
var ferida := false
## false fora do conjunto ativo do AgendadorIA: parada, sem física e sem decisão (mundo de Teralume).
var ativa := true
## Relógio do mundo (RelogioMundo ou um dublê com periodo(), clima(regiao) e os sinais periodo_mudou/clima_mudou);
## null = sem tempo e clima (estado sempre normal), como na Região cinza e na sala do bestiário.
var relogio: Object
## Região cujo clima vale para a criatura (a raiz define antes de configurar; tempo-e-clima.md, regra 6).
var regiao_clima: StringName = &""
## Estado do momento calculado na última virada (R11).
var estado_atual: StringName = RegrasCriatura.NORMAL
## Sentidos sobre o explorador (null sem explorador: Região sem percepção, testes de rotina).
var percepcao: PercepcaoCriatura
## Fora de cena (Arisca que fugiu para longe, A5): invisível, sem colisão e sem decisão até voltar.
var fora_de_cena := false
## Velocidade pedida pelo cérebro (m/s); <= 0 usa a de rotina.
var velocidade := 0.0

var _fora_restante := 0.0
var _camada_colisao := 0
## Habilidade usada como ataque contra o explorador: quando executa, acerta se ele estiver no efeito.
var _poder_ataque: PoderDados

var _parado := true
var _clipe_t := 0.0
var _clipe := ""
var _modelo_especie: Node3D
var _olhar := Vector3.ZERO
var _tem_olhar := false
var _aura: Node3D
## Sono visível (0 = de pé, 1 = deitada): abaixa e achata o modelo, respira devagar e mostra o "Z z".
var _sono_t := 0.0
var _zz: Label3D
var _relogio_sono := 0.0
var _altura_zz := 1.5
## Índice do ponto do caminho que a criatura segue. O NavigationAgent3D só avança de ponto quando chega a menos de
## path_desired_distance em 3D; a voadora paira 1,6 m acima da malha e, em ladeira, a malha fica até ~1 m fora dos pés,
## então o agente nunca dava o ponto por alcançado e a criatura empacava em cima dele. O avanço é feito aqui, no plano.
var _indice_caminho := 0

## Anciã (segredos de Teralume): maior, aura prateada, conta sempre como no auge e enxerga mais longe. Depois de
## escaneada (EstadoJogo.ancias_escaneadas, pelo nome do nó) continua no lugar, mansa (`amansar`).
@export var ancia := false
## Já foi lida e se lembra: vive a rotina dela, não percebe o explorador, não reage à Provocação e não dá outra carta.
var mansa := false
## A história a conduz (PrimeiraLeitura, HistoriaCraguil): o cérebro e os sentidos esperam.
var conduzida := false
## Voadoras: metros a mais (ou a menos, para pousar) sobre a altura de voo.
var altura_extra := 0.0
var _reto := false
var _alvo_reto := Vector3.ZERO
## Esqueceu quem é (RecaidaBosque): sem cor, sem sono e sem notar o explorador; a Provocação e o Scan funcionam.
var perdida := false
const ESCALA_ANCIA := 1.4
const VISAO_ANCIA := 1.35

@onready var cerebro: CerebroCriatura = $CerebroCriatura
@onready var agente: NavigationAgent3D = $NavigationAgent3D
@onready var executor: ExecutorPoder = $ExecutorPoder
@onready var modelo: Node3D = $Modelo
@onready var aviso: Label3D = $Aviso


func _ready() -> void:
	collision_layer = Camadas.CRIATURAS
	collision_mask = Camadas.TERRENO | Camadas.OBSTACULOS | Camadas.ATORES
	_camada_colisao = collision_layer
	set_process(false)
	agente.avoidance_enabled = false
	agente.path_changed.connect(func() -> void: _indice_caminho = 0)
	aviso.visible = false


## Chamado pela raiz da Região no _ready() dela. relogio (RelogioMundo) dá o período e o clima da `regiao_clima`
## (null = estado sempre normal); canal (CanalEstimulos) é null no Marco A (poderes de criatura nunca emitem, A5).
## rng é o gerador próprio da criatura, derivado de semente_mundo e do índice (renascimento semeado, ADR-0005).
## ajustes_poderes: null usa Dados.ajustes(&"poderes").
func configurar(p_especie: MonstroDados, p_origem: Vector3, pontos: PackedVector3Array, p_relogio: Object,
		canal: Object, rng: RandomNumberGenerator, p_ajustes: AjustesCriatura, agendador: AgendadorIA,
		ajustes_poderes: AjustesPoderes = null) -> void:
	especie = p_especie
	ajustes = p_ajustes
	origem = p_origem
	ferida = false
	fora_de_cena = false
	velocidade = 0.0
	_poder_ataque = null
	global_position = origem
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	agente.navigation_layers = ajustes.camada_nav_voo if especie.voa else ajustes.camada_nav_chao
	_montar_modelo()
	var ap: AjustesPoderes = ajustes_poderes if ajustes_poderes else Dados.ajustes(&"poderes") as AjustesPoderes
	# Gerador próprio do executor, derivado do da criatura (nunca dois consumidores no mesmo gerador).
	var rng_poder := RandomNumberGenerator.new()
	rng_poder.seed = rng.randi()
	executor.configurar(self, ap, rng_poder, canal, null)
	executor.definir_assinaturas(especie.poderes_assinatura, float(especie.mente))
	if not executor.poder_anunciado.is_connected(_ao_anunciar):
		executor.poder_anunciado.connect(_ao_anunciar)
		executor.poder_executado.connect(_ao_executar)
		executor.poder_interrompido.connect(_ao_interromper)
	if not cerebro.estimulo_avaliado.is_connected(_ao_avaliar_estimulo):
		cerebro.estimulo_avaliado.connect(_ao_avaliar_estimulo)
		cerebro.preparando_poder.connect(_ao_preparar_poder)
	cerebro.configurar(self, executor, ajustes, rng, pontos)
	_ligar_relogio(p_relogio)
	recalcular_estado()
	if agendador:
		agendador.registrar(self)


## Liga os sentidos ao explorador (a raiz da Região chama depois de configurar). alvo null desliga.
func ligar_percepcao(alvo: Node3D, aj: AjustesPercepcao = null) -> void:
	if alvo == null:
		percepcao = null
		cerebro.percepcao = null
		return
	percepcao = PercepcaoCriatura.new(self, alvo, aj)
	percepcao.f_visao = VISAO_ANCIA if ancia else 1.0
	cerebro.percepcao = percepcao
	percepcao.medidor.estado_mudou.connect(func(novo: StringName, _antes: StringName) -> void:
		percepcao_mudou.emit(self, novo))


## Fica mansa de uma vez: larga o que fazia contra o explorador, volta à rotina e perde a aura (não há mais carta).
func amansar() -> void:
	mansa = true
	_poder_ataque = null
	if percepcao != null:
		percepcao.medidor.zerar()
	if cerebro.ajustes != null:
		cerebro.voltar_a_rotina()
	_mostrar_aura(false)


## Esquece: perde a cor e deixa de notar o explorador.
func perder() -> void:
	perdida = true
	if percepcao != null:
		percepcao.medidor.zerar()
	_mostrar_aura(false)
	desbotar(1.0)


## Lembra: a cor volta aos poucos.
func lembrar() -> void:
	perdida = false
	recalcular_estado()
	create_tween().tween_method(desbotar, 1.0, 0.0, 1.6)


## Entrega (ou devolve) a criatura para quem conta a história dela: larga o que fazia e obedece só a `ir_para`,
## `olhar_para` e `gesto`.
func conduzir(sim: bool) -> void:
	conduzida = sim
	parar()
	velocidade = 0.0
	if percepcao != null:
		percepcao.medidor.zerar()
	if not sim and cerebro.ajustes != null:
		cerebro.voltar_a_rotina()


## Toca a animação `clipe` por `segundos`.
func gesto(clipe: StringName, segundos: float) -> void:
	_clipe = String(clipe)
	_clipe_t = segundos


## Para tudo e olha para `quem` por `segundos`, enquanto a cor volta. `mansa_depois` = não estranha mais o jogador.
func reconhecer(quem: Node3D, segundos: float, mansa_depois := true) -> void:
	if mansa_depois:
		amansar()
	conduzir(true)
	olhar_para(quem.global_position)
	lembrar()
	var t := create_tween()
	# Acompanha quem a leu, se ele andar.
	t.tween_method(func(_u: float) -> void:
		if is_instance_valid(quem):
			olhar_para(quem.global_position), 0.0, 1.0, segundos)
	t.tween_callback(conduzir.bind(false))


## Tira `quanto` (0 a 1) da cor.
func desbotar(quanto: float) -> void:
	for no in modelo.find_children("*", "GeometryInstance3D", true, false):
		var m := (no as GeometryInstance3D).material_override as ShaderMaterial
		if m != null:
			m.set_shader_parameter(&"desbotado", quanto)


## Faixa da percepção agora (CALMA sem percepção).
func estado_percepcao() -> StringName:
	return percepcao.estado() if percepcao != null else RegrasPercepcao.CALMA


## Golpe corpo a corpo (leve) no explorador; × 1,2 no auge (regra 12). Devolve true se foi aceito.
func golpear(classe: float) -> bool:
	if percepcao == null or not is_instance_valid(percepcao.alvo) or not percepcao.alvo.has_method(&"receber_golpe"):
		return false
	var dano := RegrasCriatura.dano_ataque(classe, cerebro.auge, ajustes)
	var aceito: bool = percepcao.alvo.call(&"receber_golpe", dano, global_position)
	_clipe = "basico" # o modelo toca "atacar"
	_clipe_t = duracao_clipe_poder
	golpeou.emit(self, dano, aceito)
	return aceito


## Usa uma habilidade contra o explorador (Territorial): mira onde ele está; ao executar, acerta se ele ainda estiver
## no efeito (médio/pesado pelo custo). O anúncio de 0,6 s é a janela para desviar.
func atacar_com(poder: PoderDados, mira: Vector3) -> void:
	_poder_ataque = poder
	executor.usar(poder, mira)


## Sai de cena (Arisca em fuga passou de 30 m, A5): some, sem colisão e sem decisão; volta à origem depois de
## tempo_fora_de_cena.
func sair_de_cena() -> void:
	if fora_de_cena:
		return
	fora_de_cena = true
	parar()
	velocity = Vector3.ZERO
	visible = false
	collision_layer = 0
	_fora_restante = ajustes.tempo_fora_de_cena
	set_process(true)
	if percepcao != null:
		percepcao.medidor.zerar()
	saiu_de_cena.emit(self)


## Volta ao ponto de origem, em Rotina e com o medidor zerado.
func voltar_a_cena() -> void:
	fora_de_cena = false
	set_process(false)
	visible = true
	collision_layer = _camada_colisao
	global_position = origem
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	velocidade = 0.0
	if percepcao != null:
		percepcao.medidor.zerar()
	cerebro.voltar_a_rotina()
	voltou_a_cena.emit(self)


func _process(delta: float) -> void:
	if not fora_de_cena:
		set_process(false)
		return
	_fora_restante -= delta
	if _fora_restante <= 0.0:
		voltar_a_cena()


## O AgendadorIA liga e desliga a criatura conforme a distância ao jogador. Desligada, fica parada onde está
## (sem física, sem seguir o caminho); religada, retoma o trajeto que tinha.
func definir_ativa(valor: bool) -> void:
	ativa = valor
	set_physics_process(valor)
	if not valor:
		velocity = Vector3.ZERO


## &"ferida" | &"normal" | &"auge": auge com índice de momento 2 (período e clima favoritos; R8).
func estado_momento() -> StringName:
	if ancia:
		return RegrasCriatura.AUGE
	return RegrasCriatura.estado_mundo(ferida, indice_momento())


## Índice de momento favorável (0..2) da espécie agora, na região da criatura (0 sem relógio).
func indice_momento() -> int:
	if relogio == null or especie == null:
		return 0
	return RegrasTempo.indice_momento(relogio.call(&"periodo"), relogio.call(&"clima", regiao_clima), especie)


## Traços do momento para a carta (tempo-e-clima.md, regra 11): período, clima e região. Vazio sem relógio.
func tracos_momento() -> Array[StringName]:
	var t: Array[StringName] = []
	if relogio == null:
		return t
	t.append(StringName(relogio.call(&"periodo")))
	t.append(StringName(relogio.call(&"clima", regiao_clima)))
	if regiao_clima != &"":
		t.append(regiao_clima)
	return t


## Recalcula o estado do momento (chamado no próprio sinal de virada, R11): ritmo e recarga de auge no cérebro e a
## aura dourada visível de longe.
func recalcular_estado() -> void:
	var novo := estado_momento()
	var no_auge := novo == RegrasCriatura.AUGE
	cerebro.recalcular_estado(no_auge)
	if relogio != null:
		cerebro.periodo_de_sono = RegrasCriatura.periodo_de_sono(especie, StringName(relogio.call(&"periodo")))
	_mostrar_aura(no_auge)
	if novo != estado_atual:
		estado_atual = novo
		estado_mudou.emit(self, novo)


func esta_enfurecida() -> bool:
	return cerebro.enfurecida


## Entrega um estímulo da Provocação ao cérebro e devolve a faixa da reação. Nunca fere (regra 14).
func receber_estimulo(e: Estimulo) -> StringName:
	if mansa:
		return RegrasProvocacao.NENHUMA
	return cerebro.receber_estimulo(e)


## Comando do cérebro: parada, virar o corpo para o ponto (origem da pedra, ponto do barulho).
func olhar_para(ponto: Vector3) -> void:
	_olhar = ponto
	_tem_olhar = true


## Comando do cérebro: andar até o ponto pelo navmesh.
func ir_para(ponto: Vector3) -> void:
	_reto = false
	agente.target_position = ponto
	_indice_caminho = 0
	_parado = false
	_tem_olhar = false


## Anda em linha reta até o ponto, sem a malha de navegação (lugares pequenos demais para ela, como a sala do Posto).
func ir_reto(ponto: Vector3) -> void:
	_reto = true
	_alvo_reto = ponto
	_parado = false
	_tem_olhar = false


func parar() -> void:
	_parado = true
	_reto = false
	velocity.x = 0.0
	velocity.z = 0.0


## true quando o caminho acabou ou o ponto está a menos de raio_chegada no plano.
func chegou() -> bool:
	var d := agente.target_position - global_position
	d.y = 0.0
	return d.length() <= ajustes.raio_chegada or agente.is_navigation_finished()


func _physics_process(delta: float) -> void:
	if ajustes == null or fora_de_cena:
		return
	var h := Vector3.ZERO
	var prox := global_position
	if not _parado and (_reto or not agente.is_navigation_finished()):
		prox = _alvo_reto if _reto else _proximo_ponto()
		var d := prox - global_position
		d.y = 0.0
		if d.length() > 0.05:
			h = d.normalized() * (velocidade if velocidade > 0.0 else ajustes.velocidade_rotina)
	velocity.x = h.x
	velocity.z = h.z
	if especie.voa:
		# Parada (ou no fim do caminho), paira sobre o ponto mais perto da malha de navegação, sem subir sem fim.
		var chao: float = prox.y
		if prox == global_position:
			var mapa: RID = agente.get_navigation_map()
			if NavigationServer3D.map_get_iteration_id(mapa) == 0:
				chao = global_position.y - ajustes.altura_voo
			else:
				chao = NavigationServer3D.map_get_closest_point(mapa, global_position).y
		velocity.y = (chao + ajustes.altura_voo + altura_extra - global_position.y) * 4.0
	elif is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= ajustes.gravidade * delta
	move_and_slide()
	if h.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-h.x, -h.z), 1.0 - exp(-ajustes.giro * delta))
	elif _tem_olhar:
		var para: Vector3 = _olhar - global_position
		if Vector2(para.x, para.z).length() > 0.2:
			rotation.y = lerp_angle(rotation.y, atan2(-para.x, -para.z), 1.0 - exp(-ajustes.giro * delta))
	_clipe_t = maxf(0.0, _clipe_t - delta)
	if _clipe_t <= 0.0 and not executor.ocupado():
		_clipe = ""
	if _modelo_especie and _modelo_especie.has_method(&"animar_mundo"):
		_modelo_especie.call(&"animar_mundo", h, _clipe)
	_animar_sono(delta)


## true dormindo (pose deitada e o "Z z").
func dormindo() -> bool:
	return cerebro != null and cerebro.dormindo()


## Topo do modelo (m acima da criatura), medido pelas malhas; 1,5 sem malha.
func _altura_modelo() -> float:
	var inv := global_transform.affine_inverse()
	var topo := -INF
	for n: Node in modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			topo = maxf(topo, ((inv * mi.global_transform) * mi.get_aabb()).end.y)
	return topo if topo > 0.1 else 1.5


## Pose de sono no próprio nó Modelo (vale para qualquer espécie, sem clipe próprio): desce, achata, respira devagar;
## o "Z z" sobe e pulsa sobre a cabeça. Ao acordar, volta em ~tempo_levantar.
func _animar_sono(delta: float) -> void:
	var alvo := 1.0 if dormindo() else 0.0
	var rapidez := 1.6 if alvo > _sono_t else 1.0 / maxf(0.3, ajustes.tempo_levantar if ajustes else 2.0)
	_sono_t = move_toward(_sono_t, alvo, delta * rapidez)
	if _sono_t <= 0.0 and (_zz == null or not _zz.visible) and modelo.scale == Vector3.ONE:
		return
	_relogio_sono += delta
	var respira := sin(_relogio_sono * 1.7) * 0.03 * _sono_t
	var achata := 0.28 * _sono_t
	modelo.scale = Vector3(1.0 + achata * 0.3 + respira * 0.5, 1.0 - achata + respira, 1.0 + achata * 0.3)
	modelo.position.y = -0.12 * _sono_t * (especie.escala if especie else 1.0)
	if _sono_t <= 0.0:
		modelo.scale = Vector3.ONE
		modelo.position.y = 0.0
	if _zz == null:
		_zz = Label3D.new()
		_zz.name = "Zz"
		_zz.text = "Z z z"
		_zz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_zz.no_depth_test = true
		_zz.font_size = 64
		_zz.outline_size = 14
		_zz.modulate = Color(0.85, 0.92, 1.0)
		_zz.outline_modulate = Color(0.05, 0.08, 0.18, 0.9)
		_zz.pixel_size = 0.011
		add_child(_zz)
		_altura_zz = _altura_modelo() + 0.25
	_zz.visible = _sono_t > 0.5 and dormindo()
	if _zz.visible:
		_zz.position = Vector3(0.3, _altura_zz * (1.0 - 0.28 * _sono_t) + fmod(_relogio_sono * 0.3, 0.45), 0.0)
		_zz.modulate.a = 0.55 + 0.45 * sin(_relogio_sono * 2.2) * 0.5 + 0.2


## Próximo ponto do caminho a seguir, dando cada ponto por alcançado pela distância no plano (sem a altura).
func _proximo_ponto() -> Vector3:
	agente.get_next_path_position() # atualiza o caminho do agente (pede um novo quando o destino muda)
	var caminho := agente.get_current_navigation_path()
	if caminho.is_empty():
		return global_position
	var i := clampi(maxi(_indice_caminho, agente.get_current_navigation_path_index()), 0, caminho.size() - 1)
	while i < caminho.size() - 1 and Vector2(caminho[i].x - global_position.x,
			caminho[i].z - global_position.z).length() <= agente.path_desired_distance:
		i += 1
	_indice_caminho = i
	return caminho[i]


func _exit_tree() -> void:
	_ligar_relogio(null)


func _ligar_relogio(r: Object) -> void:
	if relogio != null and is_instance_valid(relogio) and relogio.has_signal(&"periodo_mudou"):
		if relogio.is_connected(&"periodo_mudou", _ao_virar_periodo):
			relogio.disconnect(&"periodo_mudou", _ao_virar_periodo)
			relogio.disconnect(&"clima_mudou", _ao_mudar_clima)
	relogio = r
	if relogio != null and relogio.has_signal(&"periodo_mudou"):
		relogio.connect(&"periodo_mudou", _ao_virar_periodo)
		relogio.connect(&"clima_mudou", _ao_mudar_clima)


func _ao_virar_periodo(_periodo: StringName) -> void:
	recalcular_estado()


func _ao_mudar_clima(regiao: StringName, _clima: StringName) -> void:
	if regiao == regiao_clima:
		recalcular_estado()


## Aura do auge: coluna dourada larga envolvendo a criatura, anel no chão e faíscas; de longe, um feixe alto e fino
## (AuraAuge). Some fora do auge.
func _mostrar_aura(ligada: bool) -> void:
	if not ligada or mansa or perdida:
		if _aura:
			_aura.visible = false
		return
	if _aura == null:
		_aura = AuraAuge.criar(_escala(), -1.0, AuraAuge.COR_ANCIA if ancia else AuraAuge.COR)
		add_child(_aura)
	_aura.visible = true


## Escala do modelo: a da espécie, maior na anciã.
func _escala() -> float:
	return (especie.escala if especie else 1.0) * (ESCALA_ANCIA if ancia else 1.0)


func _montar_modelo() -> void:
	if _modelo_especie:
		_modelo_especie.free()
		_modelo_especie = null
	if especie.cena == null:
		return
	_modelo_especie = especie.cena.instantiate() as Node3D
	modelo.add_child(_modelo_especie)
	if distancia_some > 0.0:
		for g: Node in _modelo_especie.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = distancia_some
	if "escala_base" in _modelo_especie:
		_modelo_especie.set(&"escala_base", _escala())


func _ao_anunciar(poder: PoderDados, _ator: Node3D) -> void:
	aviso.text = poder.nome
	aviso.modulate = especie.cor
	aviso.visible = true
	_clipe = String(poder.clipe) if poder.clipe != &"" else poder.arquetipo
	# O telégrafo é só aparência: nasce no fim do quadro, fora do tick da IA (o custo do AgendadorIA não o conta).
	# Mesmo raio e mesmo tempo de antes; o VisualPoder só dá o desenho da skill (cores e estilo do aviso).
	var raio: float = poder.raio()
	var duracao: float = executor.duracao_anuncio()
	(func() -> void:
		if not is_inside_tree():
			return
		# Carregar o .tres do visual também fica fora do tick.
		var vis := VisualPoder.de(poder)
		var t := TELEGRAFO.instantiate() as Telegrafo
		var pai: Node = get_parent() if get_parent() else self
		pai.add_child(t)
		t.global_position = Vector3(global_position.x, global_position.y + 0.03, global_position.z)
		t.iniciar(especie.cor, raio, duracao, false, vis)).call_deferred()
	poder_anunciado.emit(poder, self)


func _ao_avaliar_estimulo(tipo: StringName, _percebida: float, faixa: StringName) -> void:
	estimulo_recebido.emit(self, tipo, faixa)


func _ao_preparar_poder(segundos: float) -> void:
	preparando_poder.emit(self, segundos)


func _ao_executar(poder: PoderDados, _ator: Node3D, ponto: Vector3) -> void:
	aviso.visible = false
	_clipe_t = duracao_clipe_poder
	habilidade_executada.emit(self, poder, ponto)
	if poder != _poder_ataque:
		return
	_poder_ataque = null
	if percepcao == null or not is_instance_valid(percepcao.alvo) or not percepcao.alvo.has_method(&"receber_golpe"):
		return
	var p := percepcao.alvo.global_position
	var raio := maxf(poder.raio(), 1.0) + ajustes.folga_acerto_habilidade
	if Vector2(p.x - ponto.x, p.z - ponto.z).length() > raio:
		return
	var dano := RegrasCriatura.dano_ataque(RegrasCriatura.dano_habilidade(poder.custo, ajustes), cerebro.auge, ajustes)
	var aceito: bool = percepcao.alvo.call(&"receber_golpe", dano, global_position)
	golpeou.emit(self, dano, aceito)


func _ao_interromper(poder: PoderDados, _ator: Node3D) -> void:
	aviso.visible = false
	if poder == _poder_ataque:
		_poder_ataque = null
	_clipe = ""
