class_name MiragemCaravana
extends Node3D
## A caravana no horizonte das Dunas, ao entardecer: o Miralume repete a imagem de quem passou por ali. De longe aparece; quem
## chega perto não acha nada.

const LUGAR := Vector2(2, -52)
const ALTURA := 9.0
const LARGURA := 44.0
## Distâncias (m) em que ela some de vez e em que está inteira.
const SOME := 38.0
const INTEIRA := 62.0
const FORCA := 0.75

var mundo: MundoTeralume
var falas: FalasHistoria
var _tela: TelaDeLuz


static func criar(p_mundo: MundoTeralume, p_falas: FalasHistoria) -> MiragemCaravana:
	var m := MiragemCaravana.new()
	m.name = "MiragemCaravana"
	m.mundo = p_mundo
	m.falas = p_falas
	p_mundo.add_child(m)
	m.global_position = Vector3(LUGAR.x, p_mundo.altura_chao(LUGAR.x, LUGAR.y) + ALTURA, LUGAR.y)
	m._tela = TelaDeLuz.criar(FigurasRegioes.new(), LARGURA)
	m.add_child(m._tela)
	m._tela.no_horizonte()
	m._tela.mostrar(&"partem")
	return m


## Quanto da miragem aparece a `d` m, no período `periodo`.
static func quanto(periodo: StringName, d: float) -> float:
	return FORCA * smoothstep(SOME, INTEIRA, d) if periodo == RegrasTempo.ENTARDECER else 0.0


func _process(delta: float) -> void:
	var p := mundo.explorador.global_position
	var alvo := quanto(mundo.relogio.periodo(), p.distance_to(global_position)) if mundo.relogio != null else 0.0
	_tela.forca = move_toward(_tela.forca, alvo, delta * 0.4)
	if _tela.forca <= 0.0:
		return
	rotation.y = atan2(p.x - global_position.x, p.z - global_position.z)
	# Eles andam e recomeçam, sem nunca chegar.
	if _tela.figuras.t > 8.0:
		_tela.mostrar(&"partem")
	if _tela.forca > FORCA * 0.8 and mundo.camera.camera.is_position_in_frustum(global_position):
		falas.dizer(&"miragem")
