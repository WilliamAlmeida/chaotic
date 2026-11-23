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
const ANIMACAO_DA_ACAO := {"basico": "atacar", "projetil": "conjurar", "area": "conjurar", "investida": "investida", "salto": "salto"}

@export var arvore: AnimationTree
@export var animacoes: AnimationPlayer

var _atual := "parado"
var _acao_t_anterior := 0.0
var _dano_t := 0.0


func _ready() -> void:
	# A pintura do GLB está nas cores de vértice; o material toon as usa.
	for no in find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		if malha.material_override == null:
			var material := Efeitos.material_toon(Color.WHITE, 0.0, true, 2.0, true)
			# O alfa da cor de vértice marca o que brilha (fissuras, núcleos, olhos); ver toon.gdshader.
			material.set_shader_parameter(&"forca_brilho_vertice", FORCA_BRILHO)
			malha.material_override = material
	super()


func reagir_dano() -> void:
	_dano_t = 0.35


func animar(delta: float, l: Lutador, horizontal: Vector3) -> void:
	_dano_t = maxf(0.0, _dano_t - delta)
	if not l.vivo():
		return
	if l.atordoado():
		_tocar("atordoado")
	elif l.cantando():
		_tocar("cantar")
	elif l.acao_atual() != "":
		var tipo := l.acao_atual()
		var t := l.tempo_acao()
		var nome: String = ANIMACAO_DA_ACAO.get(tipo, "atacar")
		var nova := t < _acao_t_anterior or _atual != nome
		_acao_t_anterior = t
		var velocidade := 1.0
		if animacoes.has_animation(nome):
			velocidade = animacoes.get_animation(nome).length / float(DURACAO_ACOES.get(tipo, 0.5))
		_tocar(nome, nova, velocidade)
		return
	elif l.esquivando():
		_tocar("esquiva", _atual != "esquiva", 1.5)
	elif _dano_t > 0.0:
		_tocar("dano", _atual != "dano")
	else:
		var v := Vector2(horizontal.x, horizontal.z).length()
		if v > 5.5:
			_tocar("correr", false, clampf(v / 8.0, 0.8, 1.4))
		elif v > 0.5:
			_tocar("andar", false, clampf(v / 3.5, 0.7, 1.5))
		else:
			_tocar("parado")
	_acao_t_anterior = 0.0


## Animação no mundo (criatura selvagem, sem Lutador): acao = arquétipo do poder em curso, ou "" para andar/parado
## pela velocidade horizontal.
func animar_mundo(horizontal: Vector3, acao: String) -> void:
	if acao != "":
		_tocar(ANIMACAO_DA_ACAO.get(acao, "conjurar"))
		return
	var v := Vector2(horizontal.x, horizontal.z).length()
	if v > 0.5:
		_tocar("andar", false, clampf(v / 3.5, 0.7, 1.5))
	else:
		_tocar("parado")


func derrotar() -> void:
	_tocar("derrota")


func _tocar(nome: String, reiniciar := false, velocidade := 1.0) -> void:
	arvore.set(PARAM_VELOCIDADE, velocidade)
	if nome != _atual or reiniciar:
		arvore.set(PARAM_ESTADO, nome)
		_atual = nome
