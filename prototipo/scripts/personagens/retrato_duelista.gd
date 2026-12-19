class_name RetratoDuelista
extends RefCounted
## Retratos dos rivais já renderizados (plano de finalização v1, G1): busto ("rosto") e corpo inteiro ("corpo") de cada
## FiguraDuelista, gerados por ferramentas/gerar_retratos_rivais.gd em res://ui/duelistas/<id>_<enquadramento>.webp,
## fundo transparente, no mesmo padrão dos retratos de criatura (RetratoMonstro). A interface usa a imagem leve, sem 3D.

const PASTA := "res://ui/duelistas/"
## Cor que apaga o retrato de um rival bloqueado em silhueta (modulate da imagem).
const COR_SILHUETA := Color(0.07, 0.09, 0.14, 1.0)


## Caminho da imagem de um rival num enquadramento ("rosto" ou "corpo").
static func caminho(id: String, enquadramento: String) -> String:
	return PASTA + "%s_%s.webp" % [id, enquadramento]


## Imagem do rival (null se ainda não foi gerada).
static func textura(npc: NpcDados, enquadramento := "rosto") -> Texture2D:
	if npc == null:
		return null
	var c := caminho(npc.id, enquadramento)
	return load(c) as Texture2D if ResourceLoader.exists(c) else null


static var _recortes := {}


## A mesma imagem cortada em volta do que não é transparente (quadrado, com `margem` de folga): retratos de criatura
## com o bicho pequeno no meio do quadro enchem a moldura. Guarda em cache por caminho.
static func recorte_justo(tex: Texture2D, margem := 0.1) -> Texture2D:
	if tex == null:
		return null
	var chave := tex.resource_path
	if chave != "" and _recortes.has(chave):
		return _recortes[chave]
	var img := tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	var usado := img.get_used_rect()
	if usado.size.x <= 0 or usado.size.y <= 0:
		return tex
	var lado := float(maxi(usado.size.x, usado.size.y)) * (1.0 + margem)
	var centro := Vector2(usado.position) + Vector2(usado.size) * 0.5
	var regiao := Rect2(centro - Vector2(lado, lado) * 0.5, Vector2(lado, lado))
	regiao = regiao.intersection(Rect2(Vector2.ZERO, Vector2(img.get_size())))
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = regiao
	if chave != "":
		_recortes[chave] = atlas
	return atlas


## Retrato já gerado de uma espécie de criatura ("rosto" ou "corpo"), recortado justo (null se não existe).
static func criatura(especie: MonstroDados, enquadramento := "rosto") -> Texture2D:
	if especie == null:
		return null
	var c := RetratoMonstro.caminho_assado(String(especie.id), enquadramento)
	return recorte_justo(load(c) as Texture2D) if ResourceLoader.exists(c) else null
