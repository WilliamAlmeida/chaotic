extends Node
## Evidência da frente H5: o aviso (dica) do Acervo e da Preparação em todas as situações de texto (no deck curto do
## Acervo, a janela do deck incompleto, que abre ao tentar sair).
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_dicas_acervo.tscn -- --pasta=C:/.../evidence --prefixo=v1-h5-dicas-antes
## Grava uma captura por situação e imprime, para cada uma, a altura da caixa e se o texto cabe.

const SituacoesAviso := preload("res://ferramentas/situacoes_aviso.gd")

## Tempo (s) até a foto: a entrada da tela (título que desliza, barra que acende) já terminou.
const ESPERA := 1.0

var _pasta := ""
var _prefixo := "v1-h5-dicas"


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--prefixo="):
			_prefixo = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	for situacao: String in _situacoes():
		var cena := "res://cenas/ui/pre_luta.tscn" if SituacoesAviso.e_preparacao(situacao) else "res://cenas/ui/tela_pasta.tscn"
		var tela := (load(cena) as PackedScene).instantiate() as TelaPasta
		add_child(tela)
		tela.abrir(SituacoesAviso.montar(situacao))
		if SituacoesAviso.etapa(situacao) != &"":
			tela.abrir_etapa(SituacoesAviso.etapa(situacao))
		tela.foco_inicial()
		if situacao.ends_with("sem-bonus"):
			# O detalhe de uma habilidade sem bônus de elemento (o aviso e o dano real).
			for ficha in tela.fichas_deck():
				if ficha.sem_bonus():
					ficha.grab_focus()
					break
		if situacao == "acervo-deck-curto":
			# Deck abaixo do mínimo: o aviso do hub some e a janela aparece quando o jogador tenta sair (Voltar/B).
			tela.fechar()
		await get_tree().create_timer(ESPERA).timeout
		if tela.janela_limite().aberta():
			print("%s: janela \"%s\" | %s" % [situacao, tela.janela_limite().titulo(),
					tela.janela_limite().texto().replace("\n", " / ")])
		var av := tela.aviso()
		var lt := av.get_node("%Texto") as Label
		print("%s: caixa=%s pos=%s linhas=%d visiveis=%d texto_h=%s | %s" % [situacao, av.size, av.global_position,
				lt.get_line_count(), lt.get_visible_line_count(), lt.size.y, av.texto().replace("\n", " / ")])
		await _foto(situacao)
		tela.queue_free()
		await _quadros(2)
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var caminho := _pasta.path_join("%s-%s.png" % [_prefixo, nome])
	get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)


## `--so=a,b`: só essas situações; sem o argumento, todas.
func _situacoes() -> PackedStringArray:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--so="):
			return arg.get_slice("=", 1).split(",")
	return SituacoesAviso.nomes()
