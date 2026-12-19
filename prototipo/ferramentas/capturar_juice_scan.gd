extends Node
## Ferramenta de evidência do juice do scan (etapa 1). Abre a Região cinza, conduz o Scan por Scan.passo() em tempo
## real e salva em production/qa/evidence/:
## - juice-scan-marcando.webp: barra em ~0,7, lente fechada e vinheta;
## - juice-scan-flash.webp: o quadro do flash e da pausa de impacto ao concluir;
## - juice-scan-carta-entrando.webp: a carta girando a caminho do centro;
## - juice-scan-carta-centro.webp: a carta parada no centro, sob o aviso "CARTA NOVA";
## - juice-scan-carta-voando.webp: a carta voando para o Acervo;
## - juice-scan-melhor.webp: uma versão melhor da espécie, com o selo "+ MELHOR";
## - juice-scan-painel-revelando.webp e juice-scan-painel-final.webp: o painel de carta nova do Salão (carta girando
##   e números contando; depois parado, com "VERSÃO MELHOR").
## Rodar sem --headless: godot --path prototipo res://ferramentas/capturar_juice_scan.tscn

const PASSO := 1.0 / 60.0
const CENA_PAINEL := preload("res://cenas/ui/painel_carta_nova.tscn")

var _regiao: Regiao
var _c: Criatura
var _quadro := 0
var _marcando := false
var _painel: PainelCartaNova
var _camada: CanvasLayer
var _melhor: ScanDados


func _ready() -> void:
	_regiao = (load("res://cenas/regiao_cinza.tscn") as PackedScene).instantiate() as Regiao
	add_child(_regiao)


func _process(_d: float) -> void:
	_quadro += 1
	if _marcando:
		_regiao.scan.passo(PASSO, true, true)
	match _quadro:
		60:
			_regiao.agendador.set_process(false)
			_c = _regiao.agendador.criaturas_ativas()[0]
			_c.parar()
			_c.set_physics_process(false)
			_regiao.scan.usar_entrada = false
			_regiao.camera.pitch = -0.08
			_regiao.camera.modo = CameraOrbita.Modo.MIRAR
		64:
			_posicionar(10.0)
			_marcando = true
		115:
			_marcando = false
			print("progresso: ", _regiao.scan.progresso, " vinheta: ", _regiao.juice_scan.forca_vinheta(),
					" fov_extra: ", _regiao.camera.fov_extra)
			_foto("juice-scan-marcando.png")
			_marcando = true
		160:
			_marcando = false
			print("marcada: ", _regiao.scan.marcada)
		200:
			_c.poder_anunciado.emit(_c.especie.poderes_assinatura[0], _c)
			_c.poder_anunciado.emit(_c.especie.poderes_assinatura[1], _c)
		203:
			_foto("juice-scan-flash.png")
		212:
			_foto("juice-scan-carta-entrando.png")
		245:
			_foto("juice-scan-carta-centro.png")
		305:
			_foto("juice-scan-carta-voando.png")
		360:
			# Uma versão melhor da mesma espécie (mais tarde, números maiores) entra na coleção e voa com o selo.
			_melhor = _carta_melhor()
			Jogo.registrar_scan(_melhor)
			var tela := _regiao.juice_scan.get_viewport_rect().size
			_regiao.juice_scan.celebrar(_melhor, tela * Vector2(0.5, 0.45))
			_regiao.hud_exploracao._avisar_conclusao(_melhor)
		405:
			_foto("juice-scan-melhor.png")
		480:
			_abrir_painel()
		490:
			_foto("juice-scan-painel-revelando.png")
		600:
			_foto("juice-scan-painel-final.png")
			get_tree().quit()
	if _quadro > 900:
		get_tree().quit(1)


func _carta_melhor() -> ScanDados:
	var ultima: ScanDados = Jogo.estado.colecao.scans.back()
	var s: ScanDados = ultima.duplicate_deep()
	s.estado = &"auge"
	s.agilidade = mini(100, s.agilidade + 15)
	s.forca = mini(100, s.forca + 15)
	s.mente = mini(100, s.mente + 15)
	s.animo = mini(100, s.animo + 15)
	s.energia += 20
	s.data_scan = ultima.data_scan + 60
	return s


func _abrir_painel() -> void:
	_regiao.process_mode = Node.PROCESS_MODE_DISABLED
	_regiao.visible = false
	_regiao.get_node("HUD").visible = false
	_camada = CanvasLayer.new()
	_camada.layer = 20
	add_child(_camada)
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.06, 0.09)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_camada.add_child(fundo)
	_painel = CENA_PAINEL.instantiate() as PainelCartaNova
	_camada.add_child(_painel)
	var cartas: Array[ScanDados] = []
	for s: ScanDados in Jogo.estado.colecao.scans:
		if Pasta.mesma_carta(s, _melhor):
			cartas.append(s)
	_painel.mostrar(cartas)


func _posicionar(dist: float) -> void:
	var r := _regiao.camera.raio_visor()
	var o: Vector3 = r["origem"]
	var d: Vector3 = r["direcao"]
	_c.global_position = o + d * dist - Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira


func _foto(nome: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/" + nome)
	print("foto ", nome, ": ", img.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE))
