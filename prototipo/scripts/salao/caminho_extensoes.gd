class_name CaminhoExtensoes
extends RefCounted
## Caminho a pé entre dois pontos do Salão expandido (production/planos/salao-expandido.md): quem vai de um lugar a
## outro passa pelo portão e pela ponte de cada extensão. Regra pura, usada pelo rastro de passos (Salao.caminho_ate).
## Cada extensão é a lista dos pontos de passagem dela, do átrio para dentro (os marcadores Caminho/P1, P2... da cena).

## Daqui para fora (m do centro do átrio, no plano) um ponto está na ponte ou na plataforma de uma extensão.
const RAIO_ATRIO := 11.2
## Abertura (graus) em volta do eixo da ponte em que um ponto conta como da extensão.
const ABERTURA := 25.0


## Pontos do caminho de `de` até `ate`, com os dois nas pontas.
static func montar(de: Vector3, ate: Vector3, extensoes: Array[PackedVector3Array]) -> PackedVector3Array:
	var origem := extensao_de(de, extensoes)
	var destino := extensao_de(ate, extensoes)
	var r := PackedVector3Array([de])
	if origem == destino:
		if origem >= 0:
			r.append_array(_entre(extensoes[origem], _raio(de), _raio(ate)))
	else:
		if origem >= 0:
			r.append_array(_entre(extensoes[origem], _raio(de), 0.0))
		if destino >= 0:
			r.append_array(_entre(extensoes[destino], 0.0, _raio(ate)))
	r.append(ate)
	return r


## Índice da extensão em que `p` está (-1 = no átrio).
static func extensao_de(p: Vector3, extensoes: Array[PackedVector3Array]) -> int:
	if _raio(p) <= RAIO_ATRIO:
		return -1
	for i in extensoes.size():
		if extensoes[i].is_empty():
			continue
		var eixo := extensoes[i][extensoes[i].size() - 1]
		if absf(Vector2(eixo.x, eixo.z).angle_to(Vector2(p.x, p.z))) <= deg_to_rad(ABERTURA):
			return i
	return -1


## Pontos de passagem entre os raios `de` e `ate`, na ordem de quem anda de um para o outro.
static func _entre(pontos: PackedVector3Array, de: float, ate: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for p in pontos:
		if _raio(p) > minf(de, ate) and _raio(p) < maxf(de, ate):
			r.append(p)
	if de > ate:
		r.reverse()
	return r


static func _raio(p: Vector3) -> float:
	return Vector2(p.x, p.z).length()
