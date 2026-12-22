class_name TorreChoque
extends Armadilha
## Torre de choque, o "condutor" de arenas-e-locais-vivos.md (regra 9): um projétil ou golpe de área nela, depois do aviso,
## solta uma descarga em quem estiver perto. A água conduz: poça que a descarga alcança dá choque inteira em quem está com
## os pés nela. A esquiva protege. Não quebra: serve de cobertura.
## `raio` é o espaço que o sorteio reserva em volta (a passagem dos lutadores); a descarga alcança torre_alcance.

const RAIO_CORPO := 0.7
const ALTURA := 4.4
## Distância (m) da torre em que um golpe a aciona.
const FOLGA_GOLPE := 0.6
## Acima desta altura (m) a descarga não pega; na poça, só quem está com os pés na água.
const ALTURA_DESCARGA := 3.4
const ALTURA_POCA := 0.6
const ROXO := Color(0.3, 0.2, 0.46)
const AMARELO := Color(1.0, 0.86, 0.2)

var _arena: Arena
var _pegos: Array[Lutador] = []
var _alcance := 4.0
var _duracao_aviso := 0.5
var _duracao := 0.35
var _esfera: MeshInstance3D
var _luz: OmniLight3D


func entrar_na_arena(arena: Arena) -> void:
	_arena = arena
	var corpo := CorpoFirme.new()
	corpo.raio = RAIO_CORPO
	corpo.altura = ALTURA
	corpo.estilo = "torre_choque"
	corpo.cor_rocha = ROXO
	corpo.cor_detalhe = AMARELO
	if not arena.obstaculos().is_empty():
		corpo.cor_sombra = arena.obstaculos()[0].cor_sombra
	arena.adicionar_obstaculo(corpo, global_position)


func golpe(pos: Vector3, raio_golpe: float, ajustes: AjustesCombate) -> void:
	if estado != Fase.PRONTA or pos.y > ALTURA or distancia(pos) > distancia_de_golpe() + raio_golpe:
		return
	_alcance = ajustes.torre_alcance
	_duracao_aviso = ajustes.torre_aviso
	_duracao = ajustes.torre_duracao
	_ir(Fase.AVISO, _duracao_aviso)


func processar(delta: float, lutadores: Array[Lutador], ajustes: AjustesCombate) -> void:
	_alcance = ajustes.torre_alcance
	if estado == Fase.PRONTA:
		return
	restante -= delta
	if estado == Fase.ATIVA:
		for l: Lutador in lutadores:
			if l.vivo() and not _pegos.has(l) and not l.invulneravel() and da_choque(l.global_position):
				_pegos.append(l)
				l.receber_dano_armadilha(ajustes.torre_dano, AMARELO)
	if restante > 0.0:
		return
	match estado:
		Fase.AVISO:
			_pegos.clear()
			_ir(Fase.ATIVA, ajustes.torre_duracao)
		Fase.ATIVA:
			_ir(Fase.RECARGA, ajustes.torre_recarga)
		Fase.RECARGA:
			_ir(Fase.PRONTA)


## A descarga pega quem está neste ponto: perto da torre ou com os pés numa poça que ela alcança.
func da_choque(pos: Vector3) -> bool:
	if distancia(pos) <= _alcance and pos.y <= ALTURA_DESCARGA:
		return true
	return pos.y <= ALTURA_POCA and _poca_em(pos) != null


## Poças de água que a descarga alcança.
func pocas_ligadas() -> Array[Perigo]:
	var lista: Array[Perigo] = []
	if _arena != null:
		for p: Perigo in _arena.perigos():
			if p.ativo and p.tipo == "agua" and distancia(p.global_position) <= _alcance + p.raio:
				lista.append(p)
	return lista


func ameaca(pos: Vector3) -> bool:
	return estado in [Fase.AVISO, Fase.ATIVA] and da_choque(pos)


## Na poça, sai dela; perto da torre, para longe.
func fuga(pos: Vector3) -> Vector3:
	var poca := _poca_em(pos)
	if distancia(pos) > _alcance and poca != null:
		var fora := pos - poca.global_position
		fora.y = 0.0
		if fora.length() > 0.1:
			return fora.normalized()
	return super(pos)


func alcance() -> float:
	return _alcance


func distancia_de_golpe() -> float:
	return RAIO_CORPO + FOLGA_GOLPE


## Atirar na torre vale a pena se ela está no caminho e o alvo, na área do choque.
func vale_atirar(de: Vector3, para: Vector3) -> bool:
	return estado == Fase.PRONTA and _no_caminho(de, para, RAIO_CORPO) and da_choque(para) and not da_choque(de)


func reiniciar() -> void:
	_pegos.clear()
	super()


func _poca_em(pos: Vector3) -> Perigo:
	for p: Perigo in pocas_ligadas():
		if p.contem(pos):
			return p
	return null


# --- Visual ---

func _raio_marca() -> float:
	return RAIO_CORPO + 0.4


func _montar() -> void:
	var c := ConstrutorMalha.new()
	c.esfera(Transform3D.IDENTITY, Vector3.ONE * 0.52, AMARELO, 12, 8, 0.0, null, false, Color(1.0, 0.97, 0.7), 0.8)
	_esfera = _peca("Esfera", c.malha(), FormasCenario.material(true))
	_esfera.position.y = ALTURA + 0.3
	_luz = OmniLight3D.new()
	_luz.light_color = AMARELO
	_luz.omni_range = 9.0
	_luz.light_energy = 0.5
	_luz.position.y = ALTURA
	add_child(_luz)


func _mostrar(novo: Fase) -> void:
	# A esfera é o "pronto": cheia e acesa; encolhe e apaga enquanto recarrega.
	var tw := _esfera.create_tween()
	match novo:
		Fase.AVISO:
			Efeitos.telegrafo(get_parent(), global_position, _alcance, AMARELO, _duracao_aviso)
			for p: Perigo in pocas_ligadas():
				Efeitos.telegrafo(get_parent(), p.global_position + Vector3(0, 0.05, 0), p.raio, AMARELO, _duracao_aviso)
			tw.tween_property(_esfera, "scale", Vector3.ONE * 1.5, _duracao_aviso).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(_luz, "light_energy", 3.0, _duracao_aviso)
		Fase.ATIVA:
			_soltar_raios()
			tw.tween_property(_esfera, "scale", Vector3.ONE * 1.8, 0.05)
			tw.parallel().tween_property(_luz, "light_energy", 6.0, 0.05)
		Fase.RECARGA:
			tw.tween_property(_esfera, "scale", Vector3.ONE * 0.45, 0.4)
			tw.parallel().tween_property(_luz, "light_energy", 0.0, 0.4)
		_:
			tw.tween_property(_esfera, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(_luz, "light_energy", 0.5, 0.4)


## Raios da esfera até a borda da descarga e, nas poças ligadas, correndo pela água.
func _soltar_raios() -> void:
	var topo := Vector3(0, ALTURA + 0.3, 0)
	for i: int in 8:
		var a := TAU * i / 8.0
		_arco(topo, Vector3(cos(a) * _alcance * 0.95, 0.1, sin(a) * _alcance * 0.95), i, 0.55, 0.08)
	for p: Perigo in pocas_ligadas():
		var meio := p.global_position - global_position + Vector3(0, 0.15, 0)
		_arco(topo, meio, 20, 0.5, 0.09)
		for i: int in 5:
			var a := TAU * i / 5.0
			var b := a + 2.4
			_arco(meio + Vector3(cos(a), 0, sin(a)) * p.raio * 0.9, meio + Vector3(cos(b), 0, sin(b)) * p.raio * 0.9, 30 + i, 0.25, 0.06)


func _arco(de: Vector3, ate: Vector3, semente: int, amplitude: float, espessura: float) -> void:
	var arco := ArcoEletrico.new()
	arco.de = de
	arco.ate = ate
	arco.cor = Color(1.0, 0.9, 0.35)
	arco.semente = semente + 1
	arco.amplitude = amplitude
	arco.espessura = espessura
	add_child(arco)
	arco.acender(9.0)
	arco.create_tween().tween_interval(_duracao).finished.connect(arco.queue_free)
