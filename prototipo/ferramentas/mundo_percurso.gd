extends Node
## Confere, sem janela, que o Explorador anda (correndo) da chegada na Clareira até cada Nó do mundo de Teralume
## sem prender nem cair do mapa: segue o caminho da malha de navegação com o mesmo comando que o controle dá
## (direção + correr) e mede o tempo, a razão entre o trecho andado e a reta, as travadas e as quedas.
##   godot --headless --path prototipo res://ferramentas/mundo_percurso.tscn
## Sai com código 0 se chegou a todos os Nós, 1 se não.

const CENA := "res://cenas/mundo/teralume.tscn"
## Tempo máximo (s de jogo) por percurso.
const LIMITE := 60.0
## Aceleração do relógio (a física continua a 60 Hz de jogo).
const ACELERACAO := 4.0

var _mundo: MundoTeralume


func _ready() -> void:
	Engine.time_scale = ACELERACAO
	Engine.max_physics_steps_per_frame = 16
	Jogo.novo_jogo(7)
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(_mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	_mundo.agendador.set_process(false)
	var mapa := _mundo.get_world_3d().navigation_map
	for i in 600:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(mapa) > 0:
			break
	var falhas := 0
	for id: StringName in [&"cinzas", &"mares", &"rocha", &"dunas"]:
		if not await _percorrer(id):
			falhas += 1
	# A volta: de cada Nó até a Clareira.
	for id: StringName in [&"cinzas", &"dunas"]:
		if not await _percorrer(&"central", id):
			falhas += 1
	print("percursos com falha: ", falhas)
	Engine.time_scale = 1.0
	get_tree().quit(0 if falhas == 0 else 1)


func _percorrer(destino: StringName, de: StringName = &"central") -> bool:
	_mundo.posicionar_explorador(de)
	await get_tree().physics_frame
	var ex := _mundo.explorador
	var inicio := ex.global_position
	var alvo := (_mundo.spawns.get_node(NodePath(String(destino))) as Marker3D).global_position
	var mapa := _mundo.get_world_3d().navigation_map
	var t := 0.0
	var andado := 0.0
	var antes := ex.global_position
	var travadas := 0
	var parado := 0.0
	var quedas := 0
	var caminho := PackedVector3Array()
	var k := 0
	var refazer := 0.0
	var passo := ACELERACAO / float(Engine.physics_ticks_per_second)
	while t < LIMITE:
		var p := ex.global_position
		if Vector2(p.x - alvo.x, p.z - alvo.z).length() < 2.0:
			break
		refazer -= passo
		if refazer <= 0.0 or caminho.is_empty():
			caminho = NavigationServer3D.map_get_path(mapa, p, alvo, true, 1)
			k = 1
			refazer = 0.5
		while k < caminho.size() - 1 and Vector2(caminho[k].x - p.x, caminho[k].z - p.z).length() < 1.2:
			k += 1
		var prox: Vector3 = caminho[mini(k, caminho.size() - 1)] if caminho.size() > 0 else alvo
		var d := Vector2(prox.x - p.x, prox.z - p.z)
		ex.yaw_camera = 0.0
		ex.direcao = d.normalized() if d.length() > 0.05 else Vector2.ZERO
		ex.correr = true
		await get_tree().physics_frame
		t += passo
		var agora := ex.global_position
		andado += Vector2(agora.x - antes.x, agora.z - antes.z).length()
		if Vector2(agora.x - antes.x, agora.z - antes.z).length() < passo * 0.8:
			parado += passo
			if parado > 1.5:
				travadas += 1
				parado = 0.0
		else:
			parado = 0.0
		if agora.y < _mundo.altura_chao(agora.x, agora.z) - 1.5:
			quedas += 1
		antes = agora
	ex.zerar_comando()
	var reta := Vector2(alvo.x - inicio.x, alvo.z - inicio.z).length()
	var chegou := Vector2(ex.global_position.x - alvo.x, ex.global_position.z - alvo.z).length() < 2.5
	print("%s -> %s: %s em %.1f s, andou %.0f m (reta %.0f m, razão %.2f), travadas %d, quedas %d" % [de, destino,
			"chegou" if chegou else "NÃO CHEGOU", t, andado, reta, andado / maxf(reta, 1.0), travadas, quedas])
	return chegou and quedas == 0
