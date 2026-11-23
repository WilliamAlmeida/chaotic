extends Node
## Diagnóstico das criaturas do mundo de Teralume: liga todas (sem o limite de 60 m), roda a física por alguns
## minutos de jogo e mede, por criatura, quanto andou, quanto tempo ficou "presa" (com destino, sem chegar e quase
## sem sair do lugar) e em que comportamento passou o tempo. Ferramenta de investigação, sem tela:
##   godot --headless --path prototipo res://ferramentas/diagnosticar_criaturas.tscn -- --segundos=120 [--so=aerisca]

const CENA := "res://cenas/mundo/teralume.tscn"
## Velocidade (m/s) abaixo da qual uma criatura com destino pendente conta como presa.
const VEL_PRESA := 0.3

var _mundo: MundoTeralume
var _segundos := 120.0
var _so := ""
## --detalhe: a cada 2 s imprime destino, próximo ponto do caminho e em que a criatura bateu.
var _detalhe := false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--segundos="):
			_segundos = float(arg.get_slice("=", 1))
		elif arg.begins_with("--so="):
			_so = arg.get_slice("=", 1)
		elif arg == "--detalhe":
			_detalhe = true
		elif arg.begins_with("--acelerar="):
			Engine.time_scale = float(arg.get_slice("=", 1))
	Jogo.novo_jogo(42)
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	await _esperar_navegacao()
	_mundo.agendador.referencia = null
	_mundo.agendador.atualizar_conjunto()
	await _rodar()
	get_tree().quit(0)


func _esperar_navegacao() -> void:
	for i in 300:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(_mundo.get_world_3d().navigation_map) != 0:
			for j in 10:
				await get_tree().physics_frame
			return


func _rodar() -> void:
	var criaturas: Array[Criatura] = []
	for c: Criatura in _mundo.lista_criaturas():
		if _so == "" or String(c.especie.resource_path).get_file().get_basename() == _so:
			criaturas.append(c)
	var dados: Array[Dictionary] = []
	for c in criaturas:
		dados.append({"inicio": c.global_position, "ultima": c.global_position, "andou": 0.0, "presa": 0.0,
			"presa_max": 0.0, "presa_atual": 0.0, "onde_presa": Vector3.ZERO, "comp": {}, "alt_min": 1e9,
			"alt_max": -1e9})
	var passo := 1.0 / float(Engine.physics_ticks_per_second)
	var quadros := int(_segundos / passo)
	for q in quadros:
		await get_tree().physics_frame
		if _detalhe and q % 120 == 60:
			for c in criaturas:
				var col := c.get_last_slide_collision()
				print("  t=%.0f %s pos=%s alvo=%s prox=%s caminho=%d fim=%s parado=%s vel=%s bateu=%s" % [q * passo,
					c.name, c.global_position.snappedf(0.1), c.agente.target_position.snappedf(0.1),
					c.agente.get_next_path_position().snappedf(0.1), c.agente.get_current_navigation_path().size(),
					c.agente.is_navigation_finished(), c._parado, c.velocity.snappedf(0.1),
					(col.get_collider() as Node).name if col and col.get_collider() is Node else "-"])
		for i in criaturas.size():
			var c := criaturas[i]
			var d := dados[i]
			var p := c.global_position
			var mov := Vector2(p.x - d["ultima"].x, p.z - d["ultima"].z).length()
			d["andou"] += mov
			d["ultima"] = p
			var acima: float = p.y - _mundo.altura_chao(p.x, p.z)
			d["alt_min"] = minf(d["alt_min"], acima)
			d["alt_max"] = maxf(d["alt_max"], acima)
			var nome_comp: String = CerebroCriatura.Comportamento.keys()[c.cerebro.comportamento]
			d["comp"][nome_comp] = d["comp"].get(nome_comp, 0.0) + passo
			var pendente := not c._parado and not c.agente.is_navigation_finished()
			if pendente and mov / passo < VEL_PRESA:
				d["presa"] += passo
				d["presa_atual"] += passo
				if d["presa_atual"] > d["presa_max"]:
					d["presa_max"] = d["presa_atual"]
					d["onde_presa"] = p
			else:
				d["presa_atual"] = 0.0
	print("criatura | andou m | presa s | maior trecho preso s @ ponto | altura acima do chao | comportamentos")
	for i in criaturas.size():
		var c := criaturas[i]
		var d := dados[i]
		var comps := PackedStringArray()
		for k: String in d["comp"]:
			comps.append("%s %.0fs" % [k, d["comp"][k]])
		print("%s (%s) | %.1f | %.1f | %.1f @ (%.0f, %.1f, %.0f) | %.1f..%.1f | %s" % [c.name, c.especie.nome,
			d["andou"], d["presa"], d["presa_max"], d["onde_presa"].x, d["onde_presa"].y, d["onde_presa"].z,
			d["alt_min"], d["alt_max"], ", ".join(comps)])
