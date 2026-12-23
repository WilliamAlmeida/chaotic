extends Node
## Autoload "Jogo": dono do EstadoJogo. Toda escrita no estado passa por aqui (ADR-0002).
## O RelogioMundo (filho, criado em _ready) é o relógio único do mundo (tempo-e-clima.md); o estado dele mora no
## EstadoJogo e é reiniciado a cada jogo novo.

## Nó inicial de um jogo novo (R10).
const NO_INICIAL: StringName = &"central"

## Emitido depois que um scan entra na coleção (HUD e Salão ouvem).
signal scan_registrado(scan: ScanDados)
## Uma região virou destino direto do Portal (regra 5a).
signal destino_liberado(id: StringName)
## Emitido quando o scan daria uma carta igual a uma da coleção: ela não entra (pasta.md, cartas repetidas).
signal scan_repetido(scan: ScanDados)
## Emitido a cada vitória registrada; `primeira` indica a 1ª sobre aquele NPC.
signal vitoria_registrada(npc: NpcDados, primeira: bool)
## Uma carta de Cenário entrou na coleção por um marco de cenário do mundo (segredos de Teralume).
signal local_ganho(local: LocalDados)
## Um rival passou a ser conhecido: o jogador conversou com ele no acampamento dele numa região (plano de
## finalização v1, H1).
signal rival_conhecido(npc: NpcDados)
## O jogador aprendeu a chave de um elemento (1º scan concluído de uma criatura dele; travessia-e-bloqueios.md, regra 2).
signal chave_aprendida(elemento: StringName)

## Estado atual; leitura livre, escrita só pelos métodos desta classe (e do RelogioMundo, filho dela).
var estado: EstadoJogo
## Relógio do mundo (filho). null em instâncias de teste que não entram na árvore.
var relogio: RelogioMundo
## Gravação em disco (salvar-e-carregar.md). null = desligada: o jogo novo do _ready, os testes e as ferramentas
## não leem nem gravam nada. A tela inicial (main.gd) liga com ativar_salvamento(); os testes usam um caminho
## próprio em user:// e voltam para null ao terminar.
var salvamento: Salvamento
## Último scan recusado por ser repetido (o objeto recebido em registrar_scan), para a HUD trocar o aviso.
var ultimo_repetido: ScanDados


func _ready() -> void:
	relogio = RelogioMundo.new()
	relogio.name = "RelogioMundo"
	add_child(relogio)
	comecar_jogo_novo()


## Conta o tempo de jogo (EstadoJogo.tempo_jogo). A autoload pausa com a árvore, então a Pausa não conta.
func _process(delta: float) -> void:
	contar_tempo(delta)


## Soma `delta` segundos ao tempo de jogo (valores inválidos ou negativos são ignorados).
func contar_tempo(delta: float) -> void:
	if estado != null and is_finite(delta) and delta > 0.0:
		estado.tempo_jogo += delta


## A tela "Campeão da Rede" apareceu e foi fechada: não aparece de novo (RegrasFinal.deve_mostrar).
func marcar_final_visto() -> void:
	estado.final_visto = true


## Uma cena de câmera tocou (ou foi pulada): não toca de novo neste save. Devolve true se era nova.
func marcar_cena_vista(id: StringName) -> bool:
	if estado == null or id == &"" or estado.cenas_vistas.has(id):
		return false
	estado.cenas_vistas.append(id)
	return true


## Nome da região `id` como a Rede o mostra agora: a Costa perde letras perto do fim (RegrasEsquecimento).
func nome_da_regiao(id: StringName) -> String:
	var b := Dados.regiao(id)
	if b == null:
		return String(id)
	return RegrasEsquecimento.nome(id, b.nome, estado.cenas_vistas) if estado != null else b.nome


## Jogo novo com a semente do relógio do sistema (única leitura do relógio para a semente; exceção da ADR-0005).
func comecar_jogo_novo() -> void:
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


## Guarda uma cópia do scan na coleção, com selo NOVA e painel adiado (R12). O scan concluído também ensina a chave
## do elemento da espécie, mesmo quando a carta é repetida (scan-por-observacao.md, regra 12a).
func registrar_scan(scan: ScanDados) -> bool:
	aprender_chave_de(Dados.monstro(scan.especie_id) if scan != null else null)
	if Pasta.colecao_tem_igual(estado.colecao, scan):
		ultimo_repetido = scan
		scan_repetido.emit(scan)
		return false
	var copia: ScanDados = scan.duplicate_deep()
	copia.nova = true
	estado.colecao.scans.append(copia)
	estado.cartas_novas_pendentes.append(copia)
	scan_registrado.emit(copia)
	return true


## Registra poderes na coleção (scan-por-observacao.md, regra 10: os poderes registrados no scan entram em
## poderes_registrados, para o deck). Não repete; devolve só os que eram novos.
func registrar_poderes(ids: Array[StringName]) -> Array[StringName]:
	var novos: Array[StringName] = []
	for id: StringName in ids:
		if id != &"" and not estado.colecao.poderes_registrados.has(id):
			estado.colecao.poderes_registrados.append(id)
			novos.append(id)
	return novos


## Ganha a carta de Cenário `id` (marco de cenário de um segredo). Devolve true se ela era nova.
func ganhar_local(id: StringName) -> bool:
	if estado == null or id == &"" or estado.colecao.locais.has(id):
		return false
	estado.colecao.locais.append(id)
	var l := Dados.local(id)
	if l != null:
		local_ganho.emit(l)
	return true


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


## Grava o rival como conhecido (conversa no acampamento dele, H1): daí em diante ele pode ser desafiado assim que o
## anterior for vencido (EscadaNpcs.destravado). Devolve true se ele era novo.
func conhecer_rival(npc: NpcDados) -> bool:
	if estado == null or not EscadaNpcs.marcar_conhecido(estado.npcs_conhecidos, npc):
		return false
	rival_conhecido.emit(npc)
	return true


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


## Libera a região `id` como destino direto do Portal (1º scan concluído nela, fluxo-de-cenas.md regra 5a).
## Devolve true se ela era nova; ids que não são região do mundo (ex.: a sala cinza) são ignorados.
func liberar_destino(id: StringName) -> bool:
	if estado == null or not RegrasViagem.e_regiao(id) or estado.destinos_liberados.has(id):
		return false
	estado.destinos_liberados.append(id)
	destino_liberado.emit(id)
	return true


## O jogador entrou na região `id` (a bússola passa a mostrar o nome dela). Devolve true se era a primeira vez.
func visitar_regiao(id: StringName) -> bool:
	if estado == null or not RegrasViagem.e_regiao(id) or estado.regioes_visitadas.has(id):
		return false
	estado.regioes_visitadas.append(id)
	return true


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


# ---------------------------------------------------------------------
# Salvar e carregar (salvar-e-carregar.md)
# ---------------------------------------------------------------------

## Liga a gravação em disco no caminho dado e devolve o Salvamento (a tela inicial chama; os testes passam um
## caminho próprio).
func ativar_salvamento(caminho: String = Salvamento.CAMINHO_PADRAO) -> Salvamento:
	salvamento = Salvamento.new(caminho)
	return salvamento


## Grava o estado atual no slot. ERR_UNAVAILABLE com a gravação desligada (salvamento == null).
func salvar_jogo() -> Error:
	if salvamento == null or estado == null:
		return ERR_UNAVAILABLE
	return salvamento.salvar(estado)


## Troca o estado pelo do slot e religa o relógio do mundo a ele (período, tempo, climas e histórico voltam como
## estavam). false se não há save legível: o estado atual fica como está (veja salvamento.status).
func carregar_jogo() -> bool:
	if salvamento == null:
		return false
	var carregado := salvamento.carregar()
	if carregado == null:
		return false
	_sanear(carregado)
	estado = carregado
	if relogio != null:
		relogio.ligar(estado)
	return true


## Corrige o que um save editado à mão ou antigo pode trazer fora das regras, sem descartar o resto.
func _sanear(e: EstadoJogo) -> void:
	if e.ultimo_no == &"":
		e.ultimo_no = NO_INICIAL
	if not RegrasTempo.PERIODOS.has(e.periodo):
		e.periodo = RegrasTempo.DIA
		e.tempo_no_periodo = 0.0
	if not is_finite(e.tempo_no_periodo) or e.tempo_no_periodo < 0.0:
		e.tempo_no_periodo = 0.0
	if e.viradas < 0:
		e.viradas = 0
	if not is_finite(e.tempo_jogo) or e.tempo_jogo < 0.0:
		e.tempo_jogo = 0.0
	# A fenda da fumaça foi para a cena das Cinzas (plano de regiões, E2): o id aberto muda junto.
	var antigo := e.bloqueios_abertos.find(SegredosTeralume.ID_FENDA_ANTIGO)
	if antigo >= 0:
		e.bloqueios_abertos[antigo] = SegredosTeralume.ID_FENDA
	# E a ilhota foi para a cena das Marés (E4).
	antigo = e.bloqueios_abertos.find(SegredosTeralume.ID_ILHOTA_ANTIGO)
	if antigo >= 0:
		e.bloqueios_abertos[antigo] = SegredosTeralume.ID_ILHOTA
	# E a ruína foi para a cena do Mar de Dunas (E4).
	antigo = e.bloqueios_abertos.find(SegredosTeralume.ID_RUINA_ANTIGO)
	if antigo >= 0:
		e.bloqueios_abertos[antigo] = SegredosTeralume.ID_RUINA
	# Saves de antes da viagem direta (2026-12-13): os destinos saem das regiões gravadas nas cartas.
	if e.destinos_liberados.is_empty() and e.colecao != null:
		e.destinos_liberados = RegrasViagem.deduzir_das_cartas(e.colecao.scans)
	# Saves de antes da bússola com as passagens (2026-12-23): as visitadas saem dos destinos e das cenas de chegada.
	if e.regioes_visitadas.is_empty():
		e.regioes_visitadas = RegrasOrientacao.deduzir_visitadas(e.destinos_liberados, e.cenas_vistas)
	# Saves de antes das chaves (2026-12-20): as chaves saem dos elementos das espécies das cartas.
	if e.colecao != null and e.colecao.chaves.is_empty():
		e.colecao.chaves = RegrasChaves.deduzir(e.colecao.scans)
	# Saves antigos podiam guardar cópias exatas da mesma carta (antes do bloqueio de repetidas).
	if e.colecao != null and Pasta.remover_repetidas(e.colecao) > 0:
		var pendentes: Array[ScanDados] = []
		for s in e.cartas_novas_pendentes:
			if e.colecao.scans.has(s):
				pendentes.append(s)
		e.cartas_novas_pendentes = pendentes


## Escolhe o adversário do Desafiar (escada da Rede; ia-de-duelista.md, regra 12). O Salão só oferece os
## destravados (EscadaNpcs); &"" volta ao padrão (o próximo da escada).
func escolher_adversario(npc_id: StringName) -> void:
	estado.adversario_escolhido = npc_id


## Grava um bloqueio permanente aberto (travessia-e-bloqueios.md, regra 5). Devolve true se era novo.
func abrir_bloqueio(id: StringName) -> bool:
	if id == &"" or estado.bloqueios_abertos.has(id):
		return false
	estado.bloqueios_abertos.append(id)
	return true


## Aprende a chave do elemento principal da espécie (travessia-e-bloqueios.md, regra 2). true se era nova.
func aprender_chave_de(especie: MonstroDados) -> bool:
	var el := RegrasChaves.elemento_da_especie(especie)
	if el == &"" or not RegrasChaves.aprender(estado.colecao.chaves, el):
		return false
	chave_aprendida.emit(el)
	return true


## Define as chaves aprendidas (testes, ferramentas e saves antigos), filtradas e na ordem de RegrasChaves.ELEMENTOS.
func definir_chaves(elementos: Array[StringName]) -> void:
	var lista: Array[StringName] = []
	for el: StringName in elementos:
		RegrasChaves.aprender(lista, el)
	estado.colecao.chaves = lista
