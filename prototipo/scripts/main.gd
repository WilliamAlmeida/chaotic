extends Node
## Ponto de entrada (main.tscn): alterna entre a tela de loadout e a batalha.
##
## Argumentos de linha de comando (depois de "--"):
##   --autoteste     uma partida IA x IA, imprime o resultado e fecha
##   --simular=N     N partidas IA x IA com loadouts aleatórios e tabela de vitórias
## Exemplo (rápido, sem janela):
##   godot --headless --fixed-fps 60 -- --simular=20

const CENA_LOADOUT := preload("res://cenas/loadout.tscn")
const CENA_BATALHA := preload("res://cenas/batalha.tscn")

var _tela: Node
var _ultimo_jogador: ConfigLutador
## null = Local sorteado a cada luta.
var _ultimo_local: LocalDados
var _simulacoes_restantes := 0
var _vitorias: Dictionary = {}
var _partidas: Dictionary = {}
var _tempos: Array[float] = []


func _ready() -> void:
	randomize()
	var simulacoes := 0
	for arg in OS.get_cmdline_user_args():
		if arg == "--autoteste":
			simulacoes = 1
		elif arg.begins_with("--simular="):
			simulacoes = int(arg.get_slice("=", 1))
	if simulacoes > 0:
		_simulacoes_restantes = simulacoes
		_proxima_simulacao()
	else:
		_abrir_loadout()


func _abrir_loadout() -> void:
	var loadout: Loadout = CENA_LOADOUT.instantiate()
	loadout.config_inicial = _ultimo_jogador
	loadout.local_inicial = _ultimo_local
	loadout.lutar.connect(func(jogador: ConfigLutador, local: LocalDados):
		_ultimo_jogador = jogador
		_ultimo_local = local
		_iniciar_batalha(_preparar_partida(jogador, local)))
	_trocar_tela(loadout)


## Sorteia o Local (se for o caso) e gera o oponente.
func _preparar_partida(jogador: ConfigLutador, local: LocalDados) -> ConfigPartida:
	var partida := ConfigPartida.new()
	partida.jogador = jogador
	partida.inimigo = Dados.gerar_loadout_ia(jogador.monstro)
	partida.local = local if local else Dados.catalogo.locais.pick_random()
	partida.local_sorteado = local == null
	return partida


func _iniciar_batalha(partida: ConfigPartida) -> void:
	var batalha: Batalha = CENA_BATALHA.instantiate()
	batalha.config = partida
	batalha.terminou.connect(_on_batalha_terminou.bind(partida))
	batalha.pediu_revanche.connect(func(): _iniciar_batalha(_preparar_partida(_ultimo_jogador, _ultimo_local)))
	batalha.pediu_menu.connect(_abrir_loadout)
	_trocar_tela(batalha)


func _trocar_tela(nova: Node) -> void:
	if is_instance_valid(_tela):
		remove_child(_tela)
		_tela.queue_free()
	_tela = nova
	add_child(nova)


func _on_batalha_terminou(_vitoria: bool, detalhes: Dictionary, partida: ConfigPartida) -> void:
	if not partida.simulacao:
		return
	var vencedor: String = detalhes["vencedor"]
	var perdedor: String = detalhes["perdedor"]
	_vitorias[vencedor] = int(_vitorias.get(vencedor, 0)) + 1
	_partidas[vencedor] = int(_partidas.get(vencedor, 0)) + 1
	_partidas[perdedor] = int(_partidas.get(perdedor, 0)) + 1
	_tempos.append(float(detalhes["tempo"]))
	print("Partida: %s venceu %s em %s (%.1fs, %s, energia restante %.0f)" % [
		vencedor, perdedor, detalhes["local"], detalhes["tempo"], detalhes["motivo"], detalhes["energia_restante"]])
	_proxima_simulacao.call_deferred()


func _proxima_simulacao() -> void:
	if _simulacoes_restantes <= 0:
		_imprimir_resumo()
		get_tree().quit()
		return
	_simulacoes_restantes -= 1
	var partida := ConfigPartida.new()
	partida.jogador = Dados.gerar_loadout_ia()
	partida.inimigo = Dados.gerar_loadout_ia(partida.jogador.monstro)
	partida.local = Dados.catalogo.locais.pick_random()
	partida.simulacao = true
	_iniciar_batalha(partida)


func _imprimir_resumo() -> void:
	print("=== Resumo das simulações ===")
	for id in _partidas:
		var v := int(_vitorias.get(id, 0))
		var p := int(_partidas[id])
		print("%-10s %2d vitórias em %2d partidas (%.0f%%)" % [id, v, p, 100.0 * v / maxf(1.0, p)])
	if not _tempos.is_empty():
		var soma := 0.0
		for t in _tempos:
			soma += t
		print("Duração média: %.1fs" % (soma / _tempos.size()))
