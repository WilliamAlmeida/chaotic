class_name ModeloGlb
extends ModeloMonstro
## Monstro com modelo importado (GLB riggado). As animações vêm de uma AnimationTree:
## um nó Transition "estado" escolhe o clipe (com crossfade) e um TimeScale "velocidade"
## acelera os golpes até caberem na duração da ação do jogo.
## Os encaixes do equipamento são BoneAttachment3D nos ossos das mãos e do peito.

## Duração (s) de cada ação do jogo, para acelerar a animação até caber nela.
const DURACAO_ACOES := {"basico": 0.35, "projetil": 0.4, "area": 0.75, "investida": Lutador.DURACAO_INVESTIDA, "salto": 0.9}
const PARAM_ESTADO := &"parameters/estado/transition_request"
const PARAM_VELOCIDADE := &"parameters/velocidade/scale"
## Força do brilho das partes marcadas no alfa da cor de vértice (gerar_criatura.py).
const FORCA_BRILHO := 1.8
## Amplitude (m do modelo) da ondulação da fumaça nas pontas (shaders/onda_fumaca.gdshaderinc). Segue a opção de
## acessibilidade "Tremor e flash" (Preferencias.intensidade_efeitos), sem zerar: até 40% com os efeitos desligados.
const FORCA_ONDA := 0.06
const ANIMACAO_DA_ACAO := {"basico": "atacar", "projetil": "conjurar", "area": "conjurar", "investida": "investida", "salto": "salto"}
## Reações a golpe, alternadas a cada dano recebido (ferramentas/criaturas/animacoes_vida.py).
const REACOES_DANO: Array[String] = ["dano", "recuo"]
## Variações do parado, sorteadas de vez em quando para quem fica parado (mundo, tela inicial, luta).
const ESPERAS: Array[String] = ["espera_olhar", "espera_sacudir"]
## Ritmo do clipe "atordoado" na pose de vencida (mais lento que na luta: cansaço, não tontura).
const RITMO_ABATIDO := 0.55
## Instantes de um clipe medidos em pontos_do_clipe.
const AMOSTRAS_CLIPE := 8
## Intervalo (s) parado até a próxima variação de espera, sorteado entre x e y.
const INTERVALO_ESPERA := Vector2(6.0, 12.0)

@export var arvore: AnimationTree
@export var animacoes: AnimationPlayer

@export_group("Passada")
## Velocidade (m/s) em que as patas do clipe "andar" acompanham o chão com o clipe no ritmo normal
## e o modelo na escala 1 (escala_base multiplica).
@export var velocidade_andar := 3.5
## O mesmo para o clipe "correr".
@export var velocidade_correr := 8.0
## A partir desta velocidade (m/s) troca o andar pela corrida, na luta e no mundo.
@export var limiar_correr := 4.0
## Menor e maior ritmo do clipe "andar" (fora deles as patas escorregam, mas o clipe não fica lento nem frenético).
@export var ritmo_andar := Vector2(0.7, 1.5)
## O mesmo para o clipe "correr".
@export var ritmo_correr := Vector2(0.8, 1.4)

var _atual := "parado"
var _acao_t_anterior := 0.0
var _dano_t := 0.0
## Clipe próprio de habilidade em curso: quanto dele já passou (s) e os tempos de jogo das suas duas metades.
var _proprio_t := 0.0
var _proprio_preparo := 0.0
var _proprio_golpe := 0.0
var _reacao := 0
## Variação de espera em curso ("" = nenhuma), quanto dela já passou (s) e quanto falta para a próxima.
var _espera := ""
var _espera_t := 0.0
var _espera_falta := 0.0
## Quem pode estar dormindo (criatura do mundo com dormindo()); dormindo não há variação de espera.
var _dono_sono: Node


func _ready() -> void:
	# A pintura do GLB está nas cores de vértice; o material toon as usa.
	for no in find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		if malha.material_override == null:
			var material := Efeitos.material_toon(Color.WHITE, 0.0, true, 2.0, true)
			# O alfa da cor de vértice marca o que brilha (fissuras, núcleos, olhos); ver toon.gdshader.
			material.set_shader_parameter(&"forca_brilho_vertice", FORCA_BRILHO)
			var textura := textura_do_glb(malha)
			if textura != null:
				material.set_shader_parameter(&"textura_base", textura)
				material.set_shader_parameter(&"usar_textura", true)
			if tem_onda(malha):
				ligar_onda(material, FORCA_ONDA * lerpf(0.4, 1.0, Preferencias.intensidade_efeitos()))
			malha.material_override = material
	_espera_falta = randf_range(INTERVALO_ESPERA.x, INTERVALO_ESPERA.y)
	var no := get_parent()
	while no != null and not no.has_method(&"dormindo"):
		no = no.get_parent()
	_dono_sono = no
	super()


## true se a malha traz o segundo canal de UV (UV2 = canal "Onda" do Blender: quanto cada vértice de fumaça/chama
## ondula e a fase). Só modelos com fumaça viva (o Fumarel) trazem; os outros não têm UV2 e não mudam.
static func tem_onda(malha: MeshInstance3D) -> bool:
	if malha.mesh == null:
		return false
	for i in malha.mesh.get_surface_count():
		if malha.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2:
			return true
	return false


## Liga a ondulação da fumaça no material toon e no contorno dele (cópia própria do contorno: o material de
## contorno é compartilhado por espessura e não pode ondular nos outros modelos).
static func ligar_onda(material: ShaderMaterial, forca: float) -> void:
	material.set_shader_parameter(&"forca_onda", forca)
	if material.next_pass is ShaderMaterial:
		var contorno := (material.next_pass as ShaderMaterial).duplicate() as ShaderMaterial
		contorno.set_shader_parameter(&"forca_onda", forca)
		material.next_pass = contorno


## Textura de cor (albedo/base color) do material que veio no GLB para esta malha, ou null. Só os modelos com atlas
## pintado têm (ex.: o Pirocanto do Blender); os de cor de vértice pura não, e continuam iguais.
static func textura_do_glb(malha: MeshInstance3D) -> Texture2D:
	if malha.mesh == null:
		return null
	for i in malha.mesh.get_surface_count():
		var original := malha.get_active_material(i) as BaseMaterial3D
		if original != null and original.albedo_texture != null:
			return original.albedo_texture
	return null


func reagir_dano() -> void:
	_dano_t = 0.35
	_reacao = (_reacao + 1) % REACOES_DANO.size()


func animar(delta: float, l: Lutador, horizontal: Vector3) -> void:
	_dano_t = maxf(0.0, _dano_t - delta)
	if not l.vivo():
		return
	if is_instance_valid(l.alvo) and not l.alvo.vivo() and animacoes.has_animation(&"vitoria"):
		_tocar("vitoria")
	elif l.atordoado():
		_tocar("atordoado")
	elif l.cantando():
		_tocar("cantar")
	elif l.acao_atual() != "":
		var tipo := l.acao_atual()
		var t := l.tempo_acao()
		var nome: String = ANIMACAO_DA_ACAO.get(tipo, "atacar")
		var poder := l.poder_atual()
		var proprio := poder != null and poder.clipe != &"" and animacoes.has_animation(poder.clipe)
		if proprio:
			nome = String(poder.clipe)
		var nova := t < _acao_t_anterior or _atual != nome
		_acao_t_anterior = t
		var velocidade := 1.0
		if proprio:
			_proprio_t = t
			_proprio_preparo = maxf(0.05, l.tempo_preparo(poder))
			_proprio_golpe = _duracao_golpe(l, poder)
			velocidade = _velocidade_clipe_proprio(nome)
		else:
			_proprio_preparo = 0.0
			if animacoes.has_animation(nome):
				velocidade = animacoes.get_animation(nome).length / float(DURACAO_ACOES.get(tipo, 0.5))
		_tocar(nome, nova, velocidade)
		return
	elif not l.esquivando() and _clipe_proprio_sobrando(delta):
		# A ação do jogo já acabou (a área lançada solta o lutador antes do impacto), mas o clipe vai até o fim.
		pass
	elif l.esquivando():
		_tocar("esquiva", _atual != "esquiva", 1.5)
	elif _dano_t > 0.0:
		var reacao := REACOES_DANO[_reacao]
		if not animacoes.has_animation(reacao):
			reacao = "dano"
		_tocar(reacao, _atual != reacao)
	else:
		var v := Vector2(horizontal.x, horizontal.z).length()
		if v > 0.5:
			_locomover(v)
		else:
			_parado(delta)
	_acao_t_anterior = 0.0


## Animação no mundo (criatura selvagem, sem Lutador): acao = clipe próprio da habilidade em curso (PoderDados.clipe)
## ou o arquétipo dela, ou "" para correr/andar/parado pela velocidade horizontal.
func animar_mundo(horizontal: Vector3, acao: String) -> void:
	if acao != "":
		_tocar(acao if animacoes.has_animation(acao) else String(ANIMACAO_DA_ACAO.get(acao, "conjurar")))
		return
	var v := Vector2(horizontal.x, horizontal.z).length()
	if v > 0.5:
		_locomover(v)
	elif _dono_sono != null and _dono_sono.call(&"dormindo"):
		_tocar("parado")
	else:
		_parado(get_physics_process_delta_time())


## Anda ou corre conforme a velocidade `v` (m/s), no ritmo em que as patas acompanham o chão.
func _locomover(v: float) -> void:
	if v > limiar_correr:
		_tocar("correr", false, clampf(v / (velocidade_correr * escala_base), ritmo_correr.x, ritmo_correr.y))
	else:
		_tocar("andar", false, clampf(v / (velocidade_andar * escala_base), ritmo_andar.x, ritmo_andar.y))


## Parado: de tempos em tempos toca uma variação de espera inteira (olhar em volta, sacudir...) e volta ao parado.
func _parado(delta: float) -> void:
	if _espera != "" and _atual == _espera:
		_espera_t += delta
		if _espera_t < animacoes.get_animation(_espera).length:
			return
	_espera = ""
	_espera_falta -= delta
	if _espera_falta <= 0.0:
		_espera_falta = randf_range(INTERVALO_ESPERA.x, INTERVALO_ESPERA.y)
		var opcoes := ESPERAS.filter(func(n: String) -> bool: return animacoes.has_animation(n))
		if not opcoes.is_empty():
			_espera = opcoes.pick_random()
			_espera_t = 0.0
			_tocar(_espera, true)
			return
	_tocar("parado")


## Tempo de jogo (s) da segunda metade de um clipe próprio: do fim do aviso até a ação acabar (EstadoAcao).
func _duracao_golpe(l: Lutador, poder: PoderDados) -> float:
	match poder.arquetipo:
		"investida":
			return poder.duracao_investida(Lutador.DURACAO_INVESTIDA)
		"salto":
			return l.ajustes.duracao_salto + 0.2
	return 0.25


## Clipe próprio: a primeira metade dura o aviso (em t = metade a investida arranca ou a área acerta) e a segunda, o
## golpe. Devolve a velocidade que faz cada metade caber no seu tempo.
func _velocidade_clipe_proprio(nome: String) -> float:
	var metade := animacoes.get_animation(nome).length * 0.5
	return metade / (_proprio_preparo if _proprio_t < _proprio_preparo else _proprio_golpe)


## Depois da ação: true enquanto o clipe próprio que estava tocando ainda não chegou ao fim.
func _clipe_proprio_sobrando(delta: float) -> bool:
	if _proprio_preparo <= 0.0 or _dano_t > 0.0:
		_proprio_preparo = 0.0
		return false
	_proprio_t += delta
	if _proprio_t >= _proprio_preparo + _proprio_golpe:
		_proprio_preparo = 0.0
		return false
	arvore.set(PARAM_VELOCIDADE, _velocidade_clipe_proprio(_atual))
	return true


func pontos_do_clipe(nome: StringName, inicio := 0.0) -> PackedVector3Array:
	var pontos := PackedVector3Array()
	if not animacoes.has_animation(nome):
		return pontos
	var esqueletos := find_children("*", "Skeleton3D", true, false)
	var duracao := animacoes.get_animation(nome).length
	arvore.active = false
	animacoes.play(nome)
	for i in AMOSTRAS_CLIPE:
		animacoes.seek(duracao * lerpf(inicio, 0.99, i / float(AMOSTRAS_CLIPE - 1)), true)
		for no in esqueletos:
			var esqueleto := no as Skeleton3D
			var para_modelo := global_transform.affine_inverse() * esqueleto.global_transform
			for osso in esqueleto.get_bone_count():
				pontos.append(para_modelo * esqueleto.get_bone_global_pose(osso).origin)
	animacoes.stop()
	arvore.active = true
	return pontos


func comemorar() -> void:
	_tocar("vitoria" if animacoes.has_animation(&"vitoria") else "parado")


func abater() -> void:
	_tocar("atordoado", true, RITMO_ABATIDO)


func derrotar() -> void:
	_tocar("derrota")


func _tocar(nome: String, reiniciar := false, velocidade := 1.0) -> void:
	arvore.set(PARAM_VELOCIDADE, velocidade)
	if nome != _atual or reiniciar:
		arvore.set(PARAM_ESTADO, nome)
		_atual = nome
