extends Node
## Simulador de balanceamento dos poderes-assinatura: lutas IA x IA com o código real da luta
## (cenas/batalha.tscn), cada espécie contra cada outra, nos dois lados, com várias sementes.
## Condições iguais para os dois: deck = Dados.deck_sugerido, sem equipamento, sem Cântico, Local neutro
## (Central da Rede), IA padrão (sem NPC: sem erro de propósito e com as duas assinaturas).
## Determinístico (ADR-0005): a semente de cada luta sai da semente-base, das espécies e do número da luta.
##
## Uso (da raiz do repositório; --fixed-fps 60 é obrigatório para a luta não andar em tempo real):
##   godot --headless --fixed-fps 60 --path prototipo res://ferramentas/simular_balanco.tscn -- [opções]
## Opções:
##   --especies=a,b,c   só essas espécies, todas contra todas (padrão: as 15 do catálogo)
##   --sementes=N       lutas por confronto e por lado (padrão 2)
##   --semente=S        semente-base (padrão 1)
##   --processos=N      divide as lutas entre N processos filhos e junta no fim (padrão 1)
##   --rotulo=nome      prefixo dos arquivos de saída (padrão "balanco")
##   --saida=pasta      pasta dos arquivos (padrão <repositório>/production/qa/balanco)
##   --sem-arquivo      só imprime as linhas "Luta:" (teste de integração)
##   --equipamento=X    equipamento dos dois lados: um id de dados/equipamentos, ou "rodizio" (cada lado de cada
##                      luta recebe um dos 8, escolhido pela semente; equipamento-multiuso.md). Padrão: sem equipamento
##   --foco=id          só as lutas em que essa espécie está (as outras espécies continuam como oponentes)
##   --sem-ativo        com --equipamento: só o passivo (o ativo de ambiente não sai), para medir o efeito do ativo
##   --parte=k/N        (interno) roda só a fatia k de N e grava as linhas cruas em --saida
## Saída: <rotulo>.md (taxa de vitória por espécie, matriz de confrontos, tabela dos poderes),
## <rotulo>_confrontos.csv e <rotulo>_poderes.csv.

const CENA_BATALHA := "res://cenas/batalha.tscn"
const CENA_SIMULADOR := "res://ferramentas/simular_balanco.tscn"
const LOCAL_NEUTRO: StringName = &"central_da_rede"
## Teto de segurança por luta (s de jogo): 3 rounds de 90 s mais folga.
const LIMITE_LUTA := 420.0
const CAMPOS_LUTA: PackedStringArray = ["a", "b", "semente", "vencedor", "tempo", "rounds", "motivo", "eq_a", "eq_b"]
const CAMPOS_PODER: PackedStringArray = ["poder", "usuario", "assinatura", "slot", "usos", "acertos", "dano",
	"condicao", "recarga_soma"]

var _cena: PackedScene
## Linhas de luta: {"a", "b", "semente", "vencedor", "tempo", "rounds", "motivo"}.
var _lutas: Array[Dictionary] = []
## "poder|usuario" -> {"poder", "usuario", "assinatura", "slot", "usos", "acertos", "dano", "condicao", "recarga_soma"}.
var _poderes: Dictionary = {}
## --equipamento ("" = sem equipamento) e --sem-ativo.
var _modo_equipamento := ""
var _sem_ativo := false


func _ready() -> void:
	var op := _opcoes()
	var especies := _especies(String(op.get("especies", "")))
	if especies.size() < 2:
		push_error("simular_balanco: escolha pelo menos 2 espécies válidas.")
		get_tree().quit(1)
		return
	var processos: int = int(op.get("processos", "1"))
	var saida: String = String(op.get("saida", ProjectSettings.globalize_path("res://").path_join("../production/qa/balanco").simplify_path()))
	var rotulo: String = String(op.get("rotulo", "balanco"))
	# Antes do ramo paralelo: o processo que junta as partes também escreve o modo no relatório.
	_modo_equipamento = String(op.get("equipamento", ""))
	_sem_ativo = op.has("sem-ativo")
	if processos > 1 and not op.has("parte"):
		_rodar_em_paralelo(processos, saida, rotulo)
		get_tree().quit()
		return
	_cena = load(CENA_BATALHA) as PackedScene
	var trabalhos := lista_de_lutas(especies, int(op.get("sementes", "2")), int(op.get("semente", "1")))
	var foco := String(op.get("foco", ""))
	if foco != "":
		trabalhos.assign(trabalhos.filter(func(t: Dictionary) -> bool:
			return (t["a"] as MonstroDados).id == foco or (t["b"] as MonstroDados).id == foco))
	var parte := 0
	var partes := 1
	if op.has("parte"):
		parte = int(String(op["parte"]).get_slice("/", 0))
		partes = maxi(1, int(String(op["parte"]).get_slice("/", 1)))
	var inicio := Time.get_ticks_msec()
	for i in trabalhos.size():
		if i % partes != parte:
			continue
		var t: Dictionary = trabalhos[i]
		await _rodar_luta(t["a"] as MonstroDados, t["b"] as MonstroDados, int(t["semente"]))
	print("simular_balanco: %d lutas em %.0f s reais" % [_lutas.size(), (Time.get_ticks_msec() - inicio) / 1000.0])
	if op.has("sem-arquivo"):
		pass
	elif op.has("parte"):
		DirAccess.make_dir_recursive_absolute(saida)
		_gravar_cru(saida.path_join("parte_%d" % parte))
	else:
		_gravar_relatorio(saida, rotulo)
	get_tree().quit()


## Lutas da rodada, na ordem: cada par ordenado (a no lado do jogador, b no do inimigo), `sementes` vezes.
## Pura e determinística: a mesma entrada dá a mesma lista.
static func lista_de_lutas(especies: Array[MonstroDados], sementes: int, base: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for a in especies:
		for b in especies:
			if a == b:
				continue
			for k in maxi(1, sementes):
				var semente: int = ("%d:%s:%s:%d" % [base, a.id, b.id, k]).hash()
				lista.append({"a": a, "b": b, "semente": semente})
	return lista


## Lutador da simulação: atributos da espécie, deck sugerido, sem Cântico; sem equipamento salvo com --equipamento.
static func config_lutador(m: MonstroDados, equipamento: EquipamentoDados = null) -> ConfigLutador:
	var cfg := ConfigLutador.new()
	cfg.monstro = m
	cfg.scan = ConfigLutador.scan_da_especie(m)
	cfg.equipamento = equipamento
	cfg.cantico = null
	cfg.deck = Dados.deck_sugerido(m)
	return cfg


## Equipamento de um lado da luta (--equipamento). "rodizio": escolhido pela semente e pelo lado (determinístico).
static func equipamento_da_luta(modo: String, semente: int, lado: int) -> EquipamentoDados:
	if modo == "":
		return null
	if modo == "rodizio":
		var lista := Dados.catalogo.equipamentos
		return lista[absi(("%d:%d" % [semente, lado]).hash()) % lista.size()]
	return Dados.equipamentos.get(modo) as EquipamentoDados


func _rodar_luta(a: MonstroDados, b: MonstroDados, semente: int) -> void:
	var cfg := ConfigPartida.new()
	cfg.jogador = config_lutador(a, equipamento_da_luta(_modo_equipamento, semente, 0))
	cfg.inimigo = config_lutador(b, equipamento_da_luta(_modo_equipamento, semente, 1))
	cfg.local = Dados.local(LOCAL_NEUTRO)
	cfg.semente = semente
	cfg.simulacao = true
	var batalha := _cena.instantiate() as Batalha
	batalha.config = cfg
	var fim: Array[Dictionary] = []
	batalha.terminou.connect(func(_vitoria: bool, detalhes: Dictionary) -> void: fim.append(detalhes))
	add_child(batalha)
	var ativos := [0, 0]
	for l: Lutador in [batalha.jogador, batalha.inimigo]:
		l.poder_usado.connect(_ao_usar.bind(l))
		l.golpe_calculado.connect(_ao_golpe.bind(l))
		l.uso_equipamento.habilitado = not _sem_ativo
		var lado := 0 if l == batalha.jogador else 1
		if l.equipamento != null:
			# Linha "__ativo:<id>" (passa pelos CSVs crus como as outras): usos = vezes que o ativo saiu,
			# acertos = lutas em que um lado levou esse equipamento.
			var reg := _registro_ativo(l.equipamento)
			reg["acertos"] = int(reg["acertos"]) + 1
			l.equipamento_usado.connect(func(e: EquipamentoDados) -> void:
				ativos[lado] += 1
				var r := _registro_ativo(e)
				r["usos"] = int(r["usos"]) + 1)
	while fim.is_empty() and batalha.tempo_luta < LIMITE_LUTA:
		await get_tree().physics_frame
	var linha := {"a": a.id, "b": b.id, "semente": semente, "vencedor": "", "tempo": batalha.tempo_luta,
		"eq_a": batalha.jogador.equipamento.id if batalha.jogador.equipamento else "",
		"eq_b": batalha.inimigo.equipamento.id if batalha.inimigo.equipamento else "",
		"rounds": "", "motivo": "limite"}
	if not fim.is_empty():
		linha["vencedor"] = fim[0]["vencedor"]
		linha["rounds"] = fim[0]["rounds"]
		linha["motivo"] = fim[0]["motivo"]
	_lutas.append(linha)
	print("Luta: %s x %s (semente %d): vencedor %s em %.1fs, rounds %s, %s" % [a.id, b.id, semente,
		linha["vencedor"], float(linha["tempo"]), linha["rounds"], linha["motivo"]])
	if _modo_equipamento != "":
		print("Ativos: %s (%s) %d, %s (%s) %d" % [a.id, batalha.jogador.equipamento.id, ativos[0], b.id,
			batalha.inimigo.equipamento.id, ativos[1]])
	remove_child(batalha)
	batalha.queue_free()
	await get_tree().process_frame


func _registro_ativo(e: EquipamentoDados) -> Dictionary:
	var chave := "__ativo:%s|_" % e.id
	if not _poderes.has(chave):
		_poderes[chave] = {"poder": "__ativo:" + e.id, "usuario": "_", "assinatura": 0, "slot": 0, "usos": 0,
			"acertos": 0, "dano": 0.0, "condicao": 0, "recarga_soma": 0.0}
	return _poderes[chave]


func _registro(poder: PoderDados, l: Lutador) -> Dictionary:
	var id_poder: String = poder.id if poder.id != "" else "basico"
	var chave := "%s|%s" % [id_poder, l.id_monstro]
	if not _poderes.has(chave):
		var assinatura := l.assinaturas.has(poder)
		_poderes[chave] = {"poder": id_poder, "usuario": l.id_monstro, "assinatura": 1 if assinatura else 0,
			"slot": l.assinaturas.find(poder) + 1 if assinatura else 0, "usos": 0, "acertos": 0, "dano": 0.0,
			"condicao": 0, "recarga_soma": 0.0}
	return _poderes[chave]


func _ao_usar(poder: PoderDados, assinatura: bool, l: Lutador) -> void:
	var r := _registro(poder, l)
	r["usos"] = int(r["usos"]) + 1
	if assinatura:
		var i := l.assinaturas.find(poder)
		if i >= 0:
			r["recarga_soma"] = float(r["recarga_soma"]) + l.recarga_assinatura_total[i]


func _ao_golpe(alvo: Lutador, poder: PoderDados, _ctx: ContextoDano, _res: ResultadoDano, final: float, l: Lutador) -> void:
	var r := _registro(poder, l)
	r["acertos"] = int(r["acertos"]) + 1
	if poder.arquetipo == "basico":
		# O golpe básico não emite poder_usado: conta só os que acertaram.
		r["usos"] = int(r["usos"]) + 1
	r["dano"] = float(r["dano"]) + final
	# Dano recebido pelo alvo, guardado numa linha à parte ("__recebido") que se soma como as outras.
	var chave_rec := "__recebido|%s" % alvo.id_monstro
	if not _poderes.has(chave_rec):
		_poderes[chave_rec] = {"poder": "__recebido", "usuario": alvo.id_monstro, "assinatura": 0, "slot": 0, "usos": 0,
			"acertos": 0, "dano": 0.0, "condicao": 0, "recarga_soma": 0.0}
	_poderes[chave_rec]["dano"] = float(_poderes[chave_rec]["dano"]) + final
	var cond := poder.condicao
	if cond != null and (l.condicao_garantida(poder) or cond.avaliar(l, alvo)):
		r["condicao"] = int(r["condicao"]) + 1


# ---------------------------------------------------------------------
# Processos em paralelo
# ---------------------------------------------------------------------

func _rodar_em_paralelo(processos: int, saida: String, rotulo: String) -> void:
	var pasta_partes := saida.path_join("partes_" + rotulo)
	DirAccess.make_dir_recursive_absolute(pasta_partes)
	var repassar: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if not (arg.begins_with("--processos=") or arg.begins_with("--saida=") or arg.begins_with("--parte=")):
			repassar.append(arg)
	var pids: Array[int] = []
	for k in processos:
		var args: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path",
			ProjectSettings.globalize_path("res://"), CENA_SIMULADOR, "--"]
		args.append_array(repassar)
		args.append("--parte=%d/%d" % [k, processos])
		args.append("--saida=" + pasta_partes)
		pids.append(OS.create_process(OS.get_executable_path(), args))
	print("simular_balanco: %d processos iniciados" % processos)
	var inicio := Time.get_ticks_msec()
	while pids.any(func(pid: int) -> bool: return pid > 0 and OS.is_process_running(pid)):
		OS.delay_msec(1000)
	print("simular_balanco: processos terminaram em %.0f s" % ((Time.get_ticks_msec() - inicio) / 1000.0))
	for k in processos:
		_ler_cru(pasta_partes.path_join("parte_%d" % k))
	_gravar_relatorio(saida, rotulo)
	for f in DirAccess.get_files_at(pasta_partes):
		DirAccess.remove_absolute(pasta_partes.path_join(f))
	DirAccess.remove_absolute(pasta_partes)


func _gravar_cru(prefixo: String) -> void:
	var fl := FileAccess.open(prefixo + "_lutas.csv", FileAccess.WRITE)
	fl.store_csv_line(CAMPOS_LUTA)
	for l in _lutas:
		fl.store_csv_line(_linha_csv(l, CAMPOS_LUTA))
	fl.close()
	var fp := FileAccess.open(prefixo + "_poderes.csv", FileAccess.WRITE)
	fp.store_csv_line(CAMPOS_PODER)
	for r: Dictionary in _poderes.values():
		fp.store_csv_line(_linha_csv(r, CAMPOS_PODER))
	fp.close()


func _ler_cru(prefixo: String) -> void:
	var fl := FileAccess.open(prefixo + "_lutas.csv", FileAccess.READ)
	if fl == null:
		push_error("simular_balanco: parte sem arquivo: " + prefixo)
		return
	fl.get_csv_line()
	while not fl.eof_reached():
		var c := fl.get_csv_line()
		if c.size() < CAMPOS_LUTA.size():
			continue
		_lutas.append({"a": c[0], "b": c[1], "semente": int(c[2]), "vencedor": c[3], "tempo": float(c[4]),
			"rounds": c[5], "motivo": c[6], "eq_a": c[7], "eq_b": c[8]})
	var fp := FileAccess.open(prefixo + "_poderes.csv", FileAccess.READ)
	fp.get_csv_line()
	while not fp.eof_reached():
		var c := fp.get_csv_line()
		if c.size() < CAMPOS_PODER.size():
			continue
		var chave := "%s|%s" % [c[0], c[1]]
		if not _poderes.has(chave):
			_poderes[chave] = {"poder": c[0], "usuario": c[1], "assinatura": int(c[2]), "slot": int(c[3]), "usos": 0,
				"acertos": 0, "dano": 0.0, "condicao": 0, "recarga_soma": 0.0}
		var r: Dictionary = _poderes[chave]
		r["usos"] = int(r["usos"]) + int(c[4])
		r["acertos"] = int(r["acertos"]) + int(c[5])
		r["dano"] = float(r["dano"]) + float(c[6])
		r["condicao"] = int(r["condicao"]) + int(c[7])
		r["recarga_soma"] = float(r["recarga_soma"]) + float(c[8])


static func _linha_csv(d: Dictionary, campos: PackedStringArray) -> PackedStringArray:
	var linha: PackedStringArray = []
	for campo in campos:
		var v: Variant = d.get(campo, "")
		linha.append(("%.2f" % v) if v is float else str(v))
	return linha


# ---------------------------------------------------------------------
# Relatório
# ---------------------------------------------------------------------

func _gravar_relatorio(saida: String, rotulo: String) -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	var ids: Array[String] = []
	for m in Dados.catalogo.monstros:
		for l in _lutas:
			if (l["a"] == m.id or l["b"] == m.id) and not ids.has(m.id):
				ids.append(m.id)
	# Por espécie e por par (vitórias de x contra y, somando os dois lados).
	var vitorias: Dictionary = {}
	var lutas_de: Dictionary = {}
	var tempo_de: Dictionary = {}
	var par_v: Dictionary = {}
	var par_n: Dictionary = {}
	var sem_vencedor := 0
	var tempo_total := 0.0
	for l in _lutas:
		var a: String = l["a"]
		var b: String = l["b"]
		var v: String = l["vencedor"]
		tempo_total += float(l["tempo"])
		if v == "":
			sem_vencedor += 1
		for x: String in [a, b]:
			lutas_de[x] = int(lutas_de.get(x, 0)) + 1
			tempo_de[x] = float(tempo_de.get(x, 0.0)) + float(l["tempo"])
		if v != "":
			vitorias[v] = int(vitorias.get(v, 0)) + 1
		for par: Array in [[a, b], [b, a]]:
			var k := "%s|%s" % par
			par_n[k] = int(par_n.get(k, 0)) + 1
			if v == par[0]:
				par_v[k] = int(par_v.get(k, 0)) + 1

	var md := PackedStringArray()
	md.append("# Simulação de balanceamento: %s" % rotulo)
	md.append("")
	var txt_equip := "sem equipamento"
	if _modo_equipamento != "":
		txt_equip = "equipamento %s%s" % [_modo_equipamento, " (só passivo)" if _sem_ativo else " (passivo e ativo)"]
	md.append("%d lutas IA x IA (melhor de 3) na Central da Rede, deck sugerido, %s, sem Cântico. " % [_lutas.size(), txt_equip]
		+ "Duração média %.1f s. Lutas sem vencedor (limite de tempo): %d." % [tempo_total / maxf(1.0, _lutas.size()), sem_vencedor])
	md.append("")
	md.append("## Taxa de vitória por espécie")
	md.append("")
	md.append("| Espécie | Vitórias | Lutas | Taxa | Duração média (s) |")
	md.append("|---|---|---|---|---|")
	var ordem := ids.duplicate()
	ordem.sort_custom(func(x: String, y: String) -> bool:
		return _taxa(vitorias, lutas_de, x) > _taxa(vitorias, lutas_de, y))
	for x in ordem:
		md.append("| %s | %d | %d | %.0f%% | %.1f |" % [x, int(vitorias.get(x, 0)), int(lutas_de.get(x, 0)),
			100.0 * _taxa(vitorias, lutas_de, x), float(tempo_de.get(x, 0.0)) / maxf(1.0, float(lutas_de.get(x, 0)))])
	md.append("")
	var motivos: Dictionary = {}
	for l in _lutas:
		motivos[l["motivo"]] = int(motivos.get(l["motivo"], 0)) + 1
	md.append("Como as lutas acabaram: " + ", ".join(motivos.keys().map(func(k: Variant) -> String:
		return "%s %d" % [k, int(motivos[k])])))
	md.append("")
	md.append("## Dano por minuto de luta, por fonte")
	md.append("")
	md.append("| Espécie | 1ª assinatura | 2ª assinatura | Cartas do deck | Golpe básico | Total | Parte das assinaturas | Recebido |")
	md.append("|---|---|---|---|---|---|---|---|")
	var fontes: Dictionary = {}
	for r: Dictionary in _poderes.values():
		if String(r["poder"]).begins_with("__ativo:"):
			continue
		var u := String(r["usuario"])
		if not fontes.has(u):
			fontes[u] = [0.0, 0.0, 0.0, 0.0, 0.0]
		var f: Array = fontes[u]
		if r["poder"] == "__recebido":
			f[4] = float(f[4]) + float(r["dano"])
			continue
		var i := 3 if r["poder"] == "basico" else (int(r["slot"]) - 1 if int(r["assinatura"]) == 1 else 2)
		f[i] = float(f[i]) + float(r["dano"])
	for x in ordem:
		var f: Array = fontes.get(x, [0.0, 0.0, 0.0, 0.0, 0.0])
		var minutos := float(tempo_de.get(x, 0.0)) / 60.0
		var total := float(f[0]) + float(f[1]) + float(f[2]) + float(f[3])
		md.append("| %s | %.1f | %.1f | %.1f | %.1f | %.1f | %.0f%% | %.1f |" % [x, float(f[0]) / maxf(0.01, minutos),
			float(f[1]) / maxf(0.01, minutos), float(f[2]) / maxf(0.01, minutos), float(f[3]) / maxf(0.01, minutos),
			total / maxf(0.01, minutos), 100.0 * (float(f[0]) + float(f[1])) / maxf(0.01, total),
			float(f[4]) / maxf(0.01, minutos)])
	md.append("")
	md.append("## Confrontos (% de vitória da linha contra a coluna, os dois lados somados)")
	md.append("")
	var cab := "| |"
	var sep := "|---|"
	for y in ids:
		cab += " %s |" % y.substr(0, 4)
		sep += "---|"
	md.append(cab)
	md.append(sep)
	var desiguais: Array[String] = []
	var csv_conf := PackedStringArray(["especie,oponente,lutas,vitorias,taxa"])
	for x in ids:
		var linha := "| %s |" % x
		for y in ids:
			if x == y:
				linha += " — |"
				continue
			var k := "%s|%s" % [x, y]
			var n := int(par_n.get(k, 0))
			var t := float(par_v.get(k, 0)) / maxf(1.0, n)
			linha += " %.0f |" % (100.0 * t)
			csv_conf.append("%s,%s,%d,%d,%.3f" % [x, y, n, int(par_v.get(k, 0)), t])
			if t > 0.8 and n > 0:
				desiguais.append("%s vence %s em %.0f%% (%d lutas)" % [x, y, 100.0 * t, n])
		md.append(linha)
	md.append("")
	md.append("Confrontos acima de 80%%: %d" % desiguais.size())
	for d in desiguais:
		md.append("- " + d)
	md.append("")

	# Poderes: assinaturas (usadas pela própria espécie) e cartas do deck (somando quem as usou).
	var por_poder: Dictionary = {}
	for r: Dictionary in _poderes.values():
		var k := "%s|%d" % [r["poder"], int(r["assinatura"])]
		if not por_poder.has(k):
			por_poder[k] = {"poder": r["poder"], "assinatura": int(r["assinatura"]), "slot": int(r["slot"]),
				"usuario": r["usuario"], "usos": 0, "acertos": 0, "dano": 0.0, "condicao": 0, "recarga_soma": 0.0}
		var p: Dictionary = por_poder[k]
		for campo: String in ["usos", "acertos", "condicao"]:
			p[campo] = int(p[campo]) + int(r[campo])
		for campo: String in ["dano", "recarga_soma"]:
			p[campo] = float(p[campo]) + float(r[campo])
	var csv_pod := PackedStringArray(["poder,assinatura,especie,slot,custo,dano_base,usos,usos_por_luta,acertos,taxa_acerto,dano_por_uso,dano_por_acerto,recarga_media,dano_por_s_recarga,condicao_ativou,condicao_por_acerto"])
	md.append("## Assinaturas")
	md.append("")
	md.append("Dano por uso conta os erros (dano total ÷ usos). Dano por s de recarga = dano total ÷ soma das recargas"
		+ " (com o desconto da Mente e o ×1,5 da 2ª). Condição = acertos em que a condição valeu.")
	md.append("")
	md.append("| Poder | Espécie | Slot | Custo | Usos/luta | Acerto | Dano/uso | Dano/acerto | Recarga (s) | Dano/s rec. | Condição |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|")
	var linhas_sig: Array[Dictionary] = []
	var linhas_deck: Array[Dictionary] = []
	for p: Dictionary in por_poder.values():
		if p["poder"] == "__recebido" or String(p["poder"]).begins_with("__ativo:"):
			continue
		if int(p["assinatura"]) == 1:
			linhas_sig.append(p)
		else:
			linhas_deck.append(p)
	linhas_sig.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return String(x["usuario"]) + str(x["slot"]) < String(y["usuario"]) + str(y["slot"]))
	linhas_deck.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["usos"]) > int(y["usos"]))
	for p in linhas_sig:
		var dados_p := Dados.poder(StringName(String(p["poder"])))
		var usos := int(p["usos"])
		var ac := int(p["acertos"])
		var n_lutas := float(lutas_de.get(String(p["usuario"]), 0))
		var rec_media := float(p["recarga_soma"]) / maxf(1.0, usos)
		var cond_txt := "—"
		if dados_p != null and dados_p.condicao != null:
			cond_txt = "%.0f%%" % (100.0 * int(p["condicao"]) / maxf(1.0, ac))
		md.append("| %s | %s | %d | %d | %.1f | %.0f%% | %.1f | %.1f | %.1f | %.2f | %s |" % [p["poder"], p["usuario"],
			int(p["slot"]), dados_p.custo if dados_p else 0, usos / maxf(1.0, n_lutas), 100.0 * ac / maxf(1.0, usos),
			float(p["dano"]) / maxf(1.0, usos), float(p["dano"]) / maxf(1.0, ac), rec_media,
			float(p["dano"]) / maxf(0.01, float(p["recarga_soma"])), cond_txt])
		csv_pod.append(_csv_poder(p, dados_p, n_lutas))
	md.append("")
	md.append("## Cartas do deck (todas as espécies somadas)")
	md.append("")
	md.append("| Poder | Origem | Custo | Usos | Acerto | Dano/uso | Dano/acerto | Condição |")
	md.append("|---|---|---|---|---|---|---|---|")
	for p in linhas_deck:
		var dados_p := Dados.poder(StringName(String(p["poder"])))
		var usos := int(p["usos"])
		var ac := int(p["acertos"])
		var cond_txt := "—"
		if dados_p != null and dados_p.condicao != null:
			cond_txt = "%.0f%%" % (100.0 * int(p["condicao"]) / maxf(1.0, ac))
		md.append("| %s | %s | %d | %d | %.0f%% | %.1f | %.1f | %s |" % [p["poder"],
			String(dados_p.origem) if dados_p else "—", dados_p.custo if dados_p else 0, usos, 100.0 * ac / maxf(1.0, usos),
			float(p["dano"]) / maxf(1.0, usos), float(p["dano"]) / maxf(1.0, ac), cond_txt])
		csv_pod.append(_csv_poder(p, dados_p, 0.0))
	if _modo_equipamento != "":
		md.append("")
		md.append("## Ativos do equipamento")
		md.append("")
		md.append("| Equipamento | Ativo | Lados equipados | Usos | Usos por luta |")
		md.append("|---|---|---|---|---|")
		for r: Dictionary in _poderes.values():
			if not String(r["poder"]).begins_with("__ativo:"):
				continue
			var id_e := String(r["poder"]).trim_prefix("__ativo:")
			var e := Dados.equipamentos.get(id_e) as EquipamentoDados
			md.append("| %s | %s | %d | %d | %.2f |" % [id_e, e.ativo_nome if e else "—", int(r["acertos"]), int(r["usos"]),
				float(r["usos"]) / maxf(1.0, float(r["acertos"]))])
	_gravar_texto(saida.path_join(rotulo + ".md"), "\n".join(md) + "\n")
	_gravar_texto(saida.path_join(rotulo + "_confrontos.csv"), "\n".join(csv_conf) + "\n")
	_gravar_texto(saida.path_join(rotulo + "_poderes.csv"), "\n".join(csv_pod) + "\n")
	_gravar_cru(saida.path_join(rotulo + "_cru"))
	print("simular_balanco: relatório em " + saida.path_join(rotulo + ".md"))


static func _taxa(vitorias: Dictionary, lutas_de: Dictionary, x: String) -> float:
	return float(vitorias.get(x, 0)) / maxf(1.0, float(lutas_de.get(x, 0)))


static func _csv_poder(p: Dictionary, dados_p: PoderDados, n_lutas: float) -> String:
	var usos := int(p["usos"])
	var ac := int(p["acertos"])
	return "%s,%d,%s,%d,%d,%.1f,%d,%.2f,%d,%.3f,%.2f,%.2f,%.2f,%.3f,%d,%.3f" % [p["poder"], int(p["assinatura"]),
		p["usuario"] if int(p["assinatura"]) == 1 else "", int(p["slot"]), dados_p.custo if dados_p else 0,
		dados_p.dano_base if dados_p else 0.0, usos, usos / maxf(1.0, n_lutas) if n_lutas > 0.0 else 0.0, ac,
		float(ac) / maxf(1.0, usos), float(p["dano"]) / maxf(1.0, usos), float(p["dano"]) / maxf(1.0, ac),
		float(p["recarga_soma"]) / maxf(1.0, usos), float(p["dano"]) / maxf(0.01, float(p["recarga_soma"])),
		int(p["condicao"]), float(p["condicao"]) / maxf(1.0, ac)]


static func _gravar_texto(caminho: String, texto: String) -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		push_error("simular_balanco: não deu para gravar " + caminho)
		return
	f.store_string(texto)
	f.close()


# ---------------------------------------------------------------------
# Argumentos
# ---------------------------------------------------------------------

static func _opcoes() -> Dictionary:
	var op: Dictionary = {}
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			continue
		var corpo := arg.substr(2)
		if corpo.contains("="):
			op[corpo.get_slice("=", 0)] = corpo.substr(corpo.find("=") + 1)
		else:
			op[corpo] = ""
	return op


static func _especies(lista: String) -> Array[MonstroDados]:
	var saida: Array[MonstroDados] = []
	if lista.strip_edges() == "":
		saida.assign(Dados.catalogo.monstros)
		return saida
	for id in lista.split(",", false):
		var m := Dados.monstro(StringName(id.strip_edges()))
		if m == null:
			push_error("simular_balanco: espécie desconhecida '%s'." % id)
		elif not saida.has(m):
			saida.append(m)
	return saida
