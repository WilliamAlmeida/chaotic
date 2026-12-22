class_name PalcoCampeao
extends LadoConfronto
## Palco 3D do final do jogo: o explorador (o jogador) coroado no pódio, de punho ao alto, com a criatura dele
## comemorando ao lado e os seis rivais da escada atrás, festejando um de cada vez.

const CENA_EXPLORADOR := "res://cenas/mundo/explorador.tscn"
const CENA_COROA := "res://cenas/ui/rivais/coroa.tscn"
## Espaço (m) do explorador ao lado da criatura e a altura dele com o braço erguido.
const LARGURA_EXPLORADOR := 1.3
const ALTURA_EXPLORADOR := 2.35
## Rivais: distância (m) atrás do pódio e vão entre eles, como aparecem na tela na altura do pódio.
const ATRAS := 2.4
const VAO := 0.56
## Segundos entre o gesto de um rival e o do próximo.
const INTERVALO_GESTO := 0.55

var _explorador: ModeloExplorador
var _rivais: Array[FiguraDuelista] = []
var _raio := 2.0
## Largura (m) da criatura vista da câmera.
var _largura_criatura := 0.0
var _proximo_gesto := 1.0
var _vez := 0


func _init() -> void:
	super()
	pedestal = true


func _montar_palco() -> void:
	super()
	_montar_explorador()
	_montar_rivais()


## A criatura fica do lado direito do pódio e o explorador do esquerdo: o enquadramento conta os dois.
func _enquadrar() -> void:
	if not _montado:
		return
	var e := EnquadreCriatura.medir(_modelo, _direcao, &"vitoria") if _modelo != null else null
	_largura_criatura = e.tamanho.x if e != null else 0.0
	var largura := _largura_criatura + LARGURA_EXPLORADOR
	var altura := maxf(e.tamanho.y if e != null else 0.0, ALTURA_EXPLORADOR)
	var lado := Vector3.UP.cross(_direcao)
	_raio = clampf(largura * 0.56, 1.6, 3.4)
	if _modelo != null:
		_modelo.position = _chao + Vector3.UP * ALTURA_BASE + lado * (LARGURA_EXPLORADOR * 0.5)
	if _explorador != null:
		_explorador.position = _chao + Vector3.UP * ALTURA_BASE - lado * (largura * 0.5 - LARGURA_EXPLORADOR * 0.5) \
				+ _direcao * 0.35
	_centro = _chao + Vector3.UP * (altura * 0.5)
	var grupo := EnquadreCriatura.new()
	grupo.tamanho = Vector2(largura, altura)
	grupo.a_frente = e.a_frente if e != null else 0.6
	_distancia = grupo.distancia(FOV, fracao, float(size.x) / maxf(size.y, 1.0))
	if _base == null:
		_montar_base(_raio)
	_posicionar()


func _process(delta: float) -> void:
	super(delta)
	if _modelo != null and _modelo.is_inside_tree():
		_modelo.comemorar()
	if _explorador != null:
		_explorador.festejar(delta)
	_proximo_gesto -= delta
	if _proximo_gesto <= 0.0 and not _rivais.is_empty():
		_proximo_gesto = INTERVALO_GESTO
		_rivais[_vez % _rivais.size()].gesto_escolhido()
		# De três em três: os vizinhos não gesticulam juntos.
		_vez += 5


## O boneco do explorador sem o corpo físico nem os controles, com a coroa na cabeça.
func _montar_explorador() -> void:
	var inteiro := (load(CENA_EXPLORADOR) as PackedScene).instantiate()
	_explorador = inteiro.get_node(^"Malha") as ModeloExplorador
	inteiro.remove_child(_explorador)
	inteiro.free()
	_explorador.basis = Basis.looking_at(_direcao, Vector3.UP).rotated(Vector3.UP, -0.2).scaled(Vector3.ONE * 0.98)
	add_child(_explorador)
	_explorador.get_node(^"Quadril/Tronco/Cabeca").add_child((load(CENA_COROA) as PackedScene).instantiate())
	_enquadrar()


## Dois rivais à esquerda do explorador, um entre ele e a criatura e três à direita dela (a Campeã é a mais perto).
func _montar_rivais() -> void:
	var meia := (_largura_criatura + LARGURA_EXPLORADOR) * 0.5
	var explorador := -meia + LARGURA_EXPLORADOR * 0.5
	var lugares: Array[float] = [explorador - 0.66 - VAO, meia + 0.4 + VAO * 2.0, explorador - 0.66,
		-meia + LARGURA_EXPLORADOR + 0.36, meia + 0.4 + VAO, meia + 0.4]
	var ordem := Dados.npcs_em_ordem()
	var lado := Vector3.UP.cross(_direcao)
	var fundo := _raio + ATRAS
	for i in mini(ordem.size(), lugares.size()):
		var figura := FiguraDuelista.do_npc(ordem[i])
		if figura == null:
			continue
		# Mais longe da câmera, tudo se junta: abre na mesma proporção para aparecer no lugar certo.
		var x := lugares[i] * (_distancia + fundo) / _distancia
		figura.fase = i * 0.7
		add_child(figura)
		figura.position = _chao - _direcao * (fundo + 0.5 * (i % 2)) + lado * x
		figura.basis = Basis.looking_at((_direcao - lado * x * 0.08).normalized(), Vector3.UP)
		_rivais.append(figura)
