class_name AjustesPoderes
extends Resource
## Poderes e recargas. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"poderes").

## Origem: protótipo (Regras/Lutador).
## Faixa da recarga das assinaturas (s).
@export var recarga_assinatura_min := 6.0
@export var recarga_assinatura_max := 12.0

## Duração do anúncio do poder da criatura (s). Origem: story dados-de-cartas/002 / poderes-assinatura.md (0,6).
@export var anuncio_duracao := 0.6

@export_group("Recarga (poderes-assinatura.md, recarga_poder)")
## Recarga usada quando o PoderDados não define recarga_base (meio da faixa 6–12 s, A3).
@export var recarga_base_padrao := 9.0
## mult_slot da 2ª assinatura (A3: ×1,5); a 1ª usa 1.
@export var mult_slot_segunda := 1.5
## Fator de Mente: max(fator_mente_min; 1 − mente × fator_mente_por_ponto).
@export var fator_mente_min := 0.4
@export var fator_mente_por_ponto := 0.004
## Recarga da criatura no auge (ADR-0009 §6: ×0,8).
@export var fator_recarga_auge := 0.8
