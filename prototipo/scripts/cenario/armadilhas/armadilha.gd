class_name Armadilha
extends Node3D
## Surpresa da arena que um lutador aciona (arenas-e-locais-vivos.md, regras 9 a 11): não escolhe lado, vale para quem estiver
## nela. A Batalha chama processar() a cada tick da luta (ADR-0005: sem sorteio e sem relógio próprio); os efeitos
## visuais só leem o estado. Marca dourada no chão = dá para usar; apagada = recarregando.
## Cada tipo é uma classe filha (CogumeloMola, Geiser, PilarInstavel, Redemoinho, JatoAgua,
## TorreChoque), criada por criar().

## O estado mudou (som e efeitos).
signal mudou(novo: Fase)

enum Fase { PRONTA, AVISO, ATIVA, RECARGA }

const DOURADO := Color(1.0, 0.8, 0.25)

## Raio (m) em que ela age.
var raio := 1.0
var estado := Fase.PRONTA
## Tempo (s) que falta no estado atual (parada em PRONTA).
var restante := 0.0

var _marca: MeshInstance3D
var _mat_marca: StandardMaterial3D


## Armadilha do tipo dado ("cogumelo_mola", "geiser"); null se o tipo não existir.
static func criar(forma: String) -> Armadilha:
	match forma:
		"cogumelo_mola":
			return CogumeloMola.new()
		"geiser":
			return Geiser.new()
		"pilar_instavel":
			return PilarInstavel.new()
		"redemoinho":
			return Redemoinho.new()
		"jato_agua":
			return JatoAgua.new()
		"torre_choque":
			return TorreChoque.new()
	push_error("Armadilha desconhecida: %s" % forma)
	return null


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_marca = MeshInstance3D.new()
	_marca.name = "Marca"
	_marca.mesh = PecasEfeito.anel_plano(1.0 - 0.09 / _raio_marca(), 56)
	_marca.scale = Vector3(_raio_marca(), 1.0, _raio_marca())
	_marca.position.y = 0.06
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat_marca = StandardMaterial3D.new()
	_mat_marca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_marca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_marca.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_marca.albedo_color = DOURADO
	_marca.material_override = _mat_marca
	add_child(_marca)
	# Contorno escuro por baixo: o dourado some em chão claro (areia, pedra).
	var contorno := StandardMaterial3D.new()
	contorno.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contorno.cull_mode = BaseMaterial3D.CULL_DISABLED
	contorno.albedo_color = Color(0.2, 0.12, 0.08)
	var fundo := _peca("ContornoMarca", PecasEfeito.anel_plano(1.0 - 0.2 / _raio_marca(), 56), contorno)
	fundo.scale = Vector3(_raio_marca() + 0.055, 1.0, _raio_marca() + 0.055)
	fundo.position.y = 0.05
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_montar()


## A arena está pronta: hora de pôr nela o que a armadilha precisar (obstáculos).
func entrar_na_arena(_arena_: Arena) -> void:
	pass


## Um tick da luta.
func processar(_delta: float, _lutadores: Array[Lutador], _ajustes: AjustesCombate) -> void:
	pass


## Um golpe de área (raio dele) ou projétil passou em `_pos`.
func golpe(_pos: Vector3, _raio_golpe: float, _ajustes: AjustesCombate) -> void:
	pass


## Dispara sozinha (EstadoRodada.armadilhas_sozinhas), como se um golpe a acertasse no meio. Só se estiver pronta.
func disparar(ajustes: AjustesCombate) -> void:
	golpe(global_position, 0.0, ajustes)


## true se agora faz mal ficar neste ponto (a IA desvia).
func ameaca(_pos: Vector3) -> bool:
	return false


## Até onde (m) ela pega alguém.
func alcance() -> float:
	return raio


## A quantos metros do centro um golpe a aciona (0 = golpe não aciona).
func distancia_de_golpe() -> float:
	return 0.0


## Para onde sair de dentro dela (direção plana).
func fuga(pos: Vector3) -> Vector3:
	var fora := pos - global_position
	fora.y = 0.0
	return fora.normalized() if fora.length() > 0.1 else Vector3.RIGHT


## Vale a pena atirar nela, de `de`, para pegar quem está em `para` (a IA).
func vale_atirar(_de: Vector3, _para: Vector3) -> bool:
	return false


## true se o tiro plano de `de` até `para` passa pelo corpo de `raio_corpo` da armadilha.
func _no_caminho(de: Vector3, para: Vector3, raio_corpo: float) -> bool:
	var a := Vector2(de.x, de.z)
	var b := Vector2(para.x, para.z)
	var aqui := Vector2(global_position.x, global_position.z)
	return Geometry2D.get_closest_point_to_segment(aqui, a, b).distance_to(aqui) < raio_corpo * 0.7


## Volta ao começo (round novo).
func reiniciar() -> void:
	_ir(Fase.PRONTA)


func distancia(pos: Vector3) -> float:
	return Vector2(pos.x - global_position.x, pos.z - global_position.z).length()


func _ir(novo: Fase, tempo := 0.0) -> void:
	restante = tempo
	if novo == estado:
		return
	estado = novo
	if _marca != null:
		create_tween().tween_property(_mat_marca, "albedo_color:a", 0.18 if novo == Fase.RECARGA else 1.0, 0.25)
		_mostrar(novo)
	mudou.emit(novo)


# --- Ganchos do visual (só com tela) ---

func _raio_marca() -> float:
	return raio


## Monta as peças visuais.
func _montar() -> void:
	pass


## Reage à troca de estado.
func _mostrar(_novo: Fase) -> void:
	pass


func _peca(nome: String, malha: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = malha
	m.material_override = material
	add_child(m)
	return m
