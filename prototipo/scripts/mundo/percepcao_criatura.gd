class_name PercepcaoCriatura
extends RefCounted
## Sentidos de UMA criatura sobre o explorador (percepcao-e-furtividade.md, regras 2–8, 13). Junta o que vem da
## cena (posição, direção da cabeça, linha de visão, período e clima do relógio, afinidades da espécie, dormindo e
## auge do cérebro, postura do explorador) e alimenta o MedidorAlerta com as RegrasPercepcao. Roda no tick de 10 Hz
## do CerebroCriatura (só criaturas ativas); os ruídos chegam por ouvir(), entregues pela raiz da Região.

var criatura: Criatura
## O explorador (Explorador ou um dublê com agachado, escondido() e parado()); null = não percebe ninguém.
var alvo: Node3D
var ajustes: AjustesPercepcao
var medidor: MedidorAlerta
## O explorador estava visível para a criatura no último tick.
var vendo := false
## true durante uma cena de câmera (DiretorCena): não vê nem ouve.
var suspensa := false
## Linha de visão (de, ate) -> bool. Vazio = raycast no mundo da criatura (terreno e obstáculos).
var linha_visao: Callable = Callable()


func _init(p_criatura: Criatura, p_alvo: Node3D, p_ajustes: AjustesPercepcao = null) -> void:
	criatura = p_criatura
	alvo = p_alvo
	ajustes = p_ajustes if p_ajustes else AjustesPercepcao.padrao()
	medidor = MedidorAlerta.new(ajustes)


## Faixa atual (RegrasPercepcao.CALMA / DESCONFIADA / ALERTA / PROCURANDO).
func estado() -> StringName:
	return medidor.estado


## Multiplica o alcance de visão (a anciã enxerga mais longe: Criatura.VISAO_ANCIA).
var f_visao := 1.0


## Alcance de visão agora (alcance_visao com o período e o clima do relógio e as afinidades da espécie).
func alcance_visao() -> float:
	var periodo := _periodo()
	var clima := _clima()
	return f_visao * RegrasPercepcao.alcance_visao(ajustes.visao_base, periodo, _favorito_periodo(periodo), clima,
			_favorito_clima(clima), ajustes)


## Um tick dos sentidos (visão, proximidade e os ruídos acumulados).
func tick(dt: float) -> void:
	if suspensa or alvo == null or not is_instance_valid(alvo) or criatura == null or criatura.mansa or criatura.perdida \
			or not criatura.is_inside_tree():
		vendo = false
		return
	var pos := criatura.global_position
	var p_alvo := alvo.global_position
	var d := Vector2(p_alvo.x - pos.x, p_alvo.z - pos.z).length()
	if fora_do_territorio() and medidor.estado != RegrasPercepcao.CALMA:
		medidor.desistir()
	var agachado: bool = bool(alvo.get(&"agachado")) if &"agachado" in alvo else false
	var escondido: bool = bool(alvo.call(&"escondido")) if alvo.has_method(&"escondido") else false
	var parado: bool = bool(alvo.call(&"parado")) if alvo.has_method(&"parado") else false
	var dormindo := _dormindo()
	var alcance := alcance_visao()
	vendo = false
	var ganho_v := 0.0
	if not dormindo and RegrasPercepcao.visivel(d, alcance, escondido, ajustes) \
			and RegrasPercepcao.no_cone(-criatura.global_basis.z, p_alvo - pos, ajustes.angulo_cone):
		var escala: float = criatura.especie.escala if criatura.especie else 1.0
		var olho := pos + Vector3.UP * ajustes.altura_olhos * escala
		if _livre(olho, p_alvo + Vector3.UP * ajustes.altura_alvo):
			vendo = true
			ganho_v = RegrasPercepcao.ganho_visao(d, alcance, agachado, _auge(), false, ajustes)
	var sentiu := RegrasPercepcao.sente_proximidade(d, escondido, parado, ajustes)
	var ganho_p := RegrasPercepcao.ganho_proximidade(agachado, ajustes) if sentiu else 0.0
	medidor.passo(dt, vendo, ganho_v, sentiu, ganho_p, p_alvo, d)


## true quando a criatura está mais longe da própria origem que ajustes.raio_territorio (no plano).
func fora_do_territorio() -> bool:
	var o: Vector3 = criatura.origem
	var pos := criatura.global_position
	return Vector2(pos.x - o.x, pos.z - o.z).length() > ajustes.raio_territorio


## Um evento de ruído do explorador (regra 4): soma ao medidor no próximo tick. Não precisa de linha de visão.
func ouvir(posicao: Vector3, raio: float) -> void:
	if suspensa or criatura == null or criatura.mansa or criatura.perdida or not criatura.is_inside_tree():
		return
	var clima := _clima()
	var raio_ef := RegrasPercepcao.raio_efetivo(raio, clima, _favorito_clima(clima), _dormindo(), ajustes)
	var p := criatura.global_position
	var d := Vector2(posicao.x - p.x, posicao.z - p.z).length()
	medidor.ouvir(RegrasPercepcao.ganho_ruido(d, raio_ef, ajustes), posicao)


func _livre(de: Vector3, ate: Vector3) -> bool:
	if linha_visao.is_valid():
		return bool(linha_visao.call(de, ate))
	var q := PhysicsRayQueryParameters3D.create(de, ate, Camadas.TERRENO | Camadas.OBSTACULOS)
	return criatura.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _dormindo() -> bool:
	return criatura.cerebro != null and criatura.cerebro.comportamento == CerebroCriatura.Comportamento.DORMINDO


func _auge() -> bool:
	return criatura.cerebro != null and criatura.cerebro.auge


func _periodo() -> StringName:
	return StringName(criatura.relogio.call(&"periodo")) if criatura.relogio != null else RegrasTempo.DIA


func _clima() -> StringName:
	return StringName(criatura.relogio.call(&"clima", criatura.regiao_clima)) if criatura.relogio != null \
			else RegrasTempo.LIMPO


func _favorito_periodo(periodo: StringName) -> bool:
	return criatura.especie != null and periodo in criatura.especie.periodos_favoritos


func _favorito_clima(clima: StringName) -> bool:
	return criatura.especie != null and clima in criatura.especie.climas_favoritos
