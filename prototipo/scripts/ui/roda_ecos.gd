class_name RodaEcos
extends Control
## Roda de ecos por uso (conceito 1 de docs/gui-conceito/roda-ecos-conceitos.jpg, playtest de 2026-12-13: a roda
## com todas as habilidades num círculo só ficava ilegível com ~20 ecos). Abre ao segurar Eco ou Trocar eco: o jogo
## fica em câmera lenta e a roda mostra 9 fatias FIXAS, uma por uso de travessia (queimar, quebrar, soprar...).
## Apontar com o analógico ou o mouse escolhe o uso; a fileira de cartas embaixo mostra os ecos registrados que
## fazem aquilo, e o outro ombro (LB/RB, Q/E), o D-pad ou a roda do mouse passam entre eles. Soltar o botão equipa o
## eco da carta escolhida (Ecos.escolher). ui_cancel fecha sem trocar; ui_accept confirma.
##
## As fatias não mudam de lugar (guia de interface, "Layout estável"): o fogo está sempre no mesmo canto, e um uso
## que ainda não tem eco aparece apagado.

## Fechou: `id` escolhido, ou &"" se cancelou ou não havia eco no uso apontado.
signal fechada(id: StringName)

## Usos na ordem da roda, do topo no sentido horário: os de terreno em cima, os de movimento embaixo.
const USOS: Array[StringName] = [&"incendiar", &"quebrar", &"soprar", &"encharcar", &"erguer", &"ponte", &"planar",
		&"investir", &"saltar_alto"]

## Distância (px) do mouse acumulado ou fração do analógico para contar como apontar.
const LIMIAR_MOUSE := 36.0
const LIMIAR_ANALOGICO := 0.5
## Anel das fatias e miolo com as informações.
const RAIO_FORA := 262.0
const RAIO_DENTRO := 140.0
const AFASTA_DESTAQUE := 10.0
## Fileira de cartas.
const CARTA := Vector2(128, 150)
const ESPACO_CARTAS := 14.0
const MAX_CARTAS := 7
const DISTANCIA_CARTAS := 34.0

## Habilidades registradas que servem de eco (todas; cada uma aparece em cada uso que faz).
var opcoes: Array[PoderDados] = []
## Ids equipados (para o número do lugar).
var equipados: Array[StringName] = []
## Lugar do eco ativo (o que sai se a escolhida não estiver equipada e os ecos estiverem cheios).
var ativo := 0
var max_ecos := 3
## Uso apontado (índice em USOS; -1 = nenhum).
var uso := -1
## Usos (índices em USOS) que servem para o bloqueio na mira ao abrir: contorno verde na fatia.
var usos_que_servem: Array[int] = []
## Índice em `opcoes` da carta escolhida (-1 = nenhuma).
var destaque := -1
## Ação que abriu a roda; soltá-la confirma (&"" = só confirma com ui_accept).
var acao_segurada: StringName = &""
## false = não lê Input (testes).
var usar_entrada := true
## Câmera lenta enquanto aberta (AjustesTravessia.roda_escala_tempo).
var escala_tempo := 0.3

## Ecos de onde a roda lê a recarga (compartilhada por todos; null nos testes que montam a roda à mão).
var ecos: Ecos
var _mouse := Vector2.ZERO
var _escala_antes := 1.0
var _fechou := false
var _fonte: Font
var _fonte_texto: Font
## Carta escolhida por uso (índice na lista do uso), para voltar a ela ao apontar de novo.
var _carta_por_uso := {}
var _dicas: BarraGlifos


## Monta a roda a partir dos ecos do explorador, já no uso e na carta do eco ativo.
static func criar(ecos: Ecos, p_acao: StringName) -> RodaEcos:
	var r := RodaEcos.new()
	r.name = "RodaEcos"
	r.opcoes = ecos.disponiveis()
	r.equipados = ecos.ids()
	r.ativo = ecos.ativo
	var aj := ecos.ajustes if ecos.ajustes != null else AjustesTravessia.padrao()
	r.max_ecos = aj.max_ecos
	r.escala_tempo = aj.roda_escala_tempo
	r.acao_segurada = p_acao
	r.ecos = ecos
	r._comecar_no_ativo()
	if is_instance_valid(ecos.alvo):
		r.sugerir_para(ecos.alvo)
	return r


## Mirando num bloqueio fechado, a roda abre no uso de que ele precisa (melhorias P1, 2026-12-13): o principal; se
## nenhum eco registrado faz o principal mas algum faz o alternativo, o alternativo. Os usos que servem ganham
## contorno verde.
func sugerir_para(b: Bloqueio) -> void:
	if b == null or b.dados == null or (b.aberto and b.dados.abre):
		return
	usos_que_servem.clear()
	for e: StringName in b.efeitos():
		var k := USOS.find(e)
		if k >= 0:
			usos_que_servem.append(k)
	var principal := USOS.find(b.dados.efeito_principal)
	var alternativo := USOS.find(b.dados.efeito_alternativo) if b.dados.efeito_alternativo != &"" else -1
	var escolhido := principal
	if (principal < 0 or ecos_do_uso(principal).is_empty()) and alternativo >= 0 \
			and not ecos_do_uso(alternativo).is_empty():
		escolhido = alternativo
	if escolhido >= 0:
		_ir_para_uso(escolhido)


## Índice da fatia na direção `dir` (tela: y para baixo), com `n` fatias a partir do topo, no sentido horário.
static func indice_na_direcao(dir: Vector2, n: int) -> int:
	if n <= 0 or dir.length() < 0.001:
		return -1
	var ang := fposmod(atan2(dir.y, dir.x) + PI * 0.5, TAU)
	return int(round(ang / (TAU / n))) % n


## Direção (tela) do meio da fatia do uso `efeito`.
static func direcao_do_uso(efeito: StringName) -> Vector2:
	var i := USOS.find(efeito)
	if i < 0:
		return Vector2.ZERO
	var ang := -PI * 0.5 + TAU * i / USOS.size()
	return Vector2(cos(ang), sin(ang))


## Ecos registrados que fazem o uso `i` (índices em `opcoes`, na ordem do registro).
func ecos_do_uso(i: int) -> Array[int]:
	var r: Array[int] = []
	if i < 0 or i >= USOS.size():
		return r
	for k: int in opcoes.size():
		if RegrasTravessia.efeitos_do_poder(opcoes[k]).has(USOS[i]):
			r.append(k)
	return r


## Aponta na direção dada (analógico ou mouse): escolhe o uso e a carta que ficou guardada nele.
func apontar(dir: Vector2) -> void:
	var i := indice_na_direcao(dir, USOS.size())
	if i >= 0 and i != uso:
		_ir_para_uso(i)


## Passa `passo` cartas dentro do uso apontado (as pontas dão a volta).
func passar(passo: int) -> void:
	var lista := ecos_do_uso(uso)
	if lista.size() < 2:
		return
	var atual := maxi(lista.find(destaque), 0)
	var novo := posmod(atual + passo, lista.size())
	_carta_por_uso[uso] = novo
	destaque = lista[novo]
	queue_redraw()


## Id escolhido (&"" se nenhum).
func id_destacado() -> StringName:
	if destaque < 0 or destaque >= opcoes.size():
		return &""
	return opcoes[destaque].id


## Fecha equipando a escolhida.
func confirmar() -> void:
	_fechar(id_destacado())


## Fecha sem trocar.
func cancelar() -> void:
	_fechar(&"")


## O que acontece se escolher a carta (texto do miolo).
func texto_efeito() -> String:
	var id := id_destacado()
	if id == &"":
		if uso >= 0:
			return "Nenhum eco faz isso ainda"
		return "Aponte um uso"
	var lugar := equipados.find(id)
	if lugar >= 0:
		return "Equipado (lugar %d)" % (lugar + 1) if lugar != ativo else "É o eco ativo"
	if equipados.size() < max_ecos:
		return "Entra no lugar vago"
	var sai: PoderDados = Dados.poder(equipados[clampi(ativo, 0, equipados.size() - 1)])
	return "Entra no lugar de %s" % (sai.nome if sai != null else "o ativo")


func _comecar_no_ativo() -> void:
	var id_ativo: StringName = equipados[ativo] if ativo >= 0 and ativo < equipados.size() else &""
	for k: int in opcoes.size():
		if opcoes[k].id == id_ativo:
			var efeitos := RegrasTravessia.efeitos_do_poder(opcoes[k])
			if not efeitos.is_empty() and USOS.has(efeitos[0]):
				uso = USOS.find(efeitos[0])
				var lista := ecos_do_uso(uso)
				_carta_por_uso[uso] = lista.find(k)
				destaque = k
			return
	# Sem eco ativo: o primeiro uso que tem algum eco.
	for i: int in USOS.size():
		if not ecos_do_uso(i).is_empty():
			_ir_para_uso(i)
			return


func _ir_para_uso(i: int) -> void:
	uso = i
	var lista := ecos_do_uso(i)
	if lista.is_empty():
		destaque = -1
	else:
		if not _carta_por_uso.has(i):
			# Primeira vez no uso: começa num eco equipado, se houver.
			var inicial := 0
			for j: int in lista.size():
				if equipados.has(opcoes[lista[j]].id):
					inicial = j
					break
			_carta_por_uso[i] = inicial
		destaque = lista[clampi(int(_carta_por_uso[i]), 0, lista.size() - 1)]
	queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Por cima dos irmãos da HUD (lição do tutor, dicas), quando a roda cai dentro da própria HUD.
	z_index = 50
	_fonte = Tema.fonte("texto_negrito")
	_fonte_texto = Tema.fonte("texto")
	_escala_antes = Engine.time_scale
	Engine.time_scale = escala_tempo
	_montar_dicas()
	resized.connect(_posicionar_dicas)
	_posicionar_dicas()


func _exit_tree() -> void:
	Engine.time_scale = _escala_antes


## Dicas de baixo com glifos (trocam sozinhos entre teclado e controle).
func _montar_dicas() -> void:
	var pares: Array = []
	# O ombro que está segurado abre a roda; o outro passa as cartas.
	if acao_segurada == &"expl_eco_trocar":
		pares.append([&"interface_montagem_ant", "Outro eco"])
	elif acao_segurada == &"expl_eco":
		pares.append([&"interface_montagem_prox", "Outro eco"])
	else:
		pares.append([&"interface_montagem_prox", "Outro eco"])
	pares.append([acao_segurada if acao_segurada != &"" else &"confirmar", "Solte para equipar" if acao_segurada != &"" \
			else "Equipar"])
	pares.append([&"voltar", "Cancelar"])
	_dicas = BarraGlifos.criar(pares, 28.0, 19, Color(Tema.TEXTO, 0.85))
	_dicas.name = "Dicas"
	add_child(_dicas)


func _centro() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.42)


func _y_cartas() -> float:
	return _centro().y + RAIO_FORA + DISTANCIA_CARTAS


func _posicionar_dicas() -> void:
	if _dicas == null:
		return
	_dicas.size = Vector2(size.x, 36)
	_dicas.position = Vector2(0, _y_cartas() + CARTA.y + 26.0)


func _process(_delta: float) -> void:
	if is_instance_valid(ecos) and ecos.recarga_fracao() < 1.0:
		queue_redraw()
	if not usar_entrada or _fechou:
		return
	var analogico := Input.get_vector(&"camera_esq", &"camera_dir", &"camera_cima", &"camera_baixo", 0.2)
	var esquerdo := Input.get_vector(&"mover_esq", &"mover_dir", &"mover_frente", &"mover_tras", 0.2)
	if esquerdo.length() > analogico.length():
		analogico = esquerdo
	if analogico.length() >= LIMIAR_ANALOGICO:
		apontar(analogico)
	if acao_segurada != &"" and not Input.is_action_pressed(acao_segurada):
		confirmar()


func _input(event: InputEvent) -> void:
	if not usar_entrada or _fechou:
		return
	if event is InputEventMouseMotion:
		_mouse = (_mouse + (event as InputEventMouseMotion).relative).limit_length(RAIO_FORA)
		if _mouse.length() >= LIMIAR_MOUSE:
			apontar(_mouse)
		return
	var passo := _passo_do_evento(event)
	if passo != 0:
		get_viewport().set_input_as_handled()
		passar(passo)
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pausa"):
		get_viewport().set_input_as_handled()
		cancelar()
	elif event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		confirmar()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		confirmar()


## -1/+1 para os botões que passam as cartas: LB/RB e Q/E, o D-pad, as setas e a roda do mouse.
func _passo_do_evento(event: InputEvent) -> int:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				return -1
			MOUSE_BUTTON_WHEEL_DOWN:
				return 1
		return 0
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_LEFT:
				return -1
			JOY_BUTTON_DPAD_RIGHT:
				return 1
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		match (event as InputEventKey).physical_keycode:
			KEY_LEFT:
				return -1
			KEY_RIGHT:
				return 1
	# O ombro segurado não dispara de novo; o outro passa.
	if event.is_action_pressed(&"interface_montagem_ant"):
		return -1
	if event.is_action_pressed(&"interface_montagem_prox"):
		return 1
	return 0


func _fechar(id: StringName) -> void:
	if _fechou:
		return
	_fechou = true
	Engine.time_scale = _escala_antes
	fechada.emit(id)


func _draw() -> void:
	var centro := _centro()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.74))
	Tema.brilho_radial(self, centro, RAIO_FORA + 40.0, Color(Tema.CARVAO, 0.5))
	_texto(centro + Vector2(0, -RAIO_FORA - 34.0), "ECOS", 30, Tema.OURO)
	for i: int in USOS.size():
		_desenhar_fatia(centro, i)
	_desenhar_miolo(centro)
	_desenhar_cartas()


## Fatia do uso `i`: setor do anel com o ícone e o nome. Apagada se nenhum eco faz o uso.
func _desenhar_fatia(centro: Vector2, i: int) -> void:
	var n := USOS.size()
	var meio := -PI * 0.5 + TAU * i / n
	var meia := TAU / n * 0.5 - 0.012
	var escolhida := i == uso
	var dir := Vector2(cos(meio), sin(meio))
	var c := centro + dir * (AFASTA_DESTAQUE if escolhida else 0.0)
	var quantos := ecos_do_uso(i).size()
	var vazia := quantos == 0
	var pontos := PackedVector2Array()
	for k: int in 13:
		var a := meio - meia + 2.0 * meia * k / 12.0
		pontos.append(c + Vector2(cos(a), sin(a)) * RAIO_FORA)
	for k: int in 13:
		var a := meio + meia - 2.0 * meia * k / 12.0
		pontos.append(c + Vector2(cos(a), sin(a)) * RAIO_DENTRO)
	var fundo := Color(Tema.PAINEL, 0.96) if escolhida else Color(Tema.CARVAO, 0.9 if not vazia else 0.7)
	draw_colored_polygon(pontos, fundo)
	var borda := pontos.duplicate()
	borda.append(pontos[0])
	draw_polyline(borda, Tema.OURO if escolhida else Color(Tema.OURO_ESCURO, 0.8), 3.0 if escolhida else 1.5, true)
	if usos_que_servem.has(i):
		# Serve para o bloqueio na mira: faixa verde na borda de fora.
		draw_arc(c, RAIO_FORA - 5.0, meio - meia + 0.04, meio + meia - 0.04, 16, Tema.VERDE_ATIVO, 6.0, true)
	var efeito := USOS[i]
	var cor := _cor_do_uso(efeito)
	if vazia:
		cor = Color(Tema.TEXTO_SUAVE, 0.28)
	var meio_r := (RAIO_FORA + RAIO_DENTRO) * 0.5
	var p := c + dir * (meio_r - 6.0)
	IconesTravessia.desenhar(self, p + Vector2(0, -12), 22.0 if escolhida else 19.0, efeito, cor)
	var nome: String = RegrasTravessia.NOMES.get(efeito, String(efeito))
	var cor_nome := Tema.OURO_CLARO if escolhida else (Color(Tema.TEXTO, 0.9) if not vazia else Color(Tema.TEXTO_SUAVE,
			0.4))
	_texto(p + Vector2(0, 26), nome, 16 if escolhida else 15, cor_nome, 118.0)
	if not vazia:
		# Quantos ecos fazem o uso, e um ponto dourado se o ativo está aqui.
		var selo := c + dir * (RAIO_FORA - 16.0)
		_texto(selo, "%d" % quantos, 13, Color(Tema.TEXTO_SUAVE, 0.9))
		if _ativo_no_uso(i):
			draw_circle(c + dir * (RAIO_DENTRO + 12.0), 5.0, Tema.OURO)


## Miolo: nome do eco escolhido, os usos dele, o que acontece ao equipar e a recarga (um anel só, compartilhado).
func _desenhar_miolo(centro: Vector2) -> void:
	draw_circle(centro, RAIO_DENTRO - 8.0, Color(Tema.CARVAO, 0.96))
	draw_arc(centro, RAIO_DENTRO - 8.0, 0.0, TAU, 72, Color(Tema.OURO, 0.55), 2.0, true)
	var f: float = ecos.recarga_fracao() if is_instance_valid(ecos) else 1.0
	if f < 1.0:
		draw_arc(centro, RAIO_DENTRO - 15.0, -PI * 0.5, -PI * 0.5 + TAU * f, 64, Color(Tema.OURO, 0.8), 5.0, true)
	var largura := (RAIO_DENTRO - 24.0) * 2.0
	if opcoes.is_empty():
		_texto(centro + Vector2(0, -12), "Nenhum eco ainda", 20, Tema.TEXTO)
		_texto(centro + Vector2(0, 16), "Escaneie uma criatura", 16, Tema.TEXTO_SUAVE)
		return
	var id := id_destacado()
	if id == &"":
		var nome_uso: String = RegrasTravessia.NOMES.get(USOS[uso], "") if uso >= 0 else ""
		_texto(centro + Vector2(0, -14), nome_uso, 22, Color(Tema.TEXTO_SUAVE, 0.8), largura)
		_texto(centro + Vector2(0, 16), texto_efeito(), 15, Tema.TEXTO_SUAVE, largura)
		return
	var p := Dados.poder(id)
	_texto(centro + Vector2(0, -40), p.nome, 22, Tema.OURO_CLARO, largura)
	var usos: PackedStringArray = []
	for e: StringName in RegrasTravessia.efeitos_do_poder(p):
		usos.append(RegrasTravessia.NOMES.get(e, String(e)))
	_texto(centro + Vector2(0, -10), " · ".join(usos), 17, Tema.TEXTO, largura)
	# O efeito em até duas linhas: "Entra no lugar de" / nome do que sai.
	var efeito := texto_efeito()
	var corte := efeito.find(" de ")
	if efeito.begins_with("Entra no lugar de ") and corte > 0:
		_texto(centro + Vector2(0, 22), efeito.substr(0, corte + 3), 15, Tema.TEXTO_SUAVE, largura)
		_texto(centro + Vector2(0, 42), efeito.substr(corte + 4), 15, Tema.TEXTO, largura)
	else:
		_texto(centro + Vector2(0, 26), efeito, 15, Tema.TEXTO_SUAVE, largura)


## Fileira de cartas do uso apontado (até MAX_CARTAS à vista, rolando com a escolhida).
func _desenhar_cartas() -> void:
	var lista := ecos_do_uso(uso)
	var y := _y_cartas()
	if lista.is_empty():
		return
	var atual := maxi(lista.find(destaque), 0)
	var inicio := clampi(atual - int(MAX_CARTAS * 0.5), 0, maxi(lista.size() - MAX_CARTAS, 0))
	var vistas := mini(lista.size(), MAX_CARTAS)
	var largura_total := vistas * CARTA.x + (vistas - 1) * ESPACO_CARTAS
	var x0 := size.x * 0.5 - largura_total * 0.5
	for j: int in vistas:
		var k: int = lista[inicio + j]
		var r := Rect2(Vector2(x0 + j * (CARTA.x + ESPACO_CARTAS), y), CARTA)
		_desenhar_carta(r, opcoes[k], k == destaque)
	if inicio > 0:
		_texto(Vector2(x0 - 22.0, y + CARTA.y * 0.5), "‹", 34, Tema.OURO)
	if inicio + vistas < lista.size():
		_texto(Vector2(x0 + largura_total + 22.0, y + CARTA.y * 0.5), "›", 34, Tema.OURO)


func _desenhar_carta(r: Rect2, p: PoderDados, escolhida: bool) -> void:
	if escolhida:
		r = r.grow(4.0)
		r.position.y -= 8.0
	var cor: Color = Ecos.CORES.get(StringName(p.elemento_principal()), Tema.TEXTO_SUAVE)
	draw_rect(r, Color(Tema.PAINEL, 0.97) if escolhida else Color(Tema.CARVAO, 0.92))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color(cor, 0.9))
	draw_rect(r, Tema.OURO if escolhida else Color(cor, 0.45), false, 3.0 if escolhida else 1.5)
	var efeitos := RegrasTravessia.efeitos_do_poder(p)
	var c := r.position + Vector2(r.size.x * 0.5, 56)
	if efeitos.size() > 1:
		IconesTravessia.desenhar(self, c + Vector2(-20, 0), 22.0, efeitos[0], cor)
		IconesTravessia.desenhar(self, c + Vector2(24, 4), 16.0, efeitos[1], Color(Tema.TEXTO, 0.9))
	elif not efeitos.is_empty():
		IconesTravessia.desenhar(self, c, 24.0, efeitos[0], cor)
	# Nome em até duas linhas, com reticências.
	var linhas := _duas_linhas(p.nome, 15, r.size.x - 14.0)
	for i: int in linhas.size():
		_texto(r.position + Vector2(r.size.x * 0.5, 108 + i * 19), linhas[i], 15,
				Tema.OURO_CLARO if escolhida else Color(Tema.TEXTO, 0.88))
	var lugar := equipados.find(p.id)
	if lugar >= 0:
		var m := r.position + Vector2(16, 20)
		draw_circle(m, 12.0, Tema.OURO if lugar == ativo else Color(Tema.TEXTO_SUAVE, 0.9))
		_texto(m + Vector2(0, 1), "%d" % (lugar + 1), 14, Tema.CARVAO)


## Quebra `s` em até 2 linhas que caibam em `largura`; a segunda termina em "…" se sobrar.
func _duas_linhas(s: String, tamanho: int, largura: float) -> PackedStringArray:
	if _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x <= largura:
		return PackedStringArray([s])
	var palavras := s.split(" ")
	var primeira := ""
	var resto := 0
	for i: int in palavras.size():
		var tentativa := palavras[i] if primeira == "" else primeira + " " + palavras[i]
		if _fonte.get_string_size(tentativa, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura and primeira != "":
			break
		primeira = tentativa
		resto = i + 1
	var segunda := " ".join(palavras.slice(resto))
	if segunda == "":
		return PackedStringArray([Tema.reticencias(_fonte, primeira, tamanho, largura)])
	return PackedStringArray([Tema.reticencias(_fonte, primeira, tamanho, largura),
			Tema.reticencias(_fonte, segunda, tamanho, largura)])


func _ativo_no_uso(i: int) -> bool:
	if ativo < 0 or ativo >= equipados.size():
		return false
	for k: int in ecos_do_uso(i):
		if opcoes[k].id == equipados[ativo]:
			return true
	return false


func _cor_do_uso(efeito: StringName) -> Color:
	match efeito:
		&"incendiar":
			return Ecos.CORES.get(&"brasa", Tema.OURO)
		&"encharcar":
			return Ecos.CORES.get(&"mare", Tema.TEXTO)
		&"quebrar", &"erguer":
			return Ecos.CORES.get(&"pedra", Tema.TEXTO)
	return Color(Tema.TEXTO, 0.92)


func _texto(c: Vector2, t: String, tamanho: int, cor: Color, largura := -1.0) -> void:
	if largura > 0.0:
		t = Tema.reticencias(_fonte, t, tamanho, largura)
	var w := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	draw_string(_fonte, Vector2(c.x - w * 0.5, c.y + tamanho * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)
