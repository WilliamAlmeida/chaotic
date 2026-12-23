class_name VisitaGuardioes
extends Node3D
## Os seis Guardiões no Observatório, no final: vieram ver a ilha responder. Ficam em meia-lua, de frente para o
## Leitor, que está junto da luneta. Existe só durante a cena; na Arena, cada um continua na sua base.

## Lugar de cada um no espaço do Observatório (x, z): numa meia-lua em volta do Leitor.
const LUGARES := {
	"vigia": Vector2(1.18, 2.47), "duelista": Vector2(2.22, 3.15), "andarilha": Vector2(3.46, 3.35),
	"mestre": Vector2(4.66, 3.02), "campeao": Vector2(5.63, 2.24), "novato": Vector2(6.2, 1.13),
}
## Onde o Leitor espera.
const LEITOR := Vector2(3.3, 0.35)

var _figuras := {}


static func criar(observatorio: Node3D, chao: float) -> VisitaGuardioes:
	var v := VisitaGuardioes.new()
	v.name = "VisitaGuardioes"
	observatorio.add_child(v)
	v.position.y = chao
	for npc in Dados.npcs_em_ordem():
		var f := FiguraDuelista.do_npc(npc)
		if f == null or not LUGARES.has(npc.id):
			continue
		f.fase = npc.posicao_escada * 1.7
		v.add_child(f)
		var p: Vector2 = LUGARES[npc.id]
		f.position = Vector3(p.x, 0, p.y)
		f.rotation.y = OuvinteCenas.rumo(f.position, Vector3(LEITOR.x, 0, LEITOR.y))
		v._figuras[npc.id] = f
	return v


func figura(id: String) -> FiguraDuelista:
	return _figuras.get(id) as FiguraDuelista


## Vira `de` para `para` (a Duelista e a Andarilha, enfim de frente).
func olhar(de: String, para: String) -> void:
	var f := figura(de)
	var alvo := f.rotation.y + wrapf(OuvinteCenas.rumo(f.position, figura(para).position) - f.rotation.y, -PI, PI)
	create_tween().tween_property(f, ^"rotation:y", alvo, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
