class_name EntradaBestiario
extends RefCounted
## Uma linha do Bestiário: a espécie, se já foi escaneada, a melhor carta que o jogador tem dela, as regiões onde
## aparece e quais habilidades inatas já foram registradas. Só dados, montada por RegrasBestiario.montar.

## Espécie do catálogo.
var especie: MonstroDados
## Id da espécie (nome do arquivo em dados/monstros/).
var id: StringName = &""
## O jogador tem ao menos uma carta dela.
var escaneada := false
## A melhor carta (maior soma de atributos; empate: auge, normal, ferida). null se não escaneada.
var melhor: ScanDados
## Quantas cartas dela o jogador tem.
var cartas := 0
## Regiões onde ela aparece (ids de RegrasViagem.REGIOES, na ordem do mapa).
var regioes: Array[StringName] = []
## Região da pista mostrada enquanto não foi escaneada (a da facção dela, se ela aparece lá).
var regiao_pista: StringName = &""
## A anciã desta espécie já foi escaneada.
var ancia_vista := false
## Ids dos poderes-assinatura desta espécie que já estão registrados na coleção.
var registradas: Array[StringName] = []


## true se o poder (assinatura da espécie) já foi registrado.
func poder_registrado(poder: PoderDados) -> bool:
	return poder != null and registradas.has(StringName(poder.id))
