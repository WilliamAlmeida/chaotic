# PROTOTYPE - NOT FOR PRODUCTION
# Question: escanear por observação (aproximar, provocar, ver os poderes) é divertido ou vira espera?
# Date: 2026-11-15
# Criatura "Brasaurio": Brasa, Territorial, favoritos noite + chuva, 2 poderes.
extends CharacterBody3D

signal anunciou(poder: String)
signal entrou_alerta
signal reagiu(texto: String, cor: Color)

const PODERES := {
	"rajada": {"nome": "Rajada de Brasa", "recarga": 9.0},
	"investida": {"nome": "Investida", "recarga": 8.0},
}
const MENTE := 60.0
const ATRIBUTOS := {"agilidade": 70, "forca": 78, "mente": 60, "animo": 72}

var main: Node
var jogador: CharacterBody3D
var estado := "normal"        # ferida / normal / auge
var ferida := false
var furia_t := 0.0
var _reacoes: Array[float] = []
var _habito := {}             # tipo -> Array[float] (tempos)
var tempo := 0.0

# Percepção
var medidor := 0.0
var alerta := false
var _t_sem_perceber := 0.0
var _t_fora_vista := 0.0
var ultima_pos := Vector3.ZERO

# Comportamento
var modo := "rotina"          # rotina / investigar / olhar / alerta / dormindo / poder
var _alvo_pos := Vector3.ZERO
var _modo_t := 0.0
var _pontos: Array[Vector3] = []
var _ponto_i := 0
var _espera_t := 0.0
var _espontaneo_t := 0.0
var _recarga := {"rajada": 0.0, "investida": 0.0}
var _golpe_t := 0.0
var _poder_atual := ""
var _poder_fase_t := 0.0
var _poder_dir := Vector3.FORWARD
var _acertou := false
var _acordando_t := 0.0

var _corpo: MeshInstance3D
var _mat: StandardMaterial3D
var _icone: Label3D
var _aura: OmniLight3D


func _ready() -> void:
	collision_mask = 3
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1.0, 1.1, 1.6)
	forma.shape = caixa
	forma.position.y = 0.55
	add_child(forma)
	_corpo = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 1.1, 1.6)
	_corpo.mesh = bm
	_corpo.position.y = 0.55
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color("#d9452b")
	_corpo.material_override = _mat
	add_child(_corpo)
	var cabeca := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	cabeca.mesh = sm
	cabeca.position = Vector3(0, 0.55, -0.9)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("#5a1410")
	cabeca.material_override = cm
	_corpo.add_child(cabeca)
	_icone = Label3D.new()
	_icone.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icone.font_size = 160
	_icone.outline_size = 24
	_icone.position.y = 2.2
	_icone.no_depth_test = true
	add_child(_icone)
	_aura = OmniLight3D.new()
	_aura.light_color = Color("#ff7a2a")
	_aura.omni_range = 4.0
	_aura.light_energy = 0.0
	_aura.position.y = 1.0
	add_child(_aura)


func nascer(pos: Vector3, pontos: Array[Vector3]) -> void:
	global_position = pos
	_pontos = pontos
	ferida = randf() < 0.2
	medidor = 0.0
	alerta = false
	furia_t = 0.0
	_reacoes.clear()
	_habito.clear()
	modo = "rotina"
	_espontaneo_t = randf_range(12.0, 20.0)
	_recarga = {"rajada": 0.0, "investida": 0.0}
	_poder_atual = ""
	atualizar_estado()


# --- Estado (ia-de-criatura.md, regras 13-16) ---

func indice_momento() -> int:
	var i := 0
	if main.periodo == "noite":
		i += 1
	if main.clima == "chuva":
		i += 1
	return i


func atualizar_estado() -> void:
	var idx := indice_momento()
	if ferida:
		estado = "ferida"
	elif idx == 2 or (idx == 1 and furia_t > 0.0):
		estado = "auge"
	else:
		estado = "normal"
	match estado:
		"ferida":
			_mat.albedo_color = Color("#7a4a40")
			_aura.light_energy = 0.0
		"auge":
			_mat.albedo_color = Color("#ff5a1a")
			_aura.light_energy = 2.5
		_:
			_mat.albedo_color = Color("#d9452b")
			_aura.light_energy = 0.0


func dormindo() -> bool:
	return main.periodo == "dia" and not ferida and _acordando_t <= 0.0 and modo == "dormindo"


func _vel_base() -> float:
	return 2.0 * (0.8 if ferida else 1.0)


# --- Percepção (percepcao-e-furtividade.md) ---

func _alcance_visao() -> float:
	var base := 20.0
	# Favoritos noite e chuva: ignora as penalidades desses momentos.
	if main.clima == "nevoa":
		base *= 0.5
	return base


func _ve_jogador() -> bool:
	if modo == "dormindo":
		return false
	var para := jogador.global_position - global_position
	para.y = 0
	var d := para.length()
	var frente := -global_transform.basis.z
	frente.y = 0
	if d > 1.5 and frente.normalized().angle_to(para.normalized()) > deg_to_rad(60):
		return false
	if d > _alcance_visao():
		return false
	if jogador.escondido() and d > 3.0:
		return false
	var espaco := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.2, 0), jogador.global_position + Vector3(0, 1.0 if not jogador.agachado else 0.6, 0))
	q.exclude = [get_rid()]
	var r := espaco.intersect_ray(q)
	return not r.is_empty() and r.collider == jogador


func ouvir(pos: Vector3, raio: float) -> void:
	if alerta:
		return
	var f := 0.5 if modo == "dormindo" else 1.0
	var raio_ef := raio * f
	var d := global_position.distance_to(pos)
	if d >= raio_ef:
		return
	_somar_medidor(12.0 * (1.0 - d / raio_ef), pos)


func _somar_medidor(v: float, pos: Vector3) -> void:
	medidor = minf(100.0, medidor + v)
	_t_sem_perceber = 0.0
	ultima_pos = pos
	if modo == "dormindo" and medidor >= 40.0:
		_acordar()


func _perceber(delta: float) -> void:
	var ve := _ve_jogador()
	var d := global_position.distance_to(jogador.global_position)
	if alerta:
		if ve:
			_t_fora_vista = 0.0
			medidor = 100.0
			ultima_pos = jogador.global_position
		else:
			_t_fora_vista += delta
		if _t_fora_vista >= 4.0 or d > 30.0:
			alerta = false
			medidor = 60.0
			modo = "investigar"
			_alvo_pos = ultima_pos
			_modo_t = 10.0
		return
	var percebeu := false
	if ve:
		var taxa := 60.0 * (1.25 if estado == "auge" else 1.0)
		var postura := 0.5 if jogador.agachado else 1.0
		_somar_medidor(taxa * (1.0 - d / _alcance_visao()) * postura * delta, jogador.global_position)
		percebeu = true
	if d < 1.5 and not (jogador.escondido() and not jogador.movendo()):
		_somar_medidor(100.0 * delta, jogador.global_position)
		percebeu = true
	if not percebeu:
		_t_sem_perceber += delta
		if _t_sem_perceber > 1.0:
			medidor = maxf(0.0, medidor - 10.0 * delta)
	if medidor >= 100.0 and not alerta:
		alerta = true
		_t_fora_vista = 0.0
		if modo != "poder":
			modo = "alerta"
		entrou_alerta.emit()
	elif medidor >= 40.0 and modo == "rotina":
		modo = "investigar"
		_alvo_pos = ultima_pos
		_modo_t = 4.0


# --- Estímulos (provocacao-e-estimulos.md) ---

func estimulo(tipo: String, pos: Vector3, intensidade: float, raio: float, elemento := "", origem = null) -> void:
	var d := 0.0 if tipo == "impacto_direto" else global_position.distance_to(pos)
	if d >= raio and tipo != "impacto_direto":
		return
	var lista: Array = _habito.get(tipo, [])
	lista = lista.filter(func(t): return tempo - t < 20.0)
	var n := lista.size()
	lista.append(tempo)
	_habito[tipo] = lista
	var f_clima := 1.0
	var perc := intensidade * (1.0 - d / raio if tipo != "impacto_direto" else 1.0) * f_clima * pow(0.7, n)
	main.registrar_estimulo(tipo, perc)
	if n >= 2 and perc < 0.6:
		reagiu.emit("acostumou...", Color(0.75, 0.75, 0.75))
	if modo == "dormindo":
		if perc >= 0.6:
			reagiu.emit("acordou!", Color(1, 0.85, 0.2))
			_acordar()
		else:
			reagiu.emit("dormindo (zZ)", Color(0.7, 0.8, 1.0))
		return
	if modo == "poder":
		return
	if alerta:
		reagiu.emit("já está te caçando", Color(1, 0.4, 0.3))
		return
	if perc >= 0.6:
		reagiu.emit("vai reagir!", Color(1, 0.5, 0.2))
		var poder := "rajada"
		var alvo: Vector3 = pos
		if tipo == "impacto_direto":
			poder = "investida"
			alvo = origem if origem != null else pos
		if _recarga[poder] > 0.0:
			poder = "rajada" if poder == "investida" else "investida"
		if _recarga[poder] > 0.0:
			_olhar_para(alvo)
			return
		_reacoes.append(tempo)
		_reacoes = _reacoes.filter(func(t): return tempo - t < 30.0)
		if _reacoes.size() >= 2:
			furia_t = 60.0
			atualizar_estado()
		_usar_poder(poder, alvo)
	elif perc >= 0.3:
		if n < 2:
			reagiu.emit("investigando...", Color(1, 0.85, 0.2))
		modo = "investigar"
		_alvo_pos = pos
		_modo_t = 4.0
	else:
		if n < 2:
			reagiu.emit("notou algo", Color(0.9, 0.9, 0.6))
		_olhar_para(pos)
		modo = "olhar"
		_modo_t = 1.5


func _acordar() -> void:
	_acordando_t = 2.0
	modo = "investigar"
	_alvo_pos = ultima_pos if ultima_pos != Vector3.ZERO else global_position
	_modo_t = 6.0
	medidor = maxf(medidor, 60.0)


# --- Poderes (anúncio de 0,6 s) ---

func _usar_poder(poder: String, alvo: Vector3) -> void:
	_poder_atual = poder
	_poder_fase_t = 0.6
	_acertou = false
	_olhar_para(alvo)
	var d := alvo - global_position
	d.y = 0
	_poder_dir = d.normalized() if d.length() > 0.1 else -global_transform.basis.z
	modo = "poder"
	_recarga[poder] = PODERES[poder]["recarga"] * maxf(0.4, 1.0 - MENTE * 0.004) * (0.8 if estado == "auge" else 1.0)
	main.texto_flutuante(global_position + Vector3(0, 2.6, 0), PODERES[poder]["nome"] + "!", Color(1, 0.75, 0.3))
	anunciou.emit(poder)


func _processar_poder(delta: float) -> void:
	var antes := _poder_fase_t
	_poder_fase_t -= delta
	var dano_mult := 1.2 if estado == "auge" else 1.0
	if _poder_fase_t > 0.0:
		var p := 1.0 + 0.25 * sin((0.6 - _poder_fase_t) * 30.0)
		_corpo.scale = Vector3.ONE * p
		_aura.light_energy = 4.0
		velocity = Vector3.ZERO
		return
	_corpo.scale = Vector3.ONE
	if _poder_atual == "rajada":
		if antes > 0.0:
			var ponto := global_position + _poder_dir * 4.0
			main.efeito_fogo(ponto)
			main.incendiar(ponto, 3.5)
			var para := jogador.global_position - global_position
			para.y = 0
			if para.length() <= 6.0 and para.normalized().angle_to(_poder_dir) < deg_to_rad(35):
				jogador.sofrer(30.0 * dano_mult)
		if _poder_fase_t < -0.4:
			_fim_poder()
	else:
		velocity = _poder_dir * 14.0
		move_and_slide()
		if not _acertou and global_position.distance_to(jogador.global_position) < 1.6:
			_acertou = true
			jogador.sofrer(50.0 * dano_mult)
		if _poder_fase_t < -0.43:
			_fim_poder()


func _fim_poder() -> void:
	_poder_atual = ""
	atualizar_estado()
	modo = "alerta" if alerta else "rotina"


# --- Loop ---

func _olhar_para(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() > 0.1:
		rotation.y = atan2(-d.x, -d.z)


func _andar_para(p: Vector3, v: float, delta: float) -> bool:
	# Nunca sai da clareira (raio 30 m a partir do centro).
	var plano := Vector2(p.x, p.z)
	if plano.length() > 30.0:
		plano = plano.normalized() * 30.0
		p = Vector3(plano.x, p.y, plano.y)
	var d := p - global_position
	d.y = 0
	if d.length() < 0.8:
		velocity = Vector3.ZERO
		return true
	var alvo_rot := atan2(-d.x, -d.z)
	rotation.y = lerp_angle(rotation.y, alvo_rot, 6.0 * delta)
	velocity = d.normalized() * v
	velocity.y = -5.0
	move_and_slide()
	return false


func _physics_process(delta: float) -> void:
	tempo += delta
	for k in _recarga:
		_recarga[k] = maxf(0.0, _recarga[k] - delta)
	if furia_t > 0.0:
		furia_t -= delta
		if furia_t <= 0.0:
			atualizar_estado()
	_acordando_t = maxf(0.0, _acordando_t - delta)
	_golpe_t = maxf(0.0, _golpe_t - delta)

	# Sono: favorito noite -> dorme de dia.
	if main.periodo == "dia" and modo == "rotina" and not ferida:
		modo = "dormindo"
	elif main.periodo != "dia" and modo == "dormindo":
		modo = "rotina"

	_perceber(delta)
	_atualizar_icone()

	if modo == "poder":
		_processar_poder(delta)
		return
	if alerta and modo != "poder":
		modo = "alerta"
	match modo:
		"dormindo":
			velocity = Vector3.ZERO
			_corpo.rotation.z = 0.3
		"olhar":
			_corpo.rotation.z = 0.0
			_modo_t -= delta
			if _modo_t <= 0.0:
				modo = "rotina"
		"investigar":
			_corpo.rotation.z = 0.0
			if _acordando_t > 0.0:
				return
			_modo_t -= delta
			if _andar_para(_alvo_pos, _vel_base() * 1.2, delta) or _modo_t <= 0.0:
				if _modo_t <= 0.0:
					modo = "rotina"
		"alerta":
			_corpo.rotation.z = 0.0
			_comportamento_alerta(delta)
		_:
			_corpo.rotation.z = 0.0
			_rotina(delta)


func _rotina(delta: float) -> void:
	_espontaneo_t -= delta
	if _espontaneo_t <= 0.0:
		_espontaneo_t = randf_range(20.0, 35.0) * (0.7 if estado == "auge" else 1.0)
		var poder := "rajada" if randf() < 0.65 else "investida"
		if _recarga[poder] <= 0.0:
			_usar_poder(poder, global_position + (-global_transform.basis.z).rotated(Vector3.UP, randf_range(-1.0, 1.0)) * 5.0)
			return
	if _pontos.is_empty():
		return
	if _espera_t > 0.0:
		_espera_t -= delta
		velocity = Vector3.ZERO
		return
	if _andar_para(_pontos[_ponto_i], _vel_base(), delta):
		_ponto_i = (_ponto_i + 1) % _pontos.size()
		_espera_t = randf_range(3.0, 7.0)


func _comportamento_alerta(delta: float) -> void:
	var para := jogador.global_position - global_position
	para.y = 0
	var d := para.length()
	if ferida:
		# Ferida age como Arisca: foge.
		_andar_para(global_position - para.normalized() * 6.0, 4.5, delta)
		return
	if d <= 2.0:
		_olhar_para(jogador.global_position)
		velocity = Vector3.ZERO
		if _golpe_t <= 0.0:
			_golpe_t = 1.5
			jogador.sofrer(15.0 * (1.2 if estado == "auge" else 1.0))
		return
	if d >= 3.0 and d <= 8.0 and _recarga["investida"] <= 0.0:
		_usar_poder("investida", jogador.global_position)
		return
	if d <= 6.0 and _recarga["rajada"] <= 0.0:
		_usar_poder("rajada", jogador.global_position)
		return
	_andar_para(jogador.global_position, 4.5, delta)


func _atualizar_icone() -> void:
	if modo == "dormindo":
		_icone.text = "z"
		_icone.modulate = Color(0.7, 0.8, 1.0)
	elif alerta:
		_icone.text = "!"
		_icone.modulate = Color(1, 0.2, 0.15)
	elif medidor >= 40.0:
		_icone.text = "?"
		_icone.modulate = Color(1, 0.85, 0.2)
	elif medidor > 1.0:
		_icone.text = "?"
		_icone.modulate = Color(1, 0.85, 0.2, clampf(medidor / 40.0, 0.15, 0.6))
	else:
		_icone.text = ""
