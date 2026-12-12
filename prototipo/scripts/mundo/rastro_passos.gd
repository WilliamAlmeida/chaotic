class_name RastroPassos
extends Node3D
## Rastro de passos luminosos até o objetivo (playtest de 2026-12-12: "se eu não vejo o portal, o objetivo não faz
## sentido; um caminho iluminado, como passos, que qualquer criança segue"). Pegadas no chão, esquerda e direita,
## do Explorador até o ponto do objetivo atual. Aparece em PULSOS (2º playtest do dia: "ela tinha que mostrar uma
## vez e depois sumir; depois de um tempo mostra de novo, e não se reconstruir cada vez que eu ando"): o caminho é
## calculado uma vez, as pegadas acendem em sequência até o destino, ficam um tempo e apagam em ordem; depois de
## `intervalo_repeticao` sem chegar, um novo pulso sai de onde o Explorador estiver. Mudar o objetivo dispara na hora.
## Quem diz o destino é a raiz da cena (`fonte.ponto_objetivo() -> Node3D`, null = sem rastro). O caminho segue a
## malha de navegação quando ela existe (Região) e é reto sem ela (Salão). Some perto do destino.
## Só desenha: não consome entrada nem mexe no Explorador.

## Distância (m) entre duas pegadas seguidas.
@export var passo := 0.85
## Afastamento lateral (m) de cada pegada em relação à linha do caminho.
@export var bitola := 0.19
## Onde começa (m à frente do Explorador) e onde termina (m antes do destino).
@export var folga_inicio := 1.2
@export var folga_fim := 1.4
## Comprimento máximo do rastro (m): longe, mostra só o começo (ele anda junto com o Explorador).
@export var alcance := 45.0
## Perto assim do destino (m, no plano), o rastro some.
@export var raio_chegada := 3.0
## Atraso (s) entre uma pegada acender e a seguinte.
@export var atraso_por_pegada := 0.07
## Quanto tempo (s) cada pegada fica acesa depois de acender.
@export var duracao_visivel := 4.0
## Espera (s) entre o fim de um pulso e o próximo.
@export var intervalo_repeticao := 12.0
## Rapidez (1/s) do sumiço geral ao chegar (ou ao perder o objetivo).
@export var rapidez_fade := 3.0
## Cor das pegadas.
@export var cor := Color(1.0, 0.78, 0.22)

## Quem anda (o rastro sai dele).
var explorador: Node3D
## Raiz da cena: precisa de ponto_objetivo() -> Node3D.
var fonte: Node

var _malha: MultiMeshInstance3D
var _multi := MultiMesh.new()
var _material := ShaderMaterial.new()
## Quantos pulsos já saíram (para teste e depuração).
var pulsos := 0

var _opacidade := 0.0
var _ativo := false
var _destino_ant := Vector3.INF
var _no_destino_ant: Node3D
## Tempo (s) desde o início do pulso atual e até o próximo.
var _tempo_pulso := 1000.0
var _ate_proximo := 0.0
## Posições das pegadas desenhadas (o servidor de renderização sem tela não guarda as do MultiMesh).
var _posicoes := PackedVector3Array()

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.78, 0.22, 1.0);
uniform float opacidade = 1.0;
// Segundos desde o início do pulso; cada pegada acende em dados.r e fica `duracao` acesa.
uniform float tempo = 1000.0;
uniform float duracao = 4.0;

varying vec4 dados;

void vertex() {
	dados = INSTANCE_CUSTOM;
}

float elipse(vec2 p, vec2 c, vec2 r) {
	return length((p - c) / r);
}

// Pegada (ponta em -V): planta, calcanhar e quatro dedos, com o arco puxado para dentro (dados.b = lado).
// Devolve a distância normalizada até a borda (<1 dentro).
float pegada(vec2 uv, float lado) {
	vec2 p = uv - vec2(0.5);
	p.x *= lado;
	float d = elipse(p, vec2(0.03, -0.08), vec2(0.26, 0.2));
	d = min(d, elipse(p, vec2(-0.01, 0.26), vec2(0.19, 0.15)));
	d = min(d, elipse(p, vec2(-0.13, -0.33), vec2(0.075, 0.08)));
	d = min(d, elipse(p, vec2(-0.02, -0.37), vec2(0.07, 0.075)));
	d = min(d, elipse(p, vec2(0.09, -0.35), vec2(0.06, 0.065)));
	d = min(d, elipse(p, vec2(0.18, -0.29), vec2(0.05, 0.055)));
	return d;
}

void fragment() {
	float d = pegada(UV, dados.b);
	// Miolo claro, contorno escuro (como o traço do resto da arte) e um brilho fraco em volta.
	float miolo = 1.0 - smoothstep(0.78, 0.9, d);
	float contorno = 1.0 - smoothstep(1.12, 1.24, d);
	float halo = (1.0 - smoothstep(1.24, 2.1, d)) * 0.35;
	// Pulso: a pegada acende no seu atraso (dados.r) com um clarão, fica acesa e apaga em ordem.
	float t = tempo - dados.r;
	float janela = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(duracao, duracao + 0.6, t));
	float pico = exp(-max(t, 0.0) * 3.0);
	vec3 claro = mix(cor.rgb, vec3(1.0, 0.98, 0.9), 0.35 + 0.65 * pico);
	vec3 escuro = vec3(0.1, 0.06, 0.2);
	ALBEDO = mix(mix(cor.rgb, escuro, step(0.5, contorno - miolo)), claro, miolo);
	ALPHA = max(max(miolo, contorno * 0.85), halo * (0.6 + 0.4 * pico)) * dados.g * opacidade * janela;
}
"""


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.56, 0.84)
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_custom_data = true
	# As pegadas mudam de lugar o tempo todo: uma caixa grande fixa evita que o recorte use uma área velha.
	_multi.custom_aabb = AABB(Vector3(-1000, -100, -1000), Vector3(2000, 200, 2000))
	_multi.mesh = plano
	var shader := Shader.new()
	shader.code = SHADER
	_material.shader = shader
	_material.set_shader_parameter(&"cor", cor)
	_material.set_shader_parameter(&"opacidade", 0.0)
	_material.set_shader_parameter(&"duracao", duracao_visivel)
	plano.material = _material
	_malha = MultiMeshInstance3D.new()
	_malha.name = "Pegadas"
	_malha.multimesh = _multi
	_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Pegadas paradas entre pulsos: sem interpolação de física (evita o aviso de MultiMesh fora do passo de física).
	_malha.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.render_priority = 2
	add_child(_malha)


## Cria e liga o rastro (a raiz da cena chama no _ready).
static func criar(p_explorador: Node3D, p_fonte: Node) -> RastroPassos:
	var r := RastroPassos.new()
	r.name = "RastroPassos"
	r.explorador = p_explorador
	r.fonte = p_fonte
	return r


## true enquanto há rastro para mostrar (destino e longe dele).
func ativo() -> bool:
	return _ativo


## true enquanto alguma pegada do pulso atual está acesa.
func visivel() -> bool:
	return _ativo and n_pegadas() > 0 and _tempo_pulso < duracao_pulso()


## Duração (s) de um pulso inteiro: a última pegada acende e fica `duracao_visivel`.
func duracao_pulso() -> float:
	return float(maxi(n_pegadas() - 1, 0)) * atraso_por_pegada + duracao_visivel + 0.6


## Quantas pegadas o pulso atual tem.
func n_pegadas() -> int:
	return _multi.visible_instance_count


## Posição (mundo) da pegada i.
func pegada(i: int) -> Vector3:
	return _posicoes[i]


func _process(delta: float) -> void:
	var destino := _destino()
	_ativo = destino != null and _longe_de(destino)
	_opacidade = move_toward(_opacidade, 1.0 if _ativo else 0.0, delta * rapidez_fade)
	_material.set_shader_parameter(&"opacidade", _opacidade)
	_tempo_pulso += delta
	_material.set_shader_parameter(&"tempo", _tempo_pulso)
	if not _ativo:
		_no_destino_ant = destino
		if _opacidade <= 0.0:
			_multi.visible_instance_count = 0
			_posicoes.clear()
			_ate_proximo = 0.0 # ao voltar a ter destino, mostra na hora
		return
	var mudou := destino != _no_destino_ant or destino.global_position.distance_to(_destino_ant) > 0.5
	_ate_proximo -= delta
	if mudou or _ate_proximo <= 0.0:
		_no_destino_ant = destino
		_destino_ant = destino.global_position
		pulsar(destino.global_position)


## Novo pulso: calcula o caminho de onde o Explorador está até `ate`, congela as pegadas e acende em sequência.
func pulsar(ate: Vector3) -> void:
	recalcular(ate)
	pulsos += 1
	_tempo_pulso = 0.0
	_material.set_shader_parameter(&"tempo", 0.0)
	_ate_proximo = duracao_pulso() + intervalo_repeticao


## Recalcula as pegadas do Explorador até `ate`.
func recalcular(ate: Vector3) -> void:
	var caminho := _caminho(explorador.global_position, ate)
	var pontos := _amostrar(caminho)
	if _multi.instance_count < pontos.size():
		_multi.instance_count = maxi(pontos.size(), 64)
	var espaco := get_world_3d().direct_space_state
	var consulta := PhysicsRayQueryParameters3D.new()
	consulta.collision_mask = Camadas.TERRENO
	var total: int = pontos.size()
	_posicoes.resize(total)
	for i in total:
		var p: Dictionary = pontos[i]
		var pos: Vector3 = p["pos"]
		consulta.from = pos + Vector3.UP * 1.5
		consulta.to = pos + Vector3.DOWN * 3.0
		var acerto := espaco.intersect_ray(consulta)
		var chao: Vector3 = (acerto["position"] as Vector3) if not acerto.is_empty() else pos
		var frente: Vector3 = p["frente"]
		var base := Basis(Vector3.UP, atan2(-frente.x, -frente.z)) # a ponta (-Z da placa) aponta para a frente
		_posicoes[i] = chao + Vector3.UP * 0.07 # acima dos enfeites do piso (lente do centro do Salão)
		_multi.set_instance_transform(i, Transform3D(base, _posicoes[i]))
		# Mais fraca nas duas primeiras e nas últimas; r = atraso para acender no pulso.
		var fade: float = clampf(float(i + 1) / 2.0, 0.0, 1.0) * clampf(float(total - 1 - i) / 3.0 + 0.4, 0.0, 1.0)
		_multi.set_instance_custom_data(i, Color(float(i) * atraso_por_pegada, fade, float(p["lado"]), 0.0))
	_multi.visible_instance_count = total


func _destino() -> Node3D:
	if fonte == null or explorador == null or not fonte.has_method(&"ponto_objetivo"):
		return null
	var d: Variant = fonte.call(&"ponto_objetivo")
	return d as Node3D if d is Node3D and is_instance_valid(d) else null


func _longe_de(destino: Node3D) -> bool:
	var a := explorador.global_position
	var b := destino.global_position
	return Vector2(a.x - b.x, a.z - b.z).length() > raio_chegada


## Caminho pela navegação (quando a cena tem malha assada) ou reto.
func _caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	var mapa := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(mapa) > 0 and not NavigationServer3D.map_get_regions(mapa).is_empty():
		var p := NavigationServer3D.map_get_path(mapa, de, ate, true)
		if p.size() >= 2:
			return p
	return PackedVector3Array([de, ate])


## Pegadas ao longo do caminho: [{pos, frente, dist, lado}], de folga_inicio até folga_fim antes do destino.
func _amostrar(caminho: PackedVector3Array) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var total := 0.0
	for i in range(1, caminho.size()):
		total += _plano(caminho[i] - caminho[i - 1]).length()
	var fim: float = minf(total - folga_fim, alcance)
	var d := folga_inicio
	var lado := 1.0
	var seg := 1
	var andado := 0.0
	while d <= fim and seg < caminho.size():
		var a := caminho[seg - 1]
		var b := caminho[seg]
		var comp := _plano(b - a).length()
		if andado + comp < d:
			andado += comp
			seg += 1
			continue
		var t := (d - andado) / maxf(comp, 0.001)
		var frente := _plano(b - a).normalized()
		var lateral := Vector3(-frente.z, 0.0, frente.x)
		var pos := a.lerp(b, t) + lateral * bitola * lado
		r.append({"pos": pos, "frente": frente, "dist": d, "lado": lado})
		lado = -lado
		d += passo
	return r


static func _plano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
