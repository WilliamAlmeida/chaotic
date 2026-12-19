class_name CamadaEnfeite
extends Resource
## Uma camada de enfeites do cenário do mundo (EnfeitesTeralume): uma forma de FormasCenario espalhada por sorteio
## de semente fixa numa faixa de raio da região. Fica dentro de uma TabelaEnfeites (res://dados/enfeites/<regiao>.tres).
## Faixas são min/max em floats separados (não Vector2, que é de 32 bits e mudaria o sorteio).

## Forma de FormasCenario (arvore, rocha, cristal...).
@export var forma := ""
## Quantas instâncias em Teralume (as cenas de região multiplicam por GeografiaRegiao.densidade()).
@export var n := 0
## Semente do sorteio (o mundo é sempre igual); também vai no nome do nó da camada.
@export var semente := 1
## Variante da forma em FormasCenario.malha (0 = a padrão).
@export var semente_forma := 0

@export_group("Lugar")
## Faixa de raio (m) a partir do centro de Teralume (nas cenas de região, o raio virtual do perfil).
@export var r_min := 0.0
@export var r_max := 170.0
## Peso mínimo da região no ponto (MapaTeralume / GeografiaRegiao.pesos).
@export var peso := 0.7
## normal.y mínima do chão (0 = qualquer inclinação).
@export var inclinacao := 0.0
## Fica fora das trilhas da Clareira até os Nós.
@export var trilha := false
## Fica fora dos corredores de vista da Clareira para os marcos (TrilhasTeralume.na_vista).
@export var vista := false
## Em relação ao cânion da Colmeia: qualquer lugar, só fora (com folga) ou só dentro.
@export_enum("qualquer", "fora", "dentro") var canion := "qualquer"

@export_group("Forma")
## Escala uniforme [min, max].
@export var escala_min := 1.0
@export var escala_max := 1.0
## Fator extra da altura (y) [min, max].
@export var alto_min := 1.0
@export var alto_max := 1.0
## Quanto a peça afunda no chão (m, em escala 1; negativo = afunda).
@export var afundar := 0.0
## Altura extra (m) [min, max], sem escala (nuvens).
@export var y_extra_min := 0.0
@export var y_extra_max := 0.0
## Inclinação máxima (graus) sorteada em X e Z.
@export var tombo := 0.0

@export_group("Aparência")
@export var cor_a := Color(0, 0, 0)
@export var cor_b := Color(0, 0, 0)
@export var cor_c := Color(0, 0, 0)
@export var contorno := true
@export var emissao := 2.0
## Material de névoa translúcida (nuvens) em vez do material de cenário.
@export var nevoa := false
@export var opacidade := 0.3
## Distância (m) em que a camada some (0 = não some).
@export var alcance := 0.0

@export_group("Colisão")
## Raio da colisão em escala 1 (0 = sem colisão). Com colisão, o lugar fica ocupado para os próximos enfeites.
@export var raio_col := 0.0
@export var alto_col := 3.0
## Colisão no corpo `Finos` (grupo `fino`: a câmera não encolhe atrás deles).
@export var fino := false
## Colisão só nas instâncias grandes (playtest 2026-12-12), sem ocupar o lugar: raio, altura e escala mínima.
## col_grande_raio = 0 desliga.
@export var col_grande_raio := 0.0
@export var col_grande_alto := 0.0
@export var col_grande_escala_min := 0.0
