class_name AjustesEntrada
extends Resource
## Entrada de controle. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"entrada").

## Zona morta dos eixos analógicos.
@export_range(0.0, 1.0) var zona_morta := 0.2
