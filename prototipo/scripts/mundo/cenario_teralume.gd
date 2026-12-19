class_name CenarioTeralume
extends Node3D
## Cenário do mundo de Teralume (mundo-de-teralume.md, "Regiões") e das cenas próprias de cada região (plano de
## regiões, E2). Usa as formas e materiais das arenas (FormasCenario, Liquido), sem editá-los, para a região parecer
## o lugar de onde a arena do Local foi tirada. Tudo é montado no _ready, com geradores de semente fixa (o mundo é
## sempre igual), pelas peças em scripts/mundo/cenario/, nesta ordem (a ordem importa: os lugares ocupados por peças
## com colisão passam de uma para a outra):
##   MarcosTeralume → AguaTeralume → EnfeitesTeralume → PaisagemTeralume → MoitasTeralume → LimiteTeralume.
## O que é só de Teralume (marcos, lago, paisagem, capim, trilhas, anel do limite) só entra com a geografia de
## Teralume; a lava, a água das regiões e o limite quadrado vêm da geografia da cena (a do Terreno irmão).

## Materiais dos marcos (shaders/mundo_marco.gdshader); o ClimaTeralume pinta a atmosfera deles com a cor da névoa.
var materiais_marco: Array[ShaderMaterial] = []

var _ctx: ContextoCenario


func _ready() -> void:
	var terreno := get_node_or_null(^"../Terreno") as TerrenoTeralume
	var geo: GeografiaRegiao = terreno.geografia if terreno != null and terreno.geografia != null else GeografiaTeralume.new()
	var grade: GradeAltura = terreno.grade if terreno != null and terreno.grade != null else TerrenoTeralume.carregar_grade(geo)
	_ctx = ContextoCenario.new(self, geo, grade)
	var teralume := _ctx.e_teralume()
	var marcos := MarcosTeralume.new(_ctx)
	var agua := AguaTeralume.new(_ctx)
	if teralume:
		marcos.montar_teralume()
		agua.montar_teralume()
	else:
		marcos.montar_regiao()
	materiais_marco = marcos.materiais
	agua.montar_lava(geo.lava())
	if not teralume:
		agua.montar_regiao(geo.agua())
	EnfeitesTeralume.new(_ctx).montar()
	var limite := LimiteTeralume.new(_ctx)
	if teralume:
		PaisagemTeralume.new(_ctx).montar()
		MoitasTeralume.new(_ctx).montar()
		limite.montar_anel()
	else:
		limite.montar_quadrado(geo.meio_util())
	# Frente G5: miudezas do chão e o resto do ambiente vivo (scripts/mundo/ambiente/).
	AmbienteCenario.montar(_ctx)


## Altura do chão (a mesma da malha).
func altura(x: float, z: float) -> float:
	return _ctx.grade.altura_em(x, z)
