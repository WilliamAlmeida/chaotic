class_name Captura
extends RefCounted
## Gravação das capturas das ferramentas (evidência em production/qa/evidence). Desde 2026-12-13 as capturas são
## WebP com perda (qualidade 85) em vez de PNG: a pasta de evidência passava de 400 MB. As ferramentas continuam
## montando os nomes com ".png"; `webp` troca a extensão na hora de gravar.

## Qualidade do WebP com perda (0 a 1).
const QUALIDADE := 0.85


## `caminho` com a extensão trocada para .webp.
static func webp(caminho: String) -> String:
	if caminho.get_extension().to_lower() == "png":
		return caminho.get_basename() + ".webp"
	return caminho if caminho.get_extension() != "" else caminho + ".webp"
