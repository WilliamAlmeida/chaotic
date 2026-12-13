extends Node
## Luta do Marco A (Fumarel + kit da Rede contra o Novato, IA nos dois lados) com capturas nos momentos de
## efeito: carta usada (rastro, aviso), assinatura, impacto (faíscas), esquiva e KO. Evidência do playtest.
##   godot --path prototipo res://ferramentas/capturar_luta_juice.tscn -- --saida=C:/pasta --semente=5
## Grava luta-juice-<momento>.webp na pasta dada e fecha no fim do 1º round (ou em TEMPO_MAX segundos).

const TEMPO_MAX := 70.0
## Quadros depois do fim do aviso, para o efeito estar no meio do caminho.
const ESPERA := {"projetil": 6, "investida": 9, "salto": 22, "area": -5}

var _pasta := ""
var _feitas: Dictionary[String, bool] = {}
var _batalha: Batalha


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	var semente := 5
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--semente="):
			semente = int(arg.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(_pasta)
	var cat := Dados.para_pasta()
	var colecao := Colecao.new()
	Pasta.aplicar_kit_inicial(colecao, cat)
	var montagem := Montagem.new()
	montagem.scan = ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	montagem.poderes.assign(colecao.poderes_registrados)
	montagem.equipamento_id = colecao.equipamentos[0]
	montagem.local_id = &"central_da_rede"
	var cfg := Pasta.montar_config(montagem, Dados.npc(&"novato"), Sorteio.gerador(semente, &"captura"), cat)
	cfg.simulacao = true
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.3
	aj.intro_iniciativa = 0.3
	aj.intro_equipamentos = 0.3
	_batalha = (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	_batalha.config = cfg
	_batalha.ajustes = aj
	add_child(_batalha)
	await _batalha.round_iniciado
	_batalha.jogador.poder_usado.connect(_on_poder_usado.bind("jogador"))
	_batalha.inimigo.poder_usado.connect(_on_poder_usado.bind("novato"))
	_batalha.inimigo.atingido.connect(_on_atingido)
	_batalha.jogador.desviou.connect(func(_l: Lutador) -> void: _capturar("esquiva", 2))
	_batalha.inimigo.desviou.connect(func(_l: Lutador) -> void: _capturar("esquiva-novato", 2))
	_batalha.round_terminou.connect(_on_round_terminou)
	get_tree().create_timer(TEMPO_MAX).timeout.connect(get_tree().quit)
	_roteiro_inicial()


## Dois momentos que a IA nem sempre mostra no 1º round: o rastro da esquiva e o arco do golpe básico.
func _roteiro_inicial() -> void:
	var j := _batalha.jogador
	j.esquivar(Vector3.RIGHT)
	_capturar("esquiva-rastro", 6)
	for i in 240:
		await get_tree().physics_frame
		if j.pode_agir() and j.basico_recarga <= 0.0 and i > 30:
			j.ataque_basico()
			_capturar("basico-arco-de-corte", 12)
			return


## Projétil em voo, já longe de quem atirou: é a foto do rastro.
func _process(_delta: float) -> void:
	if _batalha == null:
		return
	for no in get_tree().get_nodes_in_group("projeteis"):
		var p := no as Projetil
		if p != null and is_instance_valid(p.dono) and p.global_position.distance_to(p.dono.centro()) > 4.0:
			_capturar("rastro-projetil" if p.dono == _batalha.jogador else "rastro-projetil-novato", 0)


func _on_poder_usado(poder: PoderDados, assinatura: bool, quem: String) -> void:
	var tipo := "assinatura" if assinatura else "carta"
	var lutador := _batalha.jogador if quem == "jogador" else _batalha.inimigo
	var aviso := int(lutador.tempo_preparo(poder) * 60.0)
	_capturar("%s-%s-%s" % [quem, tipo, poder.id], maxi(2, aviso + int(ESPERA.get(poder.arquetipo, 4))))
	# Segunda foto do mesmo golpe, mais cedo: o aviso no chão ainda enchendo.
	_capturar("%s-%s-%s-aviso" % [quem, tipo, poder.id], 7)


func _on_atingido(_l: Lutador, _dano: float, critico: bool) -> void:
	_capturar("impacto-critico" if critico else "impacto", 7)


func _on_round_terminou(_numero: int, _vencedor: int, _motivo: StringName) -> void:
	await _capturar("fim-de-round", 8)
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()


## Uma captura por momento (a primeira vez que ele acontece), `quadros` depois do evento.
func _capturar(nome: String, quadros: int) -> void:
	if _feitas.has(nome):
		return
	_feitas[nome] = true
	for i in quadros:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join("luta-juice-%s.png" % nome)), true, Captura.QUALIDADE)
