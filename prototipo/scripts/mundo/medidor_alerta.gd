class_name MedidorAlerta
extends RefCounted
## Medidor de alerta de UMA criatura sobre o explorador (percepcao-e-furtividade.md, regras 1, 5–7, 10, 11; States
## and Transitions). Só estado e regras, sem cena: recebe o que a criatura percebeu no passo (visão, proximidade e
## os ruídos acumulados desde o passo anterior) e devolve a faixa. A PercepcaoCriatura alimenta; a IA lê.

## A faixa mudou (RegrasPercepcao.CALMA / DESCONFIADA / ALERTA / PROCURANDO).
signal estado_mudou(novo: StringName, anterior: StringName)
## O medidor chegou a 100 (a Região faz o chamado de alerta, regra 10).
signal entrou_alerta()
## Saiu do Alerta (4 s fora de vista ou longe demais): a IA procura na última posição vista.
signal perdeu_rastro(ultima_posicao: Vector3)

var ajustes: AjustesPercepcao
## 0 a 100.
var medidor := 0.0
var estado: StringName = RegrasPercepcao.CALMA
## Última posição em que o explorador foi visto (Alerta) ou percebido (visão, proximidade ou ruído).
var ultima_posicao := Vector3.ZERO
## true depois de perceber algo ao menos uma vez (ultima_posicao vale).
var tem_posicao := false
## Segundos sem perceber nada / fora de vista no Alerta.
var sem_perceber := 0.0
var fora_de_vista := 0.0

## Tempo (s) que falta da calma depois de desistir (fora do território): nada é percebido.
var calma := 0.0
var _ruido := 0.0
var _ruido_ponto := Vector3.ZERO
var _tem_ruido := false


func _init(p_ajustes: AjustesPercepcao = null) -> void:
	ajustes = p_ajustes if p_ajustes else AjustesPercepcao.padrao()


## Soma o ganho de um evento de ruído (já calculado por RegrasPercepcao.ganho_ruido); entra no próximo passo().
func ouvir(ganho: float, ponto: Vector3) -> void:
	if ganho <= 0.0:
		return
	_ruido += ganho
	_ruido_ponto = ponto
	_tem_ruido = true


## Um passo de `dt` s. viu: o explorador está no cone, no alcance, com linha de visão e visível (não escondido além
## de 3 m). ganho_visao e ganho_prox são por segundo (0 se não se aplicam). distancia: criatura → explorador.
func passo(dt: float, viu: bool, ganho_visao: float, sentiu: bool, ganho_prox: float, posicao_explorador: Vector3,
		distancia: float) -> StringName:
	if calma > 0.0:
		calma = maxf(0.0, calma - dt)
		_ruido = 0.0
		_tem_ruido = false
		return estado
	var ganho := _ruido
	if viu:
		ganho += ganho_visao * dt
	if sentiu:
		ganho += ganho_prox * dt
	var ponto := posicao_explorador if (viu or sentiu) else _ruido_ponto
	var percebeu := ganho > 0.0
	_ruido = 0.0
	var tinha_ruido := _tem_ruido
	_tem_ruido = false
	if estado == RegrasPercepcao.ALERTA:
		# Regra 7: fica em 100 enquanto vê; 4 s fora de vista ou longe demais soltam (vai a 60).
		if distancia > ajustes.distancia_soltar:
			_soltar()
		elif viu:
			fora_de_vista = 0.0
			ultima_posicao = posicao_explorador
			tem_posicao = true
		else:
			fora_de_vista += dt
			if fora_de_vista >= ajustes.tempo_perder_rastro:
				_soltar()
		return estado
	if percebeu:
		medidor = minf(ajustes.medidor_max, medidor + ganho)
		sem_perceber = 0.0
		if viu or sentiu or tinha_ruido:
			ultima_posicao = ponto
			tem_posicao = true
	else:
		sem_perceber += dt
		if sem_perceber >= ajustes.espera_esvazia:
			medidor = maxf(0.0, medidor - ajustes.taxa_esvazia * dt)
	_atualizar(viu)
	return estado


## Chamado de alerta (regra 10): +bonus (fica no mínimo Desconfiada); o esvaziamento recomeça a contar.
func receber_chamado(bonus: float, ponto: Vector3) -> void:
	if estado == RegrasPercepcao.ALERTA or calma > 0.0:
		return
	medidor = minf(ajustes.medidor_max, maxf(medidor + bonus, ajustes.limiar_desconfiada))
	sem_perceber = 0.0
	ultima_posicao = ponto
	tem_posicao = true
	_atualizar(false)


## Põe o medidor num valor (impacto_direto numa criatura dormindo: 60, A5).
func definir(valor: float, ponto: Vector3) -> void:
	medidor = clampf(valor, 0.0, ajustes.medidor_max)
	sem_perceber = 0.0
	ultima_posicao = ponto
	tem_posicao = true
	_atualizar(false)


## Desiste (saiu do território): zera, volta a Calma e fica `ajustes.calma_apos_desistir` s sem perceber nada.
func desistir() -> void:
	zerar()
	calma = ajustes.calma_apos_desistir


## Zera tudo (derrota do explorador; região recarregada).
func zerar() -> void:
	medidor = 0.0
	sem_perceber = 0.0
	fora_de_vista = 0.0
	_ruido = 0.0
	_tem_ruido = false
	tem_posicao = false
	_mudar(RegrasPercepcao.CALMA)


## 0..1 do medidor (anel do ícone "?").
func fracao() -> float:
	return medidor / ajustes.medidor_max


func _soltar() -> void:
	medidor = ajustes.medidor_apos_alerta
	fora_de_vista = 0.0
	sem_perceber = 0.0
	_mudar(RegrasPercepcao.PROCURANDO)
	perdeu_rastro.emit(ultima_posicao)


func _atualizar(viu: bool) -> void:
	var f := RegrasPercepcao.faixa(medidor, ajustes)
	if f == RegrasPercepcao.DESCONFIADA and estado == RegrasPercepcao.PROCURANDO and not viu:
		return
	if f == RegrasPercepcao.ALERTA and estado != RegrasPercepcao.ALERTA:
		fora_de_vista = 0.0
		_mudar(f)
		entrou_alerta.emit()
		return
	_mudar(f)


func _mudar(novo: StringName) -> void:
	if novo == estado:
		return
	var antes := estado
	estado = novo
	estado_mudou.emit(novo, antes)
