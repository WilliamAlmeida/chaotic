class_name FusaoTravessia
extends RefCounted
## Junta as peças de pedra da travessia (Grota Velha, segredos, fenda, ilhota, ruína) depois de montadas (frente G5;
## desempenho-2026-12-19.md, gargalo 3: uma MeshInstance3D por pedra dava ~290 chamadas de desenho com a Grota à
## vista). As peças fixas viram uma malha por trecho do mapa (TRECHO m), com a mesma aparência (a cor de cada peça vai
## para a cor de vértice e as de material igual dividem uma superfície); os bloqueios (que mudam de estado) ganham uma malha única só enquanto estão fechados (VisualFundidoBloqueio).
## Não mexe em colisão nem em navegação: só tira as MeshInstance3D, deixa os StaticBody3D e as formas onde estão.
## O que tem script próprio (Bloqueio, MarcoCenario...) fica fora da junção das peças fixas.

## Lado (m) do trecho do mapa de cada malha juntada (o que está fora da vista continua sendo descartado).
const TRECHO := 48.0

var _raiz: Node3D
var _material: StandardMaterial3D


## `raiz`: a Travessia (as pedras dela usam StandardMaterial3D de aspereza 0,95).
func _init(raiz: Node3D) -> void:
	_raiz = raiz
	_material = FusorMalhas.material_cor_vertice(0.95)


## Junta tudo. Devolve {"pecas": quantas MeshInstance3D saíram, "malhas": quantas malhas juntadas entraram,
## "bloqueios": quantos bloqueios ganharam a malha única}.
func fundir() -> Dictionary:
	var pecas: Array[MeshInstance3D] = []
	var bloqueios: Array[Bloqueio] = []
	_coletar(_raiz, pecas, bloqueios)
	# Peças fixas por trecho do mapa.
	var por_trecho: Dictionary = {}
	for mi: MeshInstance3D in pecas:
		var p := mi.global_position
		var chave := Vector2i(int(floorf(p.x / TRECHO)), int(floorf(p.z / TRECHO)))
		if not por_trecho.has(chave):
			por_trecho[chave] = []
		(por_trecho[chave] as Array).append(mi)
	var inv := _raiz.global_transform.affine_inverse()
	var todas: Array[MeshInstance3D] = []
	var malhas := 0
	for chave: Vector2i in por_trecho:
		var fusor := FusorMalhas.new(_material)
		var juntadas: Array[MeshInstance3D] = []
		for mi: MeshInstance3D in por_trecho[chave]:
			if fusor.acrescentar(mi, inv * mi.global_transform):
				juntadas.append(mi)
		if fusor.vazio():
			continue
		var m := MeshInstance3D.new()
		m.name = "Fundida_%d_%d" % [chave.x, chave.y]
		m.mesh = fusor.malha()
		_raiz.add_child(m)
		malhas += 1
		for mi: MeshInstance3D in juntadas:
			mi.set_meta(&"fundida", true)
			todas.append(mi)
	for mi: MeshInstance3D in todas:
		_tirar(mi)
	for b: Bloqueio in bloqueios:
		VisualFundidoBloqueio.ligar(b)
	return {"pecas": todas.size(), "malhas": malhas, "bloqueios": bloqueios.size()}


## Peças fixas: MeshInstance3D visíveis sem script, fora de nós com script; e os Bloqueio.
func _coletar(no: Node, pecas: Array[MeshInstance3D], bloqueios: Array[Bloqueio]) -> void:
	for f: Node in no.get_children():
		if f is Bloqueio:
			bloqueios.append(f as Bloqueio)
			continue
		if f.get_script() != null:
			continue
		if f is MeshInstance3D and (f as MeshInstance3D).visible:
			pecas.append(f as MeshInstance3D)
		if f is Node3D and not (f as Node3D).visible:
			continue
		_coletar(f, pecas, bloqueios)


## Tira a peça do desenho: sai da árvore se tudo embaixo dela também foi juntado; senão só fica sem malha (os
## filhos que não entraram na junção seguem lá).
func _tirar(mi: MeshInstance3D) -> void:
	if mi.is_queued_for_deletion():
		return
	if _so_juntadas(mi):
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	else:
		mi.mesh = null


func _so_juntadas(no: Node) -> bool:
	for f: Node in no.get_children():
		if not f.has_meta(&"fundida") or not _so_juntadas(f):
			return false
	return true
