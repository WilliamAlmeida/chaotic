class_name Ecos
extends Node
## Ecos do scanner (design/gdd/poderes-assinatura.md, regras 14–18; travessia-e-bloqueios.md, regras 3–6).
## Componente do Explorador; só funciona depois de configurar() (a Região injeta). O explorador leva até 3 habilidades
## registradas como ecos (Colecao.ecos, escrita pelo Jogo) e usa o ativo pela mira: tocar Eco (Q / LB) usa; tocar
## Trocar eco (RB / roda do mouse) passa para o próximo; 1, 2 e 3 escolhem direto; segurar um dos dois pede a roda
## de ecos (roda_pedida), onde o jogador escolhe entre todas as habilidades registradas que servem de eco
## (playtest de 2026-12-12: "trocar no jogo mesmo, com LB e RB"). No mundo o eco aplica só os
## usos de terreno e de movimento, nunca dano (regra 16): o terreno acontece no ponto da mira até 12 m (além, no
## limite) e vai para os bloqueios da Travessia; o movimento desloca o explorador. Cada uso emite UM estímulo
## `elemento` no ponto do eco (A3), revela o explorador escondido e começa a recarga fixa de 3 s (regra 18). Um eco
## que não serve para o bloqueio mirado acontece mesmo assim, não abre nada e mostra o ícone do efeito certo.

## A lista de ecos equipados mudou (Jogo.definir_ecos).
signal ecos_mudaram()
signal ativo_mudou(indice: int)
## Um eco foi usado: o ponto do eco e o resultado no bloqueio (RegrasTravessia.*, ou USADO sem bloqueio).
signal eco_usado(poder: PoderDados, ponto: Vector3, resultado: StringName)
## Segurou Eco ou Trocar eco: a raiz abre a roda de ecos (RodaEcos). `acao` é o botão que está segurado (a roda
## fecha e confirma ao soltar).
signal roda_pedida(acao: StringName)
## Tentou usar sem eco equipado (Edge Cases: som curto de "sem eco").
signal sem_eco()
## Tentou usar durante a recarga.
signal em_recarga()
## Tentou usar um eco de salto alto ou de avanço fora do chão firme (no ar ou em cima de uma ponte ou pilar): nada
## acontece e a recarga não começa.
signal precisa_chao()
## O estímulo do eco saiu (exatamente um por uso).
signal estimulo_emitido(estimulo: Estimulo)
## O bloqueio sob a mira (até 15 m) mudou; null = nenhum.
signal alvo_mudou(bloqueio: Bloqueio)
## Eco que não serve: mostra o(s) efeito(s) certo(s) do bloqueio por tempo_icone_certo s.
signal efeito_certo(bloqueio: Bloqueio)

const USADO: StringName = &"usado"
const SEM_ECO: StringName = &"sem_eco"
const RECARREGANDO: StringName = &"recarregando"
## Salto alto ou avanço fora do chão firme (no ar ou em cima de uma estrutura de eco): não sai.
const PRECISA_CHAO: StringName = &"precisa_chao"
## Cor de cada elemento (estímulo e projeção do eco).
const CORES := {&"brasa": Color(1.0, 0.5, 0.18), &"mare": Color(0.3, 0.7, 1.0), &"pedra": Color(0.78, 0.66, 0.45),
	&"tempestade": Color(0.75, 0.9, 1.0)}

## false = a entrada vem de fora (testes e ferramentas de captura).
var usar_entrada := true
var ajustes: AjustesTravessia
var camera: CameraOrbita
var explorador: Explorador
var travessia: Travessia
## Índice do eco ativo em Colecao.ecos.
var ativo := 0
## Segundos de recarga que faltam (0 = pronto).
var recarga := 0.0
## Bloqueio sob a mira (null se nenhum).
var alvo: Bloqueio
## Ponto do eco da mira atual (onde o efeito aconteceria).
var ponto_mira := Vector3.ZERO
## Usos desde configurar().
var usos := 0

var _criaturas: Array[Criatura] = []
var _pai: Node3D
var _segurando := -1.0
var _segurando_troca := -1.0
var _ultimos_ids: Array[StringName] = []


func _ready() -> void:
	process_physics_priority = Prioridades.CONTROLE
	set_physics_process(false)


## Injeção pela raiz (Regiao). travessia pode ser null (Região sem bloqueios); pai_efeitos recebe pontes, pilares e
## a projeção do eco.
func configurar(p_camera: CameraOrbita, p_explorador: Explorador, p_travessia: Travessia, criaturas: Array[Criatura],
		p_ajustes: AjustesTravessia, pai_efeitos: Node3D) -> void:
	camera = p_camera
	explorador = p_explorador
	travessia = p_travessia
	_criaturas = criaturas.duplicate()
	ajustes = p_ajustes
	_pai = pai_efeitos
	recarga = 0.0
	usos = 0
	ativo = RegrasEcos.ativo_valido(ativo, ids().size())
	_ultimos_ids = ids()
	set_physics_process(true)


## Ids dos ecos equipados (Colecao.ecos).
func ids() -> Array[StringName]:
	if Jogo.estado == null:
		return []
	return Jogo.estado.colecao.ecos.duplicate()


## Habilidades equipadas como ecos (as que existem no catálogo).
func equipados() -> Array[PoderDados]:
	var r: Array[PoderDados] = []
	for id: StringName in ids():
		var p := Dados.poder(id)
		if p != null:
			r.append(p)
	return r


## Habilidade do eco ativo (null sem ecos).
func poder_ativo() -> PoderDados:
	var lista := equipados()
	if lista.is_empty():
		return null
	return lista[RegrasEcos.ativo_valido(ativo, lista.size())]


## Todos os efeitos dos ecos equipados (para o ícone verde/branco, regra 6).
func efeitos_equipados() -> Array[StringName]:
	var r: Array[StringName] = []
	for p: PoderDados in equipados():
		for e: StringName in RegrasTravessia.efeitos_do_poder(p):
			if not r.has(e):
				r.append(e)
	return r


## Escolhe o eco ativo pelo índice (teclas 1–3).
func trocar_para(indice: int) -> void:
	var n := equipados().size()
	if indice < 0 or indice >= n or indice == ativo:
		return
	ativo = indice
	ativo_mudou.emit(ativo)


## Próximo eco (segurar Eco).
func trocar_proximo() -> void:
	var n := equipados().size()
	if n <= 1:
		return
	ativo = RegrasEcos.proximo(ativo, n)
	ativo_mudou.emit(ativo)


## Habilidades registradas que servem de eco (as que a roda oferece), na ordem do registro.
func disponiveis() -> Array[PoderDados]:
	var r: Array[PoderDados] = []
	if Jogo.estado == null:
		return r
	for id: StringName in Jogo.estado.colecao.poderes_registrados:
		var p := Dados.poder(id)
		if p != null and RegrasEcos.serve_de_eco(p):
			r.append(p)
	return r


## Escolha na roda: `id` vira o eco ativo (equipado no lugar vago ou no lugar do ativo; RegrasEcos.escolher).
func escolher(id: StringName) -> void:
	var max_ecos := ajustes.max_ecos if ajustes != null else AjustesTravessia.padrao().max_ecos
	var r := RegrasEcos.escolher(ids(), ativo, id, max_ecos)
	var novos: Array[StringName] = r["ecos"]
	var mudou_lista := novos != ids()
	if mudou_lista:
		Jogo.definir_ecos(novos)
		_ultimos_ids = ids()
		ecos_mudaram.emit()
	var novo_ativo := RegrasEcos.ativo_valido(int(r["ativo"]), ids().size())
	if mudou_lista or novo_ativo != ativo:
		ativo = novo_ativo
		ativo_mudou.emit(ativo)


## Fração da recarga cumprida (1 = pronto).
func recarga_fracao() -> float:
	if ajustes == null or ajustes.recarga_eco <= 0.0:
		return 1.0
	return clampf(1.0 - recarga / ajustes.recarga_eco, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	recarga = maxf(0.0, recarga - delta)
	var agora := ids()
	if agora != _ultimos_ids:
		_ultimos_ids = agora
		ativo = RegrasEcos.ativo_valido(ativo, agora.size())
		ecos_mudaram.emit()
	_atualizar_mira()
	if usar_entrada and Entrada.em(Entrada.Contexto.EXPLORACAO):
		_ler_entrada(delta)


func _ler_entrada(delta: float) -> void:
	for i: int in 3:
		if Input.is_action_just_pressed(StringName("expl_eco_%d" % (i + 1))):
			trocar_para(i)
	var limite := ajustes.segurar_para_trocar
	# Eco: tocar usa; segurar pede a roda.
	if Input.is_action_just_pressed(&"expl_eco"):
		_segurando = 0.0
	if _segurando >= 0.0:
		if Input.is_action_pressed(&"expl_eco"):
			_segurando += delta
			if _segurando >= limite:
				_segurando = -1.0
				roda_pedida.emit(&"expl_eco")
		else:
			_segurando = -1.0
			usar()
	# Trocar eco: tocar passa para o próximo (a roda do mouse só "toca"); segurar pede a roda.
	if Input.is_action_just_pressed(&"expl_eco_trocar"):
		_segurando_troca = 0.0
	if _segurando_troca >= 0.0:
		if Input.is_action_pressed(&"expl_eco_trocar"):
			_segurando_troca += delta
			if _segurando_troca >= limite:
				_segurando_troca = -1.0
				roda_pedida.emit(&"expl_eco_trocar")
		else:
			_segurando_troca = -1.0
			trocar_proximo()


## Usa o eco ativo no ponto da mira (tocar Eco).
func usar() -> StringName:
	_atualizar_mira()
	return usar_no_ponto(ponto_mira, alvo)


## Usa o eco ativo com o efeito em `ponto` (já preso ao alcance) e `mirado` o bloqueio sob a mira (ou null).
## Devolve o resultado: RegrasTravessia.ABRIU / PARCIAL / ATRAVESSA / NAO_SERVE / JA_ABERTO, USADO, SEM_ECO,
## RECARREGANDO ou PRECISA_CHAO (salto alto e avanço só com os pés no chão firme; o eco inteiro não sai).
func usar_no_ponto(ponto: Vector3, mirado: Bloqueio = null) -> StringName:
	var poder := poder_ativo()
	if poder == null:
		sem_eco.emit()
		return SEM_ECO
	if recarga > 0.0:
		em_recarga.emit()
		_falhar()
		return RECARREGANDO
	if explorador != null and RegrasTravessia.movimento_pede_chao(poder.efeito_movimento) \
			and not explorador.pisando_firme():
		precisa_chao.emit()
		_falhar()
		return PRECISA_CHAO
	recarga = ajustes.recarga_eco
	usos += 1
	var resultados := {}
	# O terreno reage quando o projétil chega, não no disparo (melhorias P2): o resultado é calculado na hora, só o
	# que se vê (bloqueio abrindo, pilar brotando) espera o voo.
	var voo := EfeitoEco.tempo_de_voo(explorador.ponto_scanner(), ponto) if explorador != null else 0.0
	# Terreno: no ponto do eco (erguer também cria o pilar).
	var terreno := poder.uso_terreno
	if terreno != RegrasTravessia.NENHUM and terreno != &"":
		if terreno == &"erguer":
			_criar_depois(EstruturaEco.pilar(ponto, ajustes.pilar_altura, ajustes.pilar_raio, ajustes.pilar_duracao),
					voo)
		if travessia != null:
			resultados = travessia.aplicar_efeito(terreno, ponto, ajustes.raio_efeito, voo)
	# Movimento: no explorador, na direção do ponto do eco (regra 4). Se o terreno já abriu (ou rachou) um bloqueio,
	# o eco fez o que o alvo pedia e o explorador não sai voando junto.
	var movimento := poder.efeito_movimento
	var terreno_agiu := resultados.values().has(RegrasTravessia.ABRIU) \
			or resultados.values().has(RegrasTravessia.PARCIAL)
	if movimento != RegrasTravessia.NENHUM and movimento != &"" and not terreno_agiu:
		if explorador != null and _pai != null and _pai.is_inside_tree():
			var rumo := Vector3(ponto.x - explorador.global_position.x, 0.0, ponto.z - explorador.global_position.z)
			EfeitoEco.impulso(_pai, explorador.global_position, movimento,
					rumo.normalized() if rumo.length() > 0.1 else -explorador.global_basis.z, poder)
		_mover(movimento, ponto)
		if mirado != null and _no_alcance(mirado) and mirado.efeitos().has(movimento):
			resultados[mirado] = mirado.receber_efeito(movimento)
	var resultado := _resumo(resultados, poder, mirado)
	if resultado == RegrasTravessia.NAO_SERVE:
		efeito_certo.emit(mirado)
	_emitir_estimulo(poder, ponto)
	if explorador != null:
		explorador.revelar(ajustes.tempo_revelado)
	_projecao(poder, ponto)
	eco_usado.emit(poder, ponto, resultado)
	return resultado


## O resultado mais forte entre os bloqueios atingidos; NAO_SERVE se há um bloqueio mirado (fechado) para o qual
## nenhum efeito do eco serve.
func _resumo(resultados: Dictionary, poder: PoderDados, mirado: Bloqueio) -> StringName:
	var ordem: Array[StringName] = [RegrasTravessia.ABRIU, RegrasTravessia.PARCIAL, RegrasTravessia.ATRAVESSA,
			RegrasTravessia.JA_ABERTO]
	for r: StringName in ordem:
		if resultados.values().has(r):
			return r
	if mirado != null and not (mirado.aberto and mirado.dados.abre):
		var efeitos := RegrasTravessia.efeitos_do_poder(poder)
		if not RegrasTravessia.algum_serve(mirado.dados, efeitos):
			return RegrasTravessia.NAO_SERVE
	if resultados.values().has(RegrasTravessia.NAO_SERVE):
		return RegrasTravessia.NAO_SERVE
	return USADO


func _no_alcance(b: Bloqueio) -> bool:
	if explorador == null:
		return true
	var p := explorador.global_position
	return Vector2(b.centro().x - p.x, b.centro().z - p.z).length() <= ajustes.alcance_eco + b.raio_mira


func _mover(efeito: StringName, ponto: Vector3) -> void:
	if explorador == null:
		return
	var de := explorador.global_position
	var dir := Vector3(ponto.x - de.x, 0.0, ponto.z - de.z)
	if dir.length() < 0.1:
		dir = -explorador.global_basis.z
	dir = dir.normalized()
	match efeito:
		&"saltar_alto":
			explorador.saltar_alto(ajustes.saltar_alto_altura, dir, ajustes.saltar_alto_avanco, ajustes.saltar_alto_pairar)
		&"investir":
			explorador.investir(dir, ajustes.investir_distancia, ajustes.investir_velocidade)
		&"planar":
			explorador.planar(ajustes.planar_duracao, ajustes.planar_queda)
		&"ponte":
			var comprimento := minf(Vector2(ponto.x - de.x, ponto.z - de.z).length(), ajustes.ponte_comprimento)
			comprimento = maxf(comprimento, 2.0)
			var inicio := de + dir * 0.3
			_criar(EstruturaEco.ponte(inicio, inicio + dir * comprimento, ajustes.ponte_largura, ajustes.ponte_duracao))


## Um estímulo `elemento` no ponto do eco, para todas as criaturas (a distância decide quem percebe).
func _emitir_estimulo(poder: PoderDados, ponto: Vector3) -> void:
	var e := Estimulo.criar(Estimulo.ELEMENTO, ponto, ajustes.intensidade_estimulo, ajustes.raio_estimulo)
	e.elemento = StringName(poder.elemento_principal())
	for c: Criatura in _criaturas:
		if is_instance_valid(c) and c.is_inside_tree() and c.ativa and not c.fora_de_cena:
			c.receber_estimulo(e)
	estimulo_emitido.emit(e)


## Cria a estrutura quando o projétil chega (`atraso` s).
func _criar_depois(e: EstruturaEco, atraso: float) -> void:
	if atraso <= 0.0 or not is_inside_tree():
		_criar(e)
		return
	get_tree().create_timer(atraso, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			_criar(e)
		else:
			e.free())


func _criar(e: EstruturaEco) -> void:
	if _pai != null and _pai.is_inside_tree():
		var pos := e.position
		_pai.add_child(e)
		e.global_position = pos
	else:
		e.free()


## Mira: raio do visor contra o cenário; o ponto do eco fica a até alcance_eco do explorador (no chão quando preso).
func _atualizar_mira() -> void:
	if camera == null or explorador == null or not explorador.is_inside_tree() or ajustes == null:
		return
	var r: Dictionary = camera.raio_visor()
	var o: Vector3 = r["origem"]
	var dir: Vector3 = r["direcao"]
	var espaco := explorador.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(o, o + dir * 60.0, Camadas.TERRENO | Camadas.OBSTACULOS)
	var hit := espaco.intersect_ray(q)
	var de := explorador.global_position
	var bruto: Vector3 = hit["position"] if not hit.is_empty() else o + dir * ajustes.alcance_eco
	var preso := RegrasTravessia.ponto_do_eco(de, bruto, ajustes.alcance_eco)
	if hit.is_empty() or not preso.is_equal_approx(bruto):
		var q2 := PhysicsRayQueryParameters3D.create(Vector3(preso.x, de.y + 12.0, preso.z),
				Vector3(preso.x, de.y - 40.0, preso.z), Camadas.TERRENO | Camadas.OBSTACULOS)
		var chao := espaco.intersect_ray(q2)
		if not chao.is_empty():
			preso = chao["position"]
	ponto_mira = preso
	var novo: Bloqueio = null
	if travessia != null:
		novo = travessia.mirado(o, dir, de, ajustes.alcance_icone)
	if novo != alvo:
		alvo = novo
		alvo_mudou.emit(alvo)


## Disparo do eco (poderes-assinatura.md, Visual; direção "1 + 3" do playtest de 2026-12-13): o braço do scanner faz
## o gesto e o aparelho dispara um projétil fantasma na cor do elemento até o ponto, onde um selo de runas acende e o
## impacto da habilidade irrompe (EfeitoEco).
func _projecao(poder: PoderDados, ponto: Vector3) -> void:
	if _pai == null or not _pai.is_inside_tree():
		return
	var aparelho := explorador.ponto_scanner() if explorador != null else ponto + Vector3.UP
	if explorador != null:
		explorador.gesto_disparo()
	EfeitoEco.disparar(_pai, aparelho, ponto, poder, ajustes.raio_efeito)


## Eco que não sai: faísca apagada no aparelho (o HUD toca o bip e mostra o motivo).
func _falhar() -> void:
	if _pai != null and _pai.is_inside_tree() and explorador != null:
		EfeitoEco.falha(_pai, explorador.ponto_scanner())
