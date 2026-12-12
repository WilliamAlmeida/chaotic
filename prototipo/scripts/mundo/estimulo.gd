class_name Estimulo
extends RefCounted
## Estímulo de provocação (design/gdd/provocacao-e-estimulos.md, regras 1–2): a Provocação emite, a IA de criatura
## consome. Só dados. Tipos `som` (pedra que cai), `impacto_direto` (pedra que acerta) e `elemento` (eco usado);
## `estrondo` e `isca` entram com as armadilhas e as iscas.

const SOM: StringName = &"som"
const IMPACTO_DIRETO: StringName = &"impacto_direto"
## Eco usado (travessia-e-bloqueios.md, A3): no ponto do eco, nunca no explorador.
const ELEMENTO: StringName = &"elemento"

var tipo: StringName = SOM
## Onde o estímulo aconteceu (ponto de queda da pedra).
var posicao := Vector3.ZERO
## Intensidade base do tipo (0 a 1).
var intensidade := 0.0
## Raio (m); 0 no impacto_direto (só a criatura atingida recebe, com d = 0).
var raio := 0.0
## Só o impacto_direto tem origem: a posição do explorador ao arremessar.
var tem_origem := false
var origem := Vector3.ZERO
## Elemento do estímulo `elemento` (&"brasa", &"mare"...; &"" nos outros tipos).
var elemento: StringName = &""


static func criar(p_tipo: StringName, p_posicao: Vector3, p_intensidade: float, p_raio: float,
		p_tem_origem: bool = false, p_origem: Vector3 = Vector3.ZERO) -> Estimulo:
	var e := Estimulo.new()
	e.tipo = p_tipo
	e.posicao = p_posicao
	e.intensidade = p_intensidade
	e.raio = p_raio
	e.tem_origem = p_tem_origem
	e.origem = p_origem
	return e
