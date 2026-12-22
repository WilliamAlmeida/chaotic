class_name Arena
extends Node3D
## Raiz da cena de uma arena (res://cenas/arenas/<id>.tscn): céu, luz, chão, borda,
## obstáculos (filhos de Obstaculos) e perigos (filhos de Perigos).
## Responde às perguntas de cenário da IA, dos projéteis e da batalha.

const RAIO := 20.0

var _obstaculos: Array[Obstaculo] = []
var _perigos: Array[Perigo] = []
var _armadilhas: Array[Armadilha] = []
## Tempos e forças das armadilhas; a Batalha define com os ajustes da luta.
var ajustes_armadilhas := AjustesCombate.new()
## O que muda a cada rodada (null = nada); a Batalha define antes de pôr a arena na árvore.
var arrumacao: ArrumacaoDados
## Estado da rodada atual (null = como começou).
var estado_rodada: EstadoRodada
## Raio de cada perigo da arrumação na 1ª rodada.
var _raios_base: Dictionary[Perigo, float] = {}
## Perigos que só valem na rodada atual, e os sorteados para cada uma.
var _extras: Array[Perigo] = []
var _extras_por_rodada: Array = []
var _particulas_rodada: Node3D
## Tempo (s) até a próxima armadilha disparar sozinha e qual é a vez.
var _sozinha_t := 0.0
var _sozinha_i := 0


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
			_raios_base[no as Perigo] = (no as Perigo).raio
	# Só existe quando a arrumação sorteada tem armadilhas (arrumar).
	if has_node(^"Armadilhas"):
		for no in $Armadilhas.get_children():
			if no is Armadilha:
				_armadilhas.append(no)
				(no as Armadilha).entrar_na_arena(self)


## Troca os obstáculos e perigos da cena pelos do plano (SorteioArrumacao.sortear). Chame antes de pôr a arena na
## árvore. As peças novas são cópias das da cena, para manter as cores da arena; tipo de perigo que a cena não tem é
## ignorado. Plano vazio não muda nada.
func arrumar(plano: Dictionary) -> void:
	if plano.is_empty():
		return
	_extras_por_rodada = plano.get("extras", [])
	var pai_o := $Obstaculos
	var pai_p := $Perigos
	var modelo_o: Obstaculo = null
	var modelos_p: Dictionary[String, Perigo] = {}
	for no: Node in pai_o.get_children():
		if modelo_o == null and no is Obstaculo:
			modelo_o = no
	for no: Node in pai_p.get_children():
		if no is Perigo and not modelos_p.has((no as Perigo).tipo):
			modelos_p[(no as Perigo).tipo] = no
	var novos_o: Array[Obstaculo] = []
	var novos_p: Array[Perigo] = []
	if modelo_o != null:
		for item: Dictionary in plano["obstaculos"]:
			var o := modelo_o.duplicate() as Obstaculo
			o.estilo = item["estilo"]
			o.raio = item["raio"]
			o.altura = item["altura"]
			_colocar(o, item["posicao"], item["giro"])
			novos_o.append(o)
	for item: Dictionary in plano["perigos"]:
		if not modelos_p.has(item["tipo"]):
			continue
		var p := modelos_p[item["tipo"]].duplicate() as Perigo
		p.raio = item["raio"]
		p.semente = item["semente"]
		_colocar(p, item["posicao"], 0.0)
		novos_p.append(p)
	for pai: Node in [pai_o, pai_p]:
		for no: Node in pai.get_children():
			pai.remove_child(no)
			no.free()
	for i: int in novos_o.size():
		novos_o[i].name = "Obstaculo%d" % (i + 1)
		pai_o.add_child(novos_o[i])
	for i: int in novos_p.size():
		novos_p[i].name = "Perigo%d" % (i + 1)
		pai_p.add_child(novos_p[i])


	var pai_a := Node3D.new()
	pai_a.name = "Armadilhas"
	add_child(pai_a)
	for item: Dictionary in plano.get("armadilhas", []):
		var a := Armadilha.criar(item["forma"])
		if a == null:
			continue
		a.raio = item["raio"]
		_colocar(a, item["posicao"], 0.0)
		a.name = "Armadilha%d" % (pai_a.get_child_count() + 1)
		pai_a.add_child(a)


## Põe a arena no estado da rodada `numero`: perigos crescem ou voltam, entram e saem os extras. Chame antes de
## reiniciar_armadilhas(). A mesma rodada (refeita) dá sempre o mesmo resultado.
func aplicar_rodada(numero: int) -> void:
	estado_rodada = arrumacao.rodada(numero) if arrumacao != null else null
	for p: Perigo in _raios_base:
		if is_instance_valid(p):
			var fator: float = estado_rodada.escala_perigos.get(p.tipo, 1.0) if estado_rodada != null else 1.0
			p.crescer(_raios_base[p] * fator)
	for p: Perigo in _extras:
		remover_perigo(p)
	_extras.clear()
	if is_instance_valid(_particulas_rodada):
		_particulas_rodada.queue_free()
	_particulas_rodada = null
	_sozinha_i = 0
	_sozinha_t = 0.0
	if estado_rodada == null:
		return
	_sozinha_t = estado_rodada.armadilhas_sozinhas
	var qual := arrumacao.rodadas.find(estado_rodada)
	if qual < _extras_por_rodada.size():
		for item: Dictionary in _extras_por_rodada[qual]:
			_por_extra(item)
	if estado_rodada.particulas != "" and DisplayServer.get_name() != "headless":
		var particulas := (load("res://cenas/cenario/particulas_ambiente.tscn") as PackedScene).instantiate() as ParticulasAmbiente
		particulas.tema = estado_rodada.particulas
		add_child(particulas)
		_particulas_rodada = particulas


## Vai para o fim da lista: onde dois perigos se cobrem, vale o da arena.
func _por_extra(item: Dictionary) -> void:
	var p := Perigo.new()
	p.tipo = item["tipo"]
	p.raio = item["raio"]
	p.semente = item["semente"]
	if not _perigos.is_empty():
		p.cor_nevoa = _perigos[0].cor_nevoa
	_colocar(p, item["posicao"], 0.0)
	$Perigos.add_child(p)
	_perigos.append(p)
	_extras.append(p)


## Fator da resistência dos pilares instáveis nesta rodada.
func mult_resistencia() -> float:
	return estado_rodada.mult_resistencia if estado_rodada != null else 1.0


func _colocar(no: Node3D, pos: Vector2, giro: float) -> void:
	no.transform = Transform3D(Basis(Vector3.UP, giro), Vector3(pos.x, 0.0, pos.y))


func _on_obstaculo_destruido(o: Obstaculo) -> void:
	_obstaculos.erase(o)


## Obstáculos de pé (os destruídos saem da lista). Não altere a lista retornada.
func obstaculos() -> Array[Obstaculo]:
	return _obstaculos


func perigos() -> Array[Perigo]:
	return _perigos


func armadilhas() -> Array[Armadilha]:
	return _armadilhas


## Um tick da luta para as armadilhas (chamado pela Batalha).
func processar_armadilhas(delta: float, lutadores: Array[Lutador]) -> void:
	for a: Armadilha in _armadilhas:
		a.processar(delta, lutadores, ajustes_armadilhas)
	if estado_rodada == null or estado_rodada.armadilhas_sozinhas <= 0.0 or _armadilhas.is_empty():
		return
	_sozinha_t -= delta
	if _sozinha_t <= 0.0:
		_sozinha_t = estado_rodada.armadilhas_sozinhas
		_armadilhas[_sozinha_i % _armadilhas.size()].disparar(ajustes_armadilhas)
		_sozinha_i += 1


func reiniciar_armadilhas() -> void:
	for a: Armadilha in _armadilhas:
		a.reiniciar()


## Um golpe de área (raio dele) ou projétil passou em `pos`: pode acionar armadilhas.
func golpe_passou(pos: Vector3, raio: float) -> void:
	for a: Armadilha in _armadilhas:
		a.golpe(pos, raio, ajustes_armadilhas)


## Armadilha que ameaça este ponto agora (null = nenhuma).
func armadilha_ameaca(pos: Vector3) -> Armadilha:
	for a: Armadilha in _armadilhas:
		if a.ameaca(pos):
			return a
	return null


## Armadilha em que vale atirar de `de` para pegar quem está em `para`: pilar que cairia nele, torre que lhe daria choque
## (null = nenhuma).
func armadilha_no_tiro(de: Vector3, para: Vector3) -> Armadilha:
	for a: Armadilha in _armadilhas:
		if a.vale_atirar(de, para):
			return a
	return null


## Armadilha pronta, das que um golpe aciona (gêiser, redemoinho), que pegaria quem está em `pos` (null = nenhuma).
func armadilha_pronta_em(pos: Vector3) -> Armadilha:
	for a: Armadilha in _armadilhas:
		if a.distancia_de_golpe() > 0.0 and a.estado == Armadilha.Fase.PRONTA and a.distancia(pos) <= a.alcance():
			return a
	return null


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
	# Antes do dano: o pilar instável precisa saber de onde veio o golpe que o derruba.
	golpe_passou(pos, raio)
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
