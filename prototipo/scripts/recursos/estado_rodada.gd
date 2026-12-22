class_name EstadoRodada
extends Resource
## Como a arena fica numa rodada (arenas-e-locais-vivos.md, regra 12). Fica em ArrumacaoDados.rodadas, sempre na mesma ordem,
## para o jogador poder aprender. O que não estiver aqui continua como na 1ª rodada.

## Aviso no começo da rodada, em palavras de jogador ("A maré subiu!").
@export var titulo := ""
## Quanto o raio de cada tipo de perigo da arena aumenta (tipo -> fator).
@export var escala_perigos: Dictionary[String, float] = {}
## Perigos que só existem nesta rodada (o lugar sai do sorteio da luta).
@export var perigos_extras: Array[PecaArrumacao] = []
## Tempo (s) entre uma armadilha e outra disparar sozinha, uma de cada vez (0 = só com golpe).
@export var armadilhas_sozinhas := 0.0
## Fator da resistência dos pilares instáveis.
@export var mult_resistencia := 1.0
## Liga o vento mesmo num Local sem vento, e fator do intervalo entre as rajadas.
@export var vento := false
@export var mult_intervalo_vento := 1.0
## Partículas a mais no ar (tema de ParticulasAmbiente; "" = nenhuma). Só visual.
@export var particulas := ""
