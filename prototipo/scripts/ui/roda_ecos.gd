class_name RodaEcos
extends Control
## Roda de ecos (playtest de 2026-12-12: "trocar o eco no jogo mesmo, com LB/RB, sem tela de menu"). Abre ao segurar
## Eco ou Trocar eco: o jogo fica em câmera lenta e as habilidades registradas que servem de eco aparecem em círculo.
## Aponta-se com o analógico ou com o mouse e solta-se o botão para equipar a apontada (Ecos.escolher). ui_cancel
## fecha sem trocar; ui_accept confirma (para quem já soltou o botão).

## Fechou: `id` escolhido, ou &"" se cancelou ou não apontou nada.
signal fechada(id: StringName)

## Distância (px) do mouse acumulado ou fração do analógico para contar como apontar.
const LIMIAR_MOUSE := 36.0
const LIMIAR_ANALOGICO := 0.5
const RAIO_RODA := 230.0
const RAIO_ITEM := 46.0

## Habilidades oferecidas, na ordem da roda (a partir do topo, sentido horário).
var opcoes: Array[PoderDados] = []
## Ids equipados (para o número do lugar).
var equipados: Array[StringName] = []
## Lugar do eco ativo (o que sai se a escolhida não estiver equipada e os ecos estiverem cheios).
var ativo := 0
var max_ecos := 3
## Índice apontado em `opcoes` (-1 = nenhum).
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


## Monta a roda a partir dos ecos do explorador.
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
	var i := 0
	for p: PoderDados in r.opcoes:
		if r.equipados.find(p.id) == r.ativo:
			r.destaque = i
		i += 1
	return r


## Índice da opção na direção `dir` (tela: y para baixo), com `n` opções a partir do topo, no sentido horário.
static func indice_na_direcao(dir: Vector2, n: int) -> int:
	if n <= 0 or dir.length() < 0.001:
		return -1
	var ang := fposmod(atan2(dir.y, dir.x) + PI * 0.5, TAU)
	return int(round(ang / (TAU / n))) % n


## Aponta na direção dada (analógico ou mouse).
func apontar(dir: Vector2) -> void:
	var i := indice_na_direcao(dir, opcoes.size())
	if i >= 0 and i != destaque:
		destaque = i
		queue_redraw()


## Id apontado (&"" se nenhum).
func id_destacado() -> StringName:
	if destaque < 0 or destaque >= opcoes.size():
		return &""
	return opcoes[destaque].id


## Fecha equipando a apontada.
func confirmar() -> void:
	_fechar(id_destacado())


## Fecha sem trocar.
func cancelar() -> void:
	_fechar(&"")


## O que acontece se escolher a apontada (texto do centro).
func texto_efeito() -> String:
	var id := id_destacado()
	if id == &"":
		return "Aponte um eco"
	var lugar := equipados.find(id)
	if lugar >= 0:
		return "Equipado (lugar %d)" % (lugar + 1) if lugar != ativo else "É o eco ativo"
	if equipados.size() < max_ecos:
		return "Entra no lugar vago"
	var sai: PoderDados = Dados.poder(equipados[clampi(ativo, 0, equipados.size() - 1)])
	return "Entra no lugar de %s" % (sai.nome if sai != null else "o ativo")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fonte = Tema.fonte("texto_negrito")
	_escala_antes = Engine.time_scale
	Engine.time_scale = escala_tempo
	# A dica de baixo diz "analógico" ou "mouse": redesenha quando o jogador troca de dispositivo.
	Entrada.dispositivo_mudou.connect(func(_t: StringName) -> void: queue_redraw())


func _exit_tree() -> void:
	Engine.time_scale = _escala_antes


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
		_mouse = (_mouse + (event as InputEventMouseMotion).relative).limit_length(RAIO_RODA)
		if _mouse.length() >= LIMIAR_MOUSE:
			apontar(_mouse)
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pausa"):
		get_viewport().set_input_as_handled()
		cancelar()
	elif event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		confirmar()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		confirmar()


func _fechar(id: StringName) -> void:
	if _fechou:
		return
	_fechou = true
	Engine.time_scale = _escala_antes
	fechada.emit(id)


func _draw() -> void:
	var centro := size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	draw_circle(centro, RAIO_RODA + RAIO_ITEM + 18.0, Color(Tema.CARVAO, 0.78))
	draw_arc(centro, RAIO_RODA + RAIO_ITEM + 18.0, 0.0, TAU, 96, Color(Tema.OURO, 0.5), 2.0, true)
	_texto(centro + Vector2(0, -RAIO_RODA - RAIO_ITEM - 40.0), "ECOS", 30, Tema.OURO)
	if opcoes.is_empty():
		_texto(centro, "Nenhum eco ainda: escaneie uma criatura", 22, Tema.TEXTO)
		return
	var n := opcoes.size()
	for i: int in n:
		var ang := -PI * 0.5 + TAU * i / n
		var c := centro + Vector2(cos(ang), sin(ang)) * RAIO_RODA
		var p := opcoes[i]
		var cor: Color = Ecos.CORES.get(StringName(p.elemento_principal()), Tema.TEXTO_SUAVE)
		var r := RAIO_ITEM * (1.18 if i == destaque else 1.0)
		draw_circle(c, r, Color(Tema.CARVAO, 0.95))
		draw_arc(c, r, 0.0, TAU, 40, Tema.OURO if i == destaque else Color(cor, 0.7), 4.0 if i == destaque else 2.5,
				true)
		var efeitos := RegrasTravessia.efeitos_do_poder(p)
		if efeitos.size() > 1:
			# Os dois usos: o de terreno em cima, o de movimento menor embaixo (o salto não fica escondido).
			IconesTravessia.desenhar(self, c + Vector2(0, -r * 0.18), r * 0.45, efeitos[0], cor)
			IconesTravessia.desenhar(self, c + Vector2(0, r * 0.45), r * 0.28, efeitos[1], Color(Tema.TEXTO, 0.9))
		else:
			IconesTravessia.desenhar(self, c, r * 0.55, efeitos[0] if not efeitos.is_empty() else &"", cor)
		# Recarga (uma só para todos os ecos): um arco escuro que encolhe em volta de cada um.
		var f: float = ecos.recarga_fracao() if is_instance_valid(ecos) else 1.0
		if f < 1.0:
			draw_arc(c, r - 3.0, -PI * 0.5 + TAU * f, PI * 1.5, 40, Color(0, 0, 0, 0.65), 6.0, true)
		var lugar := equipados.find(p.id)
		if lugar >= 0:
			var m := c + Vector2(-r * 0.75, -r * 0.75)
			draw_circle(m, 14.0, Tema.OURO if lugar == ativo else Color(Tema.TEXTO_SUAVE, 0.9))
			_texto(m + Vector2(0, 1), "%d" % (lugar + 1), 16, Tema.CARVAO)
		_texto(c + Vector2(0, r + 20.0), p.nome, 16 if i != destaque else 18,
				Tema.OURO_CLARO if i == destaque else Color(Tema.TEXTO, 0.85))
	var id := id_destacado()
	if id != &"":
		var p := Dados.poder(id)
		_texto(centro + Vector2(0, -22), p.nome, 26, Tema.OURO_CLARO)
		var usos: PackedStringArray = []
		for e: StringName in RegrasTravessia.efeitos_do_poder(p):
			usos.append(RegrasTravessia.NOMES.get(e, String(e)))
		_texto(centro + Vector2(0, 8), " · ".join(usos), 19, Tema.TEXTO)
	_texto(centro + Vector2(0, 40), texto_efeito(), 17, Tema.TEXTO_SUAVE)
	var d := Entrada.dispositivo
	var dica := "Aponte com o %s e solte para equipar  ·  %s cancela" % [
			"analógico" if d == Entrada.CONTROLE else "mouse", NomesBotoes.nome(&"voltar", d)]
	_texto(centro + Vector2(0, RAIO_RODA + RAIO_ITEM + 52.0), dica, 18, Color(Tema.TEXTO, 0.8))


func _texto(c: Vector2, t: String, tamanho: int, cor: Color) -> void:
	var largura := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	draw_string(_fonte, Vector2(c.x - largura * 0.5, c.y + tamanho * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho,
			cor)
