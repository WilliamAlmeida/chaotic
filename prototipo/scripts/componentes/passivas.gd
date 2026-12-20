class_name Passivas
extends Node
## A passiva do monstro (MonstroDados.passiva). O Lutador chama os ganchos nos momentos
## certos (esquivar, usar carta, causar/receber dano...) e cada passiva reage no seu.

var tipo := ""

var _t_sem_dano := 99.0
var _t_movendo := 0.0
var _rastro_quente := false
var _refrao := false
var _refracao := false
var _impulso_t := 0.0
var _armadura := false
var _corpo_duna_espera := 0.0
var _mergulho := false
var _instinto := false

@onready var _lutador: Lutador = owner


func processar(delta: float) -> void:
	_impulso_t = maxf(0.0, _impulso_t - delta)
	_corpo_duna_espera = maxf(0.0, _corpo_duna_espera - delta)
	_t_sem_dano += delta


## Passivas que dependem de "estar em movimento" (fora de ações).
func movimento(delta: float, horizontal: Vector3, sem_acao: bool) -> void:
	if horizontal.length() > 2.0 and sem_acao:
		_t_movendo += delta
		if tipo == "passo_sem_rastro" and _t_movendo >= 2.0 and not _armadura:
			_armadura = true
			_lutador.mostrar_texto("Passo sem Rastro", Color(1.0, 0.92, 0.6), 36)
	else:
		_t_movendo = 0.0


# --- Movimento e esquiva ---

## Impulso de Lasca: +30% de velocidade.
func mult_velocidade() -> float:
	return 1.3 if _impulso_t > 0.0 else 1.0


## Corrente Lateral: em movimento contínuo, a esquiva recarrega na metade do tempo...
func mult_recarga_esquiva() -> float:
	return 0.5 if _corrente_lateral() else 1.0


## ...e deixa invulnerável por mais tempo.
func invulnerabilidade_esquiva() -> float:
	var aj := _lutador.ajustes
	return aj.esquiva_invulneravel + (aj.esquiva_invulneravel_bonus if _corrente_lateral() else 0.0)


func ao_esquivar() -> void:
	if tipo == "instinto_felino":
		_instinto = true
	if tipo == "rastro_quente":
		_rastro_quente = true


## Rastro Quente: o próximo projétil depois de uma esquiva recarrega 20% mais rápido.
func ao_usar_carta(indice: int, atk: PoderDados) -> void:
	if _rastro_quente and atk.arquetipo == "projetil":
		_rastro_quente = false
		_lutador.mao.acelerar(indice, 0.8)


## Duplo Horizonte: imagem residual onde o salto começou.
func ao_saltar(inicio: Vector3) -> void:
	if tipo == "duplo_horizonte":
		_lutador.miragem_t = 1.5
		Efeitos.fantasma_do_lutador(_lutador, _lutador.dados.cor_detalhe, 0.8, inicio - _lutador.global_position)


## Mergulho Ígneo: ao descer do alto, a próxima investida ou salto bate mais forte.
func ao_fim_subida() -> void:
	if tipo == "mergulho_igneo":
		_mergulho = true
		_lutador.mostrar_texto("Mergulho Ígneo pronto", Color(1.0, 0.6, 0.3), 36)


# --- Dano ---

func dano_causado(valor: float, atk: PoderDados) -> float:
	var arquetipo := atk.arquetipo if atk else ""
	if tipo == "vantagem_altura" and _lutador.no_alto() and arquetipo == "projetil":
		valor *= 1.2
	if _instinto and arquetipo in ["basico", "investida"]:
		_instinto = false
		valor += 8.0
	if _mergulho and arquetipo in ["investida", "salto"]:
		_mergulho = false
		valor += 6.0
	return valor


func dano_recebido(valor: float, atk: PoderDados) -> float:
	match tipo:
		"crosta_termica":
			if _t_sem_dano >= 4.0:
				valor *= 0.65
				_lutador.mostrar_texto("Crosta!", Color(1.0, 0.6, 0.3), 40)
		"nucleo_pesado":
			if _lutador.is_on_floor() and atk and atk.arquetipo == "investida":
				valor *= 0.85
	return valor


func ao_receber_dano() -> void:
	_t_sem_dano = 0.0


## Refrão Ígneo: +20% de dano elemental em ataques de Brasa depois de um Cântico.
func mult_elemental(atk: PoderDados) -> float:
	if _refrao and atk.bonus_elemento.has("brasa") and _lutador.elementos.has("brasa"):
		_refrao = false
		return 1.2
	return 1.0


## Refração Tática: o primeiro ataque elemental após um Cântico tem a condição garantida.
func condicao_garantida(atk: PoderDados) -> bool:
	if _refracao and not atk.bonus_elemento.is_empty() and atk.condicao != null:
		_refracao = false
		return true
	return false


func ao_acertar(atk: PoderDados) -> void:
	if tipo == "impulso_de_lasca" and atk.arquetipo == "investida":
		_impulso_t = 2.0


func ao_concluir_cantico() -> void:
	if tipo == "refrao_igneo":
		_refrao = true
	elif tipo == "refracao_tatica":
		_refracao = true


# --- Controle ---

## Passo sem Rastro: a armadura acumulada anula um atordoamento.
func resistir_atordoamento() -> bool:
	if _armadura:
		_armadura = false
		return true
	return false


## Lastro Abissal: empurrões pela metade.
func mult_empurrao() -> float:
	return 0.5 if tipo == "lastro_abissal" else 1.0


## Corpo de Duna: resistir a um empurrão adianta a recarga de uma carta.
func ao_ser_empurrado(vetor: Vector3) -> void:
	if tipo == "corpo_de_duna" and vetor.length() > 1.0 and _corpo_duna_espera <= 0.0:
		_corpo_duna_espera = 1.5
		_lutador.mao.reduzir_maior_recarga(0.8)


## Memória das Ondas: recuperar Energia adianta a recarga de uma carta.
func ao_curar() -> void:
	if tipo == "memoria_das_ondas":
		_lutador.mao.reduzir_maior_recarga(0.6)


func _corrente_lateral() -> bool:
	return tipo == "corrente_lateral" and _t_movendo >= 2.0
