class_name EfeitoTerreno
extends Resource
## Efeito que um poder deixa no terreno (Marco B). Por ora é só o contêiner tipado de PoderDados.efeito_terreno.

## Tipo do efeito (&"chama", &"lama"...); o conteúdo entra no Marco B.
@export var tipo: StringName = &""
## Duração em segundos.
@export var duracao := 0.0
