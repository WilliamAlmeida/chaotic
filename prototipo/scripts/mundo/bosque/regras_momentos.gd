class_name RegrasMomentos
extends RefCounted
## Sorteio da vida de todo dia do Bosque (design/conteudo/roteiro-bosque.md): momentos curtos das criaturas que já vivem a
## vida nova, conforme o período e o clima. Um por período, e nunca o mesmo em dois períodos seguidos. Regras puras.

const ESCORREGA: StringName = &"escorrega"
const RONCA: StringName = &"ronca"
const ATRAVESSA: StringName = &"atravessa"
const ENCARAM: StringName = &"encaram"
const CHEIRA: StringName = &"cheira"
const OS_TRES: StringName = &"os_tres"

## Momento -> [quem participa (o primeiro é quem começa), períodos, climas (vazio = qualquer), peso no sorteio].
const TABELA := {
	ESCORREGA: [[&"craguil"], [&"dia"], [&"chuva"], 3.0],
	RONCA: [[&"craguil"], [&"noite"], [], 2.0],
	ATRAVESSA: [[&"fumarel"], [&"noite"], [&"limpo", &"nevoa", &"vento", &"calor"], 2.0],
	ENCARAM: [[&"fumarel", &"velamar"], [&"amanhecer"], [], 2.0],
	CHEIRA: [[&"craguil", &"velamar"], [&"dia"], [], 1.0],
	# O prêmio de quem continua voltando.
	OS_TRES: [[&"velamar", &"fumarel", &"craguil"], [&"noite"], [&"chuva"], 1.0],
}


## Momentos possíveis agora. `prontas` = espécies que já vivem a vida nova.
static func possiveis(periodo: StringName, clima: StringName, prontas: Array[StringName], ultimo: StringName) -> Array[StringName]:
	var r: Array[StringName] = []
	for id: StringName in TABELA:
		var m: Array = TABELA[id]
		if id != ultimo and (m[1] as Array).has(periodo) and ((m[2] as Array).is_empty() or (m[2] as Array).has(clima)) \
				and (m[0] as Array).all(func(q: StringName) -> bool: return prontas.has(q)):
			r.append(id)
	return r


## O momento do período (&"" = nenhum), sempre o mesmo para a mesma `semente`.
static func sortear(ids: Array[StringName], semente: int) -> StringName:
	var total := 0.0
	for id in ids:
		total += float(TABELA[id][3])
	if total <= 0.0:
		return &""
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var x := rng.randf() * total
	for id in ids:
		x -= float(TABELA[id][3])
		if x <= 0.0:
			return id
	return ids[-1]
