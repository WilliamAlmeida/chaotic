extends "res://ferramentas/capturar_poderes.gd"
## Capturas da frente G3 (efeitos dos poderes), prefixo v1-g3-: as mesmas fotos do capturar_poderes (aviso, golpe
## e impacto de cada poder), com a distância da investida ajustada ao alcance do poder (a investida curta tem de
## encostar no alvo para o impacto aparecer na foto) e um modo de luta com dois golpes ao mesmo tempo.
## Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_g3.tscn -- --saida=C:/pasta [--poder=<id>] [--camera=luta]
##   godot --path prototipo res://ferramentas/capturar_g3.tscn -- --saida=C:/pasta --duplo=<id do jogador>,<id do oponente>
## --duplo: câmera do jogo, o jogador e o oponente soltam cada um a sua skill no mesmo instante; seis fotos ao
## longo do golpe (v1-g3-luta-dupla-<a>-<b>-<n>.webp), para conferir se o aviso e os dois golpes continuam legíveis.

## Folga (m) além do alcance da investida, para ela encostar no alvo.
const FOLGA_INVESTIDA := 1.2
## Instantes (s de jogo) das fotos do modo --duplo, contados do disparo.
const FOTOS_DUPLO: Array[float] = [0.2, 0.45, 0.65, 0.85, 1.05, 1.35]

var _duplo: PackedStringArray = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--duplo="):
			_duplo = arg.get_slice("=", 1).split(",")
	if _duplo.size() != 2:
		super._ready()
		return
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	_camera_luta = true
	await _montar_luta()
	await _capturar_duplo(Dados.poder(StringName(_duplo[0])), Dados.poder(StringName(_duplo[1])))
	get_tree().quit()


func _posicionar(p: PoderDados) -> void:
	super._posicionar(p)
	if p.arquetipo != "investida":
		return
	var alcance: float = p.velocidade_investida() * p.duracao_investida(Lutador.DURACAO_INVESTIDA)
	var d: float = minf(DISTANCIA["investida"], alcance + FOLGA_INVESTIDA)
	_batalha.jogador.global_position = Vector3(0, 0.05, d * 0.5)
	_batalha.inimigo.global_position = Vector3(0, 0.05, -d * 0.5)
	_batalha.jogador.encarar_alvo()
	_batalha.inimigo.encarar_alvo()
	_batalha.jogador.reset_physics_interpolation()
	_batalha.inimigo.reset_physics_interpolation()


func _nome_arquivo(p: PoderDados, momento: String) -> String:
	return _pasta.path_join("v1-g3-%s-%s.png" % [p.id, momento])


## Jogador usa `a` e o oponente usa `b` no mesmo instante; fotos em FOTOS_DUPLO.
func _capturar_duplo(a: PoderDados, b: PoderDados) -> void:
	var j := _batalha.jogador
	var i := _batalha.inimigo
	j.global_position = Vector3(0, 0.05, 4.5)
	i.global_position = Vector3(0.6, 0.05, -4.5)
	j.encarar_alvo()
	i.encarar_alvo()
	j.reset_physics_interpolation()
	i.reset_physics_interpolation()
	await _segundos(0.8)
	j.assinaturas[0] = a
	j.recarga_assinatura[0] = 0.0
	i.assinaturas[0] = b
	i.recarga_assinatura[0] = 0.0
	var inicio: float = _relogio
	if not j.usar_assinatura(0) or not i.usar_assinatura(0):
		push_warning("capturar_g3: um dos golpes não saiu")
	for k in FOTOS_DUPLO.size():
		await _ate(inicio, FOTOS_DUPLO[k])
		await RenderingServer.frame_post_draw
		var caminho := _pasta.path_join("v1-g3-luta-dupla-%s-%s-%d.png" % [a.id, b.id, k + 1])
		get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
		print("Captura: ", caminho)
