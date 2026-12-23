class_name RelacoesCriaturas
extends Node
## Como as outras espécies de uma região se dão entre si (design/conteudo/historia-completa.md, seção 6): quem persegue quem e
## quem anda atrás de quem. De tempos em tempos, com o jogador perto para ver, o caçador corre atrás da presa, ela foge, e os
## dois voltam ao que faziam. Ninguém se machuca: o mundo não tem dano entre criaturas.

## Região -> [caçador, presa, clima exigido (&"" = qualquer)].
const PERSEGUE := {
	&"cinzas": [&"fumarel", &"cindravil", &""],
	&"dunas": [&"aerisca", &"sirocal", &""],
	&"mares": [&"velamar", &"nacarim", &"chuva"],
}
## Entre uma perseguição e outra (s), quanto dura (s), a que distância (m) começa e o jogador a vê.
const INTERVALO := 55.0
const DURACAO := 8.0
const ALCANCE := 45.0
const VISTA := 42.0
const VEL_CACADOR := 4.0
const VEL_PRESA := 4.7
const FUGA := 16.0
## O Craguil que segue o Talhuno pelo cânion: de quanto em quanto tempo (s) ajusta e a que distância (m) fica.
const SEGUIDOR := ^"Rocha_Craguil1"
const AJUSTE := 4.0
const ATRAS := 3.6

var mundo: MundoTeralume
var regiao: StringName
## Em perseguição agora (null = não).
var cacador: Criatura
var presa: Criatura

var _t := INTERVALO * 0.6
var _seguir := 0.0


static func criar(p_mundo: MundoTeralume, p_regiao: StringName) -> RelacoesCriaturas:
	var r := RelacoesCriaturas.new()
	r.name = "RelacoesCriaturas"
	r.mundo = p_mundo
	r.regiao = p_regiao
	p_mundo.add_child(r)
	return r


func _process(delta: float) -> void:
	_t += delta
	if cacador != null:
		_perseguir()
	elif _t >= INTERVALO and tentar():
		pass
	if regiao == &"rocha":
		_seguir -= delta
		if _seguir <= 0.0:
			_seguir = AJUSTE
			seguir_talhuno()


## Procura um par para começar uma perseguição. true = começou.
func tentar() -> bool:
	var par: Array = PERSEGUE.get(regiao, [])
	if par.is_empty() or (par[2] != &"" and mundo.relogio.clima(regiao) != par[2]):
		return false
	for a in mundo.lista_criaturas():
		if a.especie.id != String(par[0]) or not _livre(a):
			continue
		for b in mundo.lista_criaturas():
			if b.especie.id == String(par[1]) and _livre(b) and a.global_position.distance_to(b.global_position) <= ALCANCE \
					and mundo.explorador.global_position.distance_to(b.global_position) <= VISTA:
				_comecar(a, b)
				return true
	return false


func _livre(c: Criatura) -> bool:
	if not c.ativa or c.ancia or c.fora_de_cena or c.conduzida or c.perdida or c.cerebro.periodo_de_sono or c.executor.ocupado() \
			or c.estado_percepcao() != RegrasPercepcao.CALMA or mundo.scan.marcada == c:
		return false
	# A criatura da história só entra na brincadeira depois da virada dela.
	var h := mundo.historia_regiao
	return h == null or h.criatura != c or h.disponivel()


func _comecar(a: Criatura, b: Criatura) -> void:
	cacador = a
	presa = b
	_t = 0.0
	for c: Criatura in [a, b]:
		c.conduzir(true)
	a.velocidade = VEL_CACADOR
	b.velocidade = VEL_PRESA
	b.ir_para(_fuga())


## Longe do caçador, de volta para o meio da região quando a borda está perto.
func _fuga() -> Vector3:
	var d := cacador.global_position.direction_to(presa.global_position)
	var p := presa.global_position + Vector3(d.x, 0, d.z).normalized() * FUGA
	var limite := mundo.terreno.geografia.meio_util() * 0.85
	if absf(p.x) > limite or absf(p.z) > limite:
		p = presa.global_position + Vector3(-d.z, 0, d.x) * FUGA
	p.y = mundo.altura_chao(p.x, p.z)
	return p


func _perseguir() -> void:
	if not is_instance_valid(cacador) or not is_instance_valid(presa):
		cacador = null
		presa = null
		return
	if _t >= DURACAO:
		cacador.conduzir(false)
		presa.conduzir(false)
		cacador = null
		presa = null
		_t = 0.0
		return
	cacador.ir_para(presa.global_position)
	if presa.chegou():
		presa.ir_para(_fuga())


## O Craguil anda atrás do Talhuno, só depois que o Talhuno voltou a andar.
func seguir_talhuno() -> void:
	var h := mundo.historia_regiao
	var c := mundo.criaturas.get_node_or_null(SEGUIDOR) as Criatura
	if c == null or h == null or h.fase() != RegrasPosto.Fase.VIDA_NOVA or c.cerebro.periodo_de_sono or c.conduzida \
			or c.estado_percepcao() != RegrasPercepcao.CALMA:
		return
	var t := h.criatura
	var p := t.global_position + t.global_basis.z * ATRAS
	p.y = mundo.altura_chao(p.x, p.z)
	if c.global_position.distance_to(p) > ATRAS:
		c.origem = p
		c.cerebro.trocar_pontos(PackedVector3Array([p]))
