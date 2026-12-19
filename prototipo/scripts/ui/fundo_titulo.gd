class_name FundoTitulo
extends SubViewportContainer
## Fundo da tela inicial (guia de interface, "Tela inicial"): uma arena do jogo sorteada, com duas criaturas
## rodeando o centro em lados opostos (como antes de um duelo: andam, param e se encaram) e a câmera girando
## devagar em volta, num SubViewport com mundo próprio (some junto com a
## tela). Em headless (testes) fica vazio: é só visual.

const ARENAS: Array[String] = ["bosque_sussurrante", "terraco_mares", "caldeira_rubra", "pedreira_viva",
	"dunas_vidro", "jardim_condutores"]
const ESPECIES: Array[StringName] = [&"fumarel", &"velamar", &"craguil", &"sirocal", &"miralume", &"nacarim",
	&"cindravil", &"talhuno", &"braseonte", &"abissarca"]
## Raio (m), altura (m) e velocidade (rad/s) da câmera.
const RAIO := 10.5
const ALTURA := 3.4
const GIRO := 0.06
## Círculo que as criaturas rodeiam, calculado por arena (circulo_da_roda): em volta da poça/lava perto do centro
## (com FOLGA além da borda) ou, sem ela, em volta do centro com RAIO_LIVRE. O raio encolhe ou cresce até o caminho
## ficar a CORPO de distância de todo obstáculo e perigo.
const RAIO_LIVRE := 3.4
const FOLGA := 1.1
const CORPO := 0.8
const RAIO_MIN := 2.4
const RAIO_MAX := 5.0
## Perigos que as criaturas rodeiam (superfícies no chão) e distância máxima (m) deles até o centro da arena.
const PERIGOS_RODEADOS: Array[String] = ["agua", "lava", "mato"]
const ALCANCE_CENTRO := 6.0
## Velocidade das criaturas andando (m/s; perto do ritmo do clipe "andar", para o pé não escorregar).
const PASSO := 2.2
## Ciclo (s): anda ANDA segundos, para e encara o rival até completar CICLO, e volta a andar.
const CICLO := 4.6
const ANDA := 3.2
## Rapidez (1/s) com que o corpo vira para a nova direção.
const VIRAR := 5.0
## Cobertura: o que fica entre a câmera e as criaturas (ou o centro da roda) esmaece até sumir, e volta quando a
## câmera passa. Folga (m) em volta da caixa de cada peça, altura (m) do peito das criaturas, maior lado (m) de uma
## peça que ainda esmaece (chão e céu ficam de fora), intervalo (s) da checagem e rapidez (1/s) do esmaecer.
const FOLGA_CAIXA := 0.35
const ALTURA_PEITO := 1.1
const LADO_MAXIMO := 22.0
const INTERVALO_COBERTURA := 0.1
const RAPIDEZ_ESMAECER := 3.0

## Semente do sorteio (-1 = aleatório; as capturas fixam).
var semente := -1
## Arena fixa ("" = sorteada; as capturas usam para passar por todas).
var arena_fixa := ""
## Centro (plano XZ) e raio do círculo da arena atual.
var _centro := Vector2.ZERO
var _raio := RAIO_LIVRE
var _camera: Camera3D
var _modelos: Array[Node3D] = []
var _angulo := 0.0
## Ângulo (rad) da primeira criatura no círculo; a segunda fica do lado oposto.
var _roda := PI
## Tempo (s) desde o início, para o ciclo anda/para.
var _relogio := 0.0
## Peças da arena que podem tampar a cena e o quanto cada uma deve estar transparente (0 a 1).
var _pecas: Array[GeometryInstance3D] = []
var _alvo_transparencia: Dictionary = {}
var _tempo_cobertura := 0.0


## true se o fundo 3D é montado (há tela).
static func ligado() -> bool:
	return DisplayServer.get_name() != "headless"


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not ligado():
		set_process(false)
		return
	var g := RandomNumberGenerator.new()
	if semente >= 0:
		g.seed = semente
	else:
		g.randomize()
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var sorteada := ARENAS[g.randi() % ARENAS.size()]
	var arena := load("res://cenas/arenas/%s.tscn" % (arena_fixa if arena_fixa != "" else sorteada)) as PackedScene
	if arena != null:
		var no := arena.instantiate()
		vp.add_child(no)
		_pecas = pecas_da_arena(no)
		if no.has_method(&"resumo"):
			var c := FundoTitulo.circulo_da_roda(no.call(&"resumo"))
			_centro = c["centro"]
			_raio = c["raio"]
	var a := ESPECIES[g.randi() % ESPECIES.size()]
	var b := ESPECIES[(ESPECIES.find(a) + 1 + g.randi() % (ESPECIES.size() - 1)) % ESPECIES.size()]
	_criatura(vp, a)
	_criatura(vp, b)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	vp.add_child(_camera)
	_angulo = g.randf() * TAU
	_posicionar()


func _criatura(vp: SubViewport, id: StringName) -> void:
	var m := Dados.monstro(id)
	if m == null or m.cena == null:
		return
	var no := m.cena.instantiate() as Node3D
	if "escala_base" in no:
		no.set(&"escala_base", m.escala)
	vp.add_child(no)
	_modelos.append(no)
	_rodear(0.0)


func _process(delta: float) -> void:
	_angulo += GIRO * delta
	_posicionar()
	_rodear(delta)
	_esmaecer_cobertura(delta)


## Anda as criaturas pelo círculo, uma do lado oposto da outra, como quem estuda o rival: andam viradas para onde
## vão, param, se viram uma para a outra e voltam a andar. A velocidade sobe e desce suave no começo e no fim de cada
## trecho.
func _rodear(delta: float) -> void:
	_relogio += delta
	var t := fmod(_relogio, CICLO)
	var ritmo := 0.0
	if t < ANDA:
		ritmo = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(ANDA - 0.6, ANDA, t))
	var passo := PASSO * ritmo
	_roda += passo / _raio * delta
	for i: int in _modelos.size():
		var m := _modelos[i]
		var a := _roda + PI * i
		var radial := Vector3(cos(a), 0.0, sin(a))
		var tangente := Vector3(-sin(a), 0.0, cos(a))
		m.position = Vector3(_centro.x, 0.0, _centro.y) + radial * _raio
		# Andando: olha para onde vai (um pouco para dentro). Parada: encara o centro (o rival).
		var olhar := (tangente * 0.92 - radial * 0.08) if ritmo > 0.25 else -radial
		var alvo := atan2(-olhar.x, -olhar.z)
		m.rotation.y = alvo if delta == 0.0 else lerp_angle(m.rotation.y, alvo, 1.0 - exp(-VIRAR * delta))
		if m.has_method(&"animar_mundo"):
			m.call(&"animar_mundo", tangente * passo, "")


## Centro (Vector2, plano XZ) e raio do círculo para uma arena, a partir do Arena.resumo() dela ({"obstaculos",
## "perigos"}, cada um com "posicao" e "raio"). Rodeia o perigo de chão mais perto do centro (até ALCANCE_CENTRO);
## sem ele, o centro da arena. Procura o raio mais perto do preferido que deixa o caminho livre.
static func circulo_da_roda(resumo: Dictionary) -> Dictionary:
	var centro := Vector2.ZERO
	var preferido := RAIO_LIVRE
	var rodeado := {}
	for p: Dictionary in resumo.get("perigos", []):
		var pos: Vector2 = p["posicao"]
		if String(p["tipo"]) in PERIGOS_RODEADOS and pos.length() <= ALCANCE_CENTRO \
				and (rodeado.is_empty() or pos.length() < (rodeado["posicao"] as Vector2).length()):
			rodeado = p
	if not rodeado.is_empty():
		centro = rodeado["posicao"]
		preferido = float(rodeado["raio"]) + FOLGA
	var outros: Array[Dictionary] = []
	for chave: String in ["obstaculos", "perigos"]:
		for o: Dictionary in resumo.get(chave, []):
			if o != rodeado:
				outros.append(o)
	# Tenta o preferido, depois alternando um pouco menor e um pouco maior.
	for k: int in 60:
		var r := preferido + 0.1 * floorf((k + 1) / 2.0) * (1.0 if k % 2 == 0 else -1.0)
		if r < RAIO_MIN or r > RAIO_MAX:
			continue
		if not rodeado.is_empty() and r < float(rodeado["raio"]) + CORPO:
			continue
		if _caminho_livre(centro, r, outros):
			return {"centro": centro, "raio": r}
	return {"centro": centro, "raio": preferido}


static func _caminho_livre(centro: Vector2, r: float, outros: Array[Dictionary]) -> bool:
	for o: Dictionary in outros:
		var d := absf(centro.distance_to(o["posicao"]) - r)
		if d < float(o["raio"]) + CORPO:
			return false
	return true


## As peças visíveis da arena que podem entrar na frente da câmera (tudo menos partículas).
static func pecas_da_arena(raiz: Node) -> Array[GeometryInstance3D]:
	var lista: Array[GeometryInstance3D] = []
	for filho: Node in raiz.get_children():
		var g := filho as GeometryInstance3D
		if g != null and not (g is GPUParticles3D) and not (g is CPUParticles3D):
			lista.append(g)
		lista.append_array(pecas_da_arena(filho))
	return lista


## Esmaece as peças que cruzam a linha da câmera até alguma criatura ou o centro; devolve ao normal as outras.
func _esmaecer_cobertura(delta: float) -> void:
	_tempo_cobertura += delta
	if _tempo_cobertura >= INTERVALO_COBERTURA and _camera != null:
		_tempo_cobertura = 0.0
		var alvos: Array[Vector3] = [Vector3(_centro.x, ALTURA_PEITO, _centro.y)]
		for m: Node3D in _modelos:
			alvos.append(m.position + Vector3(0.0, ALTURA_PEITO, 0.0))
		for g: GeometryInstance3D in _pecas:
			var caixa := g.global_transform * g.get_aabb()
			var tampa := caixa.size.length() > 0.0 and maxf(caixa.size.x, caixa.size.z) <= LADO_MAXIMO \
					and FundoTitulo.tampa_a_vista(_camera.position, alvos, caixa, FOLGA_CAIXA)
			_alvo_transparencia[g] = 1.0 if tampa else 0.0
	for g: GeometryInstance3D in _alvo_transparencia:
		var alvo: float = _alvo_transparencia[g]
		if is_equal_approx(g.transparency, alvo):
			continue
		g.transparency = move_toward(g.transparency, alvo, RAPIDEZ_ESMAECER * delta)
		g.visible = g.transparency < 0.99


## true se a caixa (com `folga`) envolve a câmera ou cruza o segmento dela até algum dos alvos. Alvo dentro da caixa não conta
## (é o chão ou a própria criatura).
static func tampa_a_vista(camera: Vector3, alvos: Array[Vector3], caixa: AABB, folga: float) -> bool:
	var larga := caixa.grow(folga)
	if larga.has_point(camera):
		return true
	for alvo: Vector3 in alvos:
		if larga.has_point(alvo):
			continue
		if larga.intersects_segment(camera, alvo):
			return true
	return false


## Põe a câmera num ângulo (rad) da volta; as capturas usam para varrer os 360°.
func definir_angulo(a: float) -> void:
	_angulo = a
	_posicionar()


func _posicionar() -> void:
	if _camera == null:
		return
	var c := Vector3(_centro.x, 0.0, _centro.y)
	_camera.position = c + Vector3(cos(_angulo) * RAIO, ALTURA, sin(_angulo) * RAIO)
	_camera.look_at(c + Vector3(0.0, 1.1, 0.0))
