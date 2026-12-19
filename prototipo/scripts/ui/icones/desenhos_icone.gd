class_name DesenhosIcone
extends RefCounted
## Motor dos ícones desenhados por código (plano G2): junta as bibliotecas (BibliotecaMenus, BibliotecaOpcoes,
## BibliotecaMundo, BibliotecaAcoes) e desenha um ícone num quadrado, com contorno escuro e nítido de 16 a 64 px.
## Cada ícone é uma lista de operações em coordenadas unitárias (-1 a 1, y para baixo):
##   ["p", pontos, cor]                    polígono preenchido com contorno
##   ["l", pontos, cor, largura]           traço com contorno e pontas redondas
##   ["c", x, y, raio, cor]                círculo preenchido com contorno
##   ["o", x, y, raio, cor, largura]       anel
##   ["a", x, y, raio, graus0, graus1, cor, largura]   arco
## `cor` é "a", "b", "c" ou "d" (a paleta do estado, ver Icone) ou uma Color fixa. Id desconhecido não quebra: desenha
## o padrão (um losango) e avisa uma vez.

## Id do ícone padrão (desenhado quando o pedido não existe).
const PADRAO := &"desconhecido"

static var _tabela: Dictionary = {}
static var _avisados: Dictionary = {}


## Tabela id → operações (montada uma vez).
static func tabela() -> Dictionary:
	if _tabela.is_empty():
		_tabela.merge(BibliotecaMenus.definir())
		_tabela.merge(BibliotecaOpcoes.definir())
		_tabela.merge(BibliotecaMundo.definir())
		_tabela.merge(BibliotecaAcoes.definir())
		_tabela[PADRAO] = [
			["p", [0.0, -0.9, 0.9, 0.0, 0.0, 0.9, -0.9, 0.0], "d"],
			["c", 0.0, 0.0, 0.2, "c"],
		]
	return _tabela


## Todos os ids da biblioteca (sem o padrão), em ordem alfabética.
static func ids() -> Array[StringName]:
	var r: Array[StringName] = []
	for id: StringName in tabela():
		if id != PADRAO:
			r.append(id)
	r.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return r


## O ícone existe na biblioteca.
static func existe(id: StringName) -> bool:
	return id != PADRAO and tabela().has(id)


## Operações do ícone; um id desconhecido devolve as do padrão e avisa (uma vez por id).
static func operacoes(id: StringName) -> Array:
	var t := tabela()
	if t.has(id):
		return t[id]
	if not _avisados.has(id):
		_avisados[id] = true
		push_warning("Icone: '%s' não existe na biblioteca de ícones; usando o padrão." % id)
	return t[PADRAO]


## Desenha o ícone `id` centrado em `centro`, num quadrado de `lado` px, com as cores de `paleta` (Icone.paleta).
static func desenhar(ci: CanvasItem, id: StringName, centro: Vector2, lado: float, paleta: Dictionary) -> void:
	var k := lado * 0.5
	var contorno: Color = paleta[&"contorno"]
	var com_contorno := contorno.a > 0.01
	var wc := maxf(1.5, lado * 0.065)
	for op: Array in operacoes(id):
		match String(op[0]):
			"p":
				var pts := _pontos(op[1], centro, k)
				ci.draw_colored_polygon(pts, _cor(op[2], paleta))
				if com_contorno:
					pts.append(pts[0])
					ci.draw_polyline(pts, contorno, wc, true)
			"l":
				var pts := _pontos(op[1], centro, k)
				var w := maxf(1.5, float(op[3]) * k)
				var cor := _cor(op[2], paleta)
				if com_contorno:
					_traco(ci, pts, contorno, w + wc * 1.1)
				_traco(ci, pts, cor, w)
			"c":
				var c := centro + Vector2(float(op[1]), float(op[2])) * k
				var r := float(op[3]) * k
				ci.draw_circle(c, r, _cor(op[4], paleta), true, -1.0, true)
				if com_contorno:
					ci.draw_arc(c, r, 0.0, TAU, _passos(r), contorno, wc, true)
			"o":
				var c := centro + Vector2(float(op[1]), float(op[2])) * k
				var r := float(op[3]) * k
				var w := maxf(1.5, float(op[5]) * k)
				if com_contorno:
					ci.draw_arc(c, r, 0.0, TAU, _passos(r), contorno, w + wc * 1.1, true)
				ci.draw_arc(c, r, 0.0, TAU, _passos(r), _cor(op[4], paleta), w, true)
			"a":
				var c := centro + Vector2(float(op[1]), float(op[2])) * k
				var r := float(op[3]) * k
				var a0 := deg_to_rad(float(op[4]))
				var a1 := deg_to_rad(float(op[5]))
				var w := maxf(1.5, float(op[7]) * k)
				if com_contorno:
					ci.draw_arc(c, r, a0, a1, _passos(r), contorno, w + wc * 1.1, true)
					ci.draw_circle(c + Vector2(cos(a0), sin(a0)) * r, (w + wc * 1.1) * 0.5, contorno, true, -1.0, true)
					ci.draw_circle(c + Vector2(cos(a1), sin(a1)) * r, (w + wc * 1.1) * 0.5, contorno, true, -1.0, true)
				var cor := _cor(op[6], paleta)
				ci.draw_arc(c, r, a0, a1, _passos(r), cor, w, true)
				ci.draw_circle(c + Vector2(cos(a0), sin(a0)) * r, w * 0.5, cor, true, -1.0, true)
				ci.draw_circle(c + Vector2(cos(a1), sin(a1)) * r, w * 0.5, cor, true, -1.0, true)


## Traço com pontas redondas.
static func _traco(ci: CanvasItem, pts: PackedVector2Array, cor: Color, w: float) -> void:
	ci.draw_polyline(pts, cor, w, true)
	ci.draw_circle(pts[0], w * 0.5, cor, true, -1.0, true)
	ci.draw_circle(pts[pts.size() - 1], w * 0.5, cor, true, -1.0, true)


static func _pontos(plano: Array, centro: Vector2, k: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(0, plano.size() - 1, 2):
		pts.append(centro + Vector2(float(plano[i]), float(plano[i + 1])) * k)
	return pts


static func _passos(raio: float) -> int:
	return clampi(int(raio * 1.6), 12, 48)


## Cor de uma operação: chave da paleta ("a".."d") ou Color fixa (apagada junto com a paleta quando desativado).
static func _cor(spec: Variant, paleta: Dictionary) -> Color:
	if spec is Color:
		var c: Color = spec
		return Color.from_hsv(c.h, c.s * 0.12, c.v * 0.58) if paleta.get(&"apagada", false) else c
	return paleta[StringName(spec)]
