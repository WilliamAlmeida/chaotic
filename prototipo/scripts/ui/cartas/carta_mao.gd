class_name CartaMao
extends Control
## Carta da mão na luta (cena cartas/carta_mao.tscn), carta em pé lida de relance (direção A + C do HUD da luta,
## design/ux/hud-luta-conceitos.md): glifo do botão embaixo, ícone do arquétipo na cor do elemento, dano no canto (com
## o bônus de elemento já somado), nome e os chips de efeito; o chip da condição acende quando ela vale contra o
## oponente atual. Estados: pronta (borda ciano, sobe), bloqueada (atordoado/cantando), recarregando (fantasma, com a
## varredura e os segundos), acabou de voltar (brilho) e usada (pulso). Base 150x200 px na tela 1920x1080.

const BASE := Vector2(150, 232)
## Tamanhos de fonte na base 1920x1080.
## O nome nunca fica abaixo disso: o que não cabe numa linha quebra em duas.
const FONTE_NOME := 18
const FONTE_DANO := 30
const FONTE_CHIP := 15
const FONTE_RECARGA := 20
const FONTE_TECLA := 26
const FONTE_SEGUNDOS := 40
## Quanto a carta pronta sobe (px).
const RAIO_SUBIDA := 14.0
## Abaixo disso (s) os segundos arredondariam para "0,0": a carta não mostra o relógio.
const MINIMO_RELOGIO := 0.05

## Poder mostrado: o da mão, ou o que volta ao espaço quando recarrega (null = ainda desconhecido).
var poder: PoderDados
var estado: int = LeituraCarta.Estado.VAZIA
## Rótulo da tecla ("1", "LB"...): só para depuração; a carta mostra o glifo da ação (GlifoBotao).
var tecla := "1"
## Ação do Input Map desta carta (rede_carta_1..3): o glifo embaixo da carta.
var acao: StringName = &"":
	set(v):
		acao = v
		if _glifo != null:
			_glifo.acao = v
## Quem usa a carta e o oponente atual (acendem a condição e somam o bônus de elemento).
var dono: Lutador
var alvo: Lutador
## Recarga: segundos que faltam e progresso (0..1).
var restante := 0.0
var progresso := 1.0
## Motivo do bloqueio ("ATORDOADO", "CANTANDO").
var motivo_bloqueio := ""
## Cântico ligado (mostra as condições que dependem dele).
var cantico := false

## Brilho de "acabou de voltar" (1 -> 0) e pulso de "usada" (1 -> 0).
var _brilho := 0.0
var _usada := 0.0
## 0 = em baixo, 1 = levantada (pronta).
var _subida := 0.0
## 0 = cor normal, 1 = tons de cinza (shader cinza.gdshader).
var _cinza := 0.0
## Último desenho: só redesenha quando algo visível muda (ver `atualizar`).
var _vista_poder: PoderDados
var _vista_estado := -1
var _vista_restante := -1.0
var _vista_progresso := -1.0
var _vista_motivo := ""
var _vista_tecla := ""
var _vista_condicao := -2
var _vista_dano := -1
## Dano mostrado em cache e a chave com que foi calculado.
var _dano_poder: PoderDados
var _dano_dono: Lutador
var _dano_hash_elementos := 0
var _dano_local: LocalDados
var _dano_valor := 0
var _glifo: GlifoBotao


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/cinza.gdshader")
	material = m
	_glifo = GlifoBotao.criar(acao if acao != &"" else &"rede_carta_1", 30.0)
	add_child(_glifo)


## Atualiza o que a carta mostra; só redesenha quando algo visível muda.
func atualizar(p: PoderDados, novo_estado: int, p_restante := 0.0, p_progresso := 1.0, motivo := "") -> void:
	poder = p
	estado = novo_estado
	restante = p_restante
	progresso = p_progresso
	motivo_bloqueio = motivo
	# Compara campo a campo (sem montar um Array por carta por quadro). O dano mostrado só é recalculado quando muda
	# a carta, o dono, os elementos dele ou o Local; a condição (que depende do estado da luta) é lida todo quadro.
	var restante_arredondado := snappedf(p_restante, 0.1)
	var progresso_arredondado := snappedf(p_progresso, 0.01)
	var condicao_agora := LeituraCarta.condicao_ativa(p, dono, alvo, cantico)
	var dano_agora := _dano_em_cache(p)
	if p != _vista_poder or novo_estado != _vista_estado or restante_arredondado != _vista_restante \
			or progresso_arredondado != _vista_progresso or motivo != _vista_motivo or tecla != _vista_tecla \
			or condicao_agora != _vista_condicao or dano_agora != _vista_dano:
		_vista_poder = p
		_vista_estado = novo_estado
		_vista_restante = restante_arredondado
		_vista_progresso = progresso_arredondado
		_vista_motivo = motivo
		_vista_tecla = tecla
		_vista_condicao = condicao_agora
		_vista_dano = dano_agora
		queue_redraw()


## Dano mostrado de `p`, em cache enquanto a carta, o dono, os elementos e o Local não mudam.
func _dano_em_cache(p: PoderDados) -> int:
	var elementos := _elementos()
	var hash_elementos: int = elementos.hash()
	var local := _local()
	if p != _dano_poder or dono != _dano_dono or hash_elementos != _dano_hash_elementos or local != _dano_local:
		_dano_poder = p
		_dano_dono = dono
		_dano_hash_elementos = hash_elementos
		_dano_local = local
		_dano_valor = LeituraCarta.dano_total(p, elementos, local)
	return _dano_valor


## A carta chegou à mão: salta e acende um contorno dourado que some.
func pulsar() -> void:
	_brilho = 1.0
	queue_redraw()


## A carta acabou de ser usada: pulso branco.
func marcar_usada() -> void:
	_usada = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	var pronta := estado == LeituraCarta.Estado.PRONTA
	# Fora de uso (recarregando ou vazia): a carta fica em tons de cinza, sem transparência.
	var alvo_cinza: float = 0.0 if pronta or estado == LeituraCarta.Estado.BLOQUEADA else 1.0
	var alvo_subida: float = 1.0 if pronta else 0.0
	if not is_equal_approx(_cinza, alvo_cinza) or not is_equal_approx(_subida, alvo_subida):
		_cinza = move_toward(_cinza, alvo_cinza, delta * 4.0)
		_subida = move_toward(_subida, alvo_subida, delta * 6.0)
		(material as ShaderMaterial).set_shader_parameter(&"quanto", _cinza)
		queue_redraw()
	if _glifo != null:
		_glifo.position = Vector2(size.x * 0.5 - _glifo.size.x * 0.5, size.y - _glifo.size.y * 0.5 - RAIO_SUBIDA * _subida)
	if _brilho > 0.0 or _usada > 0.0:
		_brilho = maxf(0.0, _brilho - delta * 2.0)
		_usada = maxf(0.0, _usada - delta * 3.0)
		queue_redraw()


## A carta mostra os segundos da recarga: só recarregando e com tempo de verdade faltando (nunca "0,0"; a carta
## pronta e o espaço vazio não têm relógio).
func mostra_relogio() -> bool:
	return estado == LeituraCarta.Estado.RECARREGANDO and restante >= MINIMO_RELOGIO


## Dano que a carta mostra (dano base + bônus dos elementos que o dono tem + modificador do Local).
func dano_mostrado() -> int:
	return LeituraCarta.dano_total(poder, _elementos(), _local())


## Chips que a carta mostra agora (a condição acesa ou apagada contra o alvo atual).
func chips_mostrados() -> Array[Dictionary]:
	return LeituraCarta.chips(poder, dono, alvo, cantico)


func _elementos() -> Array:
	return dono.elementos if dono != null else []


func _local() -> LocalDados:
	return dono.local if dono != null else null


func _draw() -> void:
	var s := minf(size.x / BASE.x, size.y / BASE.y)
	s *= 1.0 + 0.06 * _brilho
	var subida := -RAIO_SUBIDA * _subida
	draw_set_transform((size - BASE * s) / 2.0 + Vector2(0.0, subida), 0.0, Vector2(s, s))
	if estado == LeituraCarta.Estado.VAZIA:
		var moldura := ArteHud.kit("moldura_carta")
		if moldura != null:
			draw_texture_rect(moldura, Rect2(Vector2.ZERO, BASE), false, Color(1, 1, 1, 0.35))
		else:
			draw_style_box(ConstrutorTema.caixa(Color(ConstrutorTema.AZUL_NOITE, 0.35), Color(Tema.OURO, 0.25), 2,
					ConstrutorTema.CANTO_CHIP + 4), Rect2(Vector2.ZERO, BASE))
	else:
		_desenhar_carta()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Carta em pé (direção A + C, design/ux/hud-luta-conceitos.md): moldura de vidro com borda dourada, ícone do
## arquétipo grande na cor do elemento, dano no canto, nome embaixo e o chip da condição. Pronta: borda ciano com
## brilho e a carta sobe. Recarregando: fantasma (a opacidade cai no _process), varredura escura de cima para baixo e
## os segundos no meio. Bloqueada: véu e o motivo.
func _desenhar_carta() -> void:
	var r := Rect2(Vector2.ZERO, BASE)
	var cs := DesenhoPoder.cores(poder)
	var escura: Color = cs[0]
	var cor: Color = cs[1]
	var clara: Color = cs[2]
	var pronta := estado == LeituraCarta.Estado.PRONTA
	var recarregando := estado == LeituraCarta.Estado.RECARREGANDO
	var bloqueada := estado == LeituraCarta.Estado.BLOQUEADA
	# Brilho ciano atrás da carta pronta.
	if pronta:
		draw_style_box(ConstrutorTema.caixa(Color(0, 0, 0, 0), Color(ConstrutorTema.CIANO, 0.9), 3, ConstrutorTema.CANTO_CHIP + 4,
				Color(ConstrutorTema.CIANO, 0.55), 16), r.grow(-2))
	# Arte: a ilustração do poder (ou o degradê do elemento com o ícone do arquétipo) na janela da moldura.
	var arte := Rect2(BASE.x * 0.05, BASE.y * 0.045, BASE.x * 0.9, BASE.y * 0.69)
	var tex := ArteHud.poder(poder)
	if tex != null:
		draw_texture_rect(tex, arte, false)
	else:
		draw_rect(arte, Color(ConstrutorTema.AZUL_NOITE, 0.95))
		Tema.gradiente(self, arte, Color(cor, 0.55), Color(escura, 0.15))
		# Os segundos da recarga ocupam o mesmo lugar: com o relógio, o ícone (ou o "?") sai.
		if not mostra_relogio():
			DesenhoPoder.arquetipo(self, arte.get_center(), 30, poder, recarregando)
	if recarregando:
		_sobreposicao_recarga(arte)
	# Moldura pintada por cima (a janela dela é transparente).
	var moldura := ArteHud.kit("moldura_carta")
	if moldura != null:
		draw_texture_rect(moldura, r, false)
	else:
		draw_style_box(ConstrutorTema.caixa(Color(0, 0, 0, 0), Tema.OURO, 2, ConstrutorTema.CANTO_CHIP + 6), r)
	if pronta:
		draw_style_box(ConstrutorTema.caixa(Color(0, 0, 0, 0), ConstrutorTema.CIANO, 3, ConstrutorTema.CANTO_CHIP + 4), r.grow(1))
	# Dano num selo no canto da arte.
	if poder != null:
		var c := Vector2(arte.position.x + 20.0, arte.position.y + 20.0)
		draw_circle(c, 17.0, Color(ConstrutorTema.CONTORNO, 0.85))
		draw_arc(c, 17.0, 0.0, TAU, 32, Color(Tema.OURO, 0.9), 2.0, true)
		Tema.texto(self, Tema.fonte("numero"), Vector2(c.x - 20.0, c.y + 9.0), str(dano_mostrado()), 24,
				Tema.TEXTO if not recarregando else Tema.TEXTO_SUAVE, 40.0, HORIZONTAL_ALIGNMENT_CENTER, 4)
	# Nome na placa de baixo (os chips de efeito ficam fora da carta da luta: só poluíam).
	var nome := poder.nome if poder != null else "Embaralhando"
	var fn := Tema.fonte("texto_negrito")
	var cor_nome: Color = clara.lightened(0.5) if not recarregando else Tema.TEXTO_SUAVE
	var linhas := linhas_do_nome(nome, fn, BASE.x - 16.0)
	var y0 := BASE.y * 0.865 if linhas.size() == 1 else BASE.y * 0.805
	for k: int in linhas.size():
		Tema.texto(self, fn, Vector2(8, y0 + 21.0 * k), linhas[k], FONTE_NOME, cor_nome, BASE.x - 16.0,
				HORIZONTAL_ALIGNMENT_CENTER, 4)
	if bloqueada:
		draw_rect(arte, Color(0.04, 0.05, 0.08, 0.6))
		Tema.texto(self, Tema.fonte("titulo"), Vector2(0, arte.get_center().y + 8), motivo_bloqueio if motivo_bloqueio != "" else "BLOQUEADA",
			17, DesenhoPoder.COR_BLOQUEIO, BASE.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	if _brilho > 0.0:
		var b := snappedf(_brilho, 0.1)
		draw_style_box(ConstrutorTema.caixa(Color(0, 0, 0, 0), Color(Tema.OURO_CLARO, b), 3, ConstrutorTema.CANTO_CHIP + 6,
				Color(Tema.OURO, 0.75 * b), 16), r.grow(3))
	if _usada > 0.0:
		var u := snappedf(_usada, 0.1)
		draw_style_box(ConstrutorTema.caixa(Color(clara, 0.35 * u), Color(Color.WHITE, u), 3, ConstrutorTema.CANTO_CHIP + 6,
				Color(clara, 0.6 * u), 20), r.grow(2 + 6 * (1.0 - u)))


## Recarregando: varredura escura de cima para baixo sobre a arte (o que falta) e os segundos no meio.
func _sobreposicao_recarga(arte: Rect2) -> void:
	var falta: float = 1.0 - clampf(progresso, 0.0, 1.0)
	draw_rect(Rect2(arte.position, Vector2(arte.size.x, arte.size.y * falta)), Color(0.02, 0.03, 0.06, 0.6))
	if not mostra_relogio():
		return
	var f := Tema.fonte("numero")
	var texto := LeituraCarta.segundos(restante)
	Tema.texto(self, f, Vector2(arte.position.x, arte.get_center().y + 14), texto, FONTE_SEGUNDOS, DesenhoPoder.COR_RECARGA,
			arte.size.x, HORIZONTAL_ALIGNMENT_CENTER, 6)


## Nome em 1 ou 2 linhas (tamanho FONTE_NOME fixo): uma linha se cabe; senão quebra entre palavras no ponto que
## deixa a linha mais larga menor. Palavra que ainda não cabe termina em "…" (Tema.texto).
static func linhas_do_nome(nome: String, f: Font, largura: float) -> Array[String]:
	var um: Array[String] = [nome]
	if f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_NOME).x <= largura:
		return um
	var palavras := nome.split(" ", false)
	var melhor: Array[String] = um
	var pior := INF
	for k: int in range(1, palavras.size()):
		var l1 := " ".join(palavras.slice(0, k))
		var l2 := " ".join(palavras.slice(k))
		var w := maxf(f.get_string_size(l1, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_NOME).x,
				f.get_string_size(l2, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_NOME).x)
		if w < pior:
			pior = w
			melhor = [l1, l2]
	return melhor
