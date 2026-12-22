class_name Lutador
extends CharacterBody3D
## Monstro em combate (cena lutador.tscn). Os controladores (jogador ou IA) só preenchem
## `direcao_movimento` e chamam as ações públicas: pular, esquivar, ataque_basico,
## usar_carta, usar_assinatura, usar_equipamento, iniciar_cantico e cantico_tecla.
##
## Componentes (nós filhos): Energia, Mao, Cantico, Passivas, UsoEquipamento (criado em _ready) e a máquina
## de Estados (Livre, Esquiva, Acao, Cantando, Atordoado, Derrotado). O modelo 3D é a cena da carta
## de Monstro, instanciada como filho "Modelo"; o equipamento não tem modelo no corpo (só HUD e aviso).

signal derrotado(lutador: Lutador)
## Levou um golpe que tirou Energia (dano final, depois do escudo). A Batalha faz o hit-stop e o tremor.
signal atingido(lutador: Lutador, dano: float, critico: bool)
## Um golpe passou por ele durante a invulnerabilidade da esquiva.
signal desviou(lutador: Lutador)
## Usou uma carta da mão (assinatura = false) ou um poder-assinatura (true).
signal poder_usado(poder: PoderDados, assinatura: bool)
## Combate.aplicar_ataque calculou um golpe deste lutador em `alvo` (detalhamento do log da Sala de Treino).
signal golpe_calculado(alvo: Lutador, poder: PoderDados, ctx: ContextoDano, res: ResultadoDano, final: float)
## Um projétil teleguiado deste lutador corrigiu a rota (uma vez por projétil).
signal rota_corrigida(poder: PoderDados)
## Foi empurrado; impulso = o que de fato entrou no empurrão (m/s), depois da Força e das passivas.
signal empurrado(impulso: float)
## Ficou atordoado por `segundos` (0 = resistiu).
signal atordoamento_aplicado(segundos: float)
## Usou o ativo de ambiente do equipamento (equipamento-multiuso.md); o efeito sai depois do aviso.
signal equipamento_usado(equipamento: EquipamentoDados)

const GRAVIDADE := 24.0
const RAIO_ARENA := Arena.RAIO
const ALCANCE_BASICO := 2.3
const DURACAO_INVESTIDA := 0.45
const JANELA_COMBO := 2.5
## Monstros que voam pairam a esta altura; com Pular sobem até ALTURA_VOO_ALTO.
const ALTURA_VOO := 1.6
const ALTURA_VOO_ALTO := 4.6
const DURACAO_SUBIDA := 2.2
## Rapidez máxima (m/s) com que o jato de água leva até a altura dele.
const VELOCIDADE_SUSTENTO := 9.0
const CENA_PROJETIL := preload("res://cenas/projetil.tscn")

## Cartas deste lutador. Defina antes de adicionar à árvore (ou use configurar).
var config: ConfigLutador
## Ajustes do combate (Dados.ajustes(&"combate") se a Batalha não injetar).
var ajustes: AjustesCombate
## Ajustes dos poderes (recarga das assinaturas); Dados.ajustes(&"poderes") se ninguém injetar.
var ajustes_poderes: AjustesPoderes
## Gerador do domínio &"combate" (crítico), injetado pela Batalha. null = sem crítico (ADR-0005).
var rng_combate: RandomNumberGenerator
## Dano causado no round e na luta (desempate do R15).
var dano_causado_round := 0.0
var dano_causado_luta := 0.0
## Cânticos iniciados na luta (o MVP espera 0; A4).
var canticos_iniciados := 0
var _modelo_y0 := 0.0

var dados: MonstroDados
var equipamento: EquipamentoDados
var deck: Array[PoderDados] = []
## Atributos já com o bônus do equipamento.
var atributos: Dictionary[String, float] = {}
var elementos: Array[String] = []
var equipamento_revelado := false
## Ativo de ambiente do equipamento (recarga, avisos e o que fica na arena).
var uso_equipamento: UsoEquipamento

var alvo: Lutador
var local: LocalDados
var arena: Arena
var e_jogador := false
var controles_ativos := false

var direcao_movimento := Vector3.ZERO
var mult_velocidade_ambiente := 1.0
## Dentro de capim alto/névoa e sem atacar: projéteis não perseguem e a IA perde de vista.
var escondido := false
var invulneravel_t := 0.0
var esquiva_recarga := 0.0
var basico_recarga := 0.0
## Imagem residual (Duplo Horizonte): projéteis não perseguem.
var miragem_t := 0.0
var combo := 0
## Poderes-assinatura da espécie (E/F; LT/L3): até 2, de MonstroDados.poderes_assinatura.
var assinaturas: Array[PoderDados] = []
## Recarga restante e total de cada assinatura (s); 0 = pronta.
var recarga_assinatura: Array[float] = []
var recarga_assinatura_total: Array[float] = []
## Multiplica o tempo de aviso dos golpes (NpcDados.mult_preparo; 1 para o jogador).
var mult_preparo := 1.0
## Mostra o nome do golpe em texto 3D sobre o lutador. A Batalha desliga no lado do jogador: o nome
## dele aparece na HUD, e o texto 3D colado na câmera cobriria a tela.
var mostra_nome_golpe := true

var energia: float:
	get:
		return _energia.atual
var energia_max: float:
	get:
		return _energia.maximo
var escudo: float:
	get:
		return _energia.escudo
var nome: String:
	get:
		return dados.nome
var id_monstro: String:
	get:
		return dados.id
var escala: float:
	get:
		return dados.escala
var faccao: FaccaoDados:
	get:
		return dados.faccao

var _empurrao := Vector3.ZERO
## Velocidade para cima que sobra de um arremesso (só quem voa; os outros usam velocity.y).
var _lancamento := 0.0
## Puxão das armadilhas neste tick (arrastar).
var _arrasto := Vector3.ZERO
## Altura (m) em que algo o segura neste tick (sustentar); 0 = nada.
var _sustento := 0.0
## Estava sustentado no último tick (o jato de água conta como estar no alto).
var _sustentado := false
var _combo_t := 0.0
var _subida_t := 0.0
var _dano_ambiente := 0.0
var _contador_texto := 0
var _modelo: ModeloMonstro
var _rng_mao: RandomNumberGenerator
## Áreas lançadas a caminho: {"t": float, "poder": PoderDados, "pos": Vector3}. Caem quando t chega a 0.
var _impactos: Array[Dictionary] = []

@onready var mao: MaoCartas = $Mao
@onready var cantico: Cantico = $Cantico
@onready var passivas: Passivas = $Passivas
@onready var _energia: Energia = $Energia
@onready var _estados: MaquinaEstados = $Estados
@onready var _acao: EstadoAcao = $Estados/Acao
@onready var _esquiva: EstadoEsquiva = $Estados/Esquiva
@onready var _cantando: EstadoCantando = $Estados/Cantando
@onready var _atordoado: EstadoAtordoado = $Estados/Atordoado
@onready var _colisao: CollisionShape3D = $Colisao
@onready var _escudo_visual: MeshInstance3D = $EscudoVisual


## Injeta cartas, ajustes e geradores (ADR-0005). Chamar antes de adicionar à árvore.
func configurar(cfg: ConfigLutador, aj: AjustesCombate, rng_combate_: RandomNumberGenerator,
		rng_mao: RandomNumberGenerator) -> void:
	config = cfg
	ajustes = aj
	rng_combate = rng_combate_
	_rng_mao = rng_mao


func _ready() -> void:
	if ajustes == null:
		ajustes = Dados.ajustes(&"combate") as AjustesCombate
	if ajustes_poderes == null:
		ajustes_poderes = Dados.ajustes(&"poderes") as AjustesPoderes
	if ajustes_poderes == null:
		ajustes_poderes = AjustesPoderes.new()
	dados = config.monstro
	var fonte_assinaturas: Array[PoderDados] = config.assinaturas if not config.assinaturas.is_empty() \
		else dados.poderes_assinatura
	assinaturas.assign(fonte_assinaturas.slice(0, 2))
	for i in assinaturas.size():
		recarga_assinatura.append(0.0)
		recarga_assinatura_total.append(1.0)
	equipamento = config.equipamento
	deck = config.deck.duplicate()
	# Atributos da carta escaneada + equipamento (ADR-0003): nunca da espécie.
	atributos = config.atributos_luta()
	elementos = config.elementos()
	mao.rng = _rng_mao
	mao.ajustes = ajustes
	cantico.rng = rng_combate

	_energia.iniciar(config.energia_luta())
	_energia.esgotou.connect(_derrotar)
	_energia.escudo_mudou.connect(func(valor: float): _escudo_visual.visible = valor > 0.0)
	cantico.iniciar(config.cantico, dados.cargas_cantico)
	passivas.tipo = dados.passiva
	uso_equipamento = UsoEquipamento.new()
	uso_equipamento.name = "UsoEquipamento"
	uso_equipamento.lutador = self
	add_child(uso_equipamento)
	_estados.iniciar(self)

	var capsula := _colisao.shape as CapsuleShape3D
	capsula.radius = 0.6 * escala
	capsula.height = 2.0 * escala
	_colisao.position.y = capsula.height / 2.0

	_modelo = dados.cena.instantiate()
	_modelo.name = "Modelo"
	_modelo.escala_base = escala
	add_child(_modelo)
	_modelo_y0 = _modelo.position.y
	# O equipamento não aparece no corpo: criatura não empunha espada nem escudo. Ele fica só na HUD
	# ("Equip: ..." no painel) e no aviso de revelação (revelar_equipamento).


# =====================================================================
# Atributos derivados (como cada "disciplina" afeta a ação 3D)
# =====================================================================

func atributo(chave: String) -> float:
	return atributos.get(chave, 0.0)

func velocidade_movimento() -> float:
	return Atributos.velocidade(atributo("agilidade"), ajustes) * passivas.mult_velocidade()

func recarga_esquiva() -> float:
	return Atributos.recarga_esquiva(atributo("agilidade"), ajustes) * passivas.mult_recarga_esquiva()

## Agilidade alta = golpes básicos mais rápidos.
func recarga_basico() -> float:
	return Atributos.recarga_basico(atributo("agilidade"), ajustes)

func mult_recarga() -> float:
	return Atributos.mult_recarga(atributo("mente"), ajustes)

func mult_cantico() -> float:
	var mesma := cantico.dados != null and cantico.dados.faccao == dados.faccao
	return Atributos.forca_cantico(atributo("mente"), mesma, ajustes)

func chance_critico() -> float:
	return Atributos.chance_critico(atributo("animo"), ajustes)

func resistencia_atordoar() -> float:
	return Atributos.resistencia_atordoar(atributo("animo"), ajustes)

func dano_basico() -> float:
	return Atributos.dano_basico(atributo("forca"), ajustes)


# =====================================================================
# Estado (consultado por modelo, IA, HUD e projéteis)
# =====================================================================

func vivo() -> bool:
	return energia > 0.0

func pode_agir() -> bool:
	return controles_ativos and vivo() and _estados.atual is EstadoLivre

func invulneravel() -> bool:
	return invulneravel_t > 0.0

func atordoado() -> bool:
	return _estados.atual == _atordoado

func cantando() -> bool:
	return _estados.atual == _cantando

func esquivando() -> bool:
	return _estados.atual == _esquiva

## Tipo do golpe em andamento ("" fora de ações).
func acao_atual() -> String:
	return _acao.tipo

func tempo_acao() -> float:
	return _acao.t


## Habilidade (ou golpe básico) em execução; null fora de uma ação.
func poder_atual() -> PoderDados:
	return _acao.ataque if _acao.tipo != "" else null

## Voador subindo (Pular): fica no alto por DURACAO_SUBIDA segundos.
func subindo() -> bool:
	return _subida_t > 0.0

## Voando alto ou em cima do jato de água: fora do alcance de golpes de área, investidas e golpe básico.
func no_alto() -> bool:
	return (dados.voa or _sustentado) and global_position.y > 3.2

func centro() -> Vector3:
	return global_position + Vector3(0, 1.1 * escala, 0)

func raio_acerto() -> float:
	return 0.95 * escala


# =====================================================================
# Regras de combate (Combate chama estes ganchos)
# =====================================================================

func modificar_dano_causado(valor: float, ataque: PoderDados) -> float:
	return passivas.dano_causado(valor, ataque)


## Passiva de dano recebido (sem o mínimo e sem escudo; o Combate aplica a ordem do R2).
func passiva_dano_recebido(valor: float, ataque: PoderDados) -> float:
	return passivas.dano_recebido(valor, ataque)


## O escudo absorve primeiro; retorna o que chega à Energia.
func absorver_escudo(valor: float) -> float:
	return _energia.absorver(valor)


## Retorna o dano que realmente chega à Energia (passiva, mínimo antes do escudo, escudo).
func modificar_dano_recebido(valor: float, ataque: PoderDados) -> float:
	valor = maxf(ajustes.dano_minimo, passivas.dano_recebido(valor, ataque))
	return _energia.absorver(valor)


## Começo de round (ou round refeito): mão e monte reiniciam com o gerador &"mao_x" (R1, R15).
func iniciar_round(atraso_mao: float) -> void:
	dano_causado_round = 0.0
	if mao.compra.is_empty() and mao.descarte.is_empty() and mao.slots.count(null) == MaoCartas.TAMANHO:
		mao.iniciar(deck, atraso_mao)
	else:
		mao.reiniciar(atraso_mao)


## Volta ao começo do round (round novo ou refeito; R1, R15): Energia cheia, sem escudo, estado Livre,
## recargas zeradas e no ponto de partida. As cargas de Cântico gastas não voltam. A mão reinicia em iniciar_round.
func preparar_round(inicio: Transform3D) -> void:
	controles_ativos = false
	_energia.iniciar(_energia.maximo)
	_energia.remover_escudo()
	var livre := _estados.get_node(^"Livre") as Estado
	if _estados.atual != livre:
		_estados.ir(&"Livre")
	velocity = Vector3.ZERO
	_lancamento = 0.0
	_arrasto = Vector3.ZERO
	_sustento = 0.0
	_sustentado = false
	_empurrao = Vector3.ZERO
	direcao_movimento = Vector3.ZERO
	invulneravel_t = 0.0
	esquiva_recarga = 0.0
	basico_recarga = 0.0
	miragem_t = 0.0
	combo = 0
	escondido = false
	_impactos.clear()
	# As assinaturas ficam prontas no início de cada round, inclusive o refeito (ADR-0009).
	for i in recarga_assinatura.size():
		recarga_assinatura[i] = 0.0
	# O ativo do equipamento também, e o que ele deixou na arena some (equipamento-multiuso.md regra 7).
	uso_equipamento.limpar()
	_subida_t = 0.0
	_modelo.rotation_degrees.x = 0.0
	_modelo.position.y = _modelo_y0
	global_transform = inicio
	reset_physics_interpolation()


func mult_elemental(ataque: PoderDados) -> float:
	return passivas.mult_elemental(ataque)


func condicao_garantida(ataque: PoderDados) -> bool:
	return passivas.condicao_garantida(ataque)


func registrar_acerto(ataque: PoderDados, dano := 0.0) -> void:
	dano_causado_round += dano
	dano_causado_luta += dano
	combo = combo + 1 if _combo_t > 0.0 else 1
	_combo_t = JANELA_COMBO
	passivas.ao_acertar(ataque)


# =====================================================================
# Loop principal
# =====================================================================

func _physics_process(delta: float) -> void:
	if not vivo():
		uso_equipamento.processar(delta)
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= GRAVIDADE * delta
		move_and_slide()
		_modelo.animar(delta, self, Vector3.ZERO)
		_modelo.deformar(delta, self)
		return

	_atualizar_timers(delta)
	if controles_ativos:
		mao.processar(delta)
	var horizontal := _estados.fisica(delta)
	passivas.movimento(delta, horizontal, acao_atual() == "")

	_empurrao = _empurrao.move_toward(Vector3.ZERO, 28.0 * delta)
	if _estados.atual.usa_fisica:
		velocity.x = horizontal.x + _empurrao.x + _arrasto.x
		velocity.z = horizontal.z + _empurrao.z + _arrasto.z
		_aplicar_vertical(delta)
		# Pouso (só apresentação: o modelo achata pela velocidade de queda; AjustesJuice).
		var no_ar := not is_on_floor()
		var queda := -velocity.y
		move_and_slide()
		if no_ar and is_on_floor() and not dados.voa:
			_modelo.pousar(queda)
	_arrasto = Vector3.ZERO
	_limitar_arena()
	_modelo.animar(delta, self, horizontal)
	_modelo.deformar(delta, self)


func _atualizar_timers(delta: float) -> void:
	invulneravel_t = maxf(0.0, invulneravel_t - delta)
	esquiva_recarga = maxf(0.0, esquiva_recarga - delta)
	basico_recarga = maxf(0.0, basico_recarga - delta)
	miragem_t = maxf(0.0, miragem_t - delta)
	for i in recarga_assinatura.size():
		recarga_assinatura[i] = maxf(0.0, recarga_assinatura[i] - delta)
	uso_equipamento.processar(delta)
	for i in range(_impactos.size() - 1, -1, -1):
		_impactos[i]["t"] = float(_impactos[i]["t"]) - delta
		if float(_impactos[i]["t"]) <= 0.0:
			var impacto: Dictionary = _impactos.pop_at(i)
			golpe_em_area(impacto["poder"] as PoderDados, impacto["pos"] as Vector3)
	if _subida_t > 0.0:
		_subida_t -= delta
		if _subida_t <= 0.0:
			passivas.ao_fim_subida()
	passivas.processar(delta)
	_energia.processar(delta)
	if _combo_t > 0.0:
		_combo_t -= delta
		if _combo_t <= 0.0:
			combo = 0


func _aplicar_vertical(delta: float) -> void:
	_sustentado = _sustento > 0.0
	if _sustentado:
		velocity.y = clampf((_sustento - global_position.y) * 5.0, -VELOCIDADE_SUSTENTO, VELOCIDADE_SUSTENTO)
		_sustento = 0.0
		_lancamento = 0.0
	elif dados.voa:
		var altura := ALTURA_VOO_ALTO if _subida_t > 0.0 else ALTURA_VOO
		velocity.y = (altura - global_position.y) * 5.0 + _lancamento
		_lancamento = move_toward(_lancamento, 0.0, GRAVIDADE * delta)
	elif not is_on_floor():
		velocity.y -= GRAVIDADE * delta


# =====================================================================
# Ações públicas (chamadas pelos controladores)
# =====================================================================

func pular() -> void:
	if not pode_agir():
		return
	if dados.voa:
		if _subida_t <= 0.0:
			_subida_t = DURACAO_SUBIDA
	elif is_on_floor():
		velocity.y = 9.0


func esquivar(dir: Vector3) -> void:
	if not pode_agir() or esquiva_recarga > 0.0:
		return
	dir.y = 0.0
	var direcao := dir.normalized() if dir.length() > 0.1 else -frente()
	invulneravel_t = passivas.invulnerabilidade_esquiva()
	esquiva_recarga = recarga_esquiva()
	passivas.ao_esquivar()
	_esquiva.preparar(direcao)
	_estados.ir(&"Esquiva")


func ataque_basico() -> void:
	if not pode_agir() or basico_recarga > 0.0:
		return
	basico_recarga = recarga_basico()
	encarar_alvo()
	_acao.preparar(PoderDados.basico(dano_basico()))
	_estados.ir(&"Acao")


func usar_carta(indice: int) -> bool:
	if not pode_agir() or not mao.pode_usar(indice) or alvo == null:
		return false
	var atk := mao.usar(indice, mult_recarga())
	passivas.ao_usar_carta(indice, atk)
	_executar_poder(atk, false)
	return true


## Deixa só as primeiras `maximo` assinaturas (NpcDados.assinaturas_max: o Novato ainda não usa nenhuma).
func limitar_assinaturas(maximo: int) -> void:
	var n: int = clampi(maximo, 0, assinaturas.size())
	assinaturas.resize(n)
	recarga_assinatura.resize(n)
	recarga_assinatura_total.resize(n)
	# A mesma escada vale para o ativo do equipamento: o NPC sem assinaturas (Novato) também não usa o ativo.
	if uso_equipamento != null:
		uso_equipamento.ia_habilitada = maximo > 0


## true se a assinatura do índice (0 ou 1) existe e a recarga dela acabou.
func assinatura_pronta(indice: int) -> bool:
	return indice >= 0 and indice < assinaturas.size() and recarga_assinatura[indice] <= 0.0


## 0..1 da recarga da assinatura (1 = pronta); 0 se o monstro não tem essa assinatura.
func progresso_assinatura(indice: int) -> float:
	if indice < 0 or indice >= assinaturas.size():
		return 0.0
	return clampf(1.0 - recarga_assinatura[indice] / maxf(recarga_assinatura_total[indice], 0.01), 0.0, 1.0)


## Usa o poder-assinatura do índice (0 = 1ª, 1 = 2ª). Executa como o arquétipo do poder, com aviso
## (combate-na-rede.md regra 11), e entra na recarga de RegrasPoder (a 2ª recarrega ×1,5).
func usar_assinatura(indice: int) -> bool:
	if not pode_agir() or alvo == null or not assinatura_pronta(indice):
		return false
	var poder := assinaturas[indice]
	var recarga: float = RegrasPoder.recarga(poder, indice, atributo("mente"), false, ajustes_poderes)
	recarga_assinatura_total[indice] = recarga
	recarga_assinatura[indice] = recarga
	_executar_poder(poder, true)
	return true


## Usa o ativo de ambiente do equipamento (G / RT). Não é golpe: o lutador continua Livre.
## false se não tem ativo, está recarregando ou não pode agir (atordoado, em golpe, derrotado...).
func usar_equipamento() -> bool:
	return uso_equipamento.usar()


## Tempo de aviso do golpe (s): PoderDados.preparo ou o padrão do arquétipo, vezes mult_preparo.
## No salto o aviso inclui o voo: o multiplicador estica só a preparação no chão.
func tempo_preparo(atk: PoderDados) -> float:
	var base: float = atk.preparo
	if base <= 0.0:
		match atk.arquetipo:
			"projetil":
				base = ajustes.preparo_projetil
			"area":
				base = ajustes.preparo_area_lancada if atk.area_lancada() else ajustes.preparo_area
			"investida":
				base = ajustes.preparo_investida
			"salto":
				base = ajustes.preparo_salto
	if atk.arquetipo == "salto":
		return (base + ajustes.duracao_salto) * mult_preparo - ajustes.duracao_salto
	return base * mult_preparo


## Começa o golpe (carta ou assinatura): mostra o aviso no chão e entra no estado Acao.
func _executar_poder(atk: PoderDados, assinatura: bool) -> void:
	encarar_alvo()
	var cor := cor_ataque(atk)
	var vis := VisualPoder.de(atk)
	var preparo := tempo_preparo(atk)
	var pai := get_parent()
	# Os avisos têm a área e o tempo do golpe; o VisualPoder só muda o desenho (EfeitoPoder).
	match atk.arquetipo:
		"investida":
			var dir := direcao_plana_para(alvo)
			_acao.preparar(atk, dir)
			var comprimento: float = atk.velocidade_investida() * atk.duracao_investida(DURACAO_INVESTIDA)
			EfeitoPoder.aviso_linha(pai, global_position, dir, comprimento, 1.7 * escala, preparo, vis, cor,
				minf(comprimento, distancia_plana(alvo)))
		"salto":
			var destino := _destino_salto()
			_acao.preparar(atk, Vector3.ZERO, global_position, destino)
			EfeitoPoder.aviso_area(pai, destino, atk.raio(), preparo + ajustes.duracao_salto, vis, cor)
		"area":
			if atk.area_lancada():
				var ponto := _ponto_area_lancada(atk)
				_acao.preparar(atk, Vector3.ZERO, global_position, ponto)
				EfeitoPoder.aviso_area(pai, ponto, atk.raio(), preparo, vis, cor, true)
				_impactos.append({"t": preparo, "poder": atk, "pos": ponto})
			else:
				_acao.preparar(atk)
				EfeitoPoder.aviso_area(pai, global_position, atk.raio(), preparo, vis, cor)
		"projetil":
			_acao.preparar(atk)
			var raio_proj: float = atk.tamanho if atk.tamanho > 0.0 else 0.35
			var alcance_aviso: float = minf(distancia_plana(alvo), 14.0)
			EfeitoPoder.aviso_linha(pai, global_position, direcao_plana_para(alvo), alcance_aviso,
				raio_proj * 2.0, preparo, vis, cor, alcance_aviso)
		_:
			_acao.preparar(atk)
	# Carga no corpo durante o preparo (só visual): o alvo lê o golpe de frente; no jogador ela é discreta.
	EfeitoPoder.carga(self, alvo, vis, cor, atk.arquetipo, preparo, escala, e_jogador)
	_estados.ir(&"Acao")
	if mostra_nome_golpe:
		mostrar_texto(atk.nome, cor, 56 if assinatura else 44)
	poder_usado.emit(atk, assinatura)


## Onde a Área lançada cai: na posição do alvo, limitada ao alcance do poder.
func _ponto_area_lancada(atk: PoderDados) -> Vector3:
	var d := alvo.global_position - global_position
	d.y = 0.0
	return global_position + d.limit_length(atk.alcance)


## Impacto de Área e de Salto em `pos`: acerta o alvo dentro do raio e danifica os obstáculos.
func golpe_em_area(atk: PoderDados, pos: Vector3) -> void:
	var raio := atk.raio()
	var cor := cor_ataque(atk)
	var vis := VisualPoder.de(atk)
	EfeitoPoder.impacto(get_parent(), pos, raio, vis, cor, frente())
	danificar_cenario(pos, raio, atk.dano_base * 2.0)
	if alvo == null:
		return
	var d := alvo.global_position - pos
	var altura := absf(d.y)
	d.y = 0.0
	if d.length() <= raio + alvo.raio_acerto() * 0.5 and altura < 2.5:
		var antes: float = alvo.energia
		Combate.aplicar_ataque(atk, self, alvo, local)
		EfeitoPoder.apos_acerto(self, vis, antes - alvo.energia, ajustes)


func iniciar_cantico() -> void:
	if not pode_agir() or not cantico.pode_iniciar():
		return
	canticos_iniciados += 1
	_estados.ir(&"Cantando")


## O jogador confirma cada nota da sequência do Cântico (mini-ritmo).
func cantico_tecla(acao_nome: String) -> void:
	if cantando():
		_cantando.tecla(acao_nome)


## Pouso do salto: encostado no alvo (sem entrar na cápsula dele), dentro da arena
## e fora dos obstáculos. Voadores pousam na altura de voo.
func _destino_salto() -> Vector3:
	var para_alvo := direcao_plana_para(alvo)
	var distancia := maxf(1.4, raio_acerto() + alvo.raio_acerto())
	var altura := ALTURA_VOO if dados.voa else 0.0
	var destino := Vector3.ZERO
	for i in 6:
		var ponto := alvo.global_position - para_alvo * (distancia + i * 0.8)
		var plano := Vector2(ponto.x, ponto.z).limit_length(RAIO_ARENA)
		destino = Vector3(plano.x, altura, plano.y)
		if arena == null or arena.obstaculo_em(destino + Vector3(0, 0.5, 0)) == null:
			break
	return destino


func revelar_equipamento() -> void:
	if equipamento_revelado:
		return
	equipamento_revelado = true
	if equipamento == null:
		return
	Efeitos.explosao(get_parent(), centro(), equipamento.cor, 1.8, 0.5)
	mostrar_texto(equipamento.nome, equipamento.cor, 48)


func disparar_projetil(atk: PoderDados) -> void:
	var p: Projetil = CENA_PROJETIL.instantiate()
	p.dono = self
	p.alvo = alvo
	p.ataque = atk
	p.local = local
	p.velocidade = atk.velocidade if atk.velocidade > 0.0 else 22.0
	p.raio = atk.tamanho if atk.tamanho > 0.0 else 0.35
	p.cor = cor_ataque(atk)
	p.visual = VisualPoder.de(atk)
	p.cone_graus = ajustes.cone_teleguiado_graus
	get_parent().add_child(p)
	p.global_position = centro() + frente() * 0.9 * escala
	p.reset_physics_interpolation()
	p.direcao = (alvo.centro() - p.global_position).normalized() if alvo else frente()


## Golpes de área e saltos também quebram obstáculos do cenário.
func danificar_cenario(pos: Vector3, raio: float, dano: float) -> void:
	if arena:
		arena.danificar_area(pos, raio, dano)


# =====================================================================
# Receber efeitos
# =====================================================================

func receber_dano(valor: float, _origem: Lutador = null) -> void:
	if not vivo():
		return
	passivas.ao_receber_dano()
	if valor <= 0.0:
		mostrar_texto("Bloqueado", Color(0.7, 0.9, 1.0), 40)
		return
	_modelo.piscar(0.12)
	_modelo.reagir_dano()
	_interromper_cantico("interrompido")
	_energia.perder(valor)


## Chamado pelo Combate depois de um golpe: faíscas na cor do elemento e o sinal `atingido`.
func notificar_atingido(dano: float, critico: bool, cor: Color) -> void:
	if dano <= 0.0 or not is_inside_tree():
		return
	Efeitos.faiscas(get_parent(), centro(), cor, 24 if critico else 13, 10.0 if critico else 7.0, 0.45)
	atingido.emit(self, dano, critico)


## Um golpe passou durante a invulnerabilidade da esquiva.
func registrar_desvio() -> void:
	mostrar_texto("Esquivou!", Color(0.6, 0.95, 1.0), 76)
	desviou.emit(self)


func receber_dano_ambiente(valor: float) -> void:
	if not vivo():
		return
	_dano_ambiente += valor
	if _dano_ambiente >= 3.0:
		mostrar_texto("-%d" % roundi(_dano_ambiente), Color(1.0, 0.55, 0.2), 40)
		_dano_ambiente = 0.0
		_modelo.piscar(0.08)
	_interromper_cantico("queimado")
	_energia.perder(valor)


## Dano de uma vez só vindo de uma armadilha da arena: passa pelo escudo e aparece como um golpe.
func receber_dano_armadilha(valor: float, cor: Color) -> void:
	if not vivo():
		return
	var final := absorver_escudo(valor)
	receber_dano(final)
	notificar_atingido(final, false, cor)
	if final > 0.0:
		mostrar_texto("%d" % roundi(final), Color(1.0, 0.95, 0.9))


func atordoar(duracao: float) -> void:
	if duracao <= 0.0 or not vivo():
		return
	if passivas.resistir_atordoamento():
		mostrar_texto("Resistiu!", Color(1.0, 0.92, 0.6), 44)
		atordoamento_aplicado.emit(0.0)
		return
	var tempo := duracao * (1.0 - resistencia_atordoar())
	if atordoado():
		_atordoado.preparar(tempo, true)
	else:
		_interromper_cantico("atordoado")
		_atordoado.preparar(tempo, false)
		_estados.ir(&"Atordoado")
	mostrar_texto("Atordoado!", Color(1.0, 0.9, 0.3), 44)
	atordoamento_aplicado.emit(tempo)


func empurrar(vetor: Vector3) -> void:
	vetor.y = 0.0
	var fator := Atributos.fator_empurrao(atributo("forca"), ajustes) * passivas.mult_empurrao()
	_empurrao += vetor * fator
	passivas.ao_ser_empurrado(vetor)
	if (vetor * fator).length() > 0.01:
		empurrado.emit((vetor * fator).length())


## Impulso próprio (ativo de movimento do equipamento): soma ao empurrão sem o fator de Força nem passivas.
func impulsionar(vetor: Vector3) -> void:
	_empurrao += Vector3(vetor.x, 0.0, vetor.z)


## Puxão contínuo deste tick (redemoinho): soma ao andar; quem puxa chama de novo a cada tick.
func arrastar(velocidade: Vector3) -> void:
	_arrasto += Vector3(velocidade.x, 0.0, velocidade.z)


## Segura no ar à `altura` (m) neste tick (jato de água); quem segura chama de novo a cada tick.
func sustentar(altura: float) -> void:
	if not _sustentado:
		_interromper_cantico("arremessado")
	_sustento = altura


## Falso no meio de um golpe de salto, que move o lutador por conta própria.
func pode_ser_lancado() -> bool:
	return _estados.atual.usa_fisica


## Arremessa para cima a `velocidade` m/s (armadilhas da arena). Quem voa sobe e volta à altura de voo.
func lancar(velocidade: float) -> void:
	_interromper_cantico("arremessado")
	if dados.voa:
		_lancamento = velocidade
	else:
		velocity.y = velocidade


## Sala de Treino: a Energia nunca esgota (volta ao máximo quando zeraria).
func definir_energia_infinita(ligada: bool) -> void:
	_energia.infinita = ligada


func curar(valor: float, mostrar := true) -> void:
	if not vivo():
		return
	_energia.curar(valor)
	if mostrar:
		mostrar_texto("+%d" % roundi(valor), Color(0.4, 1.0, 0.5))
		passivas.ao_curar()


func ativar_escudo(valor: float, cor: Color) -> void:
	_escudo_visual.material_override = Efeitos.material(cor.lightened(0.2), 1.2, 0.22, true)
	_escudo_visual.position = Vector3(0, 1.0 * escala, 0)
	_escudo_visual.scale = Vector3.ONE * 1.35 * escala
	_energia.aplicar_escudo(valor)
	mostrar_texto("Escudo %d" % roundi(valor), cor.lightened(0.4), 52)


## Texto flutuante 3D (dano, nomes de golpes, avisos).
func mostrar_texto(texto: String, cor: Color, tamanho := 60) -> void:
	if not is_inside_tree():
		return
	_contador_texto = (_contador_texto + 1) % 3
	var altura := 2.6 * escala + _contador_texto * 0.55
	# Deslocamento lateral pelo contador (sem sorteio: a lógica da luta não usa RNG global).
	var lateral := (_contador_texto - 1) * 0.35
	Efeitos.texto(get_parent(), global_position + Vector3(lateral, altura, 0), texto, cor, tamanho)


## Modelo 3D do monstro (filho "Modelo"), ou null antes de configurar. Os fantasmas copiam a silhueta dele.
func modelo() -> ModeloMonstro:
	return _modelo


func cor_ataque(atk: PoderDados) -> Color:
	for el in atk.bonus_elemento:
		if elementos.has(el):
			return Regras.cor_elemento(el)
	for el in atk.bonus_elemento:
		return Regras.cor_elemento(el)
	return Color(0.95, 0.95, 0.95)


# =====================================================================
# Orientação e espaço
# =====================================================================

func frente() -> Vector3:
	var f := -global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func direcao_plana_para(outro: Lutador) -> Vector3:
	var d := outro.global_position - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else frente()


func distancia_plana(outro: Lutador) -> float:
	var d := outro.global_position - global_position
	d.y = 0.0
	return d.length()


func virar_para(dir: Vector3, delta: float) -> void:
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-14.0 * delta))


func encarar_alvo() -> void:
	if alvo == null:
		return
	var d := direcao_plana_para(alvo)
	rotation.y = atan2(-d.x, -d.z)


func _limitar_arena() -> void:
	var plano := Vector2(global_position.x, global_position.z)
	if plano.length() > RAIO_ARENA:
		plano = plano.normalized() * RAIO_ARENA
		global_position.x = plano.x
		global_position.z = plano.y
	if global_position.y < -5.0:
		global_position.y = 1.0
		velocity = Vector3.ZERO
		reset_physics_interpolation()


# =====================================================================
# Internos
# =====================================================================

func _interromper_cantico(motivo: String) -> void:
	if cantando():
		_cantando.falhar(motivo)


func _derrotar() -> void:
	_estados.ir(&"Derrotado")
	controles_ativos = false
	_energia.remover_escudo()
	mostrar_texto("Derrotado!", Color(1, 0.3, 0.3), 80)
	_modelo.derrotar()
	derrotado.emit(self)
