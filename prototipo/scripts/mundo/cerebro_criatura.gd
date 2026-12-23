class_name CerebroCriatura
extends Node
## Cérebro da criatura (ADR-0010 §2–3; ia-de-criatura.md). Máquina de estados por prioridade, reavaliada no tick de
## 10 Hz que só o AgendadorIA chama: fica no primeiro comportamento da tabela PRIORIDADE que se aplica.
## Rotina (passeio entre pontos de interesse), Reagindo (travado enquanto prepara e anuncia um poder, espontâneo ou
## em resposta a um estímulo) e Investigando (vai até o ponto de um estímulo médio). Consome os estímulos da
## Provocação (provocacao-e-estimulos.md, regras 3, 4 e 16): atenua pela distância e pela habituação e reage pela
## faixa. Percepção (percepcao-e-furtividade.md; ia-de-criatura.md, regras 9–12): Desconfiada investiga a direção
## percebida devagar; Procurando vai à última posição vista; Alerta age pelo temperamento (Arisca foge e sai de cena
## além de 30 m, Territorial persegue e ataca, Curiosa segue a 8–10 m e só ataca encurralada ou provocada).
## Dormindo (regra 4): no período oposto ao favorito e tranquila, fica parada, não usa habilidades e a Percepção não
## vê e ouve pela metade; acorda com um estímulo forte, com o medidor em Desconfiada ou com uma pedra que acerta, e
## leva tempo_levantar s para se levantar.

enum Comportamento { DORMINDO, ALERTA, REAGINDO, INVESTIGANDO, ROTINA }

## Ordem de avaliação, da maior para a menor prioridade.
const PRIORIDADE: Array[Comportamento] = [
	Comportamento.DORMINDO, Comportamento.ALERTA, Comportamento.REAGINDO, Comportamento.INVESTIGANDO,
	Comportamento.ROTINA,
]
const NOMES: Dictionary = {
	Comportamento.DORMINDO: &"dormindo", Comportamento.ALERTA: &"alerta", Comportamento.REAGINDO: &"reagindo",
	Comportamento.INVESTIGANDO: &"investigando", Comportamento.ROTINA: &"rotina",
}

signal comportamento_mudou(novo: StringName)
## Um estímulo foi avaliado: intensidade percebida e faixa (RegrasProvocacao.NOTAR/INVESTIGAR/REAGIR/DESCARTADO).
signal estimulo_avaliado(tipo: StringName, percebida: float, faixa: StringName)
## A criatura vai usar um poder em `segundos` (reação a um estímulo, ou aviso antes do poder espontâneo).
signal preparando_poder(segundos: float)

var criatura: Criatura
var executor: ExecutorPoder
var ajustes: AjustesCriatura
var rng: RandomNumberGenerator
var pontos: PackedVector3Array = PackedVector3Array()
var comportamento: Comportamento = Comportamento.ROTINA
## Tempo de jogo somado pelos ticks (s).
var tempo_total := 0.0
## Primeiro intervalo espontâneo sorteado ao nascer (renascimento semeado).
var primeiro_intervalo := 0.0
## Ponto de interesse atual.
var destino := Vector3.ZERO
## Modificadores (Marco B: fúria e auge pelo relógio).
var enfurecida := false
var auge := false
## Sentidos sobre o explorador (a Criatura liga; null nos testes de regra e sem explorador).
var percepcao: PercepcaoCriatura
## O período atual é de sono para a espécie (a Criatura atualiza na virada, RegrasCriatura.periodo_de_sono).
var periodo_de_sono := false
## Segundos que ainda faltam para terminar de se levantar (0 = de pé).
var levantando := 0.0

var _vigilia := 0.0

var _espontaneo_restante := 0.0
var _indice_ponto := -1
var _esperando := false
var _espera := 0.0
var _trajeto := 0.0
var _retomar := false
## Habituação: tipo do estímulo -> tempos (tempo_total) dos estímulos recebidos na janela.
var _habito: Dictionary = {}
var _reacao_pendente := false
var _reacao_restante := 0.0
var _reacao_poder: PoderDados
var _reacao_ponto := Vector3.ZERO
var _investigar_restante := 0.0
var _investigar_ponto := Vector3.ZERO
var _investigar_andando := false
var _avisou_espontaneo := false
var _golpe_restante := 0.0
var _rota_restante := 0.0
## Curiosa que levou um impacto_direto em Alerta ataca (regra 10) até sair do Alerta.
var _provocada := false


## Chamado por Criatura.configurar(). c pode ser null nos testes de regra.
func configurar(c: Criatura, p_executor: ExecutorPoder, p_ajustes: AjustesCriatura, p_rng: RandomNumberGenerator,
		p_pontos: PackedVector3Array) -> void:
	criatura = c
	executor = p_executor
	ajustes = p_ajustes
	rng = p_rng
	pontos = p_pontos
	comportamento = Comportamento.ROTINA
	tempo_total = 0.0
	primeiro_intervalo = RegrasCriatura.primeiro_intervalo(ajustes, rng)
	_espontaneo_restante = primeiro_intervalo
	_indice_ponto = -1
	_esperando = false
	_retomar = false
	_habito.clear()
	_reacao_pendente = false
	_reacao_poder = null
	_investigar_restante = 0.0
	_avisou_espontaneo = false
	_golpe_restante = 0.0
	_rota_restante = 0.0
	_provocada = false
	levantando = 0.0
	_vigilia = 0.0
	_ir_para_proximo()


## Só o AgendadorIA chama.
func tick(dt: float) -> void:
	if criatura != null and criatura.conduzida:
		return
	tempo_total += dt
	_espontaneo_restante -= dt
	_golpe_restante = maxf(0.0, _golpe_restante - dt)
	_rota_restante -= dt
	if criatura != null and criatura.fora_de_cena:
		return
	# A Arisca em fuga que passou de 30 m sai de cena (A5) antes que a Percepção solte o Alerta pela mesma distância.
	if comportamento == Comportamento.ALERTA and _arisca_longe():
		criatura.sair_de_cena()
		return
	_vigilia = maxf(0.0, _vigilia - dt)
	if percepcao != null:
		percepcao.tick(dt)
	_mudar_para(_avaliar())
	if comportamento == Comportamento.DORMINDO:
		# Dormindo: parada e sem contar o tempo do poder espontâneo.
		_espontaneo_restante += dt
		_retomar = true
		if criatura != null:
			criatura.parar()
			criatura.velocidade = 0.0
		return
	if levantando > 0.0:
		levantando = maxf(0.0, levantando - dt)
		_espontaneo_restante += dt
		_retomar = true
		if criatura != null:
			criatura.parar()
			criatura.velocidade = 0.0
		return
	if criatura != null:
		criatura.velocidade = _velocidade_do(comportamento)
	match comportamento:
		Comportamento.ALERTA:
			_tick_alerta(dt)
		Comportamento.REAGINDO:
			_tick_reagindo(dt)
		Comportamento.INVESTIGANDO:
			_tick_investigando(dt)
		_:
			_tick_rotina(dt)


## Acorda a criatura dormindo (estímulo forte ou pedra): fica acordada por vigilia_apos_acordar e, com sentidos,
## Desconfiada olhando para `foco`.
func acordar(foco: Vector3) -> void:
	if comportamento != Comportamento.DORMINDO:
		return
	_vigilia = ajustes.vigilia_apos_acordar
	if percepcao != null and percepcao.medidor.medidor < percepcao.ajustes.limiar_desconfiada:
		percepcao.medidor.definir(percepcao.ajustes.limiar_desconfiada, foco)
	if criatura != null:
		criatura.olhar_para(foco)
	_mudar_para(_avaliar())


## true dormindo.
func dormindo() -> bool:
	return comportamento == Comportamento.DORMINDO


## Volta à Rotina sem pendências (a criatura voltou à cena ou o explorador foi derrotado).
func voltar_a_rotina() -> void:
	_reacao_pendente = false
	_reacao_poder = null
	_investigar_restante = 0.0
	_provocada = false
	_retomar = true
	_mudar_para(Comportamento.ROTINA)


func comportamento_atual() -> StringName:
	return NOMES[comportamento]


## Recálculo no sinal de virada (R11): no auge, o poder espontâneo vem mais rápido (f_ritmo_auge) e a recarga do
## executor cai (ia-de-criatura.md; R8). A criatura chama com o estado do momento lido do relógio.
func recalcular_estado(no_auge: bool = false) -> void:
	auge = no_auge
	if executor:
		executor.auge = auge


## Segundos até o próximo poder espontâneo.
func espontaneo_restante() -> float:
	return _espontaneo_restante


## Recebe um estímulo da Provocação e devolve a faixa da reação (RegrasProvocacao). Fora do raio: NENHUMA, e não
## conta. Em "Reagindo": DESCARTADO, mas conta para a habituação (regra 16, A5). REAGIR prepara um poder em
## atraso_reacao segundos, virada para a origem; sem poder pronto, cai para INVESTIGAR. Nunca fere a criatura.
func receber_estimulo(e: Estimulo) -> StringName:
	if ajustes == null or e == null:
		return RegrasProvocacao.NENHUMA
	# A5: um impacto_direto numa criatura dormindo põe o medidor em 60 (Desconfiada) e a acorda.
	if comportamento == Comportamento.DORMINDO and e.tipo == Estimulo.IMPACTO_DIRETO and percepcao != null:
		percepcao.medidor.definir(percepcao.ajustes.medidor_impacto_dormindo, e.origem if e.tem_origem else e.posicao)
	var d: float = 0.0
	if e.raio > 0.0:
		var pos: Vector3 = criatura.global_position if criatura else Vector3.ZERO
		d = pos.distance_to(e.posicao)
		if d >= e.raio:
			return RegrasProvocacao.NENHUMA
	var antigos: PackedFloat64Array = _habito.get(e.tipo, PackedFloat64Array())
	var recentes := PackedFloat64Array()
	for t: float in antigos:
		if tempo_total - t <= ajustes.habito_janela:
			recentes.append(t)
	var n: int = recentes.size()
	recentes.append(tempo_total)
	_habito[e.tipo] = recentes
	var percebida: float = RegrasProvocacao.intensidade_percebida(e.intensidade, d, e.raio, n, ajustes.habito_base)
	# Dormindo: não reage com habilidade; um estímulo forte (ou a pedra que acerta) só acorda.
	if comportamento == Comportamento.DORMINDO:
		if percebida >= ajustes.limiar_acordar or e.tipo == Estimulo.IMPACTO_DIRETO:
			acordar(e.origem if e.tem_origem else e.posicao)
		estimulo_avaliado.emit(e.tipo, percebida, RegrasProvocacao.NOTAR)
		return RegrasProvocacao.NOTAR
	# Em Alerta a criatura cuida do explorador: o estímulo só conta para a habituação; a pedra que acerta uma Curiosa
	# a provoca (regra 10).
	if _em_alerta():
		if e.tipo == Estimulo.IMPACTO_DIRETO:
			_provocada = true
		estimulo_avaliado.emit(e.tipo, percebida, RegrasProvocacao.DESCARTADO)
		return RegrasProvocacao.DESCARTADO
	if _reacao_pendente or comportamento == Comportamento.REAGINDO or (executor != null and executor.ocupado()):
		estimulo_avaliado.emit(e.tipo, percebida, RegrasProvocacao.DESCARTADO)
		return RegrasProvocacao.DESCARTADO
	var faixa: StringName = RegrasProvocacao.faixa(percebida, ajustes.limiar_investigar, ajustes.limiar_reagir)
	var foco: Vector3 = e.origem if e.tem_origem else e.posicao
	if faixa == RegrasProvocacao.REAGIR:
		var poder: PoderDados = _escolher_usavel()
		if poder == null:
			faixa = RegrasProvocacao.INVESTIGAR
		else:
			_reacao_pendente = true
			_reacao_restante = ajustes.atraso_reacao
			_reacao_poder = poder
			_reacao_ponto = foco
			_investigar_restante = 0.0
			if criatura:
				criatura.parar()
				criatura.olhar_para(foco)
			_retomar = true
			_mudar_para(Comportamento.REAGINDO)
			preparando_poder.emit(ajustes.atraso_reacao)
	if faixa == RegrasProvocacao.INVESTIGAR:
		_investigar_restante = ajustes.tempo_investigar
		_investigar_ponto = foco
		# A pedra que acertou não deixa ponto para visitar: a criatura só encara de onde ela veio.
		_investigar_andando = not e.tem_origem
		if criatura:
			if _investigar_andando:
				criatura.ir_para(e.posicao)
			else:
				criatura.parar()
				criatura.olhar_para(foco)
		_retomar = true
		_mudar_para(Comportamento.INVESTIGANDO)
	elif faixa == RegrasProvocacao.NOTAR and criatura:
		criatura.olhar_para(e.posicao)
	estimulo_avaliado.emit(e.tipo, percebida, faixa)
	return faixa


func _avaliar() -> Comportamento:
	for c: Comportamento in PRIORIDADE:
		if _aplica(c):
			return c
	return Comportamento.ROTINA


func _aplica(c: Comportamento) -> bool:
	match c:
		Comportamento.REAGINDO:
			return _reacao_pendente or (executor != null and executor.ocupado())
		Comportamento.ALERTA:
			return _em_alerta()
		Comportamento.INVESTIGANDO:
			return _investigar_restante > 0.0 or _desconfiada()
		Comportamento.ROTINA:
			return true
		Comportamento.DORMINDO:
			return _pode_dormir()
	return false


## Dorme no período de sono quando está tranquila: em Rotina (ou já dormindo), sem poder pendente, sem investigar,
## Calma e fora da vigília depois de acordar (condição contínua, A5).
func _pode_dormir() -> bool:
	if criatura != null and criatura.perdida:
		return false
	if not periodo_de_sono or _vigilia > 0.0 or levantando > 0.0:
		return false
	if comportamento != Comportamento.ROTINA and comportamento != Comportamento.DORMINDO:
		return false
	if _reacao_pendente or _investigar_restante > 0.0 or (executor != null and executor.ocupado()):
		return false
	return percepcao == null or percepcao.estado() == RegrasPercepcao.CALMA


func _arisca_longe() -> bool:
	if criatura == null or percepcao == null or not is_instance_valid(percepcao.alvo):
		return false
	var temp := RegrasCriatura.temperamento_efetivo(criatura.especie.temperamento if criatura.especie else &"",
			criatura.ferida)
	if temp != RegrasCriatura.ARISCA:
		return false
	var p := percepcao.alvo.global_position - criatura.global_position
	return Vector2(p.x, p.z).length() >= ajustes.distancia_fora_de_cena


func _em_alerta() -> bool:
	return percepcao != null and percepcao.estado() == RegrasPercepcao.ALERTA


func _desconfiada() -> bool:
	if percepcao == null:
		return false
	var e := percepcao.estado()
	return (e == RegrasPercepcao.DESCONFIADA or e == RegrasPercepcao.PROCURANDO) and percepcao.medidor.tem_posicao


func _velocidade_do(c: Comportamento) -> float:
	match c:
		Comportamento.ALERTA:
			return ajustes.velocidade_alerta
		Comportamento.INVESTIGANDO:
			return ajustes.velocidade_cautela if _investigar_restante <= 0.0 and _desconfiada() else 0.0
	return 0.0


func _mudar_para(novo: Comportamento) -> void:
	if novo == comportamento:
		return
	if comportamento == Comportamento.ALERTA:
		_provocada = false
		_retomar = true
	if comportamento == Comportamento.DORMINDO:
		# Acordou (estímulo, medidor ou o período virou): levanta e fica um tempo sem dormir de novo.
		levantando = ajustes.tempo_levantar
		_vigilia = maxf(_vigilia, ajustes.vigilia_apos_acordar)
	comportamento = novo
	comportamento_mudou.emit(comportamento_atual())


func _tick_reagindo(dt: float) -> void:
	if criatura:
		criatura.parar()
	_retomar = true
	if not _reacao_pendente:
		return
	_reacao_restante -= dt
	if _reacao_restante > 0.0001:
		return
	_reacao_pendente = false
	if executor != null and executor.pode_usar(_reacao_poder):
		var especie: MonstroDados = criatura.especie if criatura else null
		_espontaneo_restante = RegrasCriatura.intervalo_espontaneo(especie, enfurecida, auge, ajustes, rng)
		_avisou_espontaneo = false
		executor.usar(_reacao_poder, _reacao_ponto)


func _tick_investigando(dt: float) -> void:
	_investigar_restante -= dt
	_retomar = true
	if criatura == null:
		return
	if _investigar_restante <= 0.0 and _desconfiada():
		_tick_desconfiada()
		return
	if _investigar_andando and criatura.chegou():
		_investigar_andando = false
		criatura.parar()
		criatura.olhar_para(_investigar_ponto)


func _tick_rotina(dt: float) -> void:
	if not _avisou_espontaneo and _espontaneo_restante > 0.0 \
			and _espontaneo_restante <= ajustes.aviso_previo_poder and _escolher_usavel(false) != null:
		_avisou_espontaneo = true
		preparando_poder.emit(_espontaneo_restante)
	if _espontaneo_restante <= 0.0 and _tentar_poder_espontaneo():
		return
	if criatura == null:
		return
	if _esperando:
		_espera -= dt
		if _espera <= 0.0:
			_esperando = false
			_ir_para_proximo()
		return
	if _retomar:
		_retomar = false
		criatura.ir_para(destino)
	_trajeto += dt
	if criatura.chegou() or _trajeto >= ajustes.tempo_max_trajeto:
		criatura.parar()
		_esperando = true
		_espera = rng.randf_range(ajustes.espera_ponto_min, ajustes.espera_ponto_max)


## Desconfiada (regra 9): vira para a direção percebida e anda devagar até ela; Procurando, vai à última posição
## vista. O destino é revisto a cada intervalo_rota_alerta; chegando, para e olha em volta.
func _tick_desconfiada() -> void:
	var alvo: Vector3 = percepcao.medidor.ultima_posicao
	if _rota_restante > 0.0:
		return
	_rota_restante = ajustes.intervalo_rota_alerta
	var d := Vector2(alvo.x - criatura.global_position.x, alvo.z - criatura.global_position.z).length()
	if d <= ajustes.raio_chegada * 2.0:
		criatura.parar()
		criatura.olhar_para(alvo)
	else:
		criatura.ir_para(alvo)


## Alerta (regra 10): o temperamento decide (a ferida age como Arisca, regra 11).
func _tick_alerta(_dt: float) -> void:
	_retomar = true
	if criatura == null or percepcao == null or not is_instance_valid(percepcao.alvo):
		return
	var expl: Vector3 = percepcao.alvo.global_position
	var pos := criatura.global_position
	var d := Vector2(expl.x - pos.x, expl.z - pos.z).length()
	var especie: MonstroDados = criatura.especie
	var temp := RegrasCriatura.temperamento_efetivo(especie.temperamento if especie else &"", criatura.ferida)
	match temp:
		RegrasCriatura.ARISCA:
			if _rota_restante <= 0.0:
				_rota_restante = ajustes.intervalo_rota_alerta
				criatura.ir_para(RegrasCriatura.ponto_fuga(pos, expl, ajustes))
		RegrasCriatura.TERRITORIAL:
			_atacar(d, expl, true)
		_:
			if _provocada or d < ajustes.curiosa_ataca:
				_atacar(d, expl, false)
				return
			var ponto := RegrasCriatura.ponto_curiosa(pos, expl, ajustes)
			if ponto == pos:
				criatura.parar()
				criatura.olhar_para(expl)
			elif _rota_restante <= 0.0:
				_rota_restante = ajustes.intervalo_rota_alerta
				criatura.ir_para(ponto)


## Persegue e golpeia (leve, a cada intervalo_golpe); a Territorial usa uma habilidade pronta quando o explorador está
## a até alcance_habilidade_ataque (regra 12: médio/pesado pelo custo).
func _atacar(d: float, expl: Vector3, com_habilidade: bool) -> void:
	if executor != null and executor.ocupado():
		criatura.parar()
		return
	var escala: float = criatura.especie.escala if criatura.especie else 1.0
	var alcance := ajustes.alcance_golpe * maxf(escala, 1.0)
	if com_habilidade and d > alcance and d <= ajustes.alcance_habilidade_ataque:
		var poder := _escolher_usavel()
		if poder != null:
			criatura.parar()
			criatura.olhar_para(expl)
			_espontaneo_restante = RegrasCriatura.intervalo_espontaneo(criatura.especie, enfurecida, auge, ajustes, rng)
			_avisou_espontaneo = false
			criatura.atacar_com(poder, expl)
			return
	if d <= alcance:
		criatura.parar()
		criatura.olhar_para(expl)
		if _golpe_restante <= 0.0:
			_golpe_restante = ajustes.intervalo_golpe
			criatura.golpear(ajustes.dano_leve)
		return
	if _rota_restante <= 0.0:
		_rota_restante = ajustes.intervalo_rota_alerta
		criatura.ir_para(expl)


## Assinatura pronta para usar agora (null se nenhuma). sortear = false devolve a primeira, sem gastar o gerador.
func _escolher_usavel(sortear: bool = true) -> PoderDados:
	if executor == null:
		return null
	var usaveis: Array = []
	for p: PoderDados in executor.assinaturas():
		if executor.pode_usar(p):
			usaveis.append(p)
	if usaveis.is_empty():
		return null
	if not sortear:
		return usaveis[0] as PoderDados
	return Sorteio.escolher(usaveis, rng) as PoderDados


func _tentar_poder_espontaneo() -> bool:
	var poder: PoderDados = _escolher_usavel()
	if poder == null:
		return false
	var especie: MonstroDados = criatura.especie if criatura else null
	_espontaneo_restante = RegrasCriatura.intervalo_espontaneo(especie, enfurecida, auge, ajustes, rng)
	_avisou_espontaneo = false
	var mira := Vector3.ZERO
	if criatura:
		criatura.parar()
		mira = criatura.global_position - criatura.global_basis.z * ajustes.distancia_mira_poder
	executor.usar(poder, mira)
	_retomar = true
	_mudar_para(Comportamento.REAGINDO)
	return true


## Parada num ponto de interesse, entre um trajeto e outro.
func esperando() -> bool:
	return comportamento == Comportamento.ROTINA and _esperando


## Troca os pontos de interesse e parte para um deles.
func trocar_pontos(novos: PackedVector3Array) -> void:
	pontos = novos
	_indice_ponto = -1
	_esperando = false
	_ir_para_proximo()


func _ir_para_proximo() -> void:
	_trajeto = 0.0
	if pontos.is_empty():
		return
	var i: int
	if _indice_ponto < 0 or pontos.size() == 1:
		i = rng.randi_range(0, pontos.size() - 1)
	else:
		i = rng.randi_range(0, pontos.size() - 2)
		if i >= _indice_ponto:
			i += 1
	_indice_ponto = i
	destino = pontos[i]
	if criatura:
		criatura.ir_para(destino)
