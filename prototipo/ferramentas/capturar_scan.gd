extends Node
## Ferramenta de evidência (story exploracao-e-scan/003): abre a Região cinza, conduz o Scan por Scan.passo() e
## monta production/qa/evidence/scan-barra.webp com 4 recortes do topo da tela, de cima para baixo: barra vazia,
## barra em ~0,67, aviso "fora da tela" (criatura marcada atrás da câmera) e scan concluído (carta nova).
## Depois, a luz do scanner no mundo (playtest de 2026-12-13): scan-feixe-marcando.webp (feixe do aparelho e anel
## subindo na criatura) e scan-registro-particulas.webp (partículas voltando ao aparelho ao registrar).
## Rodar sem --headless: godot --path prototipo res://ferramentas/capturar_scan.tscn

const PASSO := 1.0 / 60.0

var _regiao: Regiao
var _c: Criatura
var _quadro := 0
var _recortes: Array[Image] = []


func _ready() -> void:
	_regiao = (load("res://cenas/regiao_cinza.tscn") as PackedScene).instantiate() as Regiao
	add_child(_regiao)


func _process(_d: float) -> void:
	_quadro += 1
	match _quadro:
		60:
			_regiao.agendador.set_process(false)
			_c = _regiao.agendador.criaturas_ativas()[0]
			_c.parar()
			_c.set_physics_process(false)
			_regiao.scan.usar_entrada = false
			_regiao.camera.pitch = -0.08
		64:
			_posicionar(14.0)
		70:
			_capturar()  # vazia
			for i in 48:
				_regiao.scan.passo(PASSO, true, true)
			print("progresso: ", _regiao.scan.progresso)
		74:
			_capturar()  # ~0,67
			for i in 30:
				_regiao.scan.passo(PASSO, true, true)
			print("marcada: ", _regiao.scan.marcada)
			var atras: Vector3 = _regiao.camera.global_transform.basis.z * 18.0
			_c.global_position = _regiao.explorador.global_position + atras
			_c.poder_anunciado.emit(_c.especie.poderes_assinatura[0], _c)
		78:
			_capturar()  # fora da tela
			_posicionar(14.0)
		80:
			_c.poder_anunciado.emit(_c.especie.poderes_assinatura[0], _c)
			_c.poder_anunciado.emit(_c.especie.poderes_assinatura[1], _c)
		85:
			_capturar()  # concluída
			_salvar()
			_regiao.scan.zerar()
			_posicionar(9.0)
		131:
			_foto("scan-feixe-marcando.png")
		170:
			_c.poder_anunciado.emit(_c.especie.poderes_assinatura[0], _c)
		178:
			_foto("scan-registro-particulas.png")
			get_tree().quit()
	# Marcação em tempo real (um passo por quadro), para o efeito acompanhar como no jogo.
	if _quadro > 86 and _quadro < 170:
		_regiao.scan.passo(PASSO, true, true)
	if _quadro > 600:
		get_tree().quit(1)


func _posicionar(dist: float) -> void:
	var r := _regiao.camera.raio_visor()
	var o: Vector3 = r["origem"]
	var d: Vector3 = r["direcao"]
	var p := o + d * dist
	_c.global_position = p - Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira


func _capturar() -> void:
	var img := get_viewport().get_texture().get_image()
	# Topo central da tela (painel do scan) até a altura do visor, em fração da textura (independe do stretch).
	var t := Vector2(img.get_size())
	var area := Rect2i(Vector2i(int(t.x * 0.22), 0), Vector2i(int(t.x * 0.56), int(t.y * 0.5)))
	_recortes.append(img.get_region(area))


func _salvar() -> void:
	var w := 0
	var h := 0
	for r in _recortes:
		w = maxi(w, r.get_width())
		h += r.get_height() + 6
	var final := Image.create(w, h, false, _recortes[0].get_format())
	final.fill(Color.BLACK)
	var y := 0
	for r in _recortes:
		final.blit_rect(r, Rect2i(Vector2i.ZERO, r.get_size()), Vector2i(0, y))
		y += r.get_height() + 6
	var caminho := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/scan-barra.png")
	print("salvo: ", final.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE), " ", caminho)


func _foto(nome: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/" + nome)
	print("foto ", nome, ": ", img.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE))
