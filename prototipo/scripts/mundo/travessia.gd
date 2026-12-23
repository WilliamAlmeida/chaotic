class_name Travessia
extends Node3D
## Os bloqueios de uma Região (design/gdd/travessia-e-bloqueios.md): reúne os Bloqueio filhos, restaura os
## permanentes já abertos (EstadoJogo.bloqueios_abertos, regra 5), grava os que abrem (Jogo.abrir_bloqueio) e entrega
## os efeitos de terreno no ponto do eco ou da habilidade de uma criatura selvagem (regra 12). Não emite estímulo:
## o único estímulo é o do eco, e quem o emite é o componente Ecos (A3); criatura não emite (A5).

## Um bloqueio abriu (eco, criatura ou restauração).
signal bloqueio_aberto(bloqueio: Bloqueio)

var _bloqueios: Array[Bloqueio] = []


func _ready() -> void:
	reunir()


## Junta os Bloqueio descendentes, restaura os abertos gravados e liga a gravação. Pode ser chamado de novo.
func reunir() -> void:
	_bloqueios.clear()
	_coletar(self)
	var abertos: Array[StringName] = Jogo.estado.bloqueios_abertos if Jogo.estado != null else ([] as Array[StringName])
	for b: Bloqueio in _bloqueios:
		if not b.abriu.is_connected(_ao_abrir):
			b.abriu.connect(_ao_abrir)
		if b.dados != null and b.dados.permanente and b.id_bloqueio != &"" and abertos.has(b.id_bloqueio):
			b.abrir(false)


## Bloqueios da Região (cópia).
func bloqueios() -> Array[Bloqueio]:
	return _bloqueios.duplicate()


## Bloqueio pelo id (null se não houver).
func bloqueio(id: StringName) -> Bloqueio:
	for b: Bloqueio in _bloqueios:
		if b.id_bloqueio == id:
			return b
	return null


## Aplica um efeito de terreno em volta de `ponto` (raio em m, no plano, contado da borda do bloqueio). Devolve
## {Bloqueio: resultado} dos que receberam.
func aplicar_efeito(efeito: StringName, ponto: Vector3, raio: float, atraso := 0.0, de_criatura := false) -> Dictionary:
	var r := {}
	if efeito == &"" or efeito == RegrasTravessia.NENHUM:
		return r
	for b: Bloqueio in _bloqueios:
		if not is_instance_valid(b) or not b.is_inside_tree() or (de_criatura and b.so_ecos):
			continue
		if distancia_plana(b, ponto) <= raio:
			r[b] = b.receber_efeito(efeito, atraso)
	return r


## Habilidade de uma criatura selvagem executada em `ponto` (R13d; regra 20): aplica a chave do elemento da espécie
## dela, no raio da habilidade (mínimo 1 m). O caminho aberto assim persiste igual; não há estímulo (A5).
func aplicar_habilidade_de_criatura(criatura: Criatura, poder: PoderDados, ponto: Vector3) -> Dictionary:
	if poder == null or criatura == null:
		return {}
	return aplicar_efeito(RegrasTravessia.efeito_da_especie(criatura.especie), ponto, maxf(poder.raio(), 1.0), 0.0, true)


## Bloqueio sob a mira até `alcance` m do explorador: o mais perto do raio que passa a até raio_mira do centro.
func mirado(origem: Vector3, direcao: Vector3, de: Vector3, alcance: float) -> Bloqueio:
	var melhor: Bloqueio = null
	var menor := INF
	for b: Bloqueio in _bloqueios:
		if not is_instance_valid(b) or not b.is_inside_tree():
			continue
		if b.aberto and b.dados != null and b.dados.abre:
			continue
		if Vector2(b.centro().x - de.x, b.centro().z - de.z).length() > alcance:
			continue
		var t := RegrasTravessia.distancia_mira(origem, direcao, b.centro(), b.raio_mira)
		if t >= 0.0 and t < menor:
			menor = t
			melhor = b
	return melhor


## Distância (m, no plano) de `ponto` à borda da caixa do bloqueio (0 dentro).
static func distancia_plana(b: Bloqueio, ponto: Vector3) -> float:
	var local := b.global_transform.affine_inverse() * ponto
	var meia := Vector2(b.tamanho.x * 0.5, b.tamanho.z * 0.5)
	var dx := maxf(absf(local.x) - meia.x, 0.0)
	var dz := maxf(absf(local.z) - meia.y, 0.0)
	return Vector2(dx, dz).length()


func _ao_abrir(b: Bloqueio) -> void:
	if b.dados != null and b.dados.permanente and b.id_bloqueio != &"" and Jogo.estado != null:
		Jogo.abrir_bloqueio(b.id_bloqueio)
	bloqueio_aberto.emit(b)


func _coletar(no: Node) -> void:
	for f: Node in no.get_children():
		if f is Bloqueio:
			_bloqueios.append(f as Bloqueio)
		_coletar(f)
