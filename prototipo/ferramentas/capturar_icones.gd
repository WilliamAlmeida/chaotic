extends Node
## Capturas da frente G2 (ícones nos botões e menus): tela inicial, confirmação de "Novo jogo", Pausa no Salão e na
## luta de treino, Opções (pela Pausa), Bestiário e Guia de controles, no teclado e no controle, em 1280x720 e
## 1920x1080. Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_icones.tscn -- --prefixo=v1-g2-antes- --tam=1280x720
## Argumentos: --prefixo= (padrão v1-g2-), --tam=LARGURAxALTURA (uma só; padrão roda as duas), --saida=PASTA.
## Arquivos: <prefixo><tela>-<teclado|controle>-<tam>.webp. As preferências e os volumes usam caminhos próprios em
## user:// (apagados ao fim), então nada do que o jogador escolheu é tocado.

const CAMINHO_PREFERENCIAS := "user://captura_icones_preferencias.cfg"
const CAMINHO_SOM := "user://captura_icones_som.cfg"
const ANCIAS: Array[StringName] = [&"Cinzas_Braseonte_Ancio"]

var _pasta := ""
var _prefixo := "v1-g2-"
var _tam := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	var tamanhos: Array[String] = ["1280x720", "1920x1080"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--tam="):
			tamanhos = [arg.get_slice("=", 1)]
		elif arg.begins_with("--prefixo="):
			_prefixo = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(300.0).timeout.connect(func() -> void: get_tree().quit(1))
	Fluxo.fades_zero = true
	Preferencias.caminho = CAMINHO_PREFERENCIAS
	Preferencias.recarregar()
	Som.caminho_cfg = CAMINHO_SOM
	for b in Som.BARRAMENTOS_GRAVADOS:
		Som.definir_volume(b, 1.0, false)
	Jogo.novo_jogo(11)
	for t in tamanhos:
		_tam = t
		var lado := t.split("x")
		get_window().size = Vector2i(int(lado[0]), int(lado[1]))
		await _quadros(5)
		for disp: StringName in [Entrada.TECLADO_MOUSE, Entrada.CONTROLE]:
			_dispositivo(disp)
			await _tela_inicial()
			await _pausa(&"salao", false)
			await _pausa(&"luta", true)
			await _opcoes()
			await _bestiario()
			await _guia()
	for c in [CAMINHO_PREFERENCIAS, CAMINHO_SOM]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	get_tree().quit()


func _dispositivo(disp: StringName) -> void:
	Entrada.dispositivo = disp
	Entrada.dispositivo_mudou.emit(disp)


func _tela_inicial() -> void:
	var tela := (load("res://cenas/ui/tela_inicial.tscn") as PackedScene).instantiate() as TelaInicial
	add_child(tela)
	tela.configurar(true, "Salão da Rede · 2 de 15 espécies")
	await _quadros(60)
	tela.foco_inicial()
	await _quadros(8)
	await _foto("inicial")
	tela.item_em_foco()
	tela.get_node("%NovoJogo").grab_focus()
	await _quadros(5)
	await _foto("inicial-novo-jogo")
	tela.get_node("%NovoJogo").pressed.emit()
	await _quadros(10)
	await _foto("confirmacao")
	tela.queue_free()
	await _quadros(3)


func _pausa(cena: StringName, treino: bool) -> void:
	var menu := (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	add_child(menu)
	menu.abrir(cena, treino)
	menu.mostrar_salvar(true)
	await _quadros(15)
	await _foto("pausa-" + String(cena))
	menu.queue_free()
	await _quadros(3)


func _opcoes() -> void:
	var menu := (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	add_child(menu)
	menu.abrir(&"salao")
	menu.abrir_opcoes()
	await _quadros(15)
	await _foto("opcoes")
	menu.painel_opcoes().botao_inverter_y().grab_focus()
	await _quadros(8)
	await _foto("opcoes-botao")
	menu.queue_free()
	await _quadros(3)


func _bestiario() -> void:
	var tela := (load("res://cenas/ui/bestiario/bestiario.tscn") as PackedScene).instantiate() as TelaBestiario
	tela.usar_mouse = false
	add_child(tela)
	var col := Colecao.new()
	var estados := {&"fumarel": &"auge", &"cindravil": &"normal", &"braseonte": &"normal", &"velamar": &"normal",
		&"craguil": &"normal", &"sirocal": &"ferida", &"prismolito": &"auge"}
	for id: StringName in estados:
		var m := Dados.monstro(id)
		var sc := ConfigLutador.scan_da_especie(m)
		sc.estado = estados[id]
		sc.tracos = [&"dia", &"limpo", RegrasBestiario.REGIAO_DA_FACCAO.get(StringName(m.faccao.id), &"bosque")] as Array[StringName]
		col.scans.append(sc)
	for id: StringName in [&"fumarel", &"cindravil", &"velamar"]:
		col.poderes_registrados.append(StringName(Dados.monstro(id).poderes_assinatura[0].id))
	await _quadros(3)
	tela.abrir(col, ANCIAS, &"fumarel")
	await _quadros(40)
	await _foto("bestiario")
	tela.queue_free()
	await _quadros(3)


func _guia() -> void:
	var guia := GuiaControles.criar(&"regiao")
	guia.na_pausa = true
	add_child(guia)
	await _quadros(12)
	await _foto("guia")
	guia.queue_free()
	await _quadros(3)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var disp := "controle" if Entrada.dispositivo == Entrada.CONTROLE else "teclado"
	var caminho := _pasta.path_join("%s%s-%s-%s.png" % [_prefixo, nome, disp, _tam])
	var img := get_viewport().get_texture().get_image()
	var erro := img.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	if erro != OK:
		push_error("capturar_icones: não gravou %s (%s)" % [caminho, error_string(erro)])
	print("Captura: ", Captura.webp(caminho), " ", img.get_size())
