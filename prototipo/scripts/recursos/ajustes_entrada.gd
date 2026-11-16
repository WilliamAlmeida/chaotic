class_name AjustesEntrada
extends Resource
## Entrada de controle. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"entrada").

## Zona morta dos eixos analógicos. Origem: entrada-e-controle.md (hoje 0,35; proposta 0,2 em aberto).
@export_range(0.0, 1.0) var zona_morta := 0.35
## Zona morta de dispositivo genérico. Origem: story dados-de-cartas/002 (0,3).
@export_range(0.0, 1.0) var zona_morta_dispositivo := 0.3
## Analógico a partir daqui conta como correr. Origem: entrada-e-controle.md (>= 0,9).
@export_range(0.0, 1.0) var limiar_correr := 0.9
