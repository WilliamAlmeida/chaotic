class_name UsoEquipamento
extends Node
## Ativo de ambiente do equipamento (design/gdd/equipamento-multiuso.md), filho do Lutador ("UsoEquipamento").
## O Lutador chama usar() (G / RT; a IA pergunta antes a deve_usar_ia), processar(delta) a cada tick e
## limpar() no começo de cada round. Os números vêm do EquipamentoDados (grupo "Ativo de ambiente").
##
## Não é golpe: o lutador continua Livre e não dá dano direto. Os efeitos com aviso (preparo > 0) mostram a área
## no chão e saem quando o tempo acaba, mesmo que o dono seja atordoado no meio (pilar Leitura no Grande).
## O que fica na arena (poça, nuvem, parede, perigo apagado) some sozinho depois de ativo_duracao.

## Saiu o efeito (já depois do aviso). Para o log, o som e o simulador.
signal efeito_aplicado(tipo: String)

const CENA_PERIGO := preload("res://cenas/cenario/perigo.tscn")
const CENA_OBSTACULO := preload("res://cenas/cenario/obstaculo.tscn")
## Raio de cada bloco da parede (m): o Obstaculo é um cilindro, e a parede é uma fileira de blocos.
const RAIO_BLOCO_PAREDE := 0.55
## Tempo para a parede subir do chão (s, só aparência: a colisão vale desde o começo).
const SUBIDA_PAREDE := 0.25
## Um perigo apagado mostra o aviso no chão este tempo antes de voltar (s).
const AVISO_RETORNO := 1.0
## Folga da borda: nada do equipamento nasce a menos disto da borda da arena (m).
const FOLGA_BORDA := 1.0

## IA (deve_usar_ia). Origem: protótipo, ajustado no simulador (production/qa/balanco/equipamento-*).
## Projétil do alvo vindo a menos disto: hora de erguer a parede (m).
const IA_DIST_PROJETIL := 12.0
## Golpe grande do alvo a menos disto: hora do impulso para fugir (m).
const IA_DIST_AMEACA := 7.0
## Abaixo desta fração da Energia, a IA usa a nuvem para se esconder enquanto recarrega.
const IA_ENERGIA_ESCONDER := 0.6
## Parede e nuvem só valem com o alvo a pelo menos esta distância (m).
const IA_DIST_MIN_COBERTURA := 5.0
## Longe assim do alvo, a IA usa o impulso para encurtar (m).
const IA_DIST_APROXIMAR := 13.0
## Fração do alcance em que a IA confia no lançamento (poça, fenda, rajada).
const IA_FRACAO_ALCANCE := 0.9

var lutador: Lutador
## Recarga restante e total (s). 0 = pronto.
var recarga := 0.0
var recarga_total := 1.0
## false = o ativo não sai para ninguém. "--sem-ativo" na linha de comando desliga em toda luta (medir o efeito do
## ativo no simulador de balanço e no --simular-novato do Fluxo, que fica igual a antes do ativo existir).
var habilitado := not OS.get_cmdline_user_args().has("--sem-ativo")
## false = a IA não usa o ativo (o Novato: Lutador.limitar_assinaturas com 0, a mesma escada das assinaturas).
var ia_habilitada := true

## Efeitos esperando o aviso acabar: {"t": float, "pos": Vector3, "dir": Vector3, "alvo": Object}.
var _pendentes: Array[Dictionary] = []
## O que o ativo deixou na arena: {"t": float, "no": Node, "tipo": "perigo"/"obstaculo"/"apagado", "avisou": bool}.
var _temporarios: Array[Dictionary] = []
## Direção que a IA escolheu para o impulso (zero = a do movimento).
var _direcao_ia := Vector3.ZERO


func _ready() -> void:
	if lutador == null:
		lutador = get_parent() as Lutador


## Carta de equipamento do lutador (null = sem equipamento).
func dados() -> EquipamentoDados:
	return lutador.equipamento if lutador != null else null


func tem_ativo() -> bool:
	var d := dados()
	return d != null and d.tem_ativo()


## Recarga acabou (não olha se o lutador pode agir).
func pronto() -> bool:
	return tem_ativo() and recarga <= 0.0


## 0..1 da recarga (1 = pronto); 0 sem ativo.
func progresso() -> float:
	if not tem_ativo():
		return 0.0
	return clampf(1.0 - recarga / maxf(recarga_total, 0.01), 0.0, 1.0)


## true se usar() sairia agora: pronto, lutador Livre com controle e (para o Selo) um perigo ao alcance.
func pode_usar() -> bool:
	if not habilitado or not pronto() or lutador == null or not lutador.pode_agir():
		return false
	var d := dados()
	match d.ativo_tipo:
		"apagar":
			return perigo_para_apagar() != null
		"poca", "parede", "nuvem":
			return lutador.arena != null
		"fenda", "rajada":
			return lutador.alvo != null
	return true


## Usa o ativo. Retorna false (sem gastar a recarga) se não pode agora.
func usar() -> bool:
	if not pode_usar():
		if habilitado and pronto() and lutador != null and lutador.pode_agir() and dados().ativo_tipo == "apagar":
			lutador.mostrar_texto("Nada para acalmar", Color(0.75, 0.8, 0.9), 36)
		return false
	var d := dados()
	recarga_total = maxf(d.ativo_recarga, 0.01)
	recarga = d.ativo_recarga
	# Já revelado na introdução do 1º round; aqui é garantia para modos sem introdução (idempotente).
	lutador.revelar_equipamento()
	var pai := lutador.get_parent()
	var cor := d.cor
	var dir := _direcao_alvo()
	var pedido := {"t": d.ativo_preparo, "pos": lutador.global_position, "dir": dir, "alvo": null}
	match d.ativo_tipo:
		"fenda", "rajada":
			# Mesmo aviso em faixa das investidas, com o realce de frente para o alvo (pilar Leitura no Grande).
			var ponta := minf(d.ativo_alcance, lutador.distancia_plana(lutador.alvo))
			EfeitoPoder.aviso_linha(pai, lutador.global_position, dir, d.ativo_alcance, d.ativo_raio * 2.0,
				d.ativo_preparo, null, cor, ponta)
		"poca":
			var ponto := ponto_lancado()
			pedido["pos"] = ponto
			Efeitos.telegrafo(pai, ponto, d.ativo_raio, cor, d.ativo_preparo, true)
		"parede":
			var centro := centro_parede(dir)
			pedido["pos"] = centro
			var lado := Vector3(-dir.z, 0.0, dir.x)
			Efeitos.telegrafo_linha(pai, centro - lado * d.ativo_raio, lado, d.ativo_raio * 2.0,
				RAIO_BLOCO_PAREDE * 2.0, cor, d.ativo_preparo)
		"nuvem":
			Efeitos.telegrafo(pai, lutador.global_position, d.ativo_raio, cor, d.ativo_preparo)
		"apagar":
			var p := perigo_para_apagar()
			pedido["alvo"] = p
			pedido["pos"] = p.global_position
			Efeitos.telegrafo(pai, p.global_position, p.raio, cor, d.ativo_preparo)
		"impulso":
			var mov := _direcao_ia if _direcao_ia.length() > 0.1 else lutador.direcao_movimento
			mov.y = 0.0
			pedido["dir"] = mov.normalized() if mov.length() > 0.1 else lutador.frente()
	_direcao_ia = Vector3.ZERO
	if lutador.mostra_nome_golpe:
		lutador.mostrar_texto(d.ativo_nome, cor.lightened(0.3), 44)
	if d.ativo_preparo <= 0.0:
		_aplicar(pedido)
	else:
		_pendentes.append(pedido)
	lutador.equipamento_usado.emit(d)
	return true


## Um tick: recarga, avisos que acabaram e o que expira na arena.
func processar(delta: float) -> void:
	recarga = maxf(0.0, recarga - delta)
	for i in range(_pendentes.size() - 1, -1, -1):
		_pendentes[i]["t"] = float(_pendentes[i]["t"]) - delta
		if float(_pendentes[i]["t"]) <= 0.0:
			_aplicar(_pendentes.pop_at(i))
	for i in range(_temporarios.size() - 1, -1, -1):
		var tmp := _temporarios[i]
		tmp["t"] = float(tmp["t"]) - delta
		# Testa antes de tipar: um bloco de parede quebrado já foi liberado, e atribuir um nó liberado a uma
		# variável tipada é erro de script (que parava o laço e travava o resto).
		if not is_instance_valid(tmp["no"]):
			_temporarios.remove_at(i)
			continue
		var no: Node = tmp["no"]
		if tmp["tipo"] == "apagado" and not bool(tmp["avisou"]) and float(tmp["t"]) <= AVISO_RETORNO:
			tmp["avisou"] = true
			var p := no as Perigo
			Efeitos.telegrafo(lutador.get_parent(), p.global_position, p.raio, dados().cor, AVISO_RETORNO)
		if float(tmp["t"]) <= 0.0:
			_desfazer(tmp)
			_temporarios.remove_at(i)


## Começo de round (o mesmo de Lutador.preparar_round): pronto, sem avisos e a arena volta como era.
func limpar() -> void:
	recarga = 0.0
	_pendentes.clear()
	_direcao_ia = Vector3.ZERO
	for tmp in _temporarios:
		if is_instance_valid(tmp["no"]):
			_desfazer(tmp)
	_temporarios.clear()


## Quantos objetos o ativo tem agora na arena (testes e log).
func temporarios() -> int:
	return _temporarios.size()


# ---------------------------------------------------------------------
# Geometria (pura; também usada pela IA e pelos testes)
# ---------------------------------------------------------------------

## Onde a poça cai: no alvo, limitado ao alcance e dentro da arena.
func ponto_lancado() -> Vector3:
	var d := dados()
	var origem := lutador.global_position
	var destino := lutador.alvo.global_position if lutador.alvo != null else origem + lutador.frente() * d.ativo_alcance
	var plano := destino - origem
	plano.y = 0.0
	return _dentro_arena(origem + plano.limit_length(d.ativo_alcance))


## Centro da parede: ativo_alcance metros à frente, na direção do alvo.
func centro_parede(dir: Vector3) -> Vector3:
	return _dentro_arena(lutador.global_position + dir * dados().ativo_alcance)


## Perigo ativo mais próximo cuja beirada está a até ativo_alcance do lutador. null se não houver.
func perigo_para_apagar() -> Perigo:
	var arena := lutador.arena
	if arena == null or dados() == null:
		return null
	var melhor: Perigo = null
	var melhor_dist := INF
	var pos := Vector2(lutador.global_position.x, lutador.global_position.z)
	for p in arena.perigos():
		if not p.ativo or _criado_por_mim(p):
			continue
		var dist := maxf(0.0, pos.distance_to(Vector2(p.global_position.x, p.global_position.z)) - p.raio)
		if dist <= dados().ativo_alcance and dist < melhor_dist:
			melhor = p
			melhor_dist = dist
	return melhor


## Distância no plano de `ponto` ao segmento que começa em `origem` e anda `comprimento` em `dir`.
static func distancia_faixa(ponto: Vector3, origem: Vector3, dir: Vector3, comprimento: float) -> float:
	var a := Vector2(origem.x, origem.z)
	var b := a + Vector2(dir.x, dir.z).normalized() * comprimento
	var p := Vector2(ponto.x, ponto.z)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


# ---------------------------------------------------------------------
# IA
# ---------------------------------------------------------------------

## A IA pergunta a cada tick se vale usar o ativo agora (ControleIA chama; não consome gerador nenhum).
## `dist`: distância plana até o alvo. Regras por tipo em equipamento-multiuso.md, regra 9.
func deve_usar_ia(dist: float) -> bool:
	if not ia_habilitada or not pode_usar():
		return false
	var alvo := lutador.alvo
	if alvo == null or not alvo.vivo():
		return false
	var d := dados()
	# Sem ver o alvo (escondido e longe), só o Selo, que tira o esconderijo dele.
	var ve_alvo := not alvo.escondido or dist < 4.5
	match d.ativo_tipo:
		"apagar":
			var p := perigo_para_apagar()
			if p == null:
				return false
			var em_mim := p.contem(lutador.global_position) and p.tipo in ["lava", "agua"] and not lutador.dados.voa
			var esconde_alvo := p.esconde() and p.contem(alvo.global_position)
			return em_mim or esconde_alvo
		"poca":
			if not ve_alvo or alvo.dados.voa or alvo.no_alto():
				return false
			if lutador.arena != null and lutador.arena.perigo_em(alvo.global_position) != "":
				return false
			return dist <= d.ativo_alcance * IA_FRACAO_ALCANCE
		"fenda":
			if not ve_alvo or alvo.no_alto():
				return false
			return dist <= d.ativo_alcance * IA_FRACAO_ALCANCE
		"rajada":
			if not ve_alvo or alvo.no_alto():
				return false
			return dist <= d.ativo_alcance * IA_FRACAO_ALCANCE
		"parede":
			return dist >= IA_DIST_MIN_COBERTURA and (alvo.acao_atual() == "projetil" or _projetil_vindo())
		"nuvem":
			return dist >= IA_DIST_MIN_COBERTURA and lutador.energia < lutador.energia_max * IA_ENERGIA_ESCONDER \
				and lutador.acao_atual() == ""
		"impulso":
			var para_alvo := lutador.direcao_plana_para(alvo)
			if alvo.acao_atual() in ["investida", "salto", "area"] and dist < IA_DIST_AMEACA:
				# Foge de lado e para trás (como a esquiva da IA).
				_direcao_ia = (Vector3(-para_alvo.z, 0.0, para_alvo.x) - para_alvo * 0.5).normalized()
				return true
			if ve_alvo and dist > IA_DIST_APROXIMAR:
				_direcao_ia = para_alvo
				return true
	return false


func _projetil_vindo() -> bool:
	for no in get_tree().get_nodes_in_group("projeteis"):
		var proj := no as Projetil
		if proj != null and proj.alvo == lutador \
				and proj.global_position.distance_to(lutador.centro()) < IA_DIST_PROJETIL:
			return true
	return false


# ---------------------------------------------------------------------
# Efeitos
# ---------------------------------------------------------------------

func _aplicar(pedido: Dictionary) -> void:
	var d := dados()
	if d == null or not is_inside_tree():
		return
	var pos: Vector3 = pedido["pos"]
	var dir: Vector3 = pedido["dir"]
	match d.ativo_tipo:
		"fenda":
			_fenda(pos, dir)
		"rajada":
			_rajada(pos, dir)
		"poca", "nuvem":
			_criar_perigo(pos)
		"parede":
			_criar_parede(pos, dir)
		"apagar":
			# O perigo pode ter sumido no aviso (poça de outro equipamento que expirou).
			_apagar(pedido["alvo"] as Perigo if is_instance_valid(pedido["alvo"]) else null)
		"impulso":
			_impulso(dir)
	efeito_aplicado.emit(d.ativo_tipo)


## Fenda: obstáculos na faixa levam dano de cenário; o alvo na faixa (no chão) é empurrado para longe.
func _fenda(origem: Vector3, dir: Vector3) -> void:
	var d := dados()
	var pai := lutador.get_parent()
	var passos := maxi(2, ceili(d.ativo_alcance / 2.5))
	for i in passos:
		var ponto := origem + dir * d.ativo_alcance * (float(i) + 0.5) / passos
		Efeitos.explosao(pai, ponto, d.cor, d.ativo_raio * 1.4, 0.35)
	if lutador.arena != null:
		for o: Obstaculo in lutador.arena.obstaculos().duplicate():
			var c := o.centro()
			if distancia_faixa(Vector3(c.x, 0.0, c.y), origem, dir, d.ativo_alcance) <= d.ativo_raio + o.raio:
				o.danificar(d.ativo_dano_cenario)
	_empurrar_na_faixa(origem, dir)


## Rajada: só empurra o alvo na faixa (vento; sem dano).
func _rajada(origem: Vector3, dir: Vector3) -> void:
	var d := dados()
	var pai := lutador.get_parent()
	Efeitos.arco_corte(pai, origem + Vector3(0, 1.0, 0) + dir * 1.2, dir, d.cor.lightened(0.4), d.ativo_raio * 1.6)
	Efeitos.faiscas(pai, origem + Vector3(0, 1.0, 0) + dir * d.ativo_alcance * 0.5, d.cor.lightened(0.5), 18, 9.0, 0.5)
	_empurrar_na_faixa(origem, dir)


func _empurrar_na_faixa(origem: Vector3, dir: Vector3) -> void:
	var d := dados()
	var alvo := lutador.alvo
	if alvo == null or not alvo.vivo() or alvo.no_alto():
		return
	if distancia_faixa(alvo.global_position, origem, dir, d.ativo_alcance) <= d.ativo_raio + alvo.raio_acerto():
		alvo.empurrar(dir * d.ativo_forca)


## Poça (lava, água) ou nuvem (névoa de areia): um Perigo temporário com as regras de perigo da arena.
func _criar_perigo(pos: Vector3) -> void:
	var d := dados()
	if lutador.arena == null:
		return
	var p := CENA_PERIGO.instantiate() as Perigo
	p.name = "Perigo_%s" % d.id
	p.tipo = d.ativo_perigo
	p.raio = d.ativo_raio
	p.cor_nevoa = d.cor.lightened(0.35)
	p.semente = hash(d.id)
	lutador.arena.adicionar_perigo(p, pos)
	_temporarios.append({"t": d.ativo_duracao, "no": p, "tipo": "perigo", "avisou": true})


## Parede: blocos lado a lado, perpendiculares à direção do alvo. Bloco que cairia em cima de um lutador fica de fora.
func _criar_parede(centro: Vector3, dir: Vector3) -> void:
	var d := dados()
	var arena := lutador.arena
	if arena == null:
		return
	var lado := Vector3(-dir.z, 0.0, dir.x)
	var blocos := maxi(1, ceili(d.ativo_raio * 2.0 / (RAIO_BLOCO_PAREDE * 2.0)))
	var lutadores: Array[Lutador] = [lutador]
	if lutador.alvo != null:
		lutadores.append(lutador.alvo)
	for i in blocos:
		var desloc := 0.0 if blocos == 1 else lerpf(-d.ativo_raio + RAIO_BLOCO_PAREDE, d.ativo_raio - RAIO_BLOCO_PAREDE,
			float(i) / (blocos - 1))
		var pos := centro + lado * desloc
		pos.y = 0.0
		if Vector2(pos.x, pos.z).length() > Arena.RAIO - FOLGA_BORDA:
			continue
		var livre := true
		for l in lutadores:
			var dl := l.global_position - pos
			dl.y = 0.0
			if dl.length() < RAIO_BLOCO_PAREDE + l.raio_acerto():
				livre = false
		if not livre:
			continue
		var o := CENA_OBSTACULO.instantiate() as Obstaculo
		o.name = "Parede_%s_%d" % [d.id, i]
		o.raio = RAIO_BLOCO_PAREDE
		o.altura = d.ativo_altura
		o.estilo = "bloco"
		o.cor_rocha = d.cor.darkened(0.15)
		arena.adicionar_obstaculo(o, pos)
		o.erguer(SUBIDA_PAREDE)
		_temporarios.append({"t": d.ativo_duracao, "no": o, "tipo": "obstaculo", "avisou": true})
	Efeitos.explosao(lutador.get_parent(), centro, d.cor, d.ativo_raio, 0.3)


## Selo: o perigo para de valer e some por ativo_duracao; volta com aviso (AVISO_RETORNO antes).
func _apagar(p: Perigo) -> void:
	var d := dados()
	if p == null or not is_instance_valid(p) or not p.ativo:
		return
	p.ativo = false
	Efeitos.explosao(lutador.get_parent(), p.global_position, d.cor.lightened(0.4), p.raio, 0.45)
	_temporarios.append({"t": d.ativo_duracao, "no": p, "tipo": "apagado", "avisou": false})


## Impulso: soma um empurrão no próprio lutador (decai como o empurrão; Força não reduz o próprio impulso).
func _impulso(dir: Vector3) -> void:
	var d := dados()
	Efeitos.fantasma(lutador.get_parent(), lutador.global_position, d.cor, 2.0 * lutador.escala, 0.5)
	lutador.impulsionar(dir * d.ativo_forca)


func _desfazer(tmp: Dictionary) -> void:
	if not is_instance_valid(tmp["no"]):
		return
	var no: Node = tmp["no"]
	match String(tmp["tipo"]):
		"perigo":
			if lutador.arena != null:
				lutador.arena.remover_perigo(no as Perigo)
			else:
				no.queue_free()
		"obstaculo":
			if lutador.arena != null:
				lutador.arena.remover_obstaculo(no as Obstaculo)
			else:
				no.queue_free()
		"apagado":
			(no as Perigo).ativo = true


func _criado_por_mim(p: Perigo) -> bool:
	for tmp in _temporarios:
		if tmp["no"] == p:
			return true
	return false


## Direção plana até o alvo (ou a frente, sem alvo).
func _direcao_alvo() -> Vector3:
	if lutador.alvo != null:
		return lutador.direcao_plana_para(lutador.alvo)
	return lutador.frente()


func _dentro_arena(pos: Vector3) -> Vector3:
	var plano := Vector2(pos.x, pos.z).limit_length(Arena.RAIO - FOLGA_BORDA)
	return Vector3(plano.x, 0.0, plano.y)
