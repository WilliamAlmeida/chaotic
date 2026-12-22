class_name ControleIA
extends Node
## IA do oponente (filho do Lutador que ela controla).
## - Mantém a distância ideal para as cartas da mão. Se o monstro dela é mais rápido
##   que o alvo, faz "kiting": ataca de longe, recua quando o inimigo encosta,
##   esquiva investidas e não se deixa encurralar na borda.
## - Usa o cenário: espera as cartas recarregarem atrás de obstáculos ou no capim alto,
##   e não gasta projétil se há um pilar no caminho.
## - Voadores sobem quando o inimigo encosta; contra quem está no alto, só projéteis.
## - Quando o alvo se esconde, vai até a última posição em que o viu.
## - O perfil do NPC (PerfilIA; ia-de-duelista.md, regra 13) liga a leitura do aviso, o contra-ataque, o teto da
##   esquiva, os pesos da nota e o uso do terreno. Sem perfil, a IA é a de antes dos perfis (Novato e simulações).

const ALCANCES := {"projetil": 15.0, "salto": 11.0}
## Diferença de Agilidade para a IA se considerar "mais rápida" (e jogar à distância).
const MARGEM_RAPIDO := 12.0
const DISTANCIA_KITING := 10.0

var arena: Arena
## Gerador do domínio &"ia_a"/&"ia_b", injetado pela Batalha (ADR-0005).
var rng: RandomNumberGenerator
## Erro de propósito (ia-de-duelista.md: o Novato erra): chance de desperdiçar uma decisão de ataque.
## Vem do NpcDados (configurar_npc); 0 = nunca erra (simulação e protótipo).
var taxa_erro := 0.0
## Intervalo de pensar (s). Padrão do protótipo (0,6–1,3); o NpcDados substitui.
var pensar_min := 0.6
var pensar_max := 1.3
## Multiplica a chance de esquivar (NpcDados.mult_esquiva; o Novato esquiva pouco).
var mult_esquiva := 1.0
## Perfil de dificuldade (NpcDados.perfil). O padrão reproduz a IA de antes dos perfis.
var perfil: PerfilIA = PerfilIA.new()

var _pensar_t := 0.6
var _lateral := 1.0
var _lateral_t := 0.0
var _reacao_t := 0.0
var _ultima_vista := Vector3.INF
var _cobertura := Vector3.INF
var _cobertura_t := 0.0
## Leitura de aviso (perfil.le_aviso): o oponente cujo poder_usado é ouvido e o aviso pendente.
var _alvo_lido: Lutador
var _aviso_centro := Vector3.ZERO
var _aviso_raio := 0.0
var _aviso_t := INF
## Direção (plana) do alvo para o perigo mais próximo dele, decidida no último pensar (ZERO = sem uso do terreno).
var _dir_perigo := Vector3.ZERO

@onready var lutador: Lutador = get_parent()


func _init() -> void:
	if rng == null:
		rng = Sorteio.gerador(0, &"ia")
	# Roda antes do Lutador: a direção decidida neste quadro já vale para o movimento dele.
	process_physics_priority = -1


func _physics_process(delta: float) -> void:
	var alvo := lutador.alvo
	if not lutador.controles_ativos or alvo == null or not lutador.vivo() or not alvo.vivo():
		lutador.direcao_movimento = Vector3.ZERO
		return

	var para_alvo := alvo.global_position - lutador.global_position
	para_alvo.y = 0.0
	var dist := para_alvo.length()
	var ve_alvo := not alvo.escondido or dist < 4.5
	if ve_alvo:
		_ultima_vista = alvo.global_position
	var foco := _ultima_vista if _ultima_vista != Vector3.INF else alvo.global_position
	var para_foco := foco - lutador.global_position
	para_foco.y = 0.0
	var dist_foco := para_foco.length()
	var dir := para_foco / dist_foco if dist_foco > 0.01 else Vector3.ZERO

	_reacao_t = maxf(0.0, _reacao_t - delta)
	_cobertura_t = maxf(0.0, _cobertura_t - delta)
	_lateral_t -= delta
	if _lateral_t <= 0.0:
		_lateral_t = rng.randf_range(1.2, 2.8)
		_lateral = float(Sorteio.escolher([-1.0, 1.0] if _rapido() else [-1.0, 0.0, 1.0], rng))

	if perfil.le_aviso:
		_ler_aviso(delta)
	_checar_esquiva(dist)
	if lutador.uso_equipamento != null and lutador.uso_equipamento.deve_usar_ia(dist):
		lutador.usar_equipamento()  # Ativo do equipamento: a regra fica em UsoEquipamento (equipamento-multiuso.md).
	_pensar_t -= delta
	if _pensar_t <= 0.0 and lutador.pode_agir():
		_pensar_t = rng.randf_range(pensar_min, pensar_max) * (0.85 if _rapido() else 1.0)
		if ve_alvo:
			_decidir(dist)

	var mov := _movimento(dist, dist_foco, dir, ve_alvo)
	mov = _evitar_borda(mov)
	if arena and mov.length() > 0.1 and not lutador.dados.voa:
		var futuro := lutador.global_position + mov.normalized() * 1.8
		if arena.perigo_em(futuro) == "lava":
			mov = Vector3(-mov.z, 0.0, mov.x)
	mov = _evitar_armadilha(mov)
	lutador.direcao_movimento = mov.normalized() if mov.length() > 0.1 else Vector3.ZERO


# ---------------------------------------------------------------------
# Movimento
# ---------------------------------------------------------------------

func _movimento(dist: float, dist_foco: float, dir: Vector3, ve_alvo: bool) -> Vector3:
	var alvo := lutador.alvo
	var lateral := Vector3(-dir.z, 0.0, dir.x)
	if not ve_alvo:
		# Procura o alvo escondido: vai até onde o viu por último e dá uma volta por ali.
		if dist_foco < 1.5:
			_ultima_vista = Vector3.INF
			return lateral * _lateral
		return dir
	if alvo.cantando():
		return dir

	# Esperando cartas recarregarem: busca cobertura (monstros rápidos ou feridos).
	if _cartas_prontas() == 0 and arena and dist > 5.0 \
			and (_rapido() or lutador.energia < lutador.energia_max * 0.5):
		if _cobertura_t <= 0.0:
			_cobertura_t = 1.0
			_cobertura = arena.ponto_cobertura(lutador.global_position, alvo.global_position)
			if _cobertura == Vector3.INF:
				_cobertura = arena.esconderijo_proximo(lutador.global_position)
		if _cobertura != Vector3.INF:
			var ate := _cobertura - lutador.global_position
			ate.y = 0.0
			return ate.normalized() if ate.length() > 0.8 else Vector3.ZERO

	var alcance := _alcance_desejado()
	var mov := Vector3.ZERO
	if dist > alcance + 0.8:
		mov += dir
	elif dist < alcance - 2.0:
		mov -= dir * (1.4 if _rapido() else 1.0)
	mov += lateral * _lateral * (0.9 if _rapido() else 0.6)
	if _dir_perigo != Vector3.ZERO:
		mov += _rumo_para_empurrar(dist)
	return mov


## Terreno (regra 16): anda para o lado oposto ao perigo, para o alvo ficar entre a IA e ele.
func _rumo_para_empurrar(dist: float) -> Vector3:
	var alvo := lutador.alvo
	var desejado := alvo.global_position - _dir_perigo * maxf(dist, 2.5)
	var ate := desejado - lutador.global_position
	ate.y = 0.0
	return ate.normalized() * 0.8 if ate.length() > 0.5 else Vector3.ZERO


## Perto da borda da arena, puxa para dentro e para o lado (para não ficar encurralado).
func _evitar_borda(mov: Vector3) -> Vector3:
	var plano := Vector2(lutador.global_position.x, lutador.global_position.z)
	var limite := Lutador.RAIO_ARENA - 4.0
	if plano.length() <= limite:
		return mov
	var peso := (plano.length() - limite) / 4.0
	var para_centro := -Vector3(plano.x, 0.0, plano.y).normalized()
	var tangente := Vector3(-para_centro.z, 0.0, para_centro.x) * _lateral
	return mov + (para_centro * 1.5 + tangente) * peso


## Não entra num gêiser ou redemoinho que avisa ou age, nem embaixo de um pilar que tomba ou perto
## de uma torre que vai dar choque. Quem lê avisos (Duelista e Mestre) também sai de dentro dele.
func _evitar_armadilha(mov: Vector3) -> Vector3:
	if arena == null or arena.armadilhas().is_empty():
		return mov
	var aqui := lutador.global_position
	var dentro := arena.armadilha_ameaca(aqui)
	if dentro != null:
		if not perfil.le_aviso:
			return mov
		return dentro.fuga(aqui)
	if mov.length() > 0.1 and arena.armadilha_ameaca(aqui + mov.normalized() * 1.8) != null:
		return Vector3(-mov.z, 0.0, mov.x)
	return mov


func _alcance_desejado() -> float:
	var melhor := -1.0
	var custo_melhor := -1
	for i in MaoCartas.TAMANHO:
		if not lutador.mao.pode_usar(i):
			continue
		var atk := lutador.mao.slots[i]
		if not _util_contra_alvo(atk):
			continue
		if atk.custo > custo_melhor:
			custo_melhor = atk.custo
			melhor = _alcance(atk)
	if melhor < 0.0:
		# Sem cartas: o rápido se afasta (kiting); os outros vão para o corpo a corpo.
		return DISTANCIA_KITING if _rapido() else Lutador.ALCANCE_BASICO * 0.8
	return melhor * 0.8


# ---------------------------------------------------------------------
# Decisão de ataque
# ---------------------------------------------------------------------

func _decidir(dist: float) -> void:
	var alvo := lutador.alvo
	# Voador sobe quando o inimigo encosta (fica fora de golpes de área e investidas).
	if lutador.dados.voa and dist < 4.5 and not lutador.no_alto() and rng.randf() < 0.6:
		lutador.pular()
		return
	if deve_errar():
		_errar()
		return
	# A4: sem Cântico no MVP; a IA só canta com cantico_habilitado nos ajustes (Vertical Slice).
	if perfil.usa_cantico and lutador.ajustes.cantico_habilitado and lutador.cantico.pode_iniciar():
		var cantico := lutador.cantico.dados
		if cantico.tipo == "cura" and lutador.energia < lutador.energia_max * 0.45 and dist > 7.0:
			lutador.iniciar_cantico()
			return
		if cantico.tipo == "dano" and dist < cantico.alcance * 0.8 and rng.randf() < perfil.chance_cantico_dano:
			lutador.iniciar_cantico()
			return
		if cantico.tipo == "escudo" and lutador.escudo <= 0.0 and lutador.energia < lutador.energia_max * 0.75 \
				and dist > 5.0 and rng.randf() < perfil.chance_cantico_escudo:
			lutador.iniciar_cantico()
			return

	# Terreno (regra 16): com a chance do nível, procura um perigo perto do alvo para empurrá-lo nele.
	# Chance 0 não consome o gerador (a IA sem perfil segue igual).
	_dir_perigo = Vector3.ZERO
	var surpresa: Armadilha = null
	var no_tiro: Armadilha = null
	if perfil.chance_terreno > 0.0 and Sorteio.chance(perfil.chance_terreno, rng):
		_dir_perigo = direcao_perigo_do_alvo()
		# Gêiser ou redemoinho pronto perto do alvo, com a IA fora dele: vale mais o golpe de área que o aciona.
		if arena != null:
			surpresa = arena.armadilha_pronta_em(alvo.global_position)
			if surpresa != null and surpresa.distancia(lutador.global_position) <= surpresa.alcance():
				surpresa = null
			# Pilar instável ou torre de choque no caminho do tiro, com o alvo ao alcance: atirar nela pega o alvo.
			no_tiro = arena.armadilha_no_tiro(lutador.global_position, alvo.global_position)
	var para_alvo := alvo.global_position - lutador.global_position
	para_alvo.y = 0.0
	para_alvo = para_alvo.normalized()

	# Candidatos: as cartas da mão (índices 0..2) e as assinaturas prontas (TAMANHO + índice).
	var melhor := -1
	var melhor_nota := -INF
	for i in MaoCartas.TAMANHO + lutador.assinaturas.size():
		var atk: PoderDados = null
		if i < MaoCartas.TAMANHO:
			if lutador.mao.pode_usar(i):
				atk = lutador.mao.slots[i]
		elif lutador.assinatura_pronta(i - MaoCartas.TAMANHO):
			atk = lutador.assinaturas[i - MaoCartas.TAMANHO]
		if atk == null:
			continue
		if dist > _alcance(atk) or not _util_contra_alvo(atk):
			continue
		# Não atira em pilar: precisa de linha de visão (menos na armadilha que pegaria o alvo).
		if atk.arquetipo == "projetil" and arena and no_tiro == null and not arena.linha_livre(lutador.centro(), alvo.centro()):
			continue
		var nota := atk.custo + rng.randf() * 2.0
		if atk.condicao and atk.condicao.avaliar(lutador, alvo):
			nota += perfil.peso_condicao
		if i >= MaoCartas.TAMANHO:
			nota += perfil.peso_assinatura
		if _dir_perigo != Vector3.ZERO and empurra(atk) and para_alvo.dot(_dir_perigo) > 0.5:
			nota += perfil.peso_empurrar_perigo
		if no_tiro != null and atk.arquetipo == "projetil":
			nota += perfil.peso_empurrar_perigo
		if surpresa != null and atk.arquetipo in ["area", "salto"] \
				and surpresa.distancia(alvo.global_position) <= atk.raio() + surpresa.distancia_de_golpe():
			nota += perfil.peso_empurrar_perigo
		if alvo.cantando():
			nota += 4.0
		if _rapido() and atk.arquetipo == "projetil":
			nota += 1.5
		# Alvo atordoado ou no meio de um golpe não desvia: hora dos golpes com aviso longo.
		if (alvo.atordoado() or alvo.acao_atual() != "") and atk.arquetipo in ["area", "salto"]:
			nota += 2.0
		if nota > melhor_nota:
			melhor_nota = nota
			melhor = i
	if melhor >= MaoCartas.TAMANHO:
		lutador.usar_assinatura(melhor - MaoCartas.TAMANHO)
	elif melhor >= 0:
		lutador.usar_carta(melhor)
	elif dist <= Lutador.ALCANCE_BASICO * maxf(lutador.escala, alvo.escala) and not alvo.no_alto():
		lutador.ataque_basico()


## Lê o nível do NPC (taxa de erro, tempo de pensar, esquiva e perfil) dos dados (ia-de-duelista.md AC 11–13).
func configurar_npc(npc: NpcDados) -> void:
	taxa_erro = npc.taxa_erro
	pensar_min = npc.pensar_min
	pensar_max = npc.pensar_max
	mult_esquiva = npc.mult_esquiva
	perfil = npc.perfil if npc.perfil != null else PerfilIA.new()


## Golpe que tira o alvo do lugar: investida ou empurrão no acerto (regra 16, "cartas com empurrar").
static func empurra(atk: PoderDados) -> bool:
	return atk.arquetipo == "investida" or atk.empurrao > 0.0


## Direção plana do alvo para o centro do perigo (perfil.perigos_alvo) cuja borda está a menos de
## perfil.distancia_perigo dele; ZERO se não houver (ou se o alvo já está dentro dele).
func direcao_perigo_do_alvo() -> Vector3:
	if arena == null:
		return Vector3.ZERO
	var alvo_pos := lutador.alvo.global_position
	var melhor := Vector3.ZERO
	var melhor_dist := perfil.distancia_perigo
	for p in arena.perigos():
		if not perfil.perigos_alvo.has(p.tipo):
			continue
		var ate := p.global_position - alvo_pos
		ate.y = 0.0
		var borda := ate.length() - p.raio
		if borda > 0.0 and borda < melhor_dist:
			melhor_dist = borda
			melhor = ate.normalized()
	return melhor


## true = esta decisão sai errada. Não consome o gerador com taxa 0 (simulações seguem iguais).
func deve_errar() -> bool:
	return taxa_erro > 0.0 and Sorteio.chance(taxa_erro, rng)


## Erro do Novato: usa a primeira carta pronta sem olhar alcance nem linha de visão (pode errar o golpe).
func _errar() -> void:
	for i in MaoCartas.TAMANHO:
		if lutador.mao.pode_usar(i):
			lutador.usar_carta(i)
			return


## Contra um alvo voando alto, só projéteis alcançam.
func _util_contra_alvo(atk: PoderDados) -> bool:
	return not lutador.alvo.no_alto() or atk.arquetipo == "projetil"


func _alcance(atk: PoderDados) -> float:
	match atk.arquetipo:
		"area":
			if atk.area_lancada():
				return atk.alcance + atk.raio() * 0.5
			return atk.raio() * 0.85
		"investida":
			return atk.velocidade_investida() * atk.duracao_investida(Lutador.DURACAO_INVESTIDA) + 0.5
	return float(ALCANCES.get(atk.arquetipo, 3.0))


func _cartas_prontas() -> int:
	var total := 0
	for i in MaoCartas.TAMANHO:
		if lutador.mao.pode_usar(i) and _util_contra_alvo(lutador.mao.slots[i]):
			total += 1
	return total


func _rapido() -> bool:
	return lutador.atributo("agilidade") >= lutador.alvo.atributo("agilidade") + MARGEM_RAPIDO


# ---------------------------------------------------------------------
# Esquiva
# ---------------------------------------------------------------------

func _checar_esquiva(dist: float) -> void:
	if not lutador.pode_agir() or lutador.esquiva_recarga > 0.0:
		return
	var chance := clampf(lutador.atributo("agilidade") / 180.0, 0.15, 0.55) * mult_esquiva
	# Investidas, saltos e golpes corpo a corpo vindo na sua direção.
	var alvo := lutador.alvo
	if _reacao_t <= 0.0 and alvo.acao_atual() in ["investida", "salto", "basico"] and dist < 6.0:
		_reacao_t = 0.8
		if rng.randf() < _com_teto(chance * (1.3 if _rapido() else 0.8)):
			var para_alvo := (alvo.global_position - lutador.global_position).normalized()
			var lado := Vector3(-para_alvo.z, 0.0, para_alvo.x) * _lateral
			lutador.esquivar(lado - para_alvo * 0.5)
			_apos_esquiva()
			return
	# Projéteis.
	for no in get_tree().get_nodes_in_group("projeteis"):
		var proj := no as Projetil
		if proj == null or proj.alvo != lutador or proj.has_meta("ia_viu"):
			continue
		if proj.global_position.distance_to(lutador.centro()) < 6.0:
			proj.set_meta("ia_viu", true)
			if rng.randf() < _com_teto(chance):
				var lado := proj.direcao.cross(Vector3.UP).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
				lutador.esquivar(lado)
				_apos_esquiva()
				return


## Chance de esquiva com o teto do perfil (fórmula chance_esquiva: teto 0,7). Teto 1 = sem teto.
func _com_teto(chance: float) -> float:
	return minf(chance, perfil.teto_esquiva) if perfil.teto_esquiva < 1.0 else chance


## Chance de esquiva desta IA contra um golpe (fórmula chance_esquiva completa, com o teto do perfil).
func chance_esquiva() -> float:
	var base := clampf(lutador.atributo("agilidade") / 180.0, 0.15, 0.55) * mult_esquiva
	return _com_teto(base * (1.3 if _rapido() else 0.8))


## Contra-ataque (regra 13, Mestre): depois de esquivar, pensa de novo logo.
func _apos_esquiva() -> void:
	if perfil.contra_ataca and lutador.esquivando():
		_pensar_t = minf(_pensar_t, perfil.atraso_contra_ataque)


# ---------------------------------------------------------------------
# Leitura do aviso (perfil.le_aviso; regra 13: Duelista e Mestre)
# ---------------------------------------------------------------------

## Ouve o poder_usado do alvo atual; o aviso pendente é conferido a cada quadro.
func _ler_aviso(delta: float) -> void:
	var alvo := lutador.alvo
	if alvo != _alvo_lido:
		if is_instance_valid(_alvo_lido) and _alvo_lido.poder_usado.is_connected(_ao_alvo_usar_poder):
			_alvo_lido.poder_usado.disconnect(_ao_alvo_usar_poder)
		_alvo_lido = alvo
		_alvo_lido.poder_usado.connect(_ao_alvo_usar_poder)
	if _aviso_t == INF:
		return
	_aviso_t -= delta
	if _aviso_t > perfil.janela_aviso:
		return
	_aviso_t = INF
	if not dentro_do_aviso() or not lutador.pode_agir() or lutador.esquiva_recarga > 0.0:
		return
	if rng.randf() < chance_esquiva():
		var fora := lutador.global_position - _aviso_centro
		fora.y = 0.0
		if fora.length() < 0.3:
			var para_alvo := lutador.direcao_plana_para(alvo)
			fora = Vector3(-para_alvo.z, 0.0, para_alvo.x) * _lateral
		lutador.esquivar(fora)
		_apos_esquiva()


## Aviso de área ou de salto do oponente: guarda o centro, o raio e quanto falta para o impacto.
func _ao_alvo_usar_poder(atk: PoderDados, _assinatura: bool) -> void:
	var alvo := lutador.alvo
	if alvo == null or not atk.arquetipo in ["area", "salto"]:
		return
	_aviso_raio = atk.raio()
	_aviso_t = alvo.tempo_preparo(atk)
	match atk.arquetipo:
		"salto":
			# O salto cai colado em quem é o alvo dele (esta IA).
			_aviso_centro = lutador.global_position
			_aviso_t += alvo.ajustes.duracao_salto
		"area":
			_aviso_centro = alvo.global_position
			if atk.area_lancada():
				var d := lutador.global_position - alvo.global_position
				d.y = 0.0
				_aviso_centro = alvo.global_position + d.limit_length(atk.alcance)


## true = a IA está dentro do círculo do aviso pendente (com a folga do perfil).
func dentro_do_aviso() -> bool:
	var d := lutador.global_position - _aviso_centro
	d.y = 0.0
	return d.length() <= _aviso_raio + perfil.folga_aviso
