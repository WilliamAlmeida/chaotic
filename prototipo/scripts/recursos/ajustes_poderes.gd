class_name AjustesPoderes
extends Resource
## Poderes e recargas. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"poderes").

## Origem: protótipo (Regras/Lutador).
## Faixa da recarga das assinaturas (s).
@export var recarga_assinatura_min := 6.0
@export var recarga_assinatura_max := 12.0

## Duração do anúncio do poder da criatura (s). Origem: story dados-de-cartas/002 / poderes-assinatura.md (0,6).
@export var anuncio_duracao := 0.6
