extends Node
## Evidência do mundo de Teralume (frente 3, etapa 1): a chegada na Clareira pela câmera do jogador, cada marco
## visto da Clareira, um panorama dentro de cada região (com o clima dela e uma criatura em cena), cada Nó de perto
## com o aviso, uma faixa de transição, o HUD com o nome da região e a bússola, e a vista de cima do mapa. Também
## mede o tempo de carga e as chamadas de desenho na Clareira olhando para os 4 lados. Grava mundo-v3-*.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_mundo_v3.tscn -- --saida=C:/caminho/production/qa/evidence
## --so=chegada,marcos,regioes,nos,transicao,hud,mapa,desempenho limita as capturas.

const CENA := "res://cenas/mundo/teralume.tscn"
## Marcos: sufixo, ponto (x, z), altura do alvo da câmera e de onde (x, z) da Clareira se olha.
const MARCOS: Array[Array] = [
	["vulcao", Vector2(10, -268), 40.0, Vector2(0, -2)],
	["farol", Vector2(18, 214), 18.0, Vector2(8, 4)],
	["espigao", Vector2(-214, -14), 30.0, Vector2(2, -1)],
	["arco", Vector2(214, 10), 24.0, Vector2(-2, -1)],
	["arvore-mae", Vector2(-26, -20), 30.0, Vector2(-4, 12)],
]
## Regiões: sufixo e a criatura que entra em cena (o Explorador fica a ~10 m dela, do lado do centro do mapa).
const REGIOES: Array[Array] = [
	["bosque", "Bosque_Fumarel", -4.0],
	# As Cinzas têm cena própria desde o plano de regiões (E2): capturar_cinzas.tscn.
	["mares", "Mares_Velamar2"],
	["rocha", "Rocha_Prismolito1", -5.0],
	["dunas", "Dunas_Miralume1"],
]

var _pasta := ""
var _so: PackedStringArray = PackedStringArray()
var _mundo: MundoTeralume


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--so="):
			_so = arg.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(240.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	_rodar()


func _quer(nome: String) -> bool:
	return _so.is_empty() or _so.has(nome)


func _rodar() -> void:
	var t0 := Time.get_ticks_msec()
	var cena := load(CENA) as PackedScene
	var t1 := Time.get_ticks_msec()
	_mundo = cena.instantiate() as MundoTeralume
	add_child(_mundo)
	print("carga: load %d ms + instanciar/_ready %d ms = %d ms" % [t1 - t0, Time.get_ticks_msec() - t1,
			Time.get_ticks_msec() - t0])
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(_mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(90)
	if _quer("chegada"):
		await _foto("mundo-v3-01-chegada.png")
	if _quer("desempenho"):
		await _medir()
	if _quer("marcos"):
		for m: Array in MARCOS:
			await _olhar_de(m[3], Vector3((m[1] as Vector2).x, float(m[2]), (m[1] as Vector2).y))
			await _foto("mundo-v3-02-marco-%s.png" % m[0])
	if _quer("regioes"):
		_mundo.agendador.set_process(false)
		for r: Array in REGIOES:
			var c := _mundo.get_node(NodePath("Criaturas/" + String(r[1]))) as Criatura
			c.parar()
			c.global_position = c.origem
			# O Explorador fica a ~10 m da criatura, do lado do centro do mapa e um pouco de lado.
			var para_centro := Vector2(-c.origem.x, -c.origem.z).normalized()
			var lado := Vector2(-para_centro.y, para_centro.x)
			var de := Vector2(c.origem.x, c.origem.z) + para_centro * 10.0 + lado * (float(r[2]) if r.size() > 2 else 3.0)
			await _olhar_de(de, c.global_position + Vector3.UP * 0.6, true)
			await _foto("mundo-v3-03-regiao-%s.png" % r[0])
		_mundo.agendador.set_process(true)
	if _quer("nos"):
		for id: StringName in _mundo.nos:
			var no: NoTeralume = _mundo.nos[id]
			var frente := no.global_basis.z
			var de := no.global_position + frente * 1.6
			_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, atan2(frente.x, frente.z)), de))
			_mundo.camera.yaw = atan2(frente.x, frente.z) + 0.35
			_mundo.camera.pitch = -0.05
			_mundo.clima.ajustar_agora()
			await _fisica(50)
			await _foto("mundo-v3-04-no-%s.png" % id)
	if _quer("transicao"):
		await _olhar_de(Vector2(0, -48), Vector3(0, 6, -120))
		await _foto("mundo-v3-05-transicao-bosque-cinzas.png")
		var diag := Vector2(cos(deg_to_rad(45.0)), sin(deg_to_rad(45.0)))
		await _olhar_de(diag * 92.0 + Vector2(-14, 14), Vector3(diag.x * 130.0, 2.0, diag.y * 130.0))
		await _foto("mundo-v3-05-transicao-dunas-mares.png")
	if _quer("hud"):
		var no: NoTeralume = _mundo.nos[&"dunas"]
		_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, Vector3(60, 0, -4)))
		_mundo.explorador.global_position.y = _mundo.altura_chao(60, -4) + 0.1
		_mundo.camera.yaw = -PI * 0.5
		_mundo.camera.pitch = -0.12
		await _fisica(20)
		_mundo.explorador.direcao = Vector2(0, -1)
		_mundo.explorador.correr = true
		_mundo.explorador.yaw_camera = -PI * 0.5
		for i in 140:
			_mundo.explorador.direcao = Vector2(0, -1)
			_mundo.explorador.correr = true
			await get_tree().physics_frame
			if _mundo.hud_exploracao.texto_regiao() == "Mar de Dunas" and i > 30:
				break
		_mundo.explorador.zerar_comando()
		await _fisica(25)
		await _foto("mundo-v3-06-hud-regiao-bussola.png")
		print("hud: região=", _mundo.hud_exploracao.texto_regiao(), " nó dunas a ",
				_mundo.explorador.global_position.distance_to(no.global_position))
	if _quer("mapa"):
		await _mapa()
	if _so.has("clima"):
		await _clima()
	get_tree().quit()


## Etapa 2: períodos, climas, noite em cada região, HUD com favoritos, escolha do Nó e criatura no auge
## (mundo-v3-clima-*.webp). Só com --so=clima. O estado do relógio é posto direto (sem esperar o ciclo).
func _clima() -> void:
	_mundo.agendador.set_process(false)
	var est := Jogo.estado
	for p: StringName in RegrasTempo.PERIODOS:
		_momento(p, {})
		await _olhar_de(Vector2(0, 3), Vector3(10, 30, -268))
		await _foto("mundo-v3-clima-01-clareira-%s.png" % p)
	var climas := [[&"limpo", &"rocha", "Rocha_Craguil1"], [&"chuva", &"mares", "Mares_Velamar2"],
		[&"nevoa", &"bosque", "Bosque_Fumarel"], [&"vento", &"dunas", "Dunas_Miralume1"]]
	for k: Array in climas:
		_momento(&"dia", {k[1]: k[0]})
		await _ver_criatura(String(k[2]))
		await _foto("mundo-v3-clima-02-%s-%s.png" % [k[0], k[1]])
	for k: Array in climas:
		_momento(&"noite", {k[1]: k[0]})
		await _ver_criatura(String(k[2]))
		await _foto("mundo-v3-clima-03-noite-%s.png" % k[1])
	# HUD: criatura marcada com os favoritos (Fumarel do Bosque: noite + limpo/névoa).
	_momento(&"dia", {&"bosque": &"nevoa"})
	var c := _mundo.get_node(^"Criaturas/Bosque_Fumarel") as Criatura
	await _ver_criatura("Bosque_Fumarel")
	_mundo.scan.usar_entrada = false
	_mundo.camera.pitch = -0.08
	await _fisica(5)
	var r := _mundo.camera.raio_visor()
	c.global_position = (r["origem"] as Vector3) + (r["direcao"] as Vector3) * 11.0 			- Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira
	c.global_position.y = _mundo.altura_chao(c.global_position.x, c.global_position.z)
	for i in 110:
		_mundo.scan.passo(1.0 / 60.0, true, true)
		await get_tree().physics_frame
	await _fisica(10)
	await _foto("mundo-v3-clima-04-hud-favoritos.png")
	print("marcada: ", _mundo.scan.marcada, " favoritos: ", _mundo.hud_exploracao.favoritos_marcada())
	# Mesma criatura no auge (noite + névoa), vista de longe com a coluna dourada.
	_momento(&"noite", {&"bosque": &"nevoa"})
	await _fisica(10)
	await _foto("mundo-v3-clima-06-auge-marcada.png")
	_mundo.scan.zerar()
	var no: NoTeralume = _mundo.nos[&"central"]
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, no.global_position + no.global_basis.z * 4.0 + Vector3(0, 0.1, 0)))
	_mundo.camera.yaw = 0.3
	_mundo.camera.pitch = -0.2
	await _fisica(30)
	await _foto("mundo-v3-clima-06-auge-de-longe.png")
	# Escolha do Nó.
	_momento(&"entardecer", {})
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, PI), no.global_position + no.global_basis.z * 1.4))
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	await _fisica(10)
	var e := _mundo.abrir_escolha_no()
	await _fisica(10)
	await _foto("mundo-v3-clima-05-escolha-no.png")
	if e:
		e.escolher(EscolhaNo.CANCELAR)
	print("c=", c.name, " estado ", c.estado_atual)


## Põe o relógio no período e nos climas dados (as outras regiões ficam com o sorteio) e pula a transição.
func _momento(periodo: StringName, climas: Dictionary) -> void:
	Jogo.estado.periodo = periodo
	Jogo.estado.tempo_no_periodo = 0.0
	for r: Variant in climas:
		Jogo.estado.climas[StringName(r)] = StringName(climas[r])
	for cr: Criatura in _mundo.lista_criaturas():
		cr.recalcular_estado()
	_mundo.clima.ajustar_agora()


## Explorador a ~10 m da criatura (do lado do centro do mapa), olhando para ela.
func _ver_criatura(nome: String) -> void:
	var c := _mundo.get_node(NodePath("Criaturas/" + nome)) as Criatura
	c.parar()
	c.global_position = c.origem
	var para_centro := Vector2(-c.origem.x, -c.origem.z).normalized()
	var lado := Vector2(-para_centro.y, para_centro.x)
	var de := Vector2(c.origem.x, c.origem.z) + para_centro * 10.0 + lado * 3.0
	await _olhar_de(de, c.global_position + Vector3.UP * 0.6, true)
	_mundo.clima.ajustar_agora()
	await _fisica(5)


## Põe o Explorador em `de` (x, z) virado para `alvo` e a câmera mirando nele.
func _olhar_de(de: Vector2, alvo: Vector3, mais_perto := false) -> void:
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := alvo - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	_mundo.camera.yaw = yaw
	var plano := Vector2(d.x, d.z).length()
	_mundo.camera.pitch = clampf(atan2(d.y - 2.0, plano) * (0.6 if mais_perto else 0.8), -0.35, 0.3)
	_mundo.clima.ajustar_agora()
	await _fisica(45)


func _medir() -> void:
	_mundo.posicionar_explorador(&"central")
	var nomes := ["norte", "leste", "sul", "oeste"]
	for i in 4:
		_mundo.camera.yaw = -PI * 0.5 * i
		_mundo.camera.pitch = -0.1
		await _fisica(30)
		var chamadas := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var objetos := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print("desenho na Clareira olhando %s: %d chamadas, %d objetos, %d primitivas, %.1f fps, IA ativas %d" % [
				nomes[i], chamadas, objetos, prims, Engine.get_frames_per_second(), _mundo.agendador.n_ativas()])


func _mapa() -> void:
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 2000.0
	add_child(cam)
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5 + 0.001, 0, 0)), Vector3(0, 430, 0))
	cam.make_current()
	var amb := (_mundo.get_node(^"Ambiente") as WorldEnvironment).environment
	var nevoa := amb.fog_enabled
	amb.fog_enabled = false
	_mundo.get_node(^"HUD").set(&"visible", false)
	await _fisica(20)
	await _foto("mundo-v3-07-mapa-de-cima.png")
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(-0.62, 0.0, 0)), Vector3(0, 230, 300))
	await _fisica(10)
	await _foto("mundo-v3-07-mapa-obliquo.png")
	amb.fog_enabled = nevoa
	_mundo.get_node(^"HUD").set(&"visible", true)
	cam.queue_free()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", error_string(img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)))
