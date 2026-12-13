class_name ArteHud
extends RefCounted
## Arte pintada do HUD da luta (gerada no Runware; design/ux/hud-luta-conceitos.md): o kit de molduras em
## res://ui/hud_luta/, as ilustrações dos poderes em res://ui/poderes/<id>.png, os ícones dos equipamentos em
## res://ui/equipamentos/<id>.png e os retratos das criaturas em res://ui/retratos/<id>.png. Quem desenha pede a
## textura aqui; sem arte para aquele id, recebe null e cai no desenho vetorial.

const KIT := "res://ui/hud_luta/%s.png"
const PODER := "res://ui/poderes/%s.png"
const EQUIPAMENTO := "res://ui/equipamentos/%s.png"
const RETRATO := "res://ui/retratos/%s.png"

static var _cache: Dictionary = {}


## Peça do kit: moldura_carta, medalhao, losango_retrato, octogono_relogio, barra_vida, faixa_banner.
static func kit(nome: String) -> Texture2D:
	return _carregar(KIT % nome)


## Ilustração do poder (null se ainda não tem).
static func poder(p: PoderDados) -> Texture2D:
	return _carregar(PODER % p.id) if p != null else null


## Ícone do equipamento (null se ainda não tem).
static func equipamento(id: String) -> Texture2D:
	return _carregar(EQUIPAMENTO % id) if id != "" else null


## Retrato pintado da criatura (null se ainda não tem).
static func retrato(id: String) -> Texture2D:
	return _carregar(RETRATO % id) if id != "" else null


## Desenha `tex` recortada num círculo (para os medalhões).
static func circulo(ci: CanvasItem, tex: Texture2D, c: Vector2, r: float, modulacao := Color.WHITE) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var a := TAU * float(i) / 40.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
		uvs.append(Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.5)
	ci.draw_colored_polygon(pts, modulacao, uvs, tex)


static func _carregar(caminho: String) -> Texture2D:
	if _cache.has(caminho):
		return _cache[caminho]
	var t: Texture2D = load(caminho) as Texture2D if ResourceLoader.exists(caminho) else null
	_cache[caminho] = t
	return t
