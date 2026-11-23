class_name GradeAltura
extends Resource
## Alturas do relevo amostradas numa grade quadrada (gerada por ferramentas/mundo_gerar_terreno a partir de
## MapaTeralume.altura). A malha do chão, a colisão e o cenário usam a mesma grade, então o que se vê é o que se
## pisa. altura_em() interpola no mesmo triângulo da malha (diagonal de (i, j) a (i+1, j+1)).

## Amostras por lado.
@export var n := 2
## Lado do quadrado (m), centrado na origem.
@export var lado := 2.0
## Alturas linha a linha: índice j * n + i, com x = -lado/2 + i * passo e z = -lado/2 + j * passo.
@export var alturas := PackedFloat32Array()

var passo: float:
	get:
		return lado / float(n - 1)


## Altura da amostra (i, j), presa à grade.
func amostra(i: int, j: int) -> float:
	return alturas[clampi(j, 0, n - 1) * n + clampi(i, 0, n - 1)]


## Altura do chão no ponto (x, z), igual à da malha (interpola no triângulo que contém o ponto).
func altura_em(x: float, z: float) -> float:
	var fx := (x + lado * 0.5) / passo
	var fz := (z + lado * 0.5) / passo
	var i := clampi(int(floorf(fx)), 0, n - 2)
	var j := clampi(int(floorf(fz)), 0, n - 2)
	var u := clampf(fx - i, 0.0, 1.0)
	var v := clampf(fz - j, 0.0, 1.0)
	var a := amostra(i, j)
	var b := amostra(i + 1, j)
	var c := amostra(i, j + 1)
	var d := amostra(i + 1, j + 1)
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## Normal do chão no ponto (pelas diferenças da grade).
func normal_em(x: float, z: float) -> Vector3:
	var e := passo
	return Vector3(altura_em(x - e, z) - altura_em(x + e, z), 2.0 * e, altura_em(x, z - e) - altura_em(x, z + e)).normalized()
