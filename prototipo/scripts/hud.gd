class_name Hud
extends CanvasLayer
## HUD da luta (cena hud.tscn, mockup em docs/gui-conceito.md): painéis dos lutadores no topo,
## cronômetro octogonal, painel de Cântico, 3 cartas na mão (CartaMao), os 2 poderes-assinatura (ChipAssinatura)
## com a recarga, o ativo do equipamento (G / RT, mesmo padrão dos chips; equipamento-multiuso.md), ritmo do Cântico, contador de combo, banners e tela de resultado. Base de 1920x1080.
## Os ornamentos vetoriais são Controls simples desenhados aqui pelo sinal draw.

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
## Último estado desenhado de cada ornamento (Control -> chave): só redesenha quando muda.
var _desenhado: Dictionary = {}
var _golpe_t := 0.0
## Carta de cada espaço no quadro anterior (detecta a carta que chegou e a que foi usada).
var _carta_anterior: Array[PoderDados] = [null, null, null]
## As dicas do começo da luta já foram mostradas.
var _dicas_mostradas := false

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
	Entrada.dispositivo_mudou.connect(_on_dispositivo_mudou)
	_aplicar_teclas()
	_golpe_usado.modulate.a = 0.0
	%Revanche.pressed.connect(revanche.emit)
	%Menu.pressed.connect(menu.emit)
	_banner.modulate.a = 0.0
	_ajuda.visible = false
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
	if not _dicas_mostradas and jogador.controles_ativos:
		# Começo do 1º round: as dicas de controle aparecem por alguns segundos e somem (F1 as traz de volta).
		_dicas_mostradas = true
		(%DicasControle as DicasControle).mostrar_por(DURACAO_DICAS_INICIO)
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
	_redesenhar(%Relogio, ceili(tempo_restante))
	_redesenhar(%PainelCantico, cantico.cargas, cantico.cargas > 0)
	_redesenhar(%Ritmo, [cantando, cantico.cargas, cantico.progresso], cantando)
	var esquiva := snappedf(jogador.esquiva_recarga, 0.1)
	_redesenhar(%Status, [jogador.mao.compra.size(), jogador.mao.descarte.size(), esquiva])
	_redesenhar(%Combo, [_combo_t > 0.0, _combo_mostrado], _combo_t > 0.0)
	var uso := jogador.uso_equipamento
	if uso != null and uso.tem_ativo():
		var bloqueado := jogador.atordoado() or jogador.cantando()
		_redesenhar(%Equipamento, [uso.pronto(), bloqueado, snappedf(uso.recarga, 0.1), Entrada.dispositivo])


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


# ---------------------------------------------------------------------
# Desenhos
# ---------------------------------------------------------------------

func _desenhar_relogio(ci: Control) -> void:
	var c := Vector2(ci.size.x / 2.0, 74)
	var pts := PackedVector2Array()
	for p in Icones.octogono(Vector2.ZERO, 1.0):
		pts.append(c + Vector2(p.x * 100, p.y * 64))
	ci.draw_colored_polygon(pts, Color(Tema.CARVAO, 0.92))
	ci.draw_polyline(Icones.fechar(pts), Tema.OURO, 3.0, true)
	for lado in [-1.0, 1.0]:
		var ponta := c + Vector2(lado * 118, 0)
		ci.draw_colored_polygon(PackedVector2Array([ponta, ponta + Vector2(-lado * 16, -8), ponta + Vector2(-lado * 16, 8)]), Tema.OURO)
	var restante := maxi(0, ceili(tempo_restante))
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(0, c.y - 30), titulo_relogio, 17, Tema.TEXTO_SUAVE, ci.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)
	var cor := Tema.TEXTO if restante > 30 else Color("#ff8a6b")
	var relogio: String = "--:--" if sem_tempo else "%02d:%02d" % [restante / 60, restante % 60]
	if sem_tempo:
		cor = Tema.TEXTO
	Tema.texto(ci, Tema.fonte("numero"), Vector2(0, c.y + 26), relogio, 58, cor, ci.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	if local == null:
		return
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(0, 162), local.nome, 17, Tema.OURO_CLARO, ci.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(0, 182), "Iniciativa: %s" % Regras.ATRIBUTOS.get(local.iniciativa, "-"), 14, Tema.TEXTO_SUAVE, ci.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)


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


## Ativo do equipamento, na linguagem do ChipAssinatura: tecla, ícone da carta, nome do ativo e o tipo; recarregando,
## escurece com o relógio radial e os segundos. Simples de propósito (a HUD será revista).
func _desenhar_equipamento(ci: Control) -> void:
	var uso := jogador.uso_equipamento if jogador != null else null
	if uso == null or not uso.tem_ativo():
		return
	var eq := uso.dados()
	var s := minf(ci.size.x / BASE_EQUIPAMENTO.x, ci.size.y / BASE_EQUIPAMENTO.y)
	ci.draw_set_transform((ci.size - BASE_EQUIPAMENTO * s) / 2.0, 0.0, Vector2(s, s))
	var r := Rect2(Vector2.ZERO, BASE_EQUIPAMENTO)
	var pronto := uso.pronto()
	var bloqueado := jogador.atordoado() or jogador.cantando()
	var ativo := pronto and not bloqueado
	var cor := eq.cor
	var borda := cor.lightened(0.25) if ativo else Color(Tema.MEDIO, 0.95)
	if bloqueado and pronto:
		borda = DesenhoPoder.COR_BLOQUEIO
	DesenhoPoder.fundo(ci, r, cor if ativo else Color(cor, 0.5), borda, 3, Color(cor, 0.4) if ativo else Color(0, 0, 0, 0),
		6 if ativo else 0)
	var tecla: String = TECLA_EQUIPAMENTO.get(Entrada.dispositivo, TECLA_EQUIPAMENTO[&"teclado_mouse"])
	DesenhoPoder.tecla(ci, Rect2(6, 6, 46, 28), tecla, cor.darkened(0.6), Tema.OURO if ativo else Color(Tema.MEDIO, 0.9), 24,
		Tema.OURO_CLARO if ativo else Tema.TEXTO_SUAVE)
	var c_icone := Vector2(29, 48)
	Icones.chip(ci, c_icone, 13, cor)
	match eq.modelo:
		"escudo":
			Icones.escudo_icone(ci, c_icone, 9, cor.lightened(0.3))
		"amuleto":
			Icones.amuleto(ci, c_icone, 9, cor.lightened(0.3))
		_:
			Icones.espada(ci, c_icone, 10, cor.lightened(0.3))
	var fn := Tema.fonte("texto_negrito")
	# Recarregando, os segundos ocupam a direita: o nome encolhe para não passar por baixo deles.
	var largura_nome := BASE_EQUIPAMENTO.x - (140.0 if not pronto else 70.0)
	var tn := DesenhoPoder.ajustar(eq.ativo_nome, fn, largura_nome, 22, 14)
	Tema.texto(ci, fn, Vector2(60, 26), eq.ativo_nome, tn, cor.lightened(0.5) if pronto else Tema.TEXTO_SUAVE,
		largura_nome, HORIZONTAL_ALIGNMENT_LEFT, 3)
	var fs := Tema.fonte("texto")
	var sub := "Equipamento · " + eq.nome
	Tema.texto(ci, fs, Vector2(60, 54), sub, DesenhoPoder.ajustar(sub, fs, largura_nome, 17, 12),
		Tema.TEXTO if pronto else Tema.TEXTO_SUAVE, largura_nome, HORIZONTAL_ALIGNMENT_LEFT, 3)
	if not pronto:
		ci.draw_style_box(Tema.caixa(Color(0.03, 0.05, 0.08, 0.55), Color(0, 0, 0, 0), 0, 12), r)
		DesenhoPoder.relogio_radial(ci, c_icone, 14, uso.progresso(), 3)
		Tema.texto(ci, Tema.fonte("numero"), Vector2(0, 40), LeituraCarta.segundos(uso.recarga) + "s", 32,
			DesenhoPoder.COR_RECARGA, BASE_EQUIPAMENTO.x - 10, HORIZONTAL_ALIGNMENT_RIGHT, 5)
	elif bloqueado:
		ci.draw_style_box(Tema.caixa(Color(0.04, 0.05, 0.08, 0.55), Color(0, 0, 0, 0), 0, 12), r)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenhar_status(ci: Control) -> void:
	if jogador == null:
		return
	var esquiva := "pronta" if jogador.esquiva_recarga <= 0.0 else "%.1fs" % jogador.esquiva_recarga
	var tecla: String = TECLA_ESQUIVA.get(Entrada.dispositivo, TECLA_ESQUIVA[&"teclado_mouse"])
	var texto := "Deck %d   •   Descarte %d   •   Esquiva [%s]: %s" % [jogador.mao.compra.size(), jogador.mao.descarte.size(), tecla, esquiva]
	Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(0, 24), texto, 21, Tema.TEXTO, ci.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)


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
