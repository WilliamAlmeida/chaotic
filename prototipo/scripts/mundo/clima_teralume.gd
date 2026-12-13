class_name ClimaTeralume
extends Node3D
## Visual do tempo e do clima no mundo de Teralume (mundo-de-teralume.md; tempo-e-clima.md, regra 8 e Visual/Audio
## Requirements). Três misturas suaves alimentam o céu, o sol, a luz ambiente, a névoa, o brilho e as partículas:
## - região: pesos de MapaTeralume no ponto do jogador (cruzar uma faixa muda o ambiente em ~`tempo_regiao` s);
## - clima de cada região: o sorteado pelo RelogioMundo (transição de AjustesTempo.transicao_visual, 30 s);
## - período: amanhecer, dia, entardecer, noite (mesma transição de 30 s; o estado lógico muda na hora).
## A cor própria de cada região (BiomaDados) é a base; o clima puxa para o cinza e engrossa a névoa; o período tinge o
## céu, gira e baixa o sol e, à noite, azula a luz mas mantém o ambiente alto para o chão e as criaturas serem lidos.
## As partículas seguem o jogador. Sem relógio, vale o BiomaDados.clima_fixo e o dia (etapa 1, ferramentas).

const CENA_PARTICULAS := preload("res://cenas/cenario/particulas_ambiente.tscn")

## Tempo (s) para a mistura das regiões chegar a ~95% da do ponto novo.
@export var tempo_regiao := 2.0
## Meio lado (m) da caixa das partículas em volta do jogador.
@export var raio_particulas := 16.0
@export var caminho_ambiente: NodePath = ^"../Ambiente"
@export var caminho_sol: NodePath = ^"../Sol"

## Quem as partículas e a mistura seguem (o Explorador).
var alvo: Node3D
## Relógio do mundo (período e clima por região); null = dia e clima fixo.
var relogio: Object
## Materiais dos marcos distantes: recebem a cor da névoa como cor da atmosfera deles (shaders/mundo_marco).
var materiais_marco: Array[ShaderMaterial] = []

var _biomas: Array[BiomaDados] = []
## Geografia da cena (o MundoTeralume passa a do Terreno; plano de regiões, E2). Sem ela, a de Teralume.
var geografia: GeografiaRegiao
var _aj: AjustesTempo
var _pesos := PackedFloat32Array([1.0, 0.0, 0.0, 0.0, 0.0])
## Mistura dos períodos: {periodo: peso}.
var _mix_periodo: Dictionary = {}
## Mistura dos climas por região (ordem de MapaTeralume.IDS): [{clima: peso}].
var _mix_clima: Array[Dictionary] = []
var _ambiente: Environment
var _ceu: ProceduralSkyMaterial
var _sol: DirectionalLight3D
var _seguidor: Node3D
## Partículas: [nó, cor base, índice da região, tipo (&"base", &"noite" ou o id do clima)].
var _particulas: Array = []


func _ready() -> void:
	_biomas = TerrenoTeralume.biomas()
	_aj = Dados.ajustes(&"tempo") as AjustesTempo
	var we := get_node_or_null(caminho_ambiente) as WorldEnvironment
	if we != null:
		_ambiente = we.environment
		if _ambiente.sky != null:
			_ceu = _ambiente.sky.sky_material as ProceduralSkyMaterial
	_sol = get_node_or_null(caminho_sol) as DirectionalLight3D
	_seguidor = Node3D.new()
	_seguidor.name = "Seguidor"
	add_child(_seguidor)
	for i: int in _biomas.size():
		_mix_clima.append({})
		var b := _biomas[i]
		if b == null:
			continue
		for k: int in b.particulas.size():
			var qtd: int = b.quantidades[k] if k < b.quantidades.size() else 0
			var cor: Color = b.cores_particulas[k] if k < b.cores_particulas.size() else Color(0, 0, 0, 0)
			_criar_particula(b, b.particulas[k], qtd, cor, i, &"base")
		for c: Variant in b.particulas_clima:
			for tema: String in (b.particulas_clima[c] as PackedStringArray):
				_criar_particula(b, tema, 0, Color(0, 0, 0, 0), i, StringName(c))
		for tema: String in b.particulas_noite:
			_criar_particula(b, tema, 0, Color(0, 0, 0, 0), i, &"noite")
	_mirar_misturas(1.0)
	_aplicar()


## Pesos das regiões em uso agora (ordem de MapaTeralume.IDS).
func pesos_atuais() -> PackedFloat32Array:
	return _pesos


## Peso do período na mistura visual de agora (0..1).
func peso_periodo(periodo: StringName) -> float:
	return float(_mix_periodo.get(periodo, 0.0))


## Região que domina o ambiente agora.
func regiao_atual() -> StringName:
	var i1 := 0
	for i: int in _pesos.size():
		if _pesos[i] > _pesos[i1]:
			i1 = i
	return MapaTeralume.IDS[i1]


## Pula as transições: o ambiente fica já igual ao do ponto e do momento de agora (chegada por um Nó, descanso).
func ajustar_agora() -> void:
	if alvo != null:
		_seguidor.global_position = alvo.global_position
		_pesos = _pesos_em(alvo.global_position.x, alvo.global_position.z)
	_mirar_misturas(1.0)
	_aplicar()


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		return
	_seguidor.global_position = alvo.global_position
	var destino := _pesos_em(alvo.global_position.x, alvo.global_position.z)
	var k := 1.0 - exp(-delta * 3.0 / maxf(tempo_regiao, 0.01))
	for i: int in _pesos.size():
		_pesos[i] = destino[i] if absf(_pesos[i] - destino[i]) < 0.002 else lerpf(_pesos[i], destino[i], k)
	var t: float = _aj.transicao_visual if _aj else 30.0
	_mirar_misturas(1.0 - exp(-delta * 3.0 / maxf(t, 0.01)))
	_aplicar()


## Puxa as misturas de período e de clima para o estado lógico de agora (k = fração do caminho; 1 = salta).
func _mirar_misturas(k: float) -> void:
	var periodo: StringName = relogio.call(&"periodo") if relogio != null else RegrasTempo.DIA
	_mix_periodo = _puxar(_mix_periodo, periodo, k)
	for i: int in _biomas.size():
		var b := _biomas[i]
		var c: StringName = b.clima_fixo if b != null else RegrasTempo.LIMPO
		if relogio != null:
			c = relogio.call(&"clima", MapaTeralume.IDS[i])
		_mix_clima[i] = _puxar(_mix_clima[i], c, k)


static func _puxar(mix: Dictionary, alvo_id: StringName, k: float) -> Dictionary:
	var r := {}
	for id: Variant in mix:
		var v: float = lerpf(float(mix[id]), 1.0 if id == alvo_id else 0.0, k)
		if v > 0.001:
			r[id] = v
	if not r.has(alvo_id):
		r[alvo_id] = k
	var soma := 0.0
	for id: Variant in r:
		soma += float(r[id])
	for id: Variant in r:
		r[id] = float(r[id]) / soma
	return r


func _aplicar() -> void:
	var topo := Color(0, 0, 0)
	var horizonte := Color(0, 0, 0)
	var chao := Color(0, 0, 0)
	var luz := Color(0, 0, 0)
	var energia := 0.0
	var amb := Color(0, 0, 0)
	var amb_energia := 0.0
	var nevoa := Color(0, 0, 0)
	var densidade := 0.0
	var alt_dens := 0.0
	var alt := 0.0
	var cinza: Color = _aj.cor_cinza if _aj else Color(0.6, 0.64, 0.7)
	for i: int in mini(_pesos.size(), _biomas.size()):
		var b := _biomas[i]
		var w := _pesos[i]
		if b == null or w <= 0.0:
			continue
		var cl := _misturar_clima(_mix_clima[i])
		var fecha: float = cl["cinza"]
		topo += b.ceu_topo.lerp(cinza * 0.9, fecha) * w
		horizonte += b.ceu_horizonte.lerp(cinza, fecha * 0.8) * w
		chao += b.ceu_chao * w
		luz += b.luz_cor.lerp(Color(0.85, 0.88, 0.95), fecha * 0.6) * w
		energia += b.luz_energia * float(cl["luz_forca"]) * w
		amb += b.ambiente_cor * w
		amb_energia += b.ambiente_energia * w
		nevoa += b.nevoa_cor.lerp(cinza, float(cl["puxa_nevoa"])) * w
		densidade += b.nevoa_densidade * float(cl["nevoa_forca"]) * w
		alt_dens += (b.nevoa_altura_densidade + float(cl["nevoa_altura"])) * w
		alt += maxf(b.nevoa_altura, 2.0 if float(cl["nevoa_altura"]) > 0.0 else 0.0) * w
	# Período por cima: tinge o céu, a luz, o ambiente e a névoa, e gira o sol.
	var r_topo := Color(0, 0, 0)
	var r_horiz := Color(0, 0, 0)
	var r_chao := Color(0, 0, 0)
	var r_luz := Color(0, 0, 0)
	var r_energia := 0.0
	var r_amb := Color(0, 0, 0)
	var r_amb_e := 0.0
	var r_nevoa := Color(0, 0, 0)
	var r_dens := 0.0
	var glow := 0.0
	var dir_sol := Vector3.ZERO
	for p: Variant in _mix_periodo:
		var m: float = _mix_periodo[p]
		var v: Dictionary = _visual_periodo(StringName(p))
		var puxa: float = v.get("puxa_ceu", 0.0)
		r_topo += topo.lerp(v.get("ceu_topo", topo), puxa) * m
		r_horiz += horizonte.lerp(v.get("ceu_horizonte", horizonte), puxa) * m
		r_chao += chao.lerp(v.get("ceu_chao", chao), puxa) * m
		r_luz += luz * (v.get("luz_cor", Color.WHITE) as Color) * m
		r_energia += energia * float(v.get("luz_forca", 1.0)) * m
		r_amb += amb.lerp(v.get("ambiente_cor", amb), float(v.get("puxa_ambiente", 0.0))) * m
		r_amb_e += amb_energia * float(v.get("ambiente_forca", 1.0)) * m
		r_nevoa += nevoa.lerp(v.get("nevoa_cor", nevoa), float(v.get("puxa_nevoa", 0.0))) * m
		r_dens += densidade * float(v.get("nevoa_forca", 1.0)) * m
		glow += float(v.get("glow", 0.55)) * m
		var rumo := deg_to_rad(float(v.get("sol_rumo", 25.0)))
		var altura := deg_to_rad(float(v.get("sol_altura", 50.0)))
		dir_sol += Vector3(sin(rumo) * cos(altura), sin(altura), cos(rumo) * cos(altura)) * m
	if _ceu != null:
		_ceu.sky_top_color = r_topo
		_ceu.sky_horizon_color = r_horiz
		_ceu.ground_horizon_color = r_horiz
		_ceu.ground_bottom_color = r_chao
	if _ambiente != null:
		_ambiente.ambient_light_color = r_amb
		_ambiente.ambient_light_energy = r_amb_e
		_ambiente.fog_light_color = r_nevoa
		_ambiente.fog_density = r_dens
		_ambiente.fog_height_density = alt_dens
		_ambiente.fog_height = alt
		_ambiente.glow_intensity = glow
	for mat: ShaderMaterial in materiais_marco:
		mat.set_shader_parameter(&"cor_ar", r_nevoa)
	if _sol != null:
		_sol.light_color = r_luz
		_sol.light_energy = r_energia
		if dir_sol.length() > 0.01:
			# A luz aponta do sol para o chão: o -Z do nó olha na direção oposta à do sol.
			_sol.global_basis = Basis.looking_at(-dir_sol.normalized(), Vector3.UP if absf(dir_sol.normalized().y) < 0.99 else Vector3.FORWARD)
	var noite: float = float(_mix_periodo.get(RegrasTempo.NOITE, 0.0))
	var emite := DisplayServer.get_name() != "headless"
	for par: Array in _particulas:
		var p := par[0] as ParticulasAmbiente
		var base: Color = par[1]
		var i: int = par[2]
		var tipo: StringName = par[3]
		var f: float = _pesos[i] if i < _pesos.size() else 0.0
		if tipo == &"noite":
			f *= noite
		elif tipo != &"base":
			f *= float(_mix_clima[i].get(tipo, 0.0))
		p.emitting = f > 0.12 and emite
		p.color = Color(base.r, base.g, base.b, base.a * clampf(f * 1.25, 0.0, 1.0))


## Parâmetros do clima misturados pelos pesos da mistura.
func _misturar_clima(mix: Dictionary) -> Dictionary:
	var r := {"luz_forca": 0.0, "cinza": 0.0, "nevoa_forca": 0.0, "nevoa_altura": 0.0, "puxa_nevoa": 0.0}
	var soma := 0.0
	for c: Variant in mix:
		var m: float = mix[c]
		var v: Dictionary = _aj.visual_climas.get(StringName(c), {}) if _aj else {}
		r["luz_forca"] += float(v.get("luz_forca", 1.0)) * m
		r["cinza"] += float(v.get("cinza", 0.0)) * m
		r["nevoa_forca"] += float(v.get("nevoa_forca", 1.0)) * m
		r["nevoa_altura"] += float(v.get("nevoa_altura", 0.0)) * m
		r["puxa_nevoa"] += float(v.get("puxa_nevoa", 0.0)) * m
		soma += m
	if soma <= 0.0:
		return {"luz_forca": 1.0, "cinza": 0.0, "nevoa_forca": 1.0, "nevoa_altura": 0.0, "puxa_nevoa": 0.0}
	return r


func _visual_periodo(p: StringName) -> Dictionary:
	if _aj == null:
		return {}
	return _aj.visual_periodos.get(p, {})


func _criar_particula(b: BiomaDados, tema: String, qtd: int, cor: Color, i: int, tipo: StringName) -> void:
	var p := CENA_PARTICULAS.instantiate() as ParticulasAmbiente
	p.tema = tema
	p.raio = raio_particulas
	p.quantidade = qtd
	p.cor = cor
	p.name = "%s_%s_%s" % [b.id, tipo, tema]
	_seguidor.add_child(p)
	_particulas.append([p, p.color, i, tipo])


func _pesos_em(x: float, z: float) -> PackedFloat32Array:
	return geografia.pesos(x, z) if geografia != null else MapaTeralume.pesos(x, z)
