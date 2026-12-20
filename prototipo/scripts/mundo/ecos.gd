class_name Ecos
extends Node
## Chaves do scanner (design/gdd/travessia-e-bloqueios.md, regras 1–7; revisão de 2026-12-20). Componente do
## Explorador; só funciona depois de configurar() (a Região injeta). O explorador sabe até 4 chaves, uma por elemento
## (Colecao.chaves, aprendidas no scan pelo Jogo): Queimar, Quebrar, Soprar e Molhar. Tocar Eco (Q / LB) usa a chave
## ativa no ponto da mira; Trocar (RB / roda do mouse) passa para a próxima; 1–4 escolhem direto. Não há roda, não há
## equipar e não há efeito de movimento: a chave só aplica o efeito de terreno do elemento, até 12 m (além, no limite),
## nunca fere. Cada uso emite UM estímulo `elemento` no ponto da chave (A3), revela o explorador escondido e começa a
## recarga fixa de 3 s. Uma chave que não serve para o bloqueio mirado acontece mesmo assim, não abre nada e mostra o
## verbo certo. O nó continua chamado "Ecos": a chave sai do scanner como um eco (a projeção fantasma do elemento).

## A lista de chaves aprendidas mudou (Jogo.aprender_chave_de).
signal ecos_mudaram()
signal ativo_mudou(indice: int)
## Uma chave foi usada: o poder que representa a chave (visual e som), o ponto e o resultado no bloqueio
## (RegrasTravessia.*, ou USADO sem bloqueio).
signal eco_usado(poder: PoderDados, ponto: Vector3, resultado: StringName)
## Tentou usar sem nenhuma chave aprendida (som curto de "sem chave").
signal sem_eco()
## Tentou usar durante a recarga.
signal em_recarga()
## O estímulo da chave saiu (exatamente um por uso).
signal estimulo_emitido(estimulo: Estimulo)
## O bloqueio sob a mira (até 15 m) mudou; null = nenhum.
signal alvo_mudou(bloqueio: Bloqueio)
## Chave que não serve: mostra o verbo certo do bloqueio por tempo_icone_certo s.
signal efeito_certo(bloqueio: Bloqueio)

const USADO: StringName = &"usado"
const SEM_ECO: StringName = &"sem_eco"
const RECARREGANDO: StringName = &"recarregando"
## Cor de cada elemento (estímulo e projeção).
const CORES := {&"brasa": Color(1.0, 0.5, 0.18), &"mare": Color(0.3, 0.7, 1.0), &"pedra": Color(0.78, 0.66, 0.45),
	&"tempestade": Color(0.75, 0.9, 1.0)}

## false = a entrada vem de fora (testes e ferramentas de captura).
var usar_entrada := true
var ajustes: AjustesTravessia
var camera: CameraOrbita
var explorador: Explorador
var travessia: Travessia
## Índice da chave ativa em Colecao.chaves.
var ativo := 0
## Segundos de recarga que faltam (0 = pronto).
var recarga := 0.0
## Bloqueio sob a mira (null se nenhum).
var alvo: Bloqueio
## Ponto da chave na mira atual (onde o efeito aconteceria).
var ponto_mira := Vector3.ZERO
## Usos desde configurar().
var usos := 0

var _criaturas: Array[Criatura] = []
var _pai: Node3D
var _ultimas: Array[StringName] = []
## Poder que representa cada chave (visual e som do disparo), criado uma vez por elemento.
static var _poderes: Dictionary = {}


func _ready() -> void:
	process_physics_priority = Prioridades.CONTROLE
	set_physics_process(false)


## Injeção pela raiz (Regiao). travessia pode ser null (Região sem bloqueios); pai_efeitos recebe a projeção.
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
	ativo = RegrasChaves.ativo_valido(ativo, chaves().size())
	_ultimas = chaves()
	set_physics_process(true)


## Chaves aprendidas (elementos, na ordem de RegrasChaves.ELEMENTOS).
func chaves() -> Array[StringName]:
	if Jogo.estado == null:
		return []
	return Jogo.estado.colecao.chaves.duplicate()


## Elemento da chave ativa (&"" sem chaves).
func elemento_ativo() -> StringName:
	var lista := chaves()
	if lista.is_empty():
		return &""
	return lista[RegrasChaves.ativo_valido(ativo, lista.size())]


## Poder que representa a chave ativa (null sem chaves).
func poder_ativo() -> PoderDados:
	var el := elemento_ativo()
	return poder_da_chave(el) if el != &"" else null


## Poder que representa a chave de `elemento` no visual e no som (projétil do elemento, com o verbo como nome).
static func poder_da_chave(elemento: StringName) -> PoderDados:
	if not _poderes.has(elemento):
		var p := PoderDados.new()
		p.nome = RegrasChaves.verbo(elemento)
		p.arquetipo = "projetil"
		p.bonus_elemento = {String(elemento): 1}
		_poderes[elemento] = p
	return _poderes[elemento]


## Efeitos de todas as chaves aprendidas (o verbo verde/branco sobre o bloqueio, regra 12).
func efeitos_equipados() -> Array[StringName]:
	var r: Array[StringName] = []
	for el: StringName in chaves():
		r.append(RegrasChaves.efeito(el))
	return r


## Escolhe a chave ativa pelo índice (teclas 1–4).
func trocar_para(indice: int) -> void:
	var n := chaves().size()
	if indice < 0 or indice >= n or indice == ativo:
		return
	ativo = indice
	ativo_mudou.emit(ativo)


## Próxima chave (Trocar).
func trocar_proximo() -> void:
	var n := chaves().size()
	if n <= 1:
		return
	ativo = RegrasChaves.proximo(ativo, n)
	ativo_mudou.emit(ativo)


## Torna ativa a chave de `elemento`, se ela foi aprendida (ex.: a chave que acabou de ser aprendida). Sincroniza a
## lista na hora: chamada logo depois de aprender, antes do próximo quadro perceber a lista nova.
func ativar(elemento: StringName) -> void:
	var lista := chaves()
	var i := lista.find(elemento)
	if i < 0:
		return
	var mudou_lista := lista != _ultimas
	_ultimas = lista
	if mudou_lista:
		ecos_mudaram.emit()
	if i != ativo or mudou_lista:
		ativo = i
		ativo_mudou.emit(ativo)


## Fração da recarga cumprida (1 = pronto).
func recarga_fracao() -> float:
	if ajustes == null or ajustes.recarga_eco <= 0.0:
		return 1.0
	return clampf(1.0 - recarga / ajustes.recarga_eco, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	recarga = maxf(0.0, recarga - delta)
	var agora := chaves()
	if agora != _ultimas:
		var ativa_antes := _ultimas[ativo] if ativo < _ultimas.size() else &""
		_ultimas = agora
		var i := agora.find(ativa_antes)
		ativo = i if i >= 0 else RegrasChaves.ativo_valido(ativo, agora.size())
		ecos_mudaram.emit()
	_atualizar_mira()
	if usar_entrada and Entrada.em(Entrada.Contexto.EXPLORACAO):
		_ler_entrada()


func _ler_entrada() -> void:
	for i: int in 4:
		var acao := StringName("expl_eco_%d" % (i + 1))
		if InputMap.has_action(acao) and Input.is_action_just_pressed(acao):
			trocar_para(i)
	if Input.is_action_just_pressed(&"expl_eco"):
		usar()
	if Input.is_action_just_pressed(&"expl_eco_trocar"):
		trocar_proximo()


## Usa a chave ativa no ponto da mira (tocar Eco).
func usar() -> StringName:
	_atualizar_mira()
	return usar_no_ponto(ponto_mira, alvo)


## Usa a chave ativa com o efeito em `ponto` (já preso ao alcance) e `mirado` o bloqueio sob a mira (ou null).
## Devolve o resultado: RegrasTravessia.ABRIU / PARCIAL / NAO_SERVE / JA_ABERTO, USADO, SEM_ECO ou RECARREGANDO.
func usar_no_ponto(ponto: Vector3, mirado: Bloqueio = null) -> StringName:
	var el := elemento_ativo()
	if el == &"":
		sem_eco.emit()
		return SEM_ECO
	if recarga > 0.0:
		em_recarga.emit()
		_falhar()
		return RECARREGANDO
	var poder := poder_da_chave(el)
	recarga = ajustes.recarga_eco
	usos += 1
	var resultados := {}
	# O terreno reage quando o projétil chega, não no disparo (melhorias P2): o resultado é calculado na hora, só o
	# que se vê (bloqueio abrindo) espera o voo.
	var voo := EfeitoEco.tempo_de_voo(explorador.ponto_scanner(), ponto) if explorador != null else 0.0
	var efeito := RegrasChaves.efeito(el)
	if travessia != null:
		resultados = travessia.aplicar_efeito(efeito, ponto, ajustes.raio_efeito, voo)
	var resultado := _resumo(resultados, efeito, mirado)
	if resultado == RegrasTravessia.NAO_SERVE:
		efeito_certo.emit(mirado)
	_emitir_estimulo(el, ponto)
	if explorador != null:
		explorador.revelar(ajustes.tempo_revelado)
	_projecao(poder, ponto)
	eco_usado.emit(poder, ponto, resultado)
	return resultado


## O resultado mais forte entre os bloqueios atingidos; NAO_SERVE se há um bloqueio mirado (fechado) que a chave não
## abre.
func _resumo(resultados: Dictionary, efeito: StringName, mirado: Bloqueio) -> StringName:
	var ordem: Array[StringName] = [RegrasTravessia.ABRIU, RegrasTravessia.PARCIAL, RegrasTravessia.ATRAVESSA,
			RegrasTravessia.JA_ABERTO]
	for r: StringName in ordem:
		if resultados.values().has(r):
			return r
	if mirado != null and not (mirado.aberto and mirado.dados.abre):
		if not mirado.efeitos().has(efeito):
			return RegrasTravessia.NAO_SERVE
	if resultados.values().has(RegrasTravessia.NAO_SERVE):
		return RegrasTravessia.NAO_SERVE
	return USADO


## Um estímulo `elemento` no ponto da chave, para todas as criaturas (a distância decide quem percebe).
func _emitir_estimulo(elemento: StringName, ponto: Vector3) -> void:
	var e := Estimulo.criar(Estimulo.ELEMENTO, ponto, ajustes.intensidade_estimulo, ajustes.raio_estimulo)
	e.elemento = elemento
	for c: Criatura in _criaturas:
		if is_instance_valid(c) and c.is_inside_tree() and c.ativa and not c.fora_de_cena:
			c.receber_estimulo(e)
	estimulo_emitido.emit(e)


## Mira: raio do visor contra o cenário; o ponto da chave fica a até alcance_eco do explorador (no chão quando preso).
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


## Disparo (poderes-assinatura.md, Visual; direção "1 + 3" do playtest de 2026-12-13): o braço do scanner faz o gesto e
## o aparelho dispara um projétil fantasma na cor do elemento até o ponto, onde um selo de runas acende (EfeitoEco).
func _projecao(poder: PoderDados, ponto: Vector3) -> void:
	if _pai == null or not _pai.is_inside_tree():
		return
	var aparelho := explorador.ponto_scanner() if explorador != null else ponto + Vector3.UP
	if explorador != null:
		explorador.gesto_disparo()
	EfeitoEco.disparar(_pai, aparelho, ponto, poder, ajustes.raio_efeito)


## Chave que não sai: faísca apagada no aparelho (o HUD toca o bip e mostra o motivo).
func _falhar() -> void:
	if _pai != null and _pai.is_inside_tree() and explorador != null:
		EfeitoEco.falha(_pai, explorador.ponto_scanner())
