class_name FalaDados
extends Resource
## Uma fala do companheiro (design/conteudo/narrativa-exploracao.md): o gatilho que a dispara, os textos em rodízio,
## a prioridade e o intervalo antes de poder repetir. Os textos aceitam marcas trocadas na hora: {especie},
## {regiao}, {clima}, {poder}.

## Evento do mundo que dispara a fala (ex.: &"especie_nova"; lista em OuvinteCompanheiro.GATILHOS).
@export var gatilho: StringName = &""
## Variações do texto, usadas em rodízio. Uma ou duas linhas cada.
@export_multiline var textos: PackedStringArray = []
## Fala urgente (perigo): passa por cima do intervalo mínimo entre falas.
@export var urgente := false
## Segundos antes de este gatilho poder falar de novo.
@export_range(0.0, 600.0) var intervalo := 60.0
## Fala de "primeira vez": só uma vez por sessão (por chave: o gatilho mais a {especie} ou {regiao}).
@export var uma_vez := false
