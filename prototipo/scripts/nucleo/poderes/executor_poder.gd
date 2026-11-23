class_name ExecutorPoder
extends Node
## Executor único de poderes (ADR-0009; poderes-assinatura.md regras 9 e A3). Nó filho do ator, com o perfil
## definido na cena. Pipeline de usar(): pode_usar → poder_anunciado (no INÍCIO do anúncio) → espera o anúncio do
## perfil → poder_executado → recarga (RegrasPoder.recarga). interromper() durante o anúncio cancela o efeito e
## inicia a recarga cheia; o anúncio já emitido continua valendo (o Scan conta, A3).
##
## Marco A: só o perfil CRIATURA está em uso, sem uso de combate (a criatura não ataca o Explorador) e sem uso de
## terreno; o executor nunca calcula dano. Uso de combate (arquétipos, `acertou`), terreno (EfeitoTerreno,
## alvo_terreno) e o perfil ECO (único que emite estímulo) entram no Marco B; o LUTA na migração do Lutador
## (Marco C, TD-001).

enum Perfil { LUTA, ECO, CRIATURA }

## Emitido no início do anúncio (Scan, HUD, telégrafo).
signal poder_anunciado(poder: PoderDados, ator: Node3D)
## Emitido quando o anúncio termina e o efeito acontece (ponto já resolvido).
signal poder_executado(poder: PoderDados, ator: Node3D, ponto: Vector3)
## Emitido quando um uso em anúncio é interrompido (a recarga começa cheia).
signal poder_interrompido(poder: PoderDados, ator: Node3D)
## Uso de combate acertou um alvo; o dono aplica a regra de dano (Marco B; nunca emitido no Marco A).
signal acertou(alvo: Node3D, poder: PoderDados)
## Recarga de uma assinatura mudou (s restantes).
signal recarga_mudou(poder: PoderDados, restante: float)

@export var perfil: Perfil = Perfil.CRIATURA

var ator: Node3D
var ajustes: AjustesPoderes
var rng: RandomNumberGenerator
var no_efeitos: Node3D
## Mente do ator (fator da recarga) e auge (×0,8 na criatura).
var mente := 0.0
var auge := false

var _canal: Object
var _assinaturas: Array[PoderDados] = []
var _recargas: Dictionary = {}
var _poder_atual: PoderDados
var _mira := Vector3.ZERO
var _anuncio_restante := 0.0


## Chamado pela raiz de composição. canal (CanalEstimulos) só é usado no perfil ECO (Marco B); null nos demais.
## no_efeitos recebe as cenas temporárias (pilar, ponte; Marco B); pode ser null no Marco A.
func configurar(p_ator: Node3D, p_ajustes: AjustesPoderes, p_rng: RandomNumberGenerator, canal: Object,
		p_no_efeitos: Node3D) -> void:
	ator = p_ator
	ajustes = p_ajustes
	rng = p_rng
	_canal = canal
	no_efeitos = p_no_efeitos
	# Carrega scripts e shaders dos efeitos aqui, fora do tick da IA (o telégrafo nasce dentro dele).
	EfeitoPoder.aquecer()


## Define as 1–2 assinaturas (a ordem é o slot) e a Mente; deixa todas prontas.
func definir_assinaturas(poderes: Array[PoderDados], p_mente: float) -> void:
	_assinaturas = poderes.duplicate()
	mente = p_mente
	reiniciar_round()


func assinaturas() -> Array[PoderDados]:
	return _assinaturas.duplicate()


## true se o poder é uma assinatura, nada está em anúncio e a recarga acabou.
func pode_usar(poder: PoderDados) -> bool:
	return poder != null and _assinaturas.has(poder) and _poder_atual == null and recarga_restante(poder) <= 0.0


## true durante o anúncio de um uso.
func ocupado() -> bool:
	return _poder_atual != null


## Poder em anúncio (null se nenhum).
func poder_atual() -> PoderDados:
	return _poder_atual


func usar(poder: PoderDados, mira: Vector3) -> void:
	if not pode_usar(poder):
		return
	_poder_atual = poder
	_mira = mira
	_anuncio_restante = duracao_anuncio()
	poder_anunciado.emit(poder, ator)
	# Efeito visual adiado para o fim do quadro: não entra no custo do tick da IA (agendador).
	_efeito_anuncio.call_deferred(poder, _anuncio_restante)
	if _anuncio_restante <= 0.0:
		_concluir()


## Duração do anúncio pelo perfil (ADR-0009 §1): CRIATURA 0,6 s; ECO nenhum; LUTA usa o aviso do arquétipo (Marco C).
func duracao_anuncio() -> float:
	if perfil == Perfil.CRIATURA:
		return ajustes.anuncio_duracao
	return 0.0


## Cancela o uso em anúncio; a recarga começa cheia (o poder foi gasto).
func interromper() -> void:
	if _poder_atual == null:
		return
	var p: PoderDados = _poder_atual
	_poder_atual = null
	_anuncio_restante = 0.0
	_iniciar_recarga(p)
	poder_interrompido.emit(p, ator)


## Todas as assinaturas prontas (R15); cancela o anúncio sem recarga.
func reiniciar_round() -> void:
	_poder_atual = null
	_anuncio_restante = 0.0
	for p: PoderDados in _assinaturas:
		_recargas[p] = 0.0
		recarga_mudou.emit(p, 0.0)


func recarga_restante(poder: PoderDados) -> float:
	return float(_recargas.get(poder, 0.0))


## Avança anúncio e recargas (chamado no _physics_process; os testes chamam direto).
func avancar(dt: float) -> void:
	for p: PoderDados in _assinaturas:
		var r: float = float(_recargas.get(p, 0.0))
		if r > 0.0:
			r = maxf(0.0, r - dt)
			_recargas[p] = r
			recarga_mudou.emit(p, r)
	if _poder_atual != null:
		_anuncio_restante -= dt
		if _anuncio_restante <= 0.0:
			_concluir()


func _physics_process(delta: float) -> void:
	avancar(delta)


func _concluir() -> void:
	var p: PoderDados = _poder_atual
	_poder_atual = null
	poder_executado.emit(p, ator, _mira)
	_efeito_execucao.call_deferred(p, _mira)
	_iniciar_recarga(p)


## Só aparência: o poder se formando em volta do ator (EfeitoPoder.mundo_anuncio).
func _efeito_anuncio(poder: PoderDados, duracao: float) -> void:
	if is_instance_valid(ator):
		EfeitoPoder.mundo_anuncio(_pai_efeitos(), ator, poder, duracao)


## Só aparência: o golpe acontecendo (EfeitoPoder.mundo_executar), sem dano.
func _efeito_execucao(poder: PoderDados, mira: Vector3) -> void:
	if is_instance_valid(ator):
		EfeitoPoder.mundo_executar(_pai_efeitos(), ator, poder, mira)


## Onde nascem os efeitos visuais do poder (só aparência; null em testes sem árvore = nenhum efeito).
func _pai_efeitos() -> Node:
	if is_instance_valid(no_efeitos) and no_efeitos.is_inside_tree():
		return no_efeitos
	if is_instance_valid(ator) and ator.is_inside_tree():
		return ator.get_parent()
	return null


func _iniciar_recarga(p: PoderDados) -> void:
	var r: float = RegrasPoder.recarga(p, _assinaturas.find(p), mente, auge, ajustes)
	_recargas[p] = r
	recarga_mudou.emit(p, r)
