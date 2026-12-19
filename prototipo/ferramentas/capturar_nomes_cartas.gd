extends Node
## Captura as cartas da mão com os nomes mais longos do catálogo (nome com no mínimo 18 px, em 1 ou 2 linhas), em
## pronta, recarregando e bloqueada. Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_nomes_cartas.tscn -- --saida=C:/pasta

const SAIDA_PADRAO := "C:/wamp/www/claude/projects/chaotic/production/qa/evidence"
const LONGOS := ["Investida da Fornalha", "Estilhaço Basáltico", "Avanço do Monólito", "Risco Incandescente",
	"Rajada de Fagulhas", "Círculo de Nácar", "Passo de Vendaval", "Muralha em Marcha"]


func _ready() -> void:
	var pasta := SAIDA_PADRAO
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			pasta = arg.get_slice("=", 1)
	var janela := get_window()
	janela.size = Vector2i(1280, 720)
	var camada := CanvasLayer.new()
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color("#0b111a")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var dono := Lutador.new()
	dono.atributos = {"agilidade": 70.0, "forca": 78.0, "mente": 60.0, "animo": 50.0}
	dono.elementos = ["brasa", "pedra"]
	var estados := [LeituraCarta.Estado.PRONTA, LeituraCarta.Estado.RECARREGANDO, LeituraCarta.Estado.BLOQUEADA]
	var achados := 0
	for p: PoderDados in Dados.catalogo.poderes:
		var i := LONGOS.find(p.nome)
		if i < 0:
			continue
		for e: int in estados.size():
			var c: CartaMao = (load("res://cenas/ui/cartas/carta_mao.tscn") as PackedScene).instantiate()
			c.position = Vector2(40 + (i % 4) * 300 + e * 0.0, 40 + (i / 4) * 330 + 0.0)
			c.size = CartaMao.BASE
			c.dono = dono
			camada.add_child(c)
			if e == 0:
				c.atualizar(p, estados[0])
			else:
				# Mostra só o estado pedido na segunda e terceira cópia, ao lado.
				c.position.x += 150.0 * e - 0.0
				c.atualizar(p, estados[e], 2.4, 0.45, "ATORDOADO")
			achados += 1
	for k in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(pasta)
	img.save_webp(Captura.webp(pasta.path_join("v1-f4-nomes-cartas.png")), true, Captura.QUALIDADE)
	print("Captura: nomes-cartas, cartas=", achados)
	get_tree().quit()
