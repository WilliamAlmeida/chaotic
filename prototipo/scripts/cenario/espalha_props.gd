@tool
class_name EspalhaProps
extends MultiMeshInstance3D
## Espalha cópias de uma forma do cenário (FormasCenario) em volta da arena num único MultiMesh:
## árvores, rochas, cristais, montanhas no horizonte, peças da borda... Sem colisão e sem sombra.
## A posição sai de um gerador próprio com semente fixa (a mesma arena é sempre igual).

## ALEATORIA: giro sorteado. PARA_O_CENTRO: a frente (+Z) da forma olha para a arena, então o
## comprimento dela (eixo X) acompanha o anel (muretas, amuradas, painéis). TANGENTE: a frente
## segue o anel e o comprimento aponta para o centro.
enum Orientacao { ALEATORIA, PARA_O_CENTRO, TANGENTE }

@export_tool_button("Regerar", "Reload") var _botao_regerar: Callable = montar
## Nome da forma em FormasCenario.FORMAS.
@export var forma := "rocha"
@export var semente := 1
@export_range(1, 400) var quantidade := 12
@export_group("Onde")
@export var raio_min := 26.0
@export var raio_max := 40.0
## Setor (graus). 0 = +X, 90 = +Z (lado do jogador), 270 = -Z (fundo visto no início da luta).
@export var angulo_inicio := 0.0
@export var angulo_fim := 360.0
## Espaça por igual ao longo do setor (borda, postes) em vez de sortear.
@export var em_anel := false
## Segue a altura do Relevo irmão; fora dele vale y = 0.
@export var seguir_relevo := true
@export var caminho_relevo := NodePath("../Relevo")
## Só planta onde o relevo está nesta faixa de altura (ex.: fora da água).
@export var relevo_min := -1000.0
@export var relevo_max := 1000.0
## Soma à altura (negativo enterra).
@export var deslocamento_y := 0.0
## Sobe ao acaso até este tanto a mais (nuvens e ilhas flutuantes em alturas diferentes).
@export var deslocamento_y_variacao := 0.0
@export_group("Tamanho e giro")
@export var escala_min := 1.0
@export var escala_max := 1.4
## Multiplicador só da altura (variar o porte sem engordar).
@export var altura_min := 1.0
@export var altura_max := 1.0
@export var orientacao := Orientacao.ALEATORIA
## Giro extra em torno de Y (graus), somado à orientação.
@export var giro_extra := 0.0
@export_range(0.0, 60.0) var inclinacao_max := 0.0
@export_group("Aparência")
@export var cor_a := Color(0.5, 0.5, 0.5)
@export var cor_b := Color(0.3, 0.5, 0.3)
@export var cor_c := Color(1.0, 0.9, 0.5)
## Quanto cada cópia escurece ao acaso (0 = todas iguais).
@export_range(0.0, 0.5) var variacao_cor := 0.14
@export var contorno := true
@export var forca_emissao := 2.0
@export var cor_sombra := Color(0.5, 0.47, 0.66)
## Variante da malha (muda os detalhes sorteados da forma).
@export var semente_forma := 0
## Tufos macios e transparentes na cor A (névoa baixa, fumaça) em vez do cel shading.
@export var nevoa := false
@export_range(0.0, 1.0) var opacidade_nevoa := 0.35


func _ready() -> void:
	montar()


func _validate_property(propriedade: Dictionary) -> void:
	if propriedade.name == "forma":
		propriedade.hint = PROPERTY_HINT_ENUM
		propriedade.hint_string = ",".join(FormasCenario.FORMAS)


## Sorteia as posições e monta o MultiMesh (chamado no _ready e pelo botão do inspetor).
func montar() -> void:
	var relevo: Relevo = null
	if seguir_relevo:
		relevo = get_node_or_null(caminho_relevo) as Relevo
	var g := RandomNumberGenerator.new()
	g.seed = semente
	var transformacoes: Array[Transform3D] = []
	var tons := PackedColorArray()
	var a0 := deg_to_rad(angulo_inicio)
	var a1 := deg_to_rad(angulo_fim)
	var tentativas := quantidade if em_anel else quantidade * 8
	for n in tentativas:
		if transformacoes.size() >= quantidade:
			break
		var ang := g.randf_range(a0, a1)
		var raio := sqrt(lerpf(raio_min * raio_min, raio_max * raio_max, g.randf()))
		if em_anel:
			ang = lerpf(a0, a1, (n + 0.5 + g.randf_range(-0.2, 0.2)) / quantidade)
			raio = g.randf_range(raio_min, raio_max)
		var x := cos(ang) * raio
		var z := sin(ang) * raio
		var escala := g.randf_range(escala_min, escala_max)
		var alto := g.randf_range(altura_min, altura_max)
		var giro := g.randf() * TAU
		var tombo := Vector2(g.randf_range(-1.0, 1.0), g.randf_range(-1.0, 1.0)) * deg_to_rad(inclinacao_max)
		var tom := 1.0 - g.randf() * variacao_cor
		var puxa := g.randf_range(0.0, 0.06) * signf(variacao_cor)
		var y := 0.0
		if relevo:
			y = relevo.altura_em(x, z)
			if y < relevo_min or y > relevo_max:
				continue
		match orientacao:
			Orientacao.PARA_O_CENTRO:
				giro = atan2(-x, -z)
			Orientacao.TANGENTE:
				giro = atan2(-x, -z) + PI * 0.5
		giro += deg_to_rad(giro_extra)
		var base := Basis.from_euler(Vector3(tombo.x, giro, tombo.y)) * Basis.from_scale(Vector3(escala, escala * alto, escala))
		y += deslocamento_y + g.randf() * deslocamento_y_variacao
		transformacoes.append(Transform3D(base, Vector3(x, y, z)))
		tons.append(Color(tom - puxa, tom, tom - puxa * 0.5))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = FormasCenario.malha(forma, cor_a, cor_b, cor_c, semente_forma)
	multi.instance_count = transformacoes.size()
	for i in transformacoes.size():
		multi.set_instance_transform(i, transformacoes[i])
		multi.set_instance_color(i, tons[i])
	multimesh = multi
	if nevoa:
		material_override = FormasCenario.material_nevoa(cor_a, opacidade_nevoa)
	else:
		material_override = FormasCenario.material(contorno, forca_emissao, cor_sombra)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
