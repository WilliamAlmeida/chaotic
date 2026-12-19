class_name RitmoFalas
extends RefCounted
## Decide se o companheiro fala e com qual texto (design/conteudo/narrativa-exploracao.md, "Regras do Lume"):
## intervalo mínimo entre quaisquer falas (as urgentes passam por cima), intervalo próprio de cada gatilho, falas de
## "uma vez" por chave e rodízio dos textos. Sem nó nem relógio próprio: quem chama passa o tempo (`agora`, em
## segundos), o que deixa a regra testável.

## Segundos mínimos entre duas falas quaisquer (as urgentes ignoram).
var intervalo_minimo := 8.0

var _catalogo: CatalogoFalas
var _ultima := -INF
var _por_gatilho: Dictionary[StringName, float] = {}
var _ditas_uma_vez: Dictionary[String, bool] = {}
var _rodizio: Dictionary[StringName, int] = {}


func _init(catalogo: CatalogoFalas) -> void:
	_catalogo = catalogo


## Texto a falar agora para `gatilho`, com as marcas de `marcas` trocadas ({especie}, {regiao}, {clima}); "" = calado.
## Quando devolve texto, conta como dito.
func pedir(gatilho: StringName, agora: float, marcas: Dictionary = {}) -> String:
	var fala := _catalogo.do_gatilho(gatilho) if _catalogo != null else null
	if fala == null or fala.textos.is_empty():
		return ""
	if not fala.urgente and agora - _ultima < intervalo_minimo:
		return ""
	if agora - float(_por_gatilho.get(gatilho, -INF)) < fala.intervalo:
		return ""
	var chave := RitmoFalas.chave(gatilho, marcas)
	if fala.uma_vez and _ditas_uma_vez.has(chave):
		return ""
	var indice: int = _rodizio.get(gatilho, 0)
	_rodizio[gatilho] = (indice + 1) % fala.textos.size()
	_ultima = agora
	_por_gatilho[gatilho] = agora
	if fala.uma_vez:
		_ditas_uma_vez[chave] = true
	return RitmoFalas.preencher(fala.textos[indice], marcas)


## Chave das falas de "uma vez": o gatilho mais a espécie ou a região, se houver ("regiao:Bosque Sussurrante").
static func chave(gatilho: StringName, marcas: Dictionary) -> String:
	for marca: String in ["especie", "regiao"]:
		if marcas.has(marca):
			return "%s:%s" % [gatilho, marcas[marca]]
	return String(gatilho)


## Troca {especie}, {regiao}, {clima} pelos valores; a primeira letra do texto fica maiúscula.
static func preencher(texto: String, marcas: Dictionary) -> String:
	var t := texto
	for marca: String in marcas:
		t = t.replace("{%s}" % marca, str(marcas[marca]))
	return t.left(1).to_upper() + t.substr(1)
