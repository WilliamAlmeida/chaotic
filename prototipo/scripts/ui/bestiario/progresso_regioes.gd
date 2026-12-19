class_name ProgressoRegioes
extends Control
## Faixa "escaneadas por região" do Bestiário: um chip por região (na ordem do mapa) com o nome, "x de y" e uma barra.
## É a mesma conta do mapa "Para onde?" (RegrasViagem.especies_escaneadas). Só desenha; nada recebe foco.

## Ícone de cada região (biblioteca de ícones).
const ICONES_REGIAO := {
	&"bosque": &"regiao_bosque", &"cinzas": &"regiao_cinzas", &"mares": &"regiao_mares", &"rocha": &"regiao_rocha",
	&"dunas": &"regiao_dunas",
}
const ESPACO := 10.0
const ALTURA := 116.0

var _linhas: Array[Dictionary] = []
var _nomes := {}
var _cores := {}


func _ready() -> void:
	custom_minimum_size = Vector2(0, ALTURA)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


## `linhas` = RegrasBestiario.progresso_regioes; `nomes` e `cores` por id de região.
func definir(linhas: Array[Dictionary], nomes: Dictionary, cores: Dictionary) -> void:
	_linhas = linhas
	_nomes = nomes
	_cores = cores
	queue_redraw()


## Textos dos chips ("Encostas de Cinza 1 de 5"), para testes.
func textos() -> PackedStringArray:
	var r := PackedStringArray()
	for l: Dictionary in _linhas:
		r.append("%s %d de %d" % [_nomes.get(l["regiao"], l["regiao"]), l["vistas"], l["total"]])
	return r


func _draw() -> void:
	if _linhas.is_empty():
		return
	var n := _linhas.size()
	var largura := (size.x - ESPACO * (n - 1)) / n
	for i: int in n:
		var l: Dictionary = _linhas[i]
		var r := Rect2(Vector2(i * (largura + ESPACO), 0), Vector2(largura, ALTURA))
		var cor: Color = _cores.get(l["regiao"], Tema.OURO)
		var completa: bool = int(l["total"]) > 0 and int(l["vistas"]) >= int(l["total"])
		draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.8), Color(cor, 0.85 if completa else 0.4), 2, 8), r)
		# Ícone da região na cor dela, no lugar do ponto colorido.
		Icone.desenhar(self, ICONES_REGIAO.get(l["regiao"], &"regiao"), r.position + Vector2(24, 27), 28.0,
				&"normal", cor)
		var nome := str(_nomes.get(l["regiao"], l["regiao"]))
		var linhas := _quebrar(nome, 18, largura - 52.0, 2)
		for k: int in linhas.size():
			Tema.texto(self, Tema.fonte("texto_negrito"), r.position + Vector2(44, 25 + k * 23), linhas[k], 18, Tema.TEXTO,
					largura - 52.0)
		Tema.texto(self, Tema.fonte("numero"), r.position + Vector2(14, 90), "%d de %d" % [l["vistas"], l["total"]], 26,
				Tema.OURO_CLARO if completa else Tema.TEXTO, largura - 28.0)
		var trilho := Rect2(r.position + Vector2(12, ALTURA - 14), Vector2(largura - 24.0, 6))
		draw_rect(trilho, Color("#0a0f17"))
		var k := float(l["vistas"]) / maxf(1.0, float(l["total"]))
		if k > 0.0:
			draw_rect(Rect2(trilho.position, Vector2(trilho.size.x * clampf(k, 0.0, 1.0), trilho.size.y)), cor)


## `texto` quebrado em até `max_linhas` linhas de `largura` px (a última termina em "…" se sobrar).
static func _quebrar(texto: String, tamanho: int, largura: float, max_linhas: int) -> PackedStringArray:
	var f := Tema.fonte("texto_negrito")
	var linhas := PackedStringArray()
	var atual := ""
	for palavra: String in texto.split(" "):
		var tentativa := palavra if atual == "" else atual + " " + palavra
		if f.get_string_size(tentativa, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura and atual != "":
			linhas.append(atual)
			atual = palavra
		else:
			atual = tentativa
	linhas.append(atual)
	if linhas.size() > max_linhas:
		var resto := " ".join(linhas.slice(max_linhas - 1))
		linhas = linhas.slice(0, max_linhas - 1)
		linhas.append(Tema.reticencias(f, resto, tamanho, largura))
	return linhas
