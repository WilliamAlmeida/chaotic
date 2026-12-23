class_name CenaDados
extends Resource
## Uma cena de câmera: o id (gravado em EstadoJogo.cenas_vistas), os planos em ordem e o som de fundo dela.
## Arquivos em res://dados/cenas/<id>.tres.

const PASTA := "res://dados/cenas/"

@export var id: StringName = &""
@export var planos: Array[PlanoDados] = []
## Som de fundo (id da tabela do Som) que toca uma vez no começo; &"" = nenhum.
@export var som: StringName = &""
## Marco da região (x, z no mundo) para os planos com alvo &"marco".
@export var marco := Vector2.ZERO
## Fala do Lume no balão, já com o controle devolvido ("" = nenhuma) e a voz dela.
@export var fala_depois: FalaCenaDados
@export_group("Para quem viu")
## Planos a mais para quem já viu a cena `extra_marca`, a partir do lugar `extra_em` da lista.
@export var extra_marca: StringName = &""
@export var extra_em := 0
@export var extra_planos: Array[PlanoDados] = []


## Esta cena para um save com estas `vistas`: com os planos a mais, se for o caso.
func para(vistas: Array[StringName]) -> CenaDados:
	if extra_planos.is_empty() or not vistas.has(extra_marca):
		return self
	var c := duplicate() as CenaDados
	c.planos = planos.slice(0, extra_em) + extra_planos + planos.slice(extra_em)
	c.extra_planos = []
	return c


## Cena pelo id; null se não existe (região ou rival ainda sem cena).
static func do_id(p_id: StringName) -> CenaDados:
	var caminho := PASTA + String(p_id) + ".tres"
	return load(caminho) as CenaDados if ResourceLoader.exists(caminho) else null
