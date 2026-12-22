extends Node
## Evidência do Bestiário (plano de finalização v1, F3): a tela isolada, sem o resto do jogo, em três estados de
## coleção (jogo novo sem scans, coleção parcial e coleção completa), no teclado e no controle, em 1920x1080 e
## 1280x720. Grava v1-f3-*.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_bestiario.tscn -- --saida=C:/caminho/production/qa/evidence
## Sem --saida, grava em production/qa/evidence do repositório.

const CENA := preload("res://cenas/ui/bestiario/bestiario.tscn")
const ANCIAS_TODAS: Array[StringName] = [&"Cinzas_Braseonte_Ancio", &"Mares_Abissarca_Ancia"]

var _pasta := ""
var _tela: TelaBestiario


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida=") or arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(110.0).timeout.connect(func() -> void: get_tree().quit(1))
	_tela = CENA.instantiate()
	_tela.usar_mouse = false
	add_child(_tela)
	await _quadros(5)

	# 1080p: jogo novo (lê o Jogo.estado, sem nenhum scan), parcial e completa.
	await _tamanho(Vector2i(1920, 1080))
	Jogo.novo_jogo(7)
	await _estado("novo", Entrada.TECLADO_MOUSE, "1080", func() -> void: _tela.abrir())
	var parcial := _colecao_parcial()
	await _estado("parcial", Entrada.CONTROLE, "1080", func() -> void: _tela.abrir(parcial, [&"Cinzas_Braseonte_Ancio"], &"fumarel"))
	await _estado("parcial-velamar", Entrada.TECLADO_MOUSE, "1080", func() -> void: _tela.abrir(parcial, [&"Cinzas_Braseonte_Ancio"], &"velamar"))
	await _estado("parcial-nao-escaneada", Entrada.CONTROLE, "1080", func() -> void: _tela.abrir(parcial, [&"Cinzas_Braseonte_Ancio"], &"pirocanto"))
	var completa := _colecao_completa()
	await _estado("completo", Entrada.CONTROLE, "1080", func() -> void: _tela.abrir(completa, ANCIAS_TODAS, &"miralume"))

	# 720p (a janela padrão do projeto).
	await _tamanho(Vector2i(1280, 720))
	await _estado("novo", Entrada.TECLADO_MOUSE, "720", func() -> void: _tela.abrir())
	await _estado("parcial", Entrada.CONTROLE, "720", func() -> void: _tela.abrir(parcial, [&"Cinzas_Braseonte_Ancio"], &"craguil"))
	await _estado("completo", Entrada.CONTROLE, "720", func() -> void: _tela.abrir(completa, ANCIAS_TODAS, &"abissarca"))
	get_tree().quit()


func _estado(nome: String, dispositivo: StringName, resolucao: String, abrir: Callable) -> void:
	Entrada.dispositivo = dispositivo
	Entrada.dispositivo_mudou.emit(dispositivo)
	abrir.call()
	await _quadros(110)
	# O ponteiro do mouse de quem roda a captura não pode trocar o dispositivo nem o foco.
	Entrada.dispositivo = dispositivo
	Entrada.dispositivo_mudou.emit(dispositivo)
	_tela.foco_inicial()
	await _quadros(12)
	await _foto("v1-f3-%s-%s-%s.png" % [nome, "controle" if dispositivo == Entrada.CONTROLE else "teclado", resolucao])


## Coleção parcial: 7 espécies, uma no auge, uma ferida, e só parte das habilidades registradas.
func _colecao_parcial() -> Colecao:
	var c := Colecao.new()
	var estados := {&"fumarel": &"auge", &"cindravil": &"normal", &"braseonte": &"normal", &"velamar": &"normal",
		&"craguil": &"normal", &"sirocal": &"ferida", &"prismolito": &"auge"}
	for id: StringName in estados:
		var m := Dados.monstro(id)
		var s := ConfigLutador.scan_da_especie(m)
		s.estado = estados[id]
		s.tracos = [&"dia", &"limpo", _regiao_da_faccao(m)] as Array[StringName]
		if s.estado == &"auge":
			for chave: String in Regras.ATRIBUTOS:
				s.set(chave, mini(100, int(s.atributo(chave)) + 8))
		elif s.estado == &"ferida":
			for chave: String in Regras.ATRIBUTOS:
				s.set(chave, maxi(1, int(s.atributo(chave)) - 12))
			s.tracos.append(&"calejada")
		c.scans.append(s)
	# Fumarel: as duas habilidades; Cindravil e Velamar: só a primeira; as outras: nenhuma.
	for id: StringName in [&"fumarel", &"cindravil", &"velamar"]:
		c.poderes_registrados.append(StringName(Dados.monstro(id).poderes_assinatura[0].id))
	c.poderes_registrados.append(StringName(Dados.monstro(&"fumarel").poderes_assinatura[1].id))
	return c


## Coleção completa: as 15 espécies e todas as habilidades inatas registradas.
func _colecao_completa() -> Colecao:
	var c := Colecao.new()
	for m: MonstroDados in Dados.monstros.values():
		var s := ConfigLutador.scan_da_especie(m)
		# Como se tivesse sido escaneada em todas as regiões onde aparece (todas as faixas de região completas).
		s.tracos = [&"dia", &"limpo"] as Array[StringName]
		s.tracos.append_array(RegrasBestiario.regioes_da_especie(StringName(m.id)))
		c.scans.append(s)
		for p: PoderDados in m.poderes_assinatura:
			c.poderes_registrados.append(StringName(p.id))
	return c


func _regiao_da_faccao(m: MonstroDados) -> StringName:
	return RegrasBestiario.REGIAO_DA_FACCAO.get(StringName(m.faccao.id), &"bosque")


func _tamanho(t: Vector2i) -> void:
	get_window().size = t
	await _quadros(8)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", nome, " ", img.get_size())
