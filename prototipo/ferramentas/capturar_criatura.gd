extends Node
## Ferramenta de evidência (story exploracao-e-scan/002): abre a Região cinza, força um anúncio de poder da criatura
## e salva production/qa/evidence/criatura-anuncio.webp no meio do 0,6 s. Rodar sem --headless:
## godot --path prototipo res://ferramentas/capturar_criatura.tscn

var _quadro := 0
var _regiao: Regiao
var _t_anuncio := -1.0
var _t := 0.0


func _ready() -> void:
	_regiao = (load("res://cenas/regiao_cinza.tscn") as PackedScene).instantiate() as Regiao
	add_child(_regiao)


func _process(d: float) -> void:
	_quadro += 1
	_t += d
	if _quadro == 60:
		var c: Criatura = _regiao.agendador.criaturas_ativas()[0]
		c.parar()
		c.global_position = Vector3(1.2, 0, 3.8)
		c.rotation.y = 0.6
		c.executor.usar(c.executor.assinaturas()[0], c.global_position + Vector3(0, 0, 3))
		_t_anuncio = _t
	elif _t_anuncio >= 0.0 and _t - _t_anuncio >= 0.3:
		var img := get_viewport().get_texture().get_image()
		var caminho := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/criatura-anuncio.png")
		print("salvo: ", img.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE), " ", caminho)
		get_tree().quit()
	elif _quadro > 600:
		get_tree().quit(1)
