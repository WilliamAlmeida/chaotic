extends Node
## Autoload "Jogo": dono do EstadoJogo. Toda escrita no estado passa por aqui (ADR-0002).
## O RelogioMundo (filho, criado em _ready) é o relógio único do mundo (tempo-e-clima.md); o estado dele mora no
## EstadoJogo e é reiniciado a cada jogo novo.

## Nó inicial de um jogo novo (R10).
const NO_INICIAL: StringName = &"central"

## Emitido depois que um scan entra na coleção (HUD e Salão ouvem).
signal scan_registrado(scan: ScanDados)
## Emitido a cada vitória registrada; `primeira` indica a 1ª sobre aquele NPC.
signal vitoria_registrada(npc: NpcDados, primeira: bool)

## Estado atual; leitura livre, escrita só pelos métodos desta classe (e do RelogioMundo, filho dela).
var estado: EstadoJogo
## Relógio do mundo (filho). null em instâncias de teste que não entram na árvore.
var relogio: RelogioMundo


func _ready() -> void:
	relogio = RelogioMundo.new()
	relogio.name = "RelogioMundo"
	add_child(relogio)
	# Única leitura do relógio do sistema para a semente (exceção da ADR-0005).
	novo_jogo(int(Time.get_unix_time_from_system()))


## Cria um EstadoJogo novo com a semente e o Nó inicial registrado.
func novo_jogo(semente: int) -> void:
	estado = EstadoJogo.new()
	estado.semente_mundo = semente
	estado.ultimo_no = NO_INICIAL
	# Kit inicial da Rede (pasta.md, regra 2): Central da Rede, 3 poderes e 2 equipamentos.
	Pasta.aplicar_kit_inicial(estado.colecao, Dados.para_pasta())
	if relogio != null:
		relogio.iniciar(estado)


## Guarda uma cópia do scan na coleção, com selo NOVA e painel adiado (R12).
func registrar_scan(scan: ScanDados) -> void:
	var copia: ScanDados = scan.duplicate_deep()
	copia.nova = true
	estado.colecao.scans.append(copia)
	estado.cartas_novas_pendentes.append(copia)
	scan_registrado.emit(copia)


## Registra poderes na coleção (scan-por-observacao.md, regra 10: os poderes registrados no scan entram em
## poderes_registrados, para o deck). Não repete; devolve só os que eram novos.
func registrar_poderes(ids: Array[StringName]) -> Array[StringName]:
	var novos: Array[StringName] = []
	for id: StringName in ids:
		if id != &"" and not estado.colecao.poderes_registrados.has(id):
			estado.colecao.poderes_registrados.append(id)
			novos.append(id)
	return novos


## Registra a vitória sobre um NPC. Devolve true na 1ª vez (o Local dele entra na coleção, R9).
func registrar_vitoria(npc: NpcDados) -> bool:
	var npc_id := StringName(npc.id)
	var primeira: bool = not estado.npcs_vencidos.has(npc_id)
	if primeira:
		estado.npcs_vencidos.append(npc_id)
		if npc.local != null:
			var local_id := StringName(npc.local.id)
			if not estado.colecao.locais.has(local_id):
				estado.colecao.locais.append(local_id)
	vitoria_registrada.emit(npc, primeira)
	return primeira


## Estado da região; cria um vazio se não existir.
func estado_regiao(id: StringName) -> EstadoRegiao:
	if not estado.regioes.has(id):
		estado.regioes[id] = EstadoRegiao.new()
	return estado.regioes[id]


## Grava o estado da região.
func salvar_estado_regiao(id: StringName, e: EstadoRegiao) -> void:
	estado.regioes[id] = e


## Registra o último Nó usado.
func registrar_no(id: StringName) -> void:
	estado.ultimo_no = id


## Montagem atual (Marco A: a 1ª das montagens; uma vazia se não houver). Só leitura: grave com salvar_montagem.
func montagem_atual() -> Montagem:
	if estado.montagens.is_empty():
		return Montagem.new()
	return estado.montagens[0]


## Grava uma cópia da montagem como a atual (intenção da Pasta; a inválida também pode ser salva, A6).
func salvar_montagem(m: Montagem) -> void:
	var copia: Montagem = m.duplicate_deep()
	if estado.montagens.is_empty():
		estado.montagens.append(copia)
	else:
		estado.montagens[0] = copia


## A carta foi vista na Pasta: some o selo NOVA (R12).
func marcar_vista(scan: ScanDados) -> void:
	for s in estado.colecao.scans:
		if s == scan or Pasta.mesma_carta(s, scan):
			s.nova = false


## Tira e devolve as cartas cujo painel esperava o Salão (R12); o selo NOVA continua até a Pasta mostrá-las.
func consumir_cartas_novas() -> Array[ScanDados]:
	var lista: Array[ScanDados] = estado.cartas_novas_pendentes.duplicate()
	estado.cartas_novas_pendentes.clear()
	return lista


## Grava um bloqueio permanente aberto (travessia-e-bloqueios.md, regra 5). Devolve true se era novo.
func abrir_bloqueio(id: StringName) -> bool:
	if id == &"" or estado.bloqueios_abertos.has(id):
		return false
	estado.bloqueios_abertos.append(id)
	return true


## Troca os ecos equipados (poderes-assinatura.md, regra 14; até 3, só habilidades registradas).
func definir_ecos(ids: Array[StringName]) -> void:
	var lista: Array[StringName] = []
	for id: StringName in ids:
		RegrasEcos.equipar(lista, id, estado.colecao.poderes_registrados, AjustesTravessia.padrao().max_ecos)
	estado.colecao.ecos = lista
