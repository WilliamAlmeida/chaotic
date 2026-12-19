class_name Hud
extends CanvasLayer
## HUD da luta (cena hud.tscn), direção A + C (design/ux/hud-luta-conceitos.md; conceitos em
## docs/gui-conceito/hud-luta/AC*.jpg): no topo os painéis dos lutadores (Vida fina, retrato no losango) e o tempo num
## octógono com a rodada e os pontos; a Vida do oponente também flutua sobre ele; embaixo a mão de 3 cartas em pé
## (CartaMao: fantasmas até ficarem prontas), os medalhões das inatas (ChipAssinatura), do equipamento e da esquiva, e o
## deck com a próxima carta; banners em faixa de vidro; Vida baixa acende a vinheta vermelha. Painel e ritmo do Cântico
## (Vertical Slice), combo e resultado. Base de 1920x1080. Os ornamentos vetoriais são Controls desenhados aqui.

signal revanche
signal menu

const LETRAS_CANTICO := {"mover_frente": "W", "mover_esq": "A", "mover_tras": "S", "mover_dir": "D"}
## Rótulo das assinaturas e da esquiva por dispositivo (ADR-0006: os ícones seguem Entrada.dispositivo_mudou).
const TECLAS_ASSINATURA := {&"teclado_mouse": ["E", "F"], &"controle": ["LT", "L3"]}
## Rótulo das 3 cartas da mão por dispositivo (cartas-e-mao.md regra 2).
const TECLAS_MAO := {&"teclado_mouse": ["1", "2", "3"], &"controle": ["LB", "Y", "RB"]}
const TECLA_ESQUIVA := {&"teclado_mouse": "Botão direito", &"controle": "B"}
## Rótulo do ativo do equipamento por dispositivo (equipamento-multiuso.md regra 2).
const TECLA_EQUIPAMENTO := {&"teclado_mouse": "G", &"controle": "RT"}
## Medidas do chip do equipamento (base, como o ChipAssinatura: 300 x 64 px).
const BASE_EQUIPAMENTO := Vector2(300, 64)
## Quanto tempo o nome do golpe usado fica na tela (s).
const DURACAO_GOLPE_USADO := 1.1
## Quanto tempo as dicas de controle ficam na tela no começo do 1º round (s); depois só com F1.
const DURACAO_DICAS_INICIO := 8.0

var jogador: Lutador
var inimigo: Lutador
var local: LocalDados
var tempo_restante := 0.0

var _banner_t := 0.0
var _combo_mostrado := 0
var _combo_t := 0.0
## Relógio dos brilhos pulsantes.
var _t := 0.0
## Batida do coração com Energia baixa (0 a 1; JuiceLuta escreve). -1 = sem coração: o aviso pulsa num seno.
var batida_perigo := -1.0
## Último estado desenhado de cada ornamento (Control -> chave): só redesenha quando muda.
var _desenhado: Dictionary = {}
var _golpe_t := 0.0
## Carta de cada espaço no quadro anterior (detecta a carta que chegou e a que foi usada).
var _carta_anterior: Array[PoderDados] = [null, null, null]
## As dicas do começo da luta já foram mostradas.
var _dicas_mostradas := false
## Placar desenhado no relógio: vitórias de cada lado, rodada atual e rodadas para vencer.
var _placar := [0, 0, 1, 2]
## Ações do Input Map das cartas e das inatas (glifos).
const ACOES_MAO: Array[StringName] = [&"rede_carta_1", &"rede_carta_2", &"rede_carta_3"]
const ACOES_ASSINATURA: Array[StringName] = [&"rede_assinatura_1", &"rede_assinatura_2"]
var _glifo_equipamento: GlifoBotao
var _glifo_esquiva: GlifoBotao

@onready var _cartas: Array[CartaMao] = [%Carta1, %Carta2, %Carta3]
@onready var _banner: Label = %Banner
@onready var _ajuda: Label = %Ajuda
@onready var _resultado: Control = %Resultado
@onready var _resultado_titulo: Label = %TituloResultado
@onready var _resultado_sub: Label = %SubtituloResultado
@onready var _golpe_usado: Label = %GolpeUsado
@onready var _assinaturas: Array[ChipAssinatura] = [%Assinatura1, %Assinatura2]


## Título acima do relógio ("TREINO" na Sala de Treino).
var titulo_relogio := "DUELO"
## Sala de Treino: sem tempo de round (o relógio mostra --:--).
var sem_tempo := false


func _ready() -> void:
	%Relogio.draw.connect(_desenhar_relogio.bind(%Relogio))
	%PainelCantico.draw.connect(_desenhar_painel_cantico.bind(%PainelCantico))
	%Ritmo.draw.connect(_desenhar_ritmo.bind(%Ritmo))
	%Status.draw.connect(_desenhar_status.bind(%Status))
	%Combo.draw.connect(_desenhar_combo.bind(%Combo))
	%Equipamento.draw.connect(_desenhar_equipamento.bind(%Equipamento))
	%Esquiva.draw.connect(_desenhar_esquiva.bind(%Esquiva))
	# A Vida do oponente fica só no topo (a faixa sobre ele no mundo era redundante).
	%VidaMundo.visible = false
	%Perigo.draw.connect(_desenhar_perigo.bind(%Perigo))
	%Degrade.draw.connect(_desenhar_degrade.bind(%Degrade))
	%DegradeTopo.draw.connect(_desenhar_degrade_topo.bind(%DegradeTopo))
	%FundoBanner.draw.connect(_desenhar_fundo_banner.bind(%FundoBanner))
	for i in _cartas.size():
		_cartas[i].acao = ACOES_MAO[i]
	for i in _assinaturas.size():
		_assinaturas[i].acao = ACOES_ASSINATURA[i]
	_glifo_equipamento = GlifoBotao.criar(&"rede_usar_equipamento", 24.0)
	%Equipamento.add_child(_glifo_equipamento)
	_glifo_esquiva = GlifoBotao.criar(&"rede_esquivar", 26.0)
	%Esquiva.add_child(_glifo_esquiva)
	(%Placar as Label).visible = false
	Entrada.dispositivo_mudou.connect(_on_dispositivo_mudou)
	_aplicar_teclas()
	_golpe_usado.modulate.a = 0.0
	%Revanche.pressed.connect(revanche.emit)
	%Menu.pressed.connect(menu.emit)
	_banner.modulate.a = 0.0
	_ajuda.visible = false
	# Sem dicas de controle na tela da luta: o guia aparece uma vez na primeira luta e fica na Pausa.
	(%DicasControle as Control).visible = false
	(%DicasControle as Control).set_process_input(false)
	($Raiz/DicaControles as Control).visible = false
	_resultado.visible = false


func configurar(j: Lutador, i: Lutador, loc: LocalDados) -> void:
	jogador = j
	inimigo = i
	local = loc
	%PainelJogador.configurar(j)
	%PainelInimigo.configurar(i)
	var cantico := CartaVisual.cantico_habilitado()
	for carta in _cartas:
		carta.dono = jogador
		carta.alvo = inimigo
		carta.cantico = cantico
		carta.atualizar(null, LeituraCarta.Estado.VAZIA)
	for n in _assinaturas.size():
		_assinaturas[n].visible = n < jogador.assinaturas.size()
		_assinaturas[n].dono = jogador
		_assinaturas[n].alvo = inimigo
		_assinaturas[n].cantico = cantico
	_carta_anterior = [null, null, null]
	jogador.poder_usado.connect(_on_poder_usado)
	%Equipamento.visible = jogador.uso_equipamento != null and jogador.uso_equipamento.tem_ativo()


func banner(texto: String, duracao := 2.0) -> void:
	_banner.text = texto
	_banner_t = duracao
	_banner.modulate.a = 1.0


## Placar de rounds (●○ por lutador) e o número do round, junto ao cronômetro (hud-luta.md regras 9 e 16).
## A Batalha chama no começo da luta e a cada fim de round (sem polling).
func atualizar_placar(vitorias_a: int, vitorias_b: int, numero_round: int, para_vencer: int) -> void:
	(%Placar as Label).text = "%s   RODADA %d   %s" % [
		_bolinhas(vitorias_a, para_vencer), numero_round, _bolinhas(vitorias_b, para_vencer)]
	_placar = [vitorias_a, vitorias_b, numero_round, para_vencer]
	_desenhado.erase(%Relogio)


func _bolinhas(vitorias: int, total: int) -> String:
	var v := clampi(vitorias, 0, total)
	return "●".repeat(v) + "○".repeat(total - v)


func mostrar_resultado(vitoria: bool, detalhes: Dictionary) -> void:
	_resultado_titulo.text = "VITÓRIA!" if vitoria else "DERROTA"
	_resultado_titulo.add_theme_color_override("font_color", Tema.OURO_CLARO if vitoria else Color("#ff6b5a"))
	var motivo := "Tempo esgotado: vence quem tiver mais Vida (%)." if detalhes.get("motivo") == "tempo" else ""
	_resultado_sub.text = "%s\nDuração: %ds\n\n[R] Lutar de novo    [M] Voltar ao loadout" % [motivo, int(detalhes.get("tempo", 0))]
	_resultado.visible = true


# ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if jogador == null or inimigo == null:
		return
	_t += delta
	_atualizar_mao()
	_atualizar_ornamentos()
	_atualizar_assinaturas(delta)
	if _golpe_t > 0.0:
		_golpe_t -= delta
		_golpe_usado.modulate.a = clampf(_golpe_t / 0.3, 0.0, 1.0)
	if _banner_t > 0.0:
		_banner_t -= delta
		_banner.modulate.a = clampf(_banner_t / 0.35, 0.0, 1.0)
	if jogador.combo >= 2:
		_combo_mostrado = jogador.combo
		_combo_t = 1.2
	else:
		_combo_t = maxf(0.0, _combo_t - delta)


## Redesenha cada ornamento quando o que ele mostra muda, ou sempre enquanto anima.
func _atualizar_ornamentos() -> void:
	var cantico := jogador.cantico
	# A4: sem Cântico no MVP; os painéis só aparecem com cantico_habilitado (Vertical Slice).
	var com_cantico: bool = jogador.ajustes != null and jogador.ajustes.cantico_habilitado
	%PainelCantico.visible = com_cantico
	%Ritmo.visible = com_cantico
	var cantando := jogador.cantando()
	_redesenhar(%Relogio, [ceili(tempo_restante), _placar])
	_redesenhar(%Esquiva, [snappedf(jogador.esquiva_recarga, 0.1), jogador.atordoado()], jogador.esquiva_recarga <= 0.0)
	var perigo: bool = jogador.vivo() and jogador.energia / jogador.energia_max < 0.3
	_redesenhar(%Perigo, perigo, perigo)
	_redesenhar(%FundoBanner, snappedf(_banner.modulate.a, 0.05))
	var fora_da_luta: bool = not jogador.controles_ativos and _banner_t > 0.0
	for c: Control in [_cartas[0], _cartas[1], _cartas[2], _assinaturas[0], _assinaturas[1], %Equipamento, %Esquiva]:
		c.self_modulate.a = move_toward(c.self_modulate.a, 0.4 if fora_da_luta else 1.0, 0.05)
	_redesenhar(%PainelCantico, cantico.cargas, cantico.cargas > 0)
	_redesenhar(%Ritmo, [cantando, cantico.cargas, cantico.progresso], cantando)
	var esquiva := snappedf(jogador.esquiva_recarga, 0.1)
	_redesenhar(%Status, [jogador.mao.compra.size(), jogador.mao.descarte.size(), esquiva])
	_redesenhar(%Combo, [_combo_t > 0.0, _combo_mostrado], _combo_t > 0.0)
	var uso := jogador.uso_equipamento
	if uso != null and uso.tem_ativo():
		var bloqueado := jogador.atordoado() or jogador.cantando()
		_redesenhar(%Equipamento, [uso.pronto(), bloqueado, snappedf(uso.recarga, 0.1)], uso.pronto() and not bloqueado)
	if _glifo_equipamento != null:
		_glifo_equipamento.position = ChipAssinatura.posicao_glifo(%Equipamento.size, _glifo_equipamento.size)
		_glifo_esquiva.position = ChipAssinatura.posicao_glifo(%Esquiva.size, _glifo_esquiva.size)


## As 3 cartas da mão: a carta (ou a que volta ao espaço), o estado, a recarga e os pulsos de chegada e uso.
## Só lê a mão (MaoCartas); as regras não mudam aqui.
func _atualizar_mao() -> void:
	var mao := jogador.mao
	var bloqueado := jogador.atordoado() or jogador.cantando()
	var motivo := "CANTANDO" if jogador.cantando() else "ATORDOADO"
	var voltam := LeituraCarta.cartas_que_voltam(mao)
	for i in _cartas.size():
		var carta := _cartas[i]
		var atk := mao.slots[i]
		var estado := LeituraCarta.estado_espaco(mao, i, bloqueado)
		var mostrada := atk if atk != null else voltam[i]
		carta.atualizar(mostrada, estado, LeituraCarta.restante(mao, i), mao.progresso_recarga(i), motivo)
		if atk != _carta_anterior[i]:
			if atk != null:
				# Carta nova na mão: pulso de "pronta".
				carta.pulsar()
			elif _carta_anterior[i] != null:
				carta.marcar_usada()
			_carta_anterior[i] = atk


## Chips das assinaturas: recarga, bloqueio e o brilho quando ficam prontas (o chip cuida do brilho).
func _atualizar_assinaturas(_delta: float) -> void:
	var bloqueada := jogador.atordoado() or jogador.cantando()
	for i in mini(_assinaturas.size(), jogador.assinaturas.size()):
		_assinaturas[i].atualizar(jogador.assinaturas[i], jogador.assinatura_pronta(i), bloqueada,
			jogador.recarga_assinatura[i], jogador.progresso_assinatura(i))


## Nome do golpe (carta ou assinatura) que o jogador acabou de usar, sobre a mão.
func _on_poder_usado(poder: PoderDados, assinatura: bool) -> void:
	_golpe_usado.text = poder.nome.to_upper() if assinatura else poder.nome
	var el := poder.elemento_principal()
	_golpe_usado.add_theme_color_override(&"font_color", Regras.cor_elemento(el).lightened(0.35) if el != "" else Tema.TEXTO)
	_golpe_usado.modulate.a = 1.0
	_golpe_t = DURACAO_GOLPE_USADO
	_golpe_usado.pivot_offset = _golpe_usado.size / 2.0
	_golpe_usado.scale = Vector2(1.35, 1.35)
	var tw := create_tween()
	tw.tween_property(_golpe_usado, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_dispositivo_mudou(_tipo: StringName) -> void:
	_desenhado.clear()
	_aplicar_teclas()


## Rótulos de tecla das cartas e das assinaturas conforme o dispositivo (ADR-0006).
func _aplicar_teclas() -> void:
	var teclas_mao: Array = TECLAS_MAO.get(Entrada.dispositivo, TECLAS_MAO[&"teclado_mouse"])
	for i in _cartas.size():
		_cartas[i].tecla = str(teclas_mao[i])
		_cartas[i].queue_redraw()
	var teclas: Array = TECLAS_ASSINATURA.get(Entrada.dispositivo, TECLAS_ASSINATURA[&"teclado_mouse"])
	for i in _assinaturas.size():
		_assinaturas[i].tecla = str(teclas[i])
		_assinaturas[i].queue_redraw()


func _redesenhar(controle: Control, chave: Variant, animado := false) -> void:
	if animado or _desenhado.get(controle) != chave:
		_desenhado[controle] = chave
		controle.queue_redraw()


## Tempo (direção A): "RODADA N" pequeno com linhas que somem, octógono de vidro com o tempo e os pontos de rodada
## de cada lado (ouro: jogador; vermelho: oponente). Treino: o título no lugar da rodada e --:--.
func _desenhar_relogio(ci: Control) -> void:
	var cx := ci.size.x / 2.0
	var c := Vector2(cx, 76)
	var titulo: String = titulo_relogio if sem_tempo else "RODADA %d" % int(_placar[2])
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(0, 30), titulo, 18, Tema.OURO, ci.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	for lado: float in [-1.0, 1.0]:
		for k: int in 8:
			var a0 := float(k) / 8.0
			ci.draw_line(Vector2(cx + lado * (62.0 + 46.0 * a0), 24.0), Vector2(cx + lado * (62.0 + 46.0 * (a0 + 0.125)), 24.0),
					Color(Tema.OURO, 0.7 * (1.0 - a0)), 1.5, true)
	var placa := ArteHud.kit("octogono_relogio")
	if placa != null:
		var w := 240.0
		var h := w * float(placa.get_height()) / float(placa.get_width())
		ci.draw_texture_rect(placa, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), false)
	else:
		var pts := PackedVector2Array()
		for p in Icones.octogono(Vector2.ZERO, 1.0):
			pts.append(c + Vector2(p.x * 82, p.y * 40))
		ci.draw_colored_polygon(pts, Color(ConstrutorTema.AZUL_NOITE, 0.88))
		ci.draw_polyline(Icones.fechar(pts), Tema.OURO, 2.5, true)
	var restante := maxi(0, ceili(tempo_restante))
	var cor := Tema.TEXTO if restante > 30 else Color("#ff8a6b")
	var relogio: String = "--:--" if sem_tempo else "%02d:%02d" % [restante / 60, restante % 60]
	if sem_tempo:
		cor = Tema.TEXTO
	Tema.texto(ci, Tema.fonte("numero"), Vector2(0, c.y + 18), relogio, 46, cor, ci.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	if sem_tempo:
		return
	var total: int = maxi(1, int(_placar[3]))
	var y := 140.0
	for lado: int in 2:
		var vitorias: int = int(_placar[lado])
		for i in total:
			var dx: float = (22.0 + i * 30.0) * (-1.0 if lado == 0 else 1.0)
			var p := Vector2(cx + dx, y)
			var cheio := i < vitorias
			var cor_ponto: Color = Tema.OURO if lado == 0 else ConstrutorTema.ALERTA
			ci.draw_circle(p, 11.0, Color(ConstrutorTema.CONTORNO, 0.8))
			ci.draw_arc(p, 10.0, 0.0, TAU, 24, Color(Tema.OURO, 0.8), 2.0, true)
			if cheio:
				ci.draw_circle(p, 7.5, cor_ponto)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(cx, y - 4), Vector2(cx + 4, y), Vector2(cx, y + 4), Vector2(cx - 4, y)]),
			Color(Tema.OURO, 0.8))


func _painel(ci: Control, cor_borda: Color) -> void:
	var w := ci.size.x
	var h := ci.size.y
	var pts := PackedVector2Array([Vector2(18, 0), Vector2(w, 0), Vector2(w, h - 18), Vector2(w - 18, h), Vector2(0, h), Vector2(0, 18)])
	ci.draw_colored_polygon(pts, Color(Tema.CARVAO, 0.86))
	ci.draw_polyline(Icones.fechar(pts), cor_borda, 2.5, true)
	var interno := PackedVector2Array()
	for p in pts:
		interno.append(p + (Vector2(w, h) / 2.0 - p).normalized() * 6.0)
	ci.draw_polyline(Icones.fechar(interno), Color(cor_borda, 0.3), 1.0, true)


func _cor_cantico() -> Color:
	var dados := jogador.cantico.dados if jogador else null
	return dados.cor() if dados else Color("#7f6bff")


func _desenhar_painel_cantico(ci: Control) -> void:
	if jogador == null:
		return
	var cantico := jogador.cantico
	var cor := _cor_cantico()
	_painel(ci, cor)
	Icones.simbolo_cantico(ci, Vector2(44, 44), 26, cor, "nota", 0.3)
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(84, 40), "CÂNTICO", 28, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 4)
	var nome_cantico := cantico.dados.nome if cantico.dados else "—"
	Tema.texto(ci, Tema.fonte("texto"), Vector2(86, 64), "%s   [Q]" % nome_cantico, 15, Tema.TEXTO_SUAVE, 330, HORIZONTAL_ALIGNMENT_LEFT, 3)
	var total := maxi(cantico.cargas_max, 1)
	for i in maxi(total, 4):
		var c := Vector2(62 + i * 86, 120)
		var cheia := i < cantico.cargas
		if i >= total:
			Icones.simbolo_cantico(ci, c, 34, Color(0.3, 0.32, 0.38), "", 0.0, false)
		else:
			var brilho := 0.35 + 0.2 * sin(_t * 3.0 + i) if cheia else 0.0
			Icones.simbolo_cantico(ci, c, 34, cor, "nota" if cheia else "", brilho, cheia)


func _desenhar_ritmo(ci: Control) -> void:
	if jogador == null:
		return
	var cantico := jogador.cantico
	var cantando := jogador.cantando()
	var cor := _cor_cantico()
	_painel(ci, cor if cantando else Color(Tema.MEDIO, 0.9))
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(24, 38), "RITMO DO CÂNTICO", 24, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 4)
	var sequencia: Array = cantico.sequencia if cantando else Cantico.TECLAS
	var subtitulo := "Execute a sequência:" if cantando else "Aperte [Q] para cantar (%d cargas)" % cantico.cargas
	Tema.texto(ci, Tema.fonte("texto"), Vector2(26, 62), subtitulo, 15, Tema.TEXTO_SUAVE, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
	for i in sequencia.size():
		var r := Rect2(26 + i * 76, 78, 64, 60)
		var fundo := Color(Tema.PAINEL, 0.9)
		var borda := Color(Tema.MEDIO, 0.9)
		var cor_letra := Tema.TEXTO_SUAVE
		var brilho := Color(0, 0, 0, 0)
		var tamanho_brilho := 0
		if cantando:
			cor_letra = Tema.TEXTO
			borda = Color(cor, 0.9)
			if i < cantico.progresso:
				fundo = Color("#1f6b38")
				borda = Color("#5dff8a")
			elif i == cantico.progresso:
				borda = Tema.OURO_CLARO
				brilho = Color(Tema.OURO, 0.6)
				tamanho_brilho = 10
				cor_letra = Tema.OURO_CLARO
		ci.draw_style_box(Tema.caixa(fundo, borda, 3, 8, brilho, tamanho_brilho), r)
		Tema.texto(ci, Tema.fonte("titulo"), Vector2(r.position.x, r.position.y + 44), str(LETRAS_CANTICO.get(sequencia[i], "?")), 36, cor_letra, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	Icones.simbolo_cantico(ci, Vector2(ci.size.x - 52, 98), 38, cor, "nota", 0.5 if cantando else 0.0, cantico.cargas > 0)
	if cantando:
		var fracao := clampf(1.0 - cantico.t / cantico.limite, 0.0, 1.0)
		ci.draw_rect(Rect2(26, 148, 300, 8), Color(0, 0, 0, 0.6))
		ci.draw_rect(Rect2(26, 148, 300 * fracao, 8), cor.lightened(0.3))


## Ativo do equipamento como medalhão (direção A): ícone do equipamento, anel da recarga, ciano quando pronto; o
## glifo (RT / G) fica embaixo (GlifoBotao).
func _desenhar_equipamento(ci: Control) -> void:
	var uso := jogador.uso_equipamento if jogador != null else null
	if uso == null or not uso.tem_ativo():
		return
	var eq := uso.dados()
	var pronto := uso.pronto()
	var bloqueado := jogador.atordoado() or jogador.cantando()
	var c := ci.size * 0.5
	var r := minf(ci.size.x, ci.size.y) * 0.5 - 6.0
	ChipAssinatura.medalhao(ci, c, r, eq.cor, pronto, bloqueado, uso.progresso(), uso.recarga, 1.0, _t)
	var icone := ArteHud.equipamento(eq.id)
	if icone != null:
		ci.draw_texture_rect(icone, Rect2(c - Vector2(r, r) * 0.62, Vector2(r, r) * 1.24), false,
				Color.WHITE if pronto else Color(0.5, 0.52, 0.58))
		if not pronto:
			Tema.texto(ci, Tema.fonte("numero"), Vector2(c.x - 40.0, c.y + 34.0), LeituraCarta.segundos(uso.recarga) + "s", 20,
					DesenhoPoder.COR_RECARGA, 80.0, HORIZONTAL_ALIGNMENT_CENTER, 4)
		return
	var cor_icone: Color = eq.cor.lightened(0.3) if pronto else Color(eq.cor, 0.5)
	match eq.modelo:
		"escudo":
			Icones.escudo_icone(ci, c, r * 0.42, cor_icone)
		"amuleto":
			Icones.amuleto(ci, c, r * 0.42, cor_icone)
		_:
			Icones.espada(ci, c, r * 0.45, cor_icone)
	if not pronto:
		Tema.texto(ci, Tema.fonte("numero"), Vector2(c.x - 40.0, c.y + 34.0), LeituraCarta.segundos(uso.recarga) + "s", 20,
				DesenhoPoder.COR_RECARGA, 80.0, HORIZONTAL_ALIGNMENT_CENTER, 4)


## Esquiva como medalhão: setas de avanço, anel da recarga (recarga_esquiva do lutador), ciano quando pronta.
func _desenhar_esquiva(ci: Control) -> void:
	if jogador == null:
		return
	var c := ci.size * 0.5
	var r := minf(ci.size.x, ci.size.y) * 0.5 - 6.0
	var total: float = maxf(0.01, jogador.recarga_esquiva())
	var pronta: bool = jogador.esquiva_recarga <= 0.0
	var progresso: float = 1.0 - jogador.esquiva_recarga / total
	ChipAssinatura.medalhao(ci, c, r, ConstrutorTema.CIANO, pronta, jogador.atordoado(), progresso, jogador.esquiva_recarga, 1.0, _t)
	var cor: Color = Color(Tema.TEXTO, 0.95) if pronta else Color(Tema.TEXTO, 0.4)
	for k: int in 2:
		var x: float = c.x - r * 0.28 + k * r * 0.3
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y - r * 0.28), Vector2(x + r * 0.22, c.y), Vector2(x, c.y + r * 0.28)]),
				cor, 4.0, true)
	ci.draw_line(Vector2(c.x - r * 0.55, c.y), Vector2(c.x - r * 0.32, c.y), Color(cor, cor.a * 0.6), 3.0, true)


## Deck no canto inferior esquerdo (direção A): pilha de versos de carta com quantas faltam comprar num selo
## dourado, e a próxima carta (a do topo da compra) espiando da pilha, levemente girada; sem ela (a compra vai ser
## embaralhada), um verso com "?".
func _desenhar_status(ci: Control) -> void:
	if jogador == null:
		return
	var mao := jogador.mao
	var verso := ArteHud.kit("verso_carta")
	var moldura := ArteHud.kit("moldura_carta")
	var tam := Vector2(78.0, 120.0)
	var base := Vector2(10.0, ci.size.y - tam.y - 6.0)
	# Próxima carta, atrás e à direita da pilha, girada.
	var proxima: PoderDados = mao.compra.back() if not mao.compra.is_empty() else null
	var c_prox := base + Vector2(tam.x * 1.05, tam.y * 0.5 - 6.0)
	ci.draw_set_transform(c_prox, 0.18, Vector2.ONE)
	var rp := Rect2(-tam * 0.5, tam)
	var arte := ArteHud.poder(proxima)
	if arte != null and moldura != null:
		ci.draw_rect(rp.grow(-4.0), Color(ConstrutorTema.AZUL_NOITE, 1.0))
		ci.draw_texture_rect(arte, Rect2(rp.position + tam * Vector2(0.05, 0.045), tam * Vector2(0.9, 0.69)), false)
		ci.draw_texture_rect(moldura, rp, false)
	elif verso != null:
		ci.draw_texture_rect(verso, rp, false)
		Tema.texto(ci, Tema.fonte("titulo"), Vector2(rp.position.x, 12.0), "?", 34, Tema.OURO_CLARO, tam.x,
				HORIZONTAL_ALIGNMENT_CENTER, 5)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Pilha de versos.
	var n: int = clampi(mao.compra.size(), 1, 3)
	for k: int in n:
		var r := Rect2(base + Vector2(-k * 4.0, -k * 4.0), tam)
		if verso != null:
			ci.draw_texture_rect(verso, r, false)
		else:
			ci.draw_style_box(ConstrutorTema.caixa(Color(ConstrutorTema.AZUL_NOITE, 0.95), Tema.OURO, 2, 6), r)
	# Selo com a quantidade.
	var c := base + Vector2(tam.x - 6.0, tam.y - 8.0)
	ci.draw_circle(c, 21.0, Color(ConstrutorTema.CONTORNO, 0.9))
	ci.draw_circle(c, 18.0, Color(ConstrutorTema.AZUL_NOITE, 1.0))
	ci.draw_arc(c, 18.0, 0.0, TAU, 32, Tema.OURO, 2.5, true)
	Tema.texto(ci, Tema.fonte("numero"), Vector2(c.x - 20.0, c.y + 9.0), str(mao.compra.size()), 26, Tema.TEXTO, 40.0,
			HORIZONTAL_ALIGNMENT_CENTER, 4)


## Vida do oponente flutuando sobre ele (direção C): faixa de vidro com o nome, a Vida fina e o valor, presa por uma
## linha com um losango. Some com o oponente escondido, atrás da câmera ou fora da tela.
func _desenhar_vida_mundo(ci: Control) -> void:
	if inimigo == null or not inimigo.is_inside_tree() or not inimigo.vivo() or inimigo.escondido:
		return
	var cam := ci.get_viewport().get_camera_3d()
	if cam == null:
		return
	var escala: float = inimigo.dados.escala if inimigo.dados != null else 1.0
	var topo: Vector3 = inimigo.global_position + Vector3.UP * (2.0 * escala + 0.6)
	if cam.is_position_behind(topo):
		return
	var tela := ci.get_viewport().get_visible_rect().size
	var p: Vector2 = cam.unproject_position(topo) * (ci.size / tela)
	if p.x < 0.0 or p.x > ci.size.x or p.y < 160.0 or p.y > ci.size.y:
		return
	var faixa := Rect2(p + Vector2(-130.0, -66.0), Vector2(260.0, 46.0))
	ci.draw_line(Vector2(p.x, faixa.end.y), p + Vector2(0.0, -6.0), Color(Tema.OURO, 0.8), 1.5, true)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -10), p + Vector2(4, -6), p + Vector2(0, -2), p + Vector2(-4, -6)]),
			Tema.OURO)
	ci.draw_style_box(ConstrutorTema.caixa(Color(ConstrutorTema.AZUL_NOITE, 0.78), Color(Tema.OURO, 0.75), 2,
			ConstrutorTema.CANTO_CHIP + 4), faixa)
	Icones.emblema(ci, inimigo.faccao, faixa.position + Vector2(22.0, 23.0), 12)
	Tema.texto(ci, Tema.fonte("texto"), faixa.position + Vector2(42.0, 21.0), inimigo.nome, 17, Tema.TEXTO, 130.0,
			HORIZONTAL_ALIGNMENT_LEFT, 3)
	var numeros := "%d / %d" % [ceili(inimigo.energia), int(inimigo.energia_max)]
	Tema.texto(ci, Tema.fonte("numero"), faixa.position + Vector2(150.0, 37.0), numeros, 16, Tema.TEXTO_SUAVE, 100.0,
			HORIZONTAL_ALIGNMENT_RIGHT, 3)
	var barra := Rect2(faixa.position + Vector2(42.0, 30.0), Vector2(110.0, 6.0))
	ci.draw_rect(barra, Color(ConstrutorTema.CONTORNO, 0.7))
	var f: float = clampf(inimigo.energia / inimigo.energia_max, 0.0, 1.0)
	ci.draw_rect(Rect2(barra.position, Vector2(barra.size.x * f, barra.size.y)),
			ConstrutorTema.ALERTA if f < 0.3 else ConstrutorTema.CIANO)


## Vida baixa do jogador: vinheta vermelha leve nos cantos, pulsando.
func _desenhar_perigo(ci: Control) -> void:
	if jogador == null or not jogador.vivo() or jogador.energia / jogador.energia_max >= 0.3:
		return
	var a: float = 0.12 + 0.24 * batida_perigo if batida_perigo >= 0.0 else 0.18 + 0.12 * sin(_t * 5.0)
	var w := ci.size.x
	var h := ci.size.y
	var nada := Color(ConstrutorTema.ALERTA, 0.0)
	var cor := Color(ConstrutorTema.ALERTA, a)
	var faixa := 140.0
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, faixa), Vector2(0, faixa)]),
			PackedColorArray([cor, cor, nada, nada]))
	ci.draw_polygon(PackedVector2Array([Vector2(0, h - faixa), Vector2(w, h - faixa), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([nada, nada, cor, cor]))
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(faixa, 0), Vector2(faixa, h), Vector2(0, h)]),
			PackedColorArray([cor, nada, nada, cor]))
	ci.draw_polygon(PackedVector2Array([Vector2(w - faixa, 0), Vector2(w, 0), Vector2(w, h), Vector2(w - faixa, h)]),
			PackedColorArray([nada, cor, cor, nada]))


## Degradê bem leve na parte de baixo (sem faixa escura: o chão da arena continua visível).
func _desenhar_degrade(ci: Control) -> void:
	var w := ci.size.x
	var h := ci.size.y
	var topo := Color(ConstrutorTema.CARVAO, 0.0)
	var base := Color(ConstrutorTema.CARVAO, 0.35)
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([topo, topo, base, base]))


## Faixa de vidro com moldura dourada atrás do banner, na opacidade dele.
func _desenhar_fundo_banner(ci: Control) -> void:
	var a: float = _banner.modulate.a
	if a <= 0.01:
		return
	var faixa := ArteHud.kit("faixa_banner")
	var w := ci.size.x
	var h := ci.size.y
	if faixa != null:
		var largura := 1200.0
		var altura := largura * float(faixa.get_height()) / float(faixa.get_width())
		ci.draw_texture_rect(faixa, Rect2(w * 0.5 - largura * 0.5, h * 0.5 - altura * 0.5, largura, altura), false, Color(1, 1, 1, a))
		return
	var meio := w * 0.5
	var r := Rect2(meio - 380.0, 0.0, 760.0, h)
	ci.draw_rect(r, Color(ConstrutorTema.AZUL_NOITE, 0.82 * a))


func _desenhar_combo(ci: Control) -> void:
	if _combo_t <= 0.0 or _combo_mostrado < 2:
		return
	var alfa := clampf(_combo_t / 0.4, 0.0, 1.0)
	var elogio := "Boa Sequência!"
	if _combo_mostrado >= 6:
		elogio = "Imparável!"
	elif _combo_mostrado >= 4:
		elogio = "Excelente!"
	var pulso := 1.0 + 0.06 * sin(_t * 10.0)
	ci.draw_set_transform(Vector2(40, 40), -0.12, Vector2(pulso, pulso))
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(0, 60), str(_combo_mostrado), 96, Color(Tema.OURO_CLARO, alfa), -1, HORIZONTAL_ALIGNMENT_LEFT, 10, Color(0.3, 0.12, 0.02, alfa))
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(70 if _combo_mostrado < 10 else 120, 50), "GOLPES", 48, Color(Tema.OURO, alfa), -1, HORIZONTAL_ALIGNMENT_LEFT, 8, Color(0.3, 0.12, 0.02, alfa))
	Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(80, 92), elogio, 28, Color(Tema.TEXTO, alfa), -1, HORIZONTAL_ALIGNMENT_LEFT, 6, Color(0, 0, 0, alfa))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Degradê escuro e leve atrás do topo (legibilidade da Vida e do tempo sobre o céu claro).
func _desenhar_degrade_topo(ci: Control) -> void:
	var w := ci.size.x
	var h := ci.size.y
	var topo := Color(ConstrutorTema.CARVAO, 0.55)
	var base := Color(ConstrutorTema.CARVAO, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([topo, topo, base, base]))
