class_name Arena
extends Node3D
## Raiz da cena de uma arena (res://cenas/arenas/<id>.tscn): céu, luz, chão, borda,
## obstáculos (filhos de Obstaculos) e perigos (filhos de Perigos).
## Responde às perguntas de cenário da IA, dos projéteis e da batalha.

const RAIO := 20.0

var _obstaculos: Array[Obstaculo] = []
var _perigos: Array[Perigo] = []


func _ready() -> void:
	add_to_group("arena")
	for no in $Obstaculos.get_children():
		var o := no as Obstaculo
		if o:
			_obstaculos.append(o)
			o.destruido.connect(_on_obstaculo_destruido)
	for no in $Perigos.get_children():
		if no is Perigo:
			_perigos.append(no)


func _on_obstaculo_destruido(o: Obstaculo) -> void:
	_obstaculos.erase(o)


## Obstáculos de pé (os destruídos saem da lista). Não altere a lista retornada.
func obstaculos() -> Array[Obstaculo]:
	return _obstaculos


func perigos() -> Array[Perigo]:
	return _perigos


## Põe um obstáculo novo na arena (parede do equipamento, equipamento-multiuso.md): vira filho de
## Obstaculos e passa a bloquear projéteis, dar cobertura e quebrar como os outros.
func adicionar_obstaculo(o: Obstaculo, pos: Vector3) -> void:
	$Obstaculos.add_child(o)
	o.global_position = pos
	_obstaculos.append(o)
	o.destruido.connect(_on_obstaculo_destruido)


## Tira um obstáculo temporário: sai da lista na hora e afunda (Obstaculo.recolher).
func remover_obstaculo(o: Obstaculo) -> void:
	if not is_instance_valid(o):
		return
	_obstaculos.erase(o)
	o.recolher()


## Põe um perigo novo na arena (poça e nuvem do equipamento). Entra no começo da lista: o perigo
## mais novo vale primeiro onde dois se cobrem (água sobre lava apaga a lava ali).
func adicionar_perigo(p: Perigo, pos: Vector3) -> void:
	$Perigos.add_child(p)
	p.global_position = Vector3(pos.x, 0.0, pos.z)
	_perigos.insert(0, p)


## Tira um perigo temporário da arena.
func remover_perigo(p: Perigo) -> void:
	if not is_instance_valid(p):
		return
	_perigos.erase(p)
	p.queue_free()


func obstaculo_em(pos: Vector3) -> Obstaculo:
	for o in obstaculos():
		if o.contem(pos):
			return o
	return null


## Verdadeiro se nenhum obstáculo alto bloqueia o caminho entre a e b (usado pela IA antes de atirar).
func linha_livre(a: Vector3, b: Vector3) -> bool:
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	for o in obstaculos():
		var c := o.centro()
		var mais_perto := Geometry2D.get_closest_point_to_segment(c, a2, b2)
		if mais_perto.distance_to(c) < o.raio + 0.15 and o.altura > minf(a.y, b.y) + 0.3:
			return false
	return true


## Ponto atrás do obstáculo mais próximo, do lado oposto ao inimigo. Vector3.INF se não houver.
func ponto_cobertura(de: Vector3, contra: Vector3, alcance := 12.0) -> Vector3:
	var melhor := Vector3.INF
	var melhor_dist := INF
	for o in obstaculos():
		if o.altura < 1.8:
			continue
		var c := o.centro()
		var afastar := (c - Vector2(contra.x, contra.z)).normalized()
		var ponto := c + afastar * (o.raio + 1.3)
		var dist := Vector2(de.x, de.z).distance_to(ponto)
		if dist < alcance and dist < melhor_dist and ponto.length() < RAIO - 1.0:
			melhor = Vector3(ponto.x, 0.0, ponto.y)
			melhor_dist = dist
	return melhor


## Centro do capim alto / névoa mais próximo. Vector3.INF se não houver.
func esconderijo_proximo(de: Vector3, alcance := 12.0) -> Vector3:
	var melhor := Vector3.INF
	var melhor_dist := alcance
	for p in perigos():
		if not p.esconde():
			continue
		var dist := Vector2(de.x, de.z).distance_to(Vector2(p.global_position.x, p.global_position.z))
		if dist < melhor_dist:
			melhor = Vector3(p.global_position.x, 0.0, p.global_position.z)
			melhor_dist = dist
	return melhor


func danificar_area(pos: Vector3, raio: float, dano: float) -> void:
	var plano := Vector2(pos.x, pos.z)
	# Cópia: danificar() pode destruir o obstáculo e tirá-lo da lista.
	for o in _obstaculos.duplicate():
		if plano.distance_to(o.centro()) <= raio + o.raio:
			o.danificar(dano)


## Tipo do perigo no ponto ("" se não houver).
func perigo_em(pos: Vector3) -> String:
	for p in perigos():
		if p.contem(pos):
			return p.tipo
	return ""


## Obstáculos e perigos (posição no plano XZ), para a arte da carta de Local.
func resumo() -> Dictionary:
	var lista_o := []
	for no in $Obstaculos.get_children():
		var o := no as Obstaculo
		if o:
			lista_o.append({"posicao": Vector2(o.position.x, o.position.z), "raio": o.raio, "altura": o.altura, "estilo": o.estilo})
	var lista_p := []
	for no in $Perigos.get_children():
		var p := no as Perigo
		if p:
			lista_p.append({"tipo": p.tipo, "posicao": Vector2(p.position.x, p.position.z), "raio": p.raio})
	return {"obstaculos": lista_o, "perigos": lista_p}
