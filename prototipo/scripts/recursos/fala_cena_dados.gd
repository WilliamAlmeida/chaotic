class_name FalaCenaDados
extends Resource
## Uma fala dentro de uma cena de câmera: quem fala, o texto da legenda e o id da voz gravada. O arquivo da voz fica em
## res://audio/vozes/<idioma>/<voz>.ogg (AjustesCena.caminho_voz): traduzir é gravar o mesmo id na pasta do idioma.

## Nome mostrado na legenda ("" = narração sem nome).
@export var quem := "Lume"
@export_multiline var texto := ""
## Id da voz; &"" = só legenda.
@export var voz: StringName = &""
